// Splashes.h — visible water splash effects (spray, drops, columns).
//
// Places the game's own splash NIFs at impact points. They come in through
// WaterPhysics.esl (three Movable Statics, made by tools/make_splash_esl.py). Each
// placed effect has its animation restarted so it plays once from the start, then
// the reference is deleted when the effect is over.
#pragma once

namespace wp::splash
{
	enum class Kind
	{
		Small,      // bullets, wading, swimming (Effects\WaterSplashSmall.nif)
		Medium,     // bodies entering the water (Effects\waterSplash.nif)
		Explosion,  // explosions at the surface (Effects\ExplosionSplash.nif)
		Count
	};

	// Any thread. z = the water surface height at the splash. scale 1 = vanilla size.
	void Queue(Kind a_kind, float a_x, float a_y, float a_z, float a_scale);

	// Main thread, once per frame: places queued splashes, restarts their animation,
	// deletes finished ones. a_dt = seconds since the last call.
	void Update(float a_dt);

	int LiveCount();
}
