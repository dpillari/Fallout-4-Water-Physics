// WaterSim.h — engine-agnostic interactive water heightfield (CPU).
//
// Based on the scheme used in Evan Wallace's WebGL Water: each cell stores a
// height and a velocity, accelerates toward the average of its 4 neighbours,
// and loses a little energy each step. Moving bodies displace water by the
// change in their submerged volume, which produces bow waves and wakes for free.
//
// All distances are in Fallout 4 game units (1 unit ~= 1.428 cm) so the plugin
// never has to convert. Heights are offsets from the flat water plane.
//
// The sim runs on the CPU on purpose: a 256x256 grid costs well under 1 ms,
// and gameplay code (buoyancy, swimming) can query the exact same heights the
// GPU draws, with no readback latency. The height array is uploaded to a
// texture each tick for rendering.
#pragma once

#include <cstdint>
#include <vector>

namespace wp
{
	struct Vec3
	{
		float x{ 0 }, y{ 0 }, z{ 0 };
	};

	struct SimSettings
	{
		int   gridSize{ 256 };       // cells per side
		float cellSize{ 28.0f };     // game units per cell (~0.4 m)
		float damping{ 0.995f };     // per-step velocity damping (Evan: 0.995)
		float stiffness{ 2.0f };     // pull toward neighbour average (Evan: 2.0, keep <= 2)
		float displacementScale{ 1.0f };  // multiplier on volume displacement
		float maxHeight{ 60.0f };    // clamp, game units (~0.85 m)
		int   spongeWidth{ 12 };     // edge cells that absorb waves (no reflections off grid edge)
		float smoothing{ 0.03f };    // light diffusion; removes grid-scale checkerboard noise (0 = off)
		float displacementSoftness{ 0.0f };  // blur radius as a fraction of the body radius (2-pass box); 0 = sharp
		float restore{ 0.998f };     // per-step pull of height back to the flat plane; stops the
		                             // average level drifting after uneven splashes (1 = off)
	};

	class WaterSim
	{
	public:
		explicit WaterSim(const SimSettings& a_settings = {});

		const SimSettings& Settings() const { return _s; }

		// Keep the grid centred on a world position. Shifts the data by whole
		// cells and clears the cells that scroll in. Returns true if it moved.
		bool Recenter(float a_worldX, float a_worldY);

		// Advance one fixed step. Call at a fixed rate (e.g. 60 Hz), not per frame.
		void Step();

		// Displace water for a sphere that moved from a_old to a_new.
		// a_waterZ is the flat water plane height in world units.
		// Pass a_old == a_new on first sighting (no displacement).
		// a_scale multiplies this body's displacement (e.g. to tame very large creatures).
		void MoveSphere(const Vec3& a_old, const Vec3& a_new, float a_radius, float a_waterZ, float a_scale = 1.0f);

		// Gaussian push on velocity (projectile hits, explosions). Negative = push down.
		void AddImpulse(float a_worldX, float a_worldY, float a_radius, float a_strength);

		// Explosion-style crater: a volume-neutral "Mexican hat" height change (deep centre,
		// raised rim) that the wave equation turns into rings travelling outward.
		// a_radius = crater radius (centre to rim crest), a_depth = centre depth (units).
		void AddCrater(float a_worldX, float a_worldY, float a_radius, float a_depth);

		// ---- Foam: a second layer that lingers. Turbulent water (fast-moving surface),
		// craters, landings and explosion rings deposit foam; it spreads a little and
		// dies away over time. Values 0..~1.5 (coverage). Scrolls with the grid.
		// a_decay: per-step multiplier; a_gain/a_threshold: turbulence source from the
		// surface speed (units per step); a_spread: per-step diffusion 0..0.25.
		void  FoamStep(float a_decay, float a_gain, float a_threshold, float a_spread);
		void  AddFoam(float a_worldX, float a_worldY, float a_radius, float a_amount);
		void  AddFoamRing(float a_worldX, float a_worldY, float a_radius, float a_width, float a_amount);
		const float* FoamData() const { return _f.data(); }

		// Bilinear height offset at a world position (0 outside the grid).
		float SampleHeight(float a_worldX, float a_worldY) const;

		// Surface normal at a world position (z-up).
		Vec3 SampleNormal(float a_worldX, float a_worldY) const;

		// Raw data for texture upload. Row-major, gridSize x gridSize, height offsets.
		const float* HeightData() const { return _h.data(); }
		float OriginX() const { return _originX; }  // world position of cell (0,0) corner
		float OriginY() const { return _originY; }

		// Diagnostics
		double TotalVolume() const;   // sum of height offsets * cell area
		double TotalEnergy() const;   // sum of h^2 + v^2 (unitless)
		void   Clear();

	private:
		int   Idx(int a_x, int a_y) const { return a_y * _s.gridSize + a_x; }
		float At(const std::vector<float>& a_buf, int a_x, int a_y) const;
		static float ColumnBelowWater(float a_dist2, float a_r, float a_cz, float a_waterZ);
		float        SoftClamp(float a_h) const;
		std::vector<float> _disp;  // displacement scratch for blurring

		SimSettings        _s;
		std::vector<float> _h, _v, _scratch, _f, _f2;
		std::vector<float> _sponge;  // per-cell damping multiplier
		float              _originX{ 0 }, _originY{ 0 };
		bool               _placed{ false };
	};
}
