// CommonLib must come before any Windows/D3D header.
#include <RE/Fallout.h>
#include <F4SE/F4SE.h>

#include "GameGlue.h"

#include "Config.h"
#include "Log.h"
#include "Splashes.h"
#include "WaterRender.h"


#include <Windows.h>

#include <algorithm>
#include <cmath>
#include <format>
#include <mutex>
#include <atomic>
#include <chrono>
#include <unordered_map>
#include <unordered_set>
#include <vector>
#include <utility>

namespace wp::game
{
	namespace
	{
		std::mutex              g_qMutex;
		std::vector<SphereMove> g_moves;
		std::vector<Impulse>    g_impulses;

		// Last known sphere centre per actor (form ID), for volume displacement.
		std::unordered_map<std::uint32_t, Vec3> g_lastActorPos;
		std::atomic<int>                        g_actorsInWater{ 0 };
		std::atomic<bool>                       g_taskPending{ false };

		// Runs on the game's main thread (queued via F4SE's task interface each frame).
		// NPCs and creatures near the player push water like the player does.
		void ProcessExplosions();

		// ---- Sun: direction from the sky's sun disc, colour/strength from its light ----
		std::mutex g_sunMutex;
		SunInfo    g_sun;

		bool ReadSun(SunInfo* a_out)
		{
			__try {
				auto* sky = RE::Sky::GetSingleton();
				if (!sky || !sky->sun || !sky->root) return false;
				auto* node = sky->sun->sunBaseNode.get();
				if (!node) return false;
				const auto& sp = node->GetWorldTranslate();
				const auto& rp = sky->root->GetWorldTranslate();  // the sky dome follows the camera
				float dx = sp.x - rp.x, dy = sp.y - rp.y, dz = sp.z - rp.z;
				const float len = std::sqrt(dx * dx + dy * dy + dz * dz);
				if (!(len > 1.0f) || !std::isfinite(len)) return false;
				a_out->dir[0] = dx / len;
				a_out->dir[1] = dy / len;
				a_out->dir[2] = dz / len;
				a_out->color[0] = a_out->color[1] = a_out->color[2] = 1.0f;
				if (auto* lp = sky->sun->light.get()) {
					auto* light = reinterpret_cast<RE::NiLight*>(lp);  // NiDirectionalLight derives from NiLight
					const float k = std::isfinite(light->dimmer) ? std::clamp(light->dimmer, 0.0f, 4.0f) : 1.0f;
					a_out->color[0] = light->diff.r * k;
					a_out->color[1] = light->diff.g * k;
					a_out->color[2] = light->diff.b * k;
				}
				a_out->valid = true;
				return true;
			} __except (1) {
				return false;
			}
		}

		// Camera position (the camera's root node), read on the main thread.
		std::mutex g_camMutex;
		float      g_cam[3]{};
		bool       g_camValid{ false };

		bool ReadCamera(float* a_out)
		{
			__try {
				auto* cam = RE::PlayerCamera::GetSingleton();
				if (!cam || !cam->cameraRoot) return false;
				const auto& t = cam->cameraRoot->GetWorldTranslate();
				if (!std::isfinite(t.x) || !std::isfinite(t.y) || !std::isfinite(t.z)) return false;
				a_out[0] = t.x;
				a_out[1] = t.y;
				a_out[2] = t.z;
				return true;
			} __except (1) {
				return false;
			}
		}

		// The game's own water surface for the player (what "is in water" uses).
		std::atomic<float> g_playerWaterZ{ -1.0e9f };

		std::atomic<float> g_dbgField{ 0.0f };
		std::atomic<int>   g_dbgHasType{ -1 };

		// The player's loaded data holds the water surface the game uses for it and the
		// water type it is in (none when not near water).
		bool ReadPlayerWater(float* a_out)
		{
			__try {
				auto* player = RE::PlayerCharacter::GetSingleton();
				if (!player || !player->loadedData) {
					g_dbgHasType = -1;
					return false;
				}
				const float h = player->loadedData->relevantWaterHeight;
				const bool  type = player->loadedData->currentWaterType != nullptr;
				g_dbgField = h;
				g_dbgHasType = type ? 1 : 0;
				if (!type || !std::isfinite(h) || h < -1.0e6f || h > 1.0e6f) return false;
				*a_out = h;
				return true;
			} __except (1) {
				return false;
			}
		}

		// ---- visible splashes: bodies entering the water, wading, swimming ----
		struct Track
		{
			float x{ 0 }, y{ 0 }, bottom{ 0 };
			float wade{ 0 };      // seconds until the next wading splash
			int   seenFrame{ 0 };
			bool  valid{ false };
		};
		Track                                   g_playerTrack;
		std::unordered_map<std::uint32_t, Track> g_actorTracks;
		int                                     g_frame{ 0 };

		// a_r: body radius (player ~30). Works for the player and for NPCs/creatures.
		void BodySplashes(Track& a_t, float a_x, float a_y, float a_bottom, float a_r, bool a_haveWater, float a_waterZ, float a_dt, bool a_isPlayer)
		{
			const auto& cfg = Config::Get();
			if (a_t.valid && a_haveWater && a_dt > 0.0f) {
				const float vz = (a_bottom - a_t.bottom) / a_dt;                      // units/s, negative = falling
				const float vh = std::hypot(a_x - a_t.x, a_y - a_t.y) / a_dt;         // horizontal speed
				const bool  sane = std::fabs(vz) < 4000.0f && vh < 3000.0f;           // not a teleport / load
				const float size = std::clamp(a_r / 30.0f, 0.6f, 3.0f);
				// Entering: was above the surface, now at or below it, coming down fast.
				if (sane && cfg.entrySplashes && a_t.bottom > a_waterZ + 5.0f && a_bottom <= a_waterZ + 10.0f && vz < -300.0f) {
					const float k = std::clamp(-vz / 700.0f, 0.5f, 1.8f);
					splash::Queue(splash::Kind::Medium, a_x, a_y, a_waterZ, k * std::sqrt(size));
					if (k > 1.2f) splash::Queue(splash::Kind::Small, a_x, a_y, a_waterZ, k * size);
				}
				// Wading (feet in shallow water) and swimming at the surface.
				const float depth = a_waterZ - a_bottom;
				const float wadeMax = 75.0f * size;
				const float swimMax = 170.0f * size;
				a_t.wade -= a_dt;
				if (sane && cfg.wadingSplashes && depth > 4.0f && a_t.wade <= 0.0f) {
					if (depth < wadeMax && vh > 90.0f) {
						// Footfalls: faster running = quicker and bigger splashes, alternating sides.
						a_t.wade = std::clamp(0.45f - vh / 2000.0f, 0.22f, 0.45f);
						const float side = (g_frame & 1) ? 1.0f : -1.0f;
						const float nx = vh > 1.0f ? -(a_y - a_t.y) / (vh * a_dt) : 0.0f;
						const float ny = vh > 1.0f ? (a_x - a_t.x) / (vh * a_dt) : 0.0f;
						const float k = std::clamp(0.35f + vh / 900.0f, 0.4f, 0.95f) * std::sqrt(size);
						splash::Queue(splash::Kind::Small, a_x + nx * side * 10.0f * size, a_y + ny * side * 10.0f * size, a_waterZ, k);
					} else if (depth >= wadeMax && depth < swimMax && vh > 60.0f) {
						a_t.wade = a_isPlayer ? 0.7f : 0.9f;  // swimming strokes
						splash::Queue(splash::Kind::Small, a_x, a_y, a_waterZ, 0.5f * std::sqrt(size));
					}
				}
			}
			a_t.x = a_x;
			a_t.y = a_y;
			a_t.bottom = a_bottom;
			a_t.seenFrame = g_frame;
			a_t.valid = true;
		}

		std::chrono::steady_clock::time_point g_lastUpdate{};

		void MainThreadUpdate()
		{
			g_taskPending = false;
			float dt = 0.0f;
			{
				const auto now = std::chrono::steady_clock::now();
				if (g_lastUpdate.time_since_epoch().count() != 0)
					dt = std::clamp(std::chrono::duration<float>(now - g_lastUpdate).count(), 0.0f, 0.25f);
				g_lastUpdate = now;
				++g_frame;
			}
			{
				float h = 0.0f;
				g_playerWaterZ = ReadPlayerWater(&h) ? h : -1.0e9f;
				float c[3];
				const bool ok = ReadCamera(c);
				std::lock_guard l(g_camMutex);
				g_camValid = ok;
				if (ok) std::copy(c, c + 3, g_cam);
			}
			{
				SunInfo s{};
				if (ReadSun(&s)) {
					std::lock_guard l(g_sunMutex);
					g_sun = s;
				}
			}
			ProcessExplosions();
			const auto& cfg = Config::Get();
			if (auto* pl = RE::PlayerCharacter::GetSingleton(); pl && cfg.splashesEnabled && cfg.splashEffects) {
				const auto& loc = pl->data.location;
				float wz = g_playerWaterZ.load();
				bool  have = wz > -1.0e8f;
				if (!have) have = render::WaterHeightNear(Vec3{ loc.x, loc.y, loc.z }, wz);
				BodySplashes(g_playerTrack, loc.x, loc.y, loc.z, 30.0f, have, wz, dt, true);
			}
			splash::Update(dt);
			if (!cfg.actorsEnabled) {
				g_lastActorPos.clear();
				g_actorsInWater = 0;
				return;
			}
			auto* player = RE::PlayerCharacter::GetSingleton();
			auto* lists = RE::ProcessLists::GetSingleton();
			if (!player || !lists) return;

			const auto&                        pl = player->data.location;
			const float                        maxD2 = cfg.actorMaxDistance * cfg.actorMaxDistance;
			std::unordered_set<std::uint32_t> seen;
			int                                inWater = 0;

			auto visit = [&](RE::BSTArray<RE::ActorHandle>& a_handles) {
				for (auto& handle : a_handles) {
					const auto ptr = handle.get();
					RE::Actor* actor = ptr.get();
					if (!actor || actor == player) continue;
					const auto&   loc = actor->data.location;
					const float   dx = loc.x - pl.x, dy = loc.y - pl.y;
					const auto    id = actor->GetFormID();
					if (dx * dx + dy * dy > maxD2 || seen.contains(id)) continue;

					const auto bmin = actor->GetBoundMin();
					const auto bmax = actor->GetBoundMax();
					const float r = std::clamp(0.5f * std::max(bmax.x - bmin.x, bmax.y - bmin.y), cfg.actorMinRadius, cfg.actorMaxRadius);
					const Vec3  c{ loc.x, loc.y, loc.z + r * 0.5f };

					float      waterZ = 0.0f;
					const bool haveWater = render::WaterHeightNear(Vec3{ loc.x, loc.y, loc.z }, waterZ);
					if (cfg.splashesEnabled && cfg.splashEffects && cfg.actorSplashes && dx * dx + dy * dy < 2500.0f * 2500.0f)
						BodySplashes(g_actorTracks[id], loc.x, loc.y, loc.z, r, haveWater, waterZ, dt, false);
					if (!haveWater || c.z - r > waterZ) {
						g_lastActorPos.erase(id);  // not in water
						continue;
					}
					seen.insert(id);
					++inWater;
					auto [it, first] = g_lastActorPos.try_emplace(id, c);
					PushSphereMove({ first ? c : it->second, c, r, waterZ });
					it->second = c;
				}
			};
			visit(lists->highActorHandles);
			visit(lists->middleHighActorHandles);

			std::erase_if(g_lastActorPos, [&](const auto& kv) { return !seen.contains(kv.first); });
			std::erase_if(g_actorTracks, [&](const auto& kv) { return g_frame - kv.second.seenFrame > 2; });
			g_actorsInWater = inWater;
		}
	}

	namespace
	{
		// ---- Bullets / lasers / arrows: Projectile::AddImpact (vfunc 0xE4) per projectile class.
		void OnProjectileImpact(RE::Projectile* a_proj, const RE::NiPoint3A& a_at)
		{
			const auto& cfg = Config::Get();
			if (!cfg.splashesEnabled || cfg.bulletSplash <= 0.0f || !a_proj) return;
			if (a_proj->explosion) return;  // explosive rounds are handled by the explosion hook
			float waterZ = 0.0f;
			if (!render::WaterHeightNear(Vec3{ a_at.x, a_at.y, a_at.z }, waterZ) || std::fabs(a_at.z - waterZ) > 25.0f) return;
			const float k = cfg.bulletSplash;
			PushImpulse({ a_at.x, a_at.y, 15.0f, -4.0f * k, 70.0f, 7.0f * k });
			splash::Queue(splash::Kind::Small, a_at.x, a_at.y, waterZ, 0.75f * std::clamp(k, 0.3f, 2.0f));
		}

		template <std::size_t I>
		struct ImpactHook
		{
			static inline std::uintptr_t orig{ 0 };
			static std::uint32_t         thunk(RE::Projectile* a_this, const RE::Projectile::ImpactCreation& a_data)
			{
				OnProjectileImpact(a_this, a_data.contactPoint);
				return reinterpret_cast<std::uint32_t (*)(RE::Projectile*, const RE::Projectile::ImpactCreation&)>(orig)(a_this, a_data);
			}
		};

		// ---- Explosions: Explosion::Initialize (vfunc 0xC6).
		// The game runs this on a worker thread, so the hook only copies the position and
		// radius into a queue (inside an SEH guard) and returns the original's result
		// untouched; the crater is made later on the main thread (ProcessExplosions).
		struct PendingExplosion
		{
			float x, y, z, radius;
		};
		std::mutex                    g_expMutex;
		std::vector<PendingExplosion> g_explosions;

		bool ReadExplosion(RE::Explosion* a_exp, PendingExplosion* a_out)
		{
			__try {
				const auto& p = a_exp->data.location;
				a_out->x = p.x;
				a_out->y = p.y;
				a_out->z = p.z;
				a_out->radius = a_exp->outerRadius;
				return true;
			} __except (1) {
				return false;
			}
		}

		void QueueExplosion(RE::Explosion* a_exp)
		{
			if (!a_exp || !Config::Get().splashesEnabled) return;
			PendingExplosion pe{};
			if (!ReadExplosion(a_exp, &pe)) return;
			std::lock_guard l(g_expMutex);
			if (g_explosions.size() < 64) g_explosions.push_back(pe);
		}

		// Main thread: big volume-neutral crater (deep centre, raised rim) sized by the
		// blast radius, which the wave sim spreads outward as rings.
		void ProcessExplosions()
		{
			std::vector<PendingExplosion> list;
			{
				std::lock_guard l(g_expMutex);
				list.swap(g_explosions);
			}
			const auto& cfg = Config::Get();
			for (const auto& e : list) {
				if (cfg.explosionSplash <= 0.0f || !std::isfinite(e.x) || !std::isfinite(e.z) || !std::isfinite(e.radius)) continue;
				float waterZ = 0.0f;
				if (!render::WaterHeightNear(Vec3{ e.x, e.y, e.z - 100.0f }, waterZ)) continue;
				const float blast = std::clamp(e.radius, 100.0f, 5000.0f);
				const float above = e.z - waterZ;  // explosions above the water still push it
				const float reach = std::max(blast * 0.6f, 150.0f);
				if (above > reach || above < -blast) continue;
				const float prox = 1.0f - std::clamp(std::fabs(above) / reach, 0.0f, 1.0f);
				const float r = std::clamp(blast * 0.5f, 150.0f, 450.0f);
				const float depth = std::clamp(r * 0.2f, 30.0f, 90.0f) * prox * cfg.explosionSplash;
				// Rings: grenade-sized (blast 500) gets ExplosionWaveHeight; bigger blasts more, up to 2x.
				const float ring = cfg.explosionWaveHeight * std::clamp(std::sqrt(blast / 500.0f), 0.5f, 2.0f) * std::max(prox, 0.25f) * cfg.explosionSplash;
				PushImpulse({ e.x, e.y, std::min(r * 0.5f, 120.0f), -8.0f * prox * cfg.explosionSplash, r, depth, ring });
				if (prox > 0.15f)  // a water column for blasts at or just above/below the surface
					splash::Queue(splash::Kind::Explosion, e.x, e.y, waterZ,
						std::clamp(std::sqrt(blast / 500.0f), 0.6f, 2.0f) * std::max(prox, 0.4f) * std::clamp(cfg.explosionSplash, 0.3f, 2.0f));
				log::info("explosion splash: blast radius {:.0f}, {:.0f} units above water, crater r {:.0f} depth {:.0f}, ring waves {:.0f}", blast, above, r, depth, ring);
			}
		}

		template <std::size_t I>
		struct ExplosionHook
		{
			using Fn = std::uintptr_t (*)(RE::Explosion*, std::uintptr_t, std::uintptr_t, std::uintptr_t);
			static inline std::uintptr_t orig{ 0 };
			// Forward every integer argument register and the return value unchanged.
			static std::uintptr_t thunk(RE::Explosion* a_this, std::uintptr_t a1, std::uintptr_t a2, std::uintptr_t a3)
			{
				const std::uintptr_t result = reinterpret_cast<Fn>(orig)(a_this, a1, a2, a3);
				QueueExplosion(a_this);
				return result;
			}
		};

		template <std::size_t I>
		void HookImpact(const std::array<REL::ID, 8>& a_vtbl, const char* a_name)
		{
			REL::Relocation<std::uintptr_t> vt{ a_vtbl[0] };
			ImpactHook<I>::orig = vt.write_vfunc(0xE4, ImpactHook<I>::thunk);
			log::info("splash hook: {}::AddImpact", a_name);
		}
	}

	void Install()
	{
		HookImpact<0>(RE::VTABLE::MissileProjectile, "MissileProjectile");  // bullets
		HookImpact<1>(RE::VTABLE::ArrowProjectile, "ArrowProjectile");
		HookImpact<2>(RE::VTABLE::ConeProjectile, "ConeProjectile");
		{
			REL::Relocation<std::uintptr_t> vt{ RE::VTABLE::BeamProjectile[0] };  // lasers
			ImpactHook<3>::orig = vt.write_vfunc(0xE4, ImpactHook<3>::thunk);
		}
		{
			REL::Relocation<std::uintptr_t> vt{ RE::VTABLE::Explosion[0] };
			ExplosionHook<0>::orig = vt.write_vfunc(0xC6, ExplosionHook<0>::thunk);
		}
		{
			REL::Relocation<std::uintptr_t> vt{ RE::VTABLE::ChainExplosion[0] };
			ExplosionHook<1>::orig = vt.write_vfunc(0xC6, ExplosionHook<1>::thunk);
		}
		log::info("splash hooks installed (bullets, lasers, arrows, explosions)");
		log::info("game glue: NPC/creature water displacement via F4SE task interface ({})",
			F4SE::GetTaskInterface() ? "available" : "MISSING - NPC wakes off");
	}

	void QueueMainThreadUpdate()
	{
		// One-shot task per frame (supported by every F4SE version); never more than one queued.
		auto* task = F4SE::GetTaskInterface();
		if (!task || g_taskPending.exchange(true)) return;
		task->AddTask([] { MainThreadUpdate(); });
	}

	int ActorsInWater() { return g_actorsInWater.load(); }

	bool GetPlayerPosition(Vec3& a_out)
	{
		// Read from the render thread. A torn read of three floats is harmless here.
		auto* player = RE::PlayerCharacter::GetSingleton();
		if (!player) return false;
		const auto& loc = player->data.location;  // RE-VERIFY: OBJ_REFR::location in your fork
		a_out = { loc.x, loc.y, loc.z };
		return true;
	}

	float GetWaterHeight(const Vec3& a_pos, float a_fallback)
	{
		// Detected from the water draws on screen (no engine addresses needed).
		// Falls back to WaterZ from the INI / Ctrl+F10 when no water plane is near.
		float h;
		return render::WaterHeightNear(a_pos, h) ? h : a_fallback;
	}

	bool IsPaused()
	{
		// RE-TODO (optional): RE::UI::GetSingleton()->GameIsPaused() in most forks.
		// Without it the sim keeps running in menus, which is harmless.
		return false;
	}

	void PushSphereMove(const SphereMove& a_m)
	{
		std::lock_guard l(g_qMutex);
		g_moves.push_back(a_m);
	}

	std::string PlayerWaterDebug()
	{
		const int t = g_dbgHasType.load();
		return t < 0 ? std::string("game water: n/a") :
		               std::format("game water: {:.0f} ({})", g_dbgField.load(), t ? "in water type" : "no water type");
	}

	bool GetCameraPosition(Vec3& a_out)
	{
		std::lock_guard l(g_camMutex);
		if (!g_camValid) return false;
		a_out = Vec3{ g_cam[0], g_cam[1], g_cam[2] };
		return true;
	}

	bool GameSaysNoWater()
	{
		return g_dbgHasType.load() == 0;  // player data readable, and not in any water
	}

	bool GetPlayerWaterHeight(float& a_out)
	{
		const float h = g_playerWaterZ.load();
		if (h < -1.0e8f) return false;
		a_out = h;
		return true;
	}

	bool GetSun(SunInfo& a_out)
	{
		std::lock_guard l(g_sunMutex);
		a_out = g_sun;
		return g_sun.valid;
	}

	void PushImpulse(const Impulse& a_i)
	{
		std::lock_guard l(g_qMutex);
		g_impulses.push_back(a_i);
	}

	std::vector<SphereMove> DrainSphereMoves()
	{
		std::lock_guard l(g_qMutex);
		return std::exchange(g_moves, {});
	}

	std::vector<Impulse> DrainImpulses()
	{
		std::lock_guard l(g_qMutex);
		return std::exchange(g_impulses, {});
	}

	void CalibrateWaterZ()
	{
		Vec3 p;
		if (!GetPlayerPosition(p)) return;
		Config::Get().waterZ = p.z;
		WritePrivateProfileStringA("Simulation", "WaterZ", std::format("{:.1f}", p.z).c_str(),
			std::filesystem::absolute(log::BaseDir() / "WaterPhysics.ini").string().c_str());
		log::info("WaterZ calibrated to {:.1f} (player feet)", p.z);
	}

	void AppendDebugInfo(std::string& a_out)
	{
		Vec3 p;
		if (GetPlayerPosition(p)) a_out += std::format("Player position: {:.1f} {:.1f} {:.1f}\n", p.x, p.y, p.z);
		a_out += std::format("WaterZ (config): {:.1f}\n", Config::Get().waterZ);
	}
}
