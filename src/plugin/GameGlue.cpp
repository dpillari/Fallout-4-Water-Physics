// CommonLib must come before any Windows/D3D header.
#include <RE/Fallout.h>
#include <F4SE/F4SE.h>

#include "GameGlue.h"

#include "Config.h"
#include "Log.h"
#include "WaterRender.h"
#include "WaterTypes.h"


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

		std::chrono::steady_clock::time_point g_lastUpdate{};

		// ---- Ring waves when a body lands in the water (like the explosion rings) ----
		// Strength from how fast it was falling and how big it is.
		struct EntryTrack
		{
			float bottom{ 0 };
			int   seen{ 0 };
			bool  valid{ false };
		};
		EntryTrack                                    g_playerEntry;
		std::unordered_map<std::uint32_t, EntryTrack> g_entryTracks;
		int                                           g_entryFrame{ 0 };
		int                                           g_entryLogged{ 0 };

		void EntryWave(EntryTrack& a_t, float a_x, float a_y, float a_bottom, float a_r, bool a_haveWater, float a_waterZ, float a_dt)
		{
			const auto& cfg = Config::Get();
			if (a_t.valid && a_haveWater && a_dt > 0.0f && cfg.splashesEnabled && cfg.entryWaves > 0.0f) {
				const float vz = (a_bottom - a_t.bottom) / a_dt;  // units/s, negative = falling
				if (std::fabs(vz) < 5000.0f && a_t.bottom > a_waterZ + 5.0f && a_bottom <= a_waterZ + 10.0f && vz < -250.0f) {
					const float sp   = std::clamp(-vz / 700.0f, 0.35f, 2.2f);   // ~1 for a jump from a few metres
					const float sz   = std::clamp(a_r / 30.0f, 0.5f, 3.5f);     // 1 = a person
					const float ring = std::clamp(14.0f * sp * sz, 4.0f, 110.0f) * cfg.entryWaves;
					const float crR  = std::clamp(a_r * 1.6f, 40.0f, 300.0f);
					const float crD  = std::clamp(ring * 0.5f, 3.0f, 60.0f);
					PushImpulse({ a_x, a_y, std::min(a_r, 60.0f), -4.0f * sp * std::sqrt(sz) * cfg.entryWaves, crR, crD, ring });
					if (g_entryLogged++ < 10)
						log::info("entry waves: body radius {:.0f} falling {:.0f} units/s -> ring waves {:.0f}", a_r, -vz, ring);
				}
			}
			a_t.bottom = a_bottom;
			a_t.seen = g_entryFrame;
			a_t.valid = true;
		}

		// ---- Loose physics objects: splashing into water and floating in it --------------
		struct ObjTrack
		{
			Vec3  c{};
			float bottom{ 0 };
			float nextBob{ 0 };
			int   seen{ 0 };
			bool  valid{ false };
		};
		std::unordered_map<std::uint32_t, ObjTrack> g_objTracks;
		float                                       g_objClock{ 0 };
		int                                         g_objLogged{ 0 };
		std::uint32_t                               g_bobSeed{ 12345 };

		float Rand01()
		{
			g_bobSeed = g_bobSeed * 1664525u + 1013904223u;
			return static_cast<float>((g_bobSeed >> 8) & 0xFFFF) / 65535.0f;
		}

		// Weight in pounds: the item's own weight where the game has one, else a guess from size.
		float ObjectMass(RE::TESBoundObject* a_base, float a_r)
		{
			float w = 0.0f;
			switch (a_base->GetFormType()) {
			case RE::ENUM_FORM_ID::kMISC: w = static_cast<RE::TESObjectMISC*>(a_base)->weight; break;
			case RE::ENUM_FORM_ID::kALCH: w = static_cast<RE::AlchemyItem*>(a_base)->weight; break;
			case RE::ENUM_FORM_ID::kBOOK: w = static_cast<RE::TESObjectBOOK*>(a_base)->weight; break;
			case RE::ENUM_FORM_ID::kAMMO: w = static_cast<RE::TESAmmo*>(a_base)->weight; break;
			case RE::ENUM_FORM_ID::kNOTE: w = static_cast<RE::BGSNote*>(a_base)->weight; break;
			default: break;
			}
			if (!(w > 0.05f)) {
				const float s = a_r / 8.0f;
				w = 2.0f * s * s * s;  // a barrel (r ~30) ~100 lb, a can ~0.5 lb
			}
			return std::clamp(w, 0.1f, 2000.0f);
		}

		bool IsLooseObjectType(RE::ENUM_FORM_ID a_t)
		{
			using T = RE::ENUM_FORM_ID;
			return a_t == T::kMISC || a_t == T::kWEAP || a_t == T::kARMO || a_t == T::kAMMO || a_t == T::kALCH ||
			       a_t == T::kBOOK || a_t == T::kKEYM || a_t == T::kNOTE || a_t == T::kMSTT || a_t == T::kINGR;
		}

		void UpdateObjects(float a_dt)
		{
			const auto& cfg = Config::Get();
			if (!cfg.splashesEnabled || (cfg.objectSplashes <= 0.0f && cfg.floatingRipples <= 0.0f) || a_dt <= 0.0f) {
				g_objTracks.clear();
				return;
			}
			auto* tes = RE::TES::GetSingleton();
			auto* player = RE::PlayerCharacter::GetSingleton();
			if (!tes || !player) return;
			g_objClock += a_dt;
			if (render::DetectedWaterHeights().empty()) {
				g_objTracks.clear();
				return;
			}

			struct Hit
			{
				std::uint32_t id;
				Vec3          c;
				float         r, mass, waterZ, d2;
			};
			std::vector<Hit> hits;
			const auto&      pl = player->data.location;
			tes->ForEachReferenceInRange(player, cfg.objectMaxDistance, [&](RE::TESObjectREFR* a_ref) {
				if (!a_ref || a_ref == player || a_ref->IsDisabled() || a_ref->IsDeleted()) return RE::BSContainer::ForEachResult::kContinue;
				auto* base = a_ref->GetObjectReference();
				if (!base || !IsLooseObjectType(base->GetFormType())) return RE::BSContainer::ForEachResult::kContinue;
				auto* node = a_ref->Get3D();
				if (!node) return RE::BSContainer::ForEachResult::kContinue;
				const auto& b = node->worldBound;
				const float r = std::clamp(b.fRadius, 3.0f, 150.0f);
				const Vec3  c{ b.center.x, b.center.y, b.center.z };
				if (!std::isfinite(c.x) || !std::isfinite(c.z)) return RE::BSContainer::ForEachResult::kContinue;
				float waterZ = 0.0f;
				if (!render::WaterHeightNear(Vec3{ c.x, c.y, c.z - r }, waterZ) || c.z - r > waterZ + 400.0f || c.z + r < waterZ - 200.0f)
					return RE::BSContainer::ForEachResult::kContinue;
				const float dx = c.x - pl.x, dy = c.y - pl.y;
				hits.push_back({ a_ref->GetFormID(), c, r, ObjectMass(base, r), waterZ, dx * dx + dy * dy });
				return RE::BSContainer::ForEachResult::kContinue;
			});
			// Nearest 48 only: keeps the cost flat in junk-filled places.
			if (hits.size() > 48) {
				std::nth_element(hits.begin(), hits.begin() + 48, hits.end(), [](const Hit& a, const Hit& b) { return a.d2 < b.d2; });
				hits.resize(48);
			}

			for (const auto& h : hits) {
				auto&       t = g_objTracks[h.id];
				const float bottom = h.c.z - h.r * 0.6f;
				const bool  floating = bottom <= h.waterZ + 2.0f && h.c.z + h.r >= h.waterZ - 2.0f;
				if (t.valid) {
					const float vz = (bottom - t.bottom) / a_dt;
					// Splash: crossed the surface going down this frame.
					if (cfg.objectSplashes > 0.0f && t.bottom > h.waterZ + 2.0f && bottom <= h.waterZ + 6.0f && vz < -80.0f && vz > -6000.0f) {
						const float sp   = std::clamp(-vz / 700.0f, 0.2f, 3.0f);
						const float mk   = std::cbrt(h.mass / 10.0f);              // 10 lb = 1, 100 lb ~2.2, 1000 lb ~4.6
						const float ring = std::clamp(10.0f * mk * sp, 0.0f, 90.0f) * cfg.objectSplashes;
						const float crR  = std::clamp(h.r * 1.8f, 25.0f, 260.0f);
						const float crD  = std::clamp(ring * 0.45f + 1.0f, 1.5f, 50.0f);
						PushImpulse({ h.c.x, h.c.y, std::clamp(h.r, 6.0f, 60.0f), -2.5f * sp * mk * cfg.objectSplashes, crR, crD, ring >= 2.0f ? ring : 0.0f });
						if (g_objLogged++ < 15)
							log::info("object splash: {:08X} weight {:.1f} lb, size {:.0f}, falling {:.0f} units/s -> ring waves {:.1f}", h.id, h.mass, h.r, -vz, ring);
					}
					// Floating: drift wakes, and soft ripples now and then as it bobs.
					if (floating && cfg.floatingRipples > 0.0f) {
						const Vec3 c{ h.c.x, h.c.y, h.waterZ };
						const Vec3 p{ t.c.x, t.c.y, h.waterZ };
						if (std::hypot(c.x - p.x, c.y - p.y) > 0.5f)
							PushSphereMove({ p, c, std::clamp(h.r * 0.7f, 4.0f, 120.0f), h.waterZ });
						if (g_objClock >= t.nextBob) {
							const float mk = std::cbrt(h.mass / 10.0f);
							PushImpulse({ h.c.x, h.c.y, std::clamp(h.r * 0.8f, 5.0f, 50.0f), -1.2f * mk * cfg.floatingRipples,
								std::clamp(h.r * 1.2f, 20.0f, 150.0f), std::clamp(0.8f * mk, 0.4f, 4.0f) * cfg.floatingRipples, 0.0f });
							t.nextBob = g_objClock + 1.2f + 1.6f * Rand01();
						}
					}
				} else {
					t.nextBob = g_objClock + 2.0f * Rand01();
				}
				t.c = h.c;
				t.bottom = bottom;
				t.seen = g_entryFrame;
				t.valid = true;
			}
			std::erase_if(g_objTracks, [&](const auto& kv) { return g_entryFrame - kv.second.seen > 30; });
			static float nextLog = 0.0f;
			if (g_objClock >= nextLog) {
				nextLog = g_objClock + 10.0f;
				int floatingN = 0;
				for (const auto& h : hits)
					if (h.c.z - h.r * 0.6f <= h.waterZ + 2.0f && h.c.z + h.r >= h.waterZ - 2.0f) ++floatingN;
				if (!hits.empty()) log::info("objects near water: {} tracked, {} floating", hits.size(), floatingN);
			}
		}

		void MainThreadUpdate()
		{
			g_taskPending = false;
			float dt = 0.0f;
			{
				const auto now = std::chrono::steady_clock::now();
				if (g_lastUpdate.time_since_epoch().count() != 0)
					dt = std::clamp(std::chrono::duration<float>(now - g_lastUpdate).count(), 0.0f, 0.25f);
				g_lastUpdate = now;
				++g_entryFrame;
			}
			watertype::Update(dt);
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
			if (auto* pl = RE::PlayerCharacter::GetSingleton()) {
				const auto& loc = pl->data.location;
				float wz = g_playerWaterZ.load();
				bool  have = wz > -1.0e8f;
				if (!have) have = render::WaterHeightNear(Vec3{ loc.x, loc.y, loc.z }, wz);
				EntryWave(g_playerEntry, loc.x, loc.y, loc.z, cfg.playerRadius, have, wz, dt);
			}
			UpdateObjects(dt);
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
					EntryWave(g_entryTracks[id], loc.x, loc.y, loc.z, r, haveWater, waterZ, dt);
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
			std::erase_if(g_entryTracks, [&](const auto& kv) { return g_entryFrame - kv.second.seen > 2; });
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
			const float vary = 0.75f + 0.5f * std::fabs(std::sin(a_at.x * 0.37f + a_at.y * 0.71f));
			render::AddSplash(a_at.x, a_at.y, waterZ, 0, cfg.bulletSplashHeight * vary * std::sqrt(k));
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
				const float blast = std::clamp(e.radius, 100.0f, 5000.0f);
				const float reach = std::max(blast * 0.6f, 150.0f);  // above the water
				const float deep  = blast * 1.5f;                     // below it (sank before going off)
				// Nearest water surface the blast can affect.
				float waterZ = 0.0f, bestD = 1e30f;
				for (float h : render::DetectedWaterHeights()) {
					const float ab = e.z - h;
					if (ab > reach || ab < -deep) continue;
					if (std::fabs(ab) < bestD) { bestD = std::fabs(ab); waterZ = h; }
				}
				if (bestD >= 1e29f) {
					log::info("explosion at z {:.0f} (blast radius {:.0f}) ignored: no water surface within {:.0f} below / {:.0f} above it", e.z, blast, reach, deep);
					continue;
				}
				const float above = e.z - waterZ;  // explosions above the water still push it
				// Above the water: fades out by `reach`. Underwater: a deep blast still heaves the
				// surface, fading gently to a quarter at `deep`.
				const float prox = above >= 0.0f ? 1.0f - std::clamp(above / reach, 0.0f, 1.0f)
				                                 : 1.0f - 0.75f * std::pow(std::clamp(-above / deep, 0.0f, 1.0f), 1.5f);
				const float r = std::clamp(blast * 0.5f, 150.0f, 450.0f);
				const float depth = std::clamp(r * 0.2f, 30.0f, 90.0f) * prox * cfg.explosionSplash;
				// Rings: grenade (blast radius 500) gets ExplosionWaveHeight, mini nuke (850) and
				// anything bigger 2x, smaller blasts down to half.
				const float ring = cfg.explosionWaveHeight * std::clamp(1.0f + (blast - 500.0f) / 350.0f, 0.5f, 2.0f) * std::max(prox, 0.25f) * cfg.explosionSplash;
				PushImpulse({ e.x, e.y, std::min(r * 0.5f, 120.0f), -8.0f * prox * cfg.explosionSplash, r, depth, ring });
				{
					const bool  nuke = blast >= 700.0f;
					const float col = (nuke ? cfg.nukeSplashHeight : cfg.grenadeSplashHeight * std::clamp(blast / 500.0f, 0.4f, 1.3f)) *
					                  std::max(prox, 0.3f) * std::sqrt(std::max(cfg.explosionSplash, 0.0f));
					render::AddSplash(e.x, e.y, waterZ, nuke ? 2 : 1, col);
				}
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
		               (g_dbgField.load() < -1.0e8f ? std::string("game water: none") :
		                   std::format("game water: {:.0f} ({})", g_dbgField.load(), t ? "in water type" : "no water type"));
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
