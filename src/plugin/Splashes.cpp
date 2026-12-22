// Splashes.cpp — see Splashes.h.
//
// Why the animation restart: the splash NIFs were made for the game's explosion/impact
// systems, which start their animations at the moment of impact. Placed as an ordinary
// reference their controllers would either sit inactive (ExplosionSplash, waterSplash:
// "start on init", inactive) or loop on the global clock from a random point
// (WaterSplashSmall). So once the 3D is loaded every controller is switched to
// "active, play once (clamp)", and its phase is set so that its time starts at zero
// on the next frame. That needs only the controller fields (flags, phase, key times,
// last update time), not any engine function.

// CommonLib must come before any Windows/D3D header.
#include <RE/Fallout.h>
#include <F4SE/F4SE.h>

#include "Splashes.h"

#include "Config.h"
#include "Log.h"

#include <Windows.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <mutex>
#include <random>
#include <unordered_set>
#include <vector>

namespace wp::splash
{
	namespace
	{
		constexpr const char* kPlugin = "WaterPhysics.esl";
		constexpr std::array<RE::TESFormID, 3> kFormIDs{ 0x800, 0x801, 0x802 };
		constexpr std::array<float, 3>         kLifetime{ 4.5f, 3.5f, 8.0f };   // seconds until deleted
		constexpr std::array<const char*, 3>   kNames{ "small", "medium", "explosion" };

		struct Request
		{
			Kind  kind;
			float x, y, z, scale;
		};

		enum class State
		{
			WaitFor3D,
			WaitForClock,
			Playing
		};

		struct Live
		{
			RE::ObjectRefHandle handle;
			Kind                kind{ Kind::Small };
			State               state{ State::WaitFor3D };
			int                 frames{ 0 };
			float               age{ 0.0f };
		};

		std::mutex           g_qMutex;
		std::vector<Request> g_queue;
		std::vector<Live>    g_live;

		std::array<RE::TESBoundObject*, 3> g_forms{};
		bool                               g_lookedUp{ false };
		bool                               g_available{ false };
		float                              g_sweepTimer{ 0.0f };
		std::mt19937                       g_rng{ 1234u };
		int                                g_spawnedTotal{ 0 };
		bool                               g_loggedClockWarn{ false };

		bool LookUpForms()
		{
			if (g_lookedUp) return g_available;
			auto* dh = RE::TESDataHandler::GetSingleton();
			if (!dh) return false;  // try again next frame
			g_lookedUp = true;
			g_available = true;
			for (std::size_t i = 0; i < kFormIDs.size(); ++i) {
				g_forms[i] = dh->LookupForm<RE::BGSMovableStatic>(kFormIDs[i], kPlugin);
				if (!g_forms[i]) g_available = false;
			}
			if (g_available)
				log::info("splash effects: {} loaded (3 splash forms)", kPlugin);
			else
				log::warn("splash effects: {} is not loaded (enable it in your load order) - splash effects off, ripples still work", kPlugin);
			return g_available;
		}

		// ---- controller walk (raw pointers only, so it can run inside an SEH guard) ----
		using CtlrFn = void (*)(RE::NiTimeController*, void*);

		void ForEachCtlr(RE::NiObjectNET* a_obj, CtlrFn a_fn, void* a_ctx)
		{
			int guard = 0;
			for (auto* c = a_obj->controllers.get(); c && guard < 64; c = c->next.get(), ++guard) a_fn(c, a_ctx);
		}

		void Walk(RE::NiAVObject* a_obj, CtlrFn a_fn, void* a_ctx, int a_depth)
		{
			if (!a_obj || a_depth > 48) return;
			ForEachCtlr(a_obj, a_fn, a_ctx);
			if (auto* g = a_obj->IsGeometry()) {
				for (auto& p : g->properties)
					if (auto* prop = p.get()) ForEachCtlr(prop, a_fn, a_ctx);
			}
			if (auto* n = a_obj->IsNode()) {
				for (auto& child : n->children)
					if (auto* ch = child.get()) Walk(ch, a_fn, a_ctx, a_depth + 1);
			}
		}

		struct ClockCtx
		{
			int   count{ 0 };
			float maxTime{ -1.0e30f };
		};

		// Flags: bit 0 = start on init (0 = game clock), bits 1-2 = cycle (2 = clamp / play once), bit 3 = active.
		void MakePlayOnce(RE::NiTimeController* a_c, void* a_ctx)
		{
			auto& f = a_c->flags.flags;
			f = static_cast<std::uint16_t>((f & ~0x7u) | (2u << 1) | 0x8u);
			static_cast<ClockCtx*>(a_ctx)->count++;
		}

		void ReadClock(RE::NiTimeController* a_c, void* a_ctx)
		{
			auto&       ctx = *static_cast<ClockCtx*>(a_ctx);
			const float t = a_c->lastTime;
			if (std::isfinite(t) && t > -1.0e29f && t < 1.0e9f) ctx.maxTime = std::max(ctx.maxTime, t);
		}

		void Rephase(RE::NiTimeController* a_c, void* a_ctx)
		{
			const float now = *static_cast<float*>(a_ctx);
			// scaled time = frequency * clock + phase  ->  starts at the first key on the next update
			a_c->phase = a_c->loKeyTime - now * a_c->frequency;
		}

		bool Guarded(RE::NiAVObject* a_root, CtlrFn a_fn, void* a_ctx)
		{
			__try {
				Walk(a_root, a_fn, a_ctx, 0);
				return true;
			} __except (1) {
				return false;
			}
		}

		void Remove(RE::TESObjectREFR* a_ref)
		{
			if (!a_ref) return;
			a_ref->Disable();
			a_ref->SetWantsDelete(true);
		}

		void Spawn(const Request& a_r)
		{
			auto* player = RE::PlayerCharacter::GetSingleton();
			auto* dh = RE::TESDataHandler::GetSingleton();
			auto* form = g_forms[static_cast<std::size_t>(a_r.kind)];
			if (!player || !dh || !form || !player->parentCell) return;
			auto* cell = player->parentCell;

			RE::NEW_REFR_DATA d;
			d.location = RE::NiPoint3(a_r.x, a_r.y, a_r.z);
			std::uniform_real_distribution<float> yaw(0.0f, 6.2831853f);
			d.direction = RE::NiPoint3(0.0f, 0.0f, yaw(g_rng));
			d.object = form;
			if (cell->IsInterior())
				d.interior = cell;
			else
				d.world = cell->worldSpace;
			d.initializeScripts = false;
			d.forcePersist = false;

			const auto handle = dh->CreateReferenceAtLocation(d);
			const auto ref = handle.get();
			if (!ref) {
				log::warn("splash effects: could not place a {} splash", kNames[static_cast<std::size_t>(a_r.kind)]);
				return;
			}
			ref->SetScale(std::clamp(a_r.scale, 0.1f, 10.0f));
			g_live.push_back({ handle, a_r.kind });
			if (++g_spawnedTotal <= 5)
				log::info("splash effect: {} at {:.0f} {:.0f} {:.0f} scale {:.2f}", kNames[static_cast<std::size_t>(a_r.kind)], a_r.x, a_r.y, a_r.z, a_r.scale);
		}

		// Deletes splash references that are not ours any more (e.g. left in a save game).
		void Sweep()
		{
			auto* tes = RE::TES::GetSingleton();
			auto* player = RE::PlayerCharacter::GetSingleton();
			if (!tes || !player) return;
			std::unordered_set<RE::TESObjectREFR*> mine;
			for (auto& l : g_live)
				if (auto r = l.handle.get()) mine.insert(r.get());
			std::vector<RE::TESObjectREFR*> stray;
			tes->ForEachReferenceInRange(player->GetPosition(), 10000.0f, [&](RE::TESObjectREFR* a_ref) {
				if (a_ref && !mine.contains(a_ref)) {
					auto* base = a_ref->GetObjectReference();
					if (base && std::find(g_forms.begin(), g_forms.end(), base) != g_forms.end()) stray.push_back(a_ref);
				}
				return RE::BSContainer::ForEachResult::kContinue;
			});
			for (auto* r : stray) {
				if ((r->GetFormFlags() & 0x800) == 0) Remove(r);  // 0x800 = disabled
			}
		}
	}

	void Queue(Kind a_kind, float a_x, float a_y, float a_z, float a_scale)
	{
		const auto& cfg = Config::Get();
		if (!cfg.splashesEnabled || !cfg.splashEffects || a_kind >= Kind::Count) return;
		if (!std::isfinite(a_x) || !std::isfinite(a_y) || !std::isfinite(a_z) || !(a_scale > 0.0f)) return;
		std::lock_guard l(g_qMutex);
		if (g_queue.size() < 64) g_queue.push_back({ a_kind, a_x, a_y, a_z, a_scale * cfg.splashEffectScale });
	}

	int LiveCount() { return static_cast<int>(g_live.size()); }

	void Update(float a_dt)
	{
		std::vector<Request> requests;
		{
			std::lock_guard l(g_qMutex);
			requests.swap(g_queue);
		}
		if (!requests.empty() && LookUpForms()) {
			const int maxLive = std::max(Config::Get().splashMaxEffects, 1);
			for (const auto& r : requests) {
				if (static_cast<int>(g_live.size()) >= maxLive) break;  // busy: skip, the ripples still happen
				Spawn(r);
			}
		}

		for (auto it = g_live.begin(); it != g_live.end();) {
			auto  refPtr = it->handle.get();
			auto* ref = refPtr.get();
			bool  done = !ref;
			if (ref) {
				auto* root = ref->Get3D();
				switch (it->state) {
				case State::WaitFor3D:
					if (root) {
						ClockCtx ctx;
						Guarded(root, MakePlayOnce, &ctx);
						it->state = State::WaitForClock;
						it->frames = 0;
					} else if (++it->frames > 240) {
						done = true;  // never loaded
					}
					break;
				case State::WaitForClock:
					if (!root) break;
					{
						ClockCtx ctx;
						Guarded(root, ReadClock, &ctx);
						const bool timeout = ++it->frames > 30;
						if (ctx.maxTime > -1.0e29f || timeout) {
							if (ctx.maxTime > -1.0e29f) {
								float now = ctx.maxTime;
								Guarded(root, Rephase, &now);
							} else if (!g_loggedClockWarn) {
								g_loggedClockWarn = true;
								log::warn("splash effects: animation clock not found, splash may not animate");
							}
							it->state = State::Playing;
							it->age = 0.0f;
						}
					}
					break;
				case State::Playing:
					it->age += a_dt;
					if (it->age > kLifetime[static_cast<std::size_t>(it->kind)]) done = true;
					break;
				}
				if (done) Remove(ref);
			}
			it = done ? g_live.erase(it) : it + 1;
		}

		if (g_available) {
			g_sweepTimer += a_dt;
			if (g_sweepTimer > 3.0f) {
				g_sweepTimer = 0.0f;
				Sweep();
			}
		}
	}
}
