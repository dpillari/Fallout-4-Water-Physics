// Buoyancy.h — engine-agnostic buoyancy forces for rigid bodies.
//
// A body is approximated by a few spheres ("probes") fixed to it. Each probe
// gets an upward force from the volume of its submerged cap, plus drag that
// scales with how submerged it is. Applying the forces at the probe positions
// (not the centre of mass) makes objects tilt and roll on waves.
//
// Units: game units for positions, any consistent force unit for output. The
// plugin converts to Havok units when applying.
#pragma once

#include "WaterSim.h"

#include <functional>
#include <vector>

namespace wp
{
	struct BuoyancySettings
	{
		float density{ 1.0f };          // force per unit submerged volume (tune per game scale)
		float linearDrag{ 0.02f };      // drag per unit velocity at full submersion
		float maxForceFraction{ 3.0f }; // cap: per-probe force <= fraction * (mass * gravity / probes)
		float gravity{ 1.0f };
	};

	struct Probe
	{
		Vec3  position;  // world position this tick
		Vec3  velocity;  // world velocity of the body at this point
		float radius{ 10.0f };
	};

	struct ProbeForce
	{
		Vec3  force;
		Vec3  point;
		float submergedFraction{ 0.0f };
	};

	// Volume of a sphere cap of depth d (0..2r) below a plane.
	float SubmergedSphereVolume(float a_radius, float a_depth);

	// a_surfaceZ(x, y) must return the absolute water surface height at (x, y):
	// flat water plane + WaterSim::SampleHeight + any swell.
	std::vector<ProbeForce> ComputeBuoyancy(
		const std::vector<Probe>&                 a_probes,
		float                                     a_bodyMass,
		const std::function<float(float, float)>& a_surfaceZ,
		const BuoyancySettings&                   a_settings);
}
