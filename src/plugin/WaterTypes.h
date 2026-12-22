// WaterTypes.h — works out what kind of water you are at (ocean, lake, river, pond,
// swamp, calm/indoor) from the game's own water type, and gives the waves for it.
//
// The game gives every body of water a water type (WATR form). We read the one at the
// player (the water they are in, else their cell's water, else the worldspace's sea),
// classify it once from where it is and from its own settings, and smoothly blend the
// swell (wave height, length, speed, crest shape) and surface roughness toward that
// class's preset, scaled by the current weather's wind; the waves travel with the wind
// direction. Any water type can be forced to a class in the INI ([WaterTypes] Overrides=).
#pragma once

#include "Config.h"

#include <string>

namespace wp::watertype
{
	using Look = WaterLook;  // defined in Config.h

	// Main thread, once per frame.
	void Update(float a_dt);

	// Any thread: the current (smoothed) look. False when auto-detection is off.
	bool GetLook(Look& a_out);

	// One line for logs / the debug title: "water: Lake (Fallout4.esm 0C8633), wind 0.47 toward 150 deg".
	std::string Status();
}
