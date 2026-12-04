// Engine-independent tests for the sim and buoyancy. Builds on any platform:
//   cmake -S tests -B build-tests && cmake --build build-tests && ./build-tests/core_tests
#include "../src/core/Buoyancy.h"
#include "../src/core/WaterSim.h"

#include <cmath>
#include <cstdio>
#include <cstdlib>

static int g_fail = 0;
#define CHECK(cond, ...)                                    \
	do {                                                    \
		if (!(cond)) {                                      \
			std::printf("FAIL %s:%d: ", __FILE__, __LINE__); \
			std::printf(__VA_ARGS__);                       \
			std::printf("\n");                              \
			++g_fail;                                       \
		}                                                   \
	} while (0)

using namespace wp;

static void TestStableAndDecays()
{
	WaterSim sim;
	sim.Recenter(0, 0);
	sim.AddImpulse(0, 0, 150.0f, -20.0f);
	sim.Step();
	const double e0 = sim.TotalEnergy();
	double maxE = e0;
	for (int i = 0; i < 2000; ++i) {
		sim.Step();
		const double e = sim.TotalEnergy();
		CHECK(std::isfinite(e), "energy not finite at step %d", i);
		maxE = std::max(maxE, e);
	}
	const double e1 = sim.TotalEnergy();
	// Impulse energy starts in velocity and converts to height, so a moderate
	// rise early on is expected. Unbounded growth or no decay means instability.
	CHECK(maxE < e0 * 50.0, "energy blew up: start %.3f max %.3f", e0, maxE);
	CHECK(e1 < maxE * 1e-3, "energy did not decay: peak %.3f end %.3f", maxE, e1);
	std::printf("stability: start energy %.2f, peak %.2f, after 2000 steps %.5f\n", e0, maxE, e1);
}

static void TestRipplesPropagate()
{
	WaterSim sim;
	sim.Recenter(0, 0);
	sim.AddImpulse(0, 0, 60.0f, -15.0f);
	const float probeX = 20 * sim.Settings().cellSize;  // 20 cells away
	float peak = 0;
	int   arrival = -1;
	for (int i = 0; i < 200; ++i) {
		sim.Step();
		const float h = std::fabs(sim.SampleHeight(probeX, 0));
		if (h > peak) peak = h;
		if (arrival < 0 && h > 0.05f) arrival = i;
	}
	CHECK(arrival > 0, "ripple never reached the probe");
	CHECK(peak > 0.05f, "ripple too weak at probe: %.4f", peak);
	std::printf("propagation: reached 20 cells in %d steps, peak %.3f units\n", arrival, peak);
}

static void TestDisplacementConservesVolume()
{
	WaterSim sim;
	sim.Recenter(0, 0);
	const float waterZ = 0;
	Vec3 pos{ -300, 0, 0 };  // sphere half under water, moving along x
	for (int i = 0; i < 60; ++i) {
		Vec3 next{ pos.x + 10, 0, 0 };
		sim.MoveSphere(pos, next, 40.0f, waterZ);
		pos = next;
		// conservation is checked before stepping (stepping with the sponge is not conservative)
	}
	// Total change = (volume returned at start) - (volume displaced at end) = 0 for identical spheres.
	const double v = sim.TotalVolume();
	const double sphereHalfVol = 0.5 * 4.0 / 3.0 * 3.14159265 * 40 * 40 * 40;
	CHECK(std::fabs(v) < sphereHalfVol * 0.05, "volume drift %.1f (sphere half-volume %.1f)", v, sphereHalfVol);
	std::printf("displacement: net volume %.1f vs moved volume %.1f\n", v, sphereHalfVol);

	// Wake check: water is pushed up ahead of and around the body.
	const float ahead = sim.SampleHeight(pos.x + 45, 0);
	const float atBody = sim.SampleHeight(pos.x, 0);
	std::printf("displacement: height at body %.2f, just ahead %.2f\n", atBody, ahead);
	CHECK(atBody < 0.0f, "expected a depression where the sphere sits");
}

static void TestRecenterKeepsWorldPositions()
{
	WaterSim sim;
	sim.Recenter(0, 0);
	sim.AddImpulse(100, 100, 80.0f, -10.0f);
	sim.Step();
	const float before = sim.SampleHeight(100, 100);
	sim.Recenter(500, -300);  // move grid; the disturbance must stay at the same world spot
	const float after = sim.SampleHeight(100, 100);
	CHECK(std::fabs(before - after) < 1e-4f, "recenter moved data: %.4f vs %.4f", before, after);
	CHECK(std::fabs(before) > 0.01f, "test impulse too small");
}

static void TestBuoyancy()
{
	CHECK(std::fabs(SubmergedSphereVolume(1, 2) - 4.18879f) < 1e-3f, "full sphere volume wrong");
	CHECK(std::fabs(SubmergedSphereVolume(1, 1) - 2.09440f) < 1e-3f, "half sphere volume wrong");

	BuoyancySettings s;
	s.density = 1.0f;
	s.gravity = 1.0f;
	s.linearDrag = 0.0f;
	s.maxForceFraction = 1e9f;
	auto flat = [](float, float) { return 0.0f; };

	std::vector<Probe> probes{ { { 0, 0, 0 }, {}, 1.0f } };  // half submerged
	auto f = ComputeBuoyancy(probes, 1.0f, flat, s);
	CHECK(f.size() == 1 && std::fabs(f[0].force.z - 2.0944f) < 1e-3f, "half-submerged lift wrong");
	CHECK(f.size() == 1 && std::fabs(f[0].submergedFraction - 0.5f) < 1e-3f, "fraction wrong");

	probes[0].position.z = 5.0f;  // out of water
	CHECK(ComputeBuoyancy(probes, 1.0f, flat, s).empty(), "force on dry probe");

	// Tilting: a two-probe body on a sloped surface gets more lift on the low side.
	auto slope = [](float x, float) { return 0.2f * x; };
	std::vector<Probe> two{ { { -2, 0, 0 }, {}, 1.0f }, { { 2, 0, 0 }, {}, 1.0f } };
	auto ft = ComputeBuoyancy(two, 1.0f, slope, s);
	CHECK(ft.size() == 2 && ft[1].force.z > ft[0].force.z, "no torque on slope");

	// Drag opposes velocity.
	s.linearDrag = 0.5f;
	std::vector<Probe> moving{ { { 0, 0, 0 }, { 0, 0, -3 }, 1.0f } };
	auto fd = ComputeBuoyancy(moving, 1.0f, flat, s);
	CHECK(fd.size() == 1 && fd[0].force.z > 2.0944f, "drag should add upward force when sinking");
}

int main()
{
	TestStableAndDecays();
	TestRipplesPropagate();
	TestDisplacementConservesVolume();
	TestRecenterKeepsWorldPositions();
	TestBuoyancy();
	std::printf(g_fail ? "\n%d FAILED\n" : "\nall tests passed\n", g_fail);
	return g_fail ? EXIT_FAILURE : EXIT_SUCCESS;
}
