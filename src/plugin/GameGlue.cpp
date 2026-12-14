// CommonLib must come before any Windows/D3D header.
#include <RE/Fallout.h>
#include <F4SE/F4SE.h>

#include "GameGlue.h"

#include "Config.h"
#include "Log.h"
#include "WaterRender.h"


#include <Windows.h>

#include <algorithm>
#include <format>
#include <mutex>
#include <atomic>
#include <unordered_map>
#include <unordered_set>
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
		void MainThreadUpdate()
		{
			g_taskPending = false;
			const auto& cfg = Config::Get();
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

					float waterZ = 0.0f;
					if (!render::WaterHeightNear(Vec3{ loc.x, loc.y, loc.z }, waterZ) || c.z - r > waterZ) {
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
			g_actorsInWater = inWater;
		}
	}

	void Install()
	{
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
