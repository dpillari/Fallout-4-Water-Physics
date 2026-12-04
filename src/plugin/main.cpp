// main.cpp — F4SE entry points.
//
// RE-VERIFY: entry-point boilerplate differs between CommonLibF4 forks.
//  - Old-Gen (1.10.163): F4SEPlugin_Query + F4SEPlugin_Load, as below.
//  - Next-Gen / Anniversary (1.10.980+): F4SE also requires the exported
//    F4SEPlugin_Version data struct. Most modern forks generate it for you
//    (e.g. a F4SE_PLUGIN_VERSION / F4SE_EXPORT macro, or a CMake option).
//    Copy the pattern from your fork's example plugin.
// CommonLib must come before any Windows/D3D header.
#include <RE/Fallout.h>
#include <F4SE/F4SE.h>

#include "Config.h"
#include "D3DHooks.h"
#include "GameGlue.h"
#include "Log.h"


#include <Windows.h>

namespace
{
	bool Load(const F4SE::LoadInterface* a_f4se)
	{
		F4SE::Init(a_f4se);

		wp::log::Logger::Get().Open();
		wp::log::info("WaterPhysics loading");
		wp::Config::Get().Load();

		if (!wp::d3d::Install()) {
			wp::log::error("D3D hooks failed; plugin inactive");
			return true;  // don't take the game down
		}
		wp::game::Install();
		wp::log::info("WaterPhysics loaded");
		return true;
	}
}

#if defined(F4SE_PLUGIN_LOAD)
// libxse/commonlibf4: the commonlibf4.plugin rule generates the version export.
F4SE_PLUGIN_LOAD(const F4SE::LoadInterface* a_f4se)
{
	return Load(a_f4se);
}
#else
extern "C" __declspec(dllexport) bool F4SEAPI F4SEPlugin_Query(const F4SE::QueryInterface* a_f4se, F4SE::PluginInfo* a_info)
{
	a_info->infoVersion = F4SE::PluginInfo::kVersion;
	a_info->name = "WaterPhysics";
	a_info->version = 1;
	return !a_f4se->IsEditor();
}

extern "C" __declspec(dllexport) bool F4SEAPI F4SEPlugin_Load(const F4SE::LoadInterface* a_f4se)
{
	return Load(a_f4se);
}
#endif
