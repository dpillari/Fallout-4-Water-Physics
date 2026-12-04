// CommonLib must come before any Windows/D3D header.
#include <RE/Fallout.h>
#include <F4SE/F4SE.h>

#include "GameGlue.h"

#include "Config.h"
#include "Log.h"
#include "WaterRender.h"


#include <Windows.h>

#include <format>
#include <mutex>
#include <unordered_map>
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

		// --------------------------------------------------------------
		// RE-TODO: per-frame main-thread update.
		// Hook a function the game calls once per frame on the main thread
		// (common choices: PlayerCharacter::Update vfunc, or the main loop
		// update). Look up its Address Library ID / vtable index for your
		// game version, then install with F4SE::GetTrampoline() / REL::Relocation.
		// --------------------------------------------------------------
		void MainThreadUpdate()
		{
			const auto& cfg = Config::Get();

			// ---- Actors -> water (wakes). RE-VERIFY member names. ----
			// auto* lists = RE::ProcessLists::GetSingleton();
			// for (auto& handle : lists->highActorHandles) {
			//     auto actor = handle.get();
			//     if (!actor || actor.get() == RE::PlayerCharacter::GetSingleton()) continue;
			//     const auto& loc = actor->data.location;
			//     Vec3 c{ loc.x, loc.y, loc.z + 15.0f };
			//     const float waterZ = GetWaterHeight(c, cfg.waterZ);
			//     if (c.z - 30.0f > waterZ) { g_lastActorPos.erase(actor->formID); continue; }
			//     auto [it, first] = g_lastActorPos.try_emplace(actor->formID, c);
			//     PushSphereMove({ first ? c : it->second, c, 30.0f, waterZ });
			//     it->second = c;
			// }

			// ---- Water -> loose objects (buoyancy). ----
			// if (cfg.buoyancyEnabled) {
			//     auto snap = render::Snapshot();
			//     For each loaded reference with a dynamic Havok body near the player:
			//       1. build 4-8 Probe points from its bounding box corners (world space)
			//       2. wp::ComputeBuoyancy(probes, mass, [&](float x, float y){
			//              return GetWaterHeight({x,y,0}, cfg.waterZ) + snap->SampleHeight(x, y); }, cfg.buoyancy)
			//       3. apply each force as an impulse at its point on the rigid body.
			//          Havok uses a scaled world: positions * 0.0142875 (game units -> Havok).
			//          Apply via the body's hknp/bhk interface. RE-TODO: find the
			//          "apply point impulse" call in your CommonLibF4 fork.
			// }
			(void)cfg;
		}
	}

	void Install()
	{
		// RE-TODO: install the main-thread hook that calls MainThreadUpdate().
		// Until then: player wake + rain test work, NPC wakes and buoyancy are off.
		log::info("game glue: main-thread hook not installed yet (RE-TODO) - player wake and rain test only");
		(void)&MainThreadUpdate;
	}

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
