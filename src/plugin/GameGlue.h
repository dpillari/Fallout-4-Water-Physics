// GameGlue.h — everything that touches Fallout 4 engine classes (CommonLibF4).
//
// This is the only file that depends on reverse-engineered game layouts.
// Items marked RE-VERIFY use CommonLibF4 names that differ between forks /
// game versions; items marked RE-TODO need an Address Library ID you look up.
// Everything else in the plugin works without them (rain test + player wake).
#pragma once

#include "../core/WaterSim.h"

#include <string>
#include <vector>

namespace wp::game
{
	struct SphereMove
	{
		Vec3  from, to;
		float radius{ 30.0f };
		float waterZ{ 0.0f };
	};

	struct Impulse
	{
		float x{ 0 }, y{ 0 };
		float radius{ 0.0f }, strength{ 0.0f };          // fine layer velocity push (ripple ring)
		float craterRadius{ 0.0f }, craterDepth{ 0.0f };  // coarse layer crater (waves that move geometry)
		float ringHeight{ 0.0f };                         // explosion: height of the outward ring waves (units)
	};

	struct SunInfo
	{
		float dir[3]{ 0, 0, 1 };    // world direction towards the sun
		float color[3]{ 1, 1, 1 };  // sunlight colour x strength (0 at night)
		bool  valid{ false };
	};
	bool GetSun(SunInfo& a_out);  // updated on the main thread each frame
	bool        GetPlayerWaterHeight(float& a_out);
	std::string PlayerWaterDebug();
	bool        GameSaysNoWater();
	bool        GetCameraPosition(Vec3& a_out);  // world position of the game camera  // the game reports the player is not in any water  // the game's water surface at the player (none = no water)

	void Install();
	void QueueMainThreadUpdate();  // call once per frame (any thread): NPC wakes on the main thread
	int  ActorsInWater();

	bool  GetPlayerPosition(Vec3& a_out);  // feet position, game units
	float GetWaterHeight(const Vec3& a_pos, float a_fallback);
	bool  IsPaused();

	// Filled on the main thread, drained by the sim on the render thread.
	void                    PushSphereMove(const SphereMove& a_m);
	void                    PushImpulse(const Impulse& a_i);
	std::vector<SphereMove> DrainSphereMoves();
	std::vector<Impulse>    DrainImpulses();

	void CalibrateWaterZ();                     // Ctrl+F10
	void AppendDebugInfo(std::string& a_out);   // player position etc. for capture logs
}
