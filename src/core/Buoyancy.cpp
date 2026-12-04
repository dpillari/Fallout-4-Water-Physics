#include "Buoyancy.h"

#include <algorithm>
#include <cmath>

namespace wp
{
	namespace
	{
		constexpr float kPi = 3.14159265358979f;
	}

	float SubmergedSphereVolume(float a_radius, float a_depth)
	{
		const float d = std::clamp(a_depth, 0.0f, 2.0f * a_radius);
		return kPi * d * d * (3.0f * a_radius - d) / 3.0f;
	}

	std::vector<ProbeForce> ComputeBuoyancy(
		const std::vector<Probe>&                 a_probes,
		float                                     a_bodyMass,
		const std::function<float(float, float)>& a_surfaceZ,
		const BuoyancySettings&                   a_settings)
	{
		std::vector<ProbeForce> out;
		if (a_probes.empty()) return out;
		out.reserve(a_probes.size());

		const float perProbeWeight = a_bodyMass * a_settings.gravity / static_cast<float>(a_probes.size());
		const float cap = std::max(0.0f, a_settings.maxForceFraction * perProbeWeight);

		for (const auto& p : a_probes) {
			const float surface = a_surfaceZ(p.position.x, p.position.y);
			const float depth = surface - (p.position.z - p.radius);  // how far the sphere's bottom is under
			if (depth <= 0.0f) continue;

			const float full = SubmergedSphereVolume(p.radius, 2.0f * p.radius);
			const float vol = SubmergedSphereVolume(p.radius, depth);
			const float frac = full > 0.0f ? vol / full : 0.0f;

			ProbeForce f;
			f.point = p.position;
			f.submergedFraction = frac;
			f.force.z = std::min(a_settings.density * a_settings.gravity * vol, cap);

			// Drag opposes motion, scaled by submersion. Damps bobbing so objects settle.
			const float k = a_settings.linearDrag * frac * a_bodyMass;
			f.force.x += -k * p.velocity.x;
			f.force.y += -k * p.velocity.y;
			f.force.z += -k * p.velocity.z;

			out.push_back(f);
		}
		return out;
	}
}
