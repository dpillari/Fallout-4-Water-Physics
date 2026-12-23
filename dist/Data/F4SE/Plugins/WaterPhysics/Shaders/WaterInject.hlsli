// WaterInject.hlsli — include this in replacement water shaders.
// WP_SRV_REG / WP_SRV2_REG / WP_CB_REG are set by the plugin from WaterPhysics.ini.
//
// Two simulation layers:
//   fine   (t64): raindrop-scale ripples, ~8.5 cm cells   -> lighting/reflection only
//   coarse (t65): wakes and waves, ~0.7 m cells           -> moves the geometry
#ifndef WP_SRV_REG
#define WP_SRV_REG t64
#endif
#ifndef WP_SRV2_REG
#define WP_SRV2_REG t65
#endif
#ifndef WP_SRV3_REG
#define WP_SRV3_REG t66   // lingering foam (coarse grid)
#endif
#ifndef WP_SRV4_REG
#define WP_SRV4_REG t67   // foam texture (Foam.bin)
#endif
#ifndef WP_SAMP_REG
#define WP_SAMP_REG s15
#endif
#ifndef WP_CB_REG
#define WP_CB_REG b11   // b12 = game per-frame, b13 = Community Shaders shared data
#endif

cbuffer WaterPhysicsCB : register(WP_CB_REG)
{
	float4 wpGrid;    // fine:   originX, originY, cellSize, gridSize   (world units)
	float4 wpParams;  // heightScale (geometry), normalStrength (fine ripples), time, enabled
	float4 wpWater;   // waterZ, coarseEnabled, -, -
	float4 wpTess;    // spacing (units per segment), near, far, maxFactor
	float4 wpGrid2;   // coarse: originX, originY, cellSize, gridSize
	float4 wpTess2;   // geometry-shader subdivision (1..4), fine-layer geometry scale, refraction strength, -
	float4 wpSwell;   // ambient swell: height (units), shortest wavelength, longest wavelength, wind angle (rad)
	float4 wpSwell2;  // speed multiplier, crest sharpness, direction spread (rad), -
	float4 wpLook;    // glitter strength, glitter sharpness, subsurface strength, -
	float4 wpSSS;     // subsurface (light through waves) colour rgb, -
	float4 wpDepth;   // depth colour strength, depth scale (units), -, -
	float4 wpShallow; // shallow tint rgb
	float4 wpDeep;    // deep tint rgb
	float4 wpBlast;   // explosion rings: speed (units/s), wavelength, fade time (s), active count
	float4 wpBlasts[8]; // per explosion: world x, world y, start time, wave height (units)
	float4 wpCaustic;   // caustics: strength, pattern size (units), fade depth (units), max distance
	float4 wpUnder;     // underwater: water height above the camera, active (0/1), clarity (units), brightness
	float4 wpUnderFog;  // underwater water colour rgb, how much of the game's own fog colour to keep
	float4 wpUnder2;    // underwater: caustic strength, god ray strength, distortion, bubble count
	float4 wpBubbles[128]; // bubble world position xyz, radius
	float4 wpSunW;      // sun direction in world space (towards the sun), valid (0/1)
	float4 wpSunC;      // sunlight colour x strength, underwater debug view (0 = off)
	float4 wpCam;       // camera world position (from the game), valid; w>0: depth darkness (units)
	float4 wpExtra;     // x: underwater camera source (0 matrix, 1 game camera node, 2 PosAdjust)
	float4 wpLook2;     // physical sun + Fresnel: x on (0..1 blend with vanilla), y reflection strength, z sun highlight strength, w surface roughness
	float4 wpSwellB;    // incoming swell pattern (cross-fade): height, shortest, longest, angle
	float4 wpSwellB2;   // incoming: -, crest sharpness, direction spread, -
	float4 wpSwellPhA[2]; // per-wave phase (radians) of the current pattern, from the plugin (8 waves)
	float4 wpSwellPhB[2]; // per-wave phase of the incoming pattern
	float4 wpSwellMix;    // x: cross-fade 0 (current) .. 1 (incoming), yz: anchor world XY the phases are relative to, w: how far the swell may move the surface (units)
	float4 wpFoam;        // x: foam amount (kind of water x wind x strength), y: foam texture tile size (units), z: river streaks 0..1, w: flow speed
	float4 wpFoam2;       // x: lingering foam strength (0 = none), y: foam texture loaded, z: shore strip width (water depth, units), w: shore strip strength
	float4 wpWaves2;      // x: wave groups strength, y: group size (units), z: crest bend (units), w: wake move limit (units)
};

// Per-pixel values handed from the normal hook to the end-of-shader effects.
static float3 wpN     = float3(0, 0, 1);  // final world-space water normal
static float2 wpXY    = float2(0, 0);     // world XY of this pixel
static bool   wpHaveN = false;
static float3 wpV     = float3(0, 0, 1);  // world-space direction from the water towards the camera
static float  wpSceneDist = 0.0;          // camera -> scene behind the water (captured from the game)
static bool   wpHaveDepth = false;
static float  wpSurfDist  = 0.0;          // camera -> this water pixel (set by WP_DepthColor)

// Small smooth noise for the swell (wave groups, bent crests). Low frequency only.
float WP_GHash(float2 c) { return frac(sin(dot(c, float2(127.1, 311.7))) * 43758.5453); }
float WP_GNoise(float2 p)
{
	const float2 i = floor(p), f = frac(p);
	const float2 u = f * f * (3.0 - 2.0 * f);
	return lerp(lerp(WP_GHash(i), WP_GHash(i + float2(1, 0)), u.x), lerp(WP_GHash(i + float2(0, 1)), WP_GHash(i + float2(1, 1)), u.x), u.y);
}

// Depth colour: tint by how much water the view ray passes through. Clear/greenish
// where thin (shallows, shore), deep blue where thick. Multiplicative, so the game's
// lighting, reflections and fog stay intact.
float3 WP_DepthColor(float3 color, float surfaceDist)
{
	wpSurfDist = surfaceDist;
	if (!wpHaveDepth || wpDepth.x <= 0.0 || wpParams.w <= 0.0) return color;
	const float thick = max(wpSceneDist - surfaceDist, 0.0);
	const float d     = 1.0 - exp(-thick / max(wpDepth.y, 1.0));
	const float3 tint = lerp(wpShallow.rgb, wpDeep.rgb, d);
	// Light dies off in deep water: the bottom of a deep pond fades to dark, smoothly.
	const float dark = 1.0 - exp(-thick / max(wpDepth.y * 4.0, 1.0));
	return lerp(color, color * tint * lerp(1.0, 0.12, dark), wpDepth.x);
}

// ---- Ambient swell: 8 directional waves, deep-water dispersion, sharpened crests.
// Returns height (units) and writes the slope (dh/dx, dh/dy).
// One swell pattern: 8 travelling waves with sharp crests. The phase of each wave (its
// position in time and against the anchor) comes from the plugin, worked out in double
// precision, so changing speed or settings never makes the pattern race, and large world
// coordinates don't cost precision.
static float wpCrestOut = 0.0;  // set by WP_SwellSet: how close to a breaking crest this point is (0..1)
static float wpTrailOut = 0.0;  // set by WP_SwellSet: foam left behind crests that just broke (0..1)

float WP_SwellSet(float2 p, float4 sw, float4 sw2, float4 ph0, float4 ph1, out float2 slope)
{
	slope = 0;
	float crest = 0.0;
	const float sharp = max(sw2.y, 1.0);
	const float off[8] = { ph0.x, ph0.y, ph0.z, ph0.w, ph1.x, ph1.y, ph1.z, ph1.w };
	// Bent crests (fixed in the world, so the plugin's phases stay exact) and wave groups:
	// the swell comes in sets, bigger in some areas than others, like a real sea.
	float2 q = p - wpSwellMix.yz;
	if (wpWaves2.z > 0.0) {
		const float2 wq = p / 1700.0;
		q += (float2(WP_GNoise(wq + 3.1), WP_GNoise(wq + 17.7)) - 0.5) * 2.0 * wpWaves2.z;
	}
	const float grp  = smoothstep(0.2, 0.75, WP_GNoise(p / max(wpWaves2.y, 100.0) + 41.3));
	const float gamp = lerp(1.0, 0.4 + 1.0 * grp, saturate(wpWaves2.x));
	float trail = 0.0;
	float h = 0, norm = 0;
	[unroll] for (int i = 0; i < 8; ++i) {
		const float f    = i / 7.0;
		const float L    = lerp(sw.z, sw.y, f);                         // longest -> shortest
		const float ang  = sw.w + sw2.z * (frac(i * 0.618034) * 2.0 - 1.0);
		const float2 d   = float2(cos(ang), sin(ang));
		const float k    = 6.2831853 / max(L, 1.0);
		const float amp  = pow(L / max(sw.z, 1.0), 0.7);
		const float ph   = k * dot(d, q) + off[i];
		const float s01  = 0.5 + 0.5 * sin(ph);                         // 0..1
		const float sh   = pow(s01, sharp);                             // sharp crests, wide troughs
		const float dsh  = sharp * pow(max(s01, 1e-4), sharp - 1.0) * 0.5 * cos(ph) * k;
		h     += amp * (sh * 2.0 - 1.0);
		slope += amp * 2.0 * dsh * d;
		norm  += amp;
		crest += amp * smoothstep(0.82, 0.98, s01);              // the top of each wave
		// Foam left behind a crest: waves travel toward lower phase, so the crest passed
		// a point (pi/2 - ph) / 2pi of a period ago. Only waves steep enough to break.
		const float age   = frac((1.5707963 - ph) / 6.2831853);
		const float steep = amp * k * sw.x * gamp / 4.0;            // ~ wave height x wavenumber
		trail += amp * exp(-age * 7.0) * smoothstep(0.015, 0.07, steep);
	}
	wpCrestOut = crest / max(norm, 1e-4) * grp;
	wpTrailOut = trail / max(norm, 1e-4) * grp * grp;
	const float s = sw.x * gamp / max(norm, 1e-4);
	slope *= s;
	return h * s;
}

// The swell: the current pattern, cross-faded into the incoming one while the waves change
// (new water type, wind turning). Nothing slides; the new waves fade in where they are.
float WP_SwellCalc(float2 p, out float2 slope)
{
	slope = 0;
	if (wpSwell.x <= 0.0 || wpParams.w <= 0.0) return 0.0;
	float2 sA;
	const float hA = WP_SwellSet(p, wpSwell, wpSwell2, wpSwellPhA[0], wpSwellPhA[1], sA);
	const float cA = wpCrestOut, tA = wpTrailOut;
	const float b  = saturate(wpSwellMix.x);
	if (b <= 0.001) { slope = sA; return hA; }
	float2 sB;
	const float hB = WP_SwellSet(p, wpSwellB, wpSwellB2, wpSwellPhB[0], wpSwellPhB[1], sB);
	wpCrestOut = lerp(cA, wpCrestOut, b);
	wpTrailOut = lerp(tA, wpTrailOut, b);
	const float g  = rsqrt(max((1.0 - b) * (1.0 - b) + b * b, 0.25));  // keep the height while two patterns mix
	slope = lerp(sA, sB, b) * g;
	return lerp(hA, hB, b) * g;
}

// Per-pixel/vertex cache: the swell, rings and slope are asked for several times at the
// same point (normal, refraction, sun, foam); work each out once.
static float2 wpSwKey = float2(3.4e38, 3.4e38);
static float  wpSwH = 0, wpSwCrest = 0, wpSwTrail = 0;
static float2 wpSwS = 0;
float WP_Swell(float2 p, out float2 slope)
{
	if (all(p == wpSwKey)) {
		slope = wpSwS; wpCrestOut = wpSwCrest; wpTrailOut = wpSwTrail;
		return wpSwH;
	}
	wpCrestOut = 0; wpTrailOut = 0;
	wpSwH = WP_SwellCalc(p, wpSwS);
	wpSwKey = p; wpSwCrest = wpCrestOut; wpSwTrail = wpTrailOut;
	slope = wpSwS;
	return wpSwH;
}


Texture2D<float> wpHeight  : register(WP_SRV_REG);
Texture2D<float> wpHeight2 : register(WP_SRV2_REG);
Texture2D<float>  wpFoamField : register(WP_SRV3_REG);
Texture2D<float2> wpFoamTex   : register(WP_SRV4_REG);
SamplerState      wpFoamSamp  : register(WP_SAMP_REG);

// Bilinear sample of a height grid with a fade to 0 over the last 16 cells.
float WP_SampleGrid(Texture2D<float> tex, float4 grid, float2 worldXY)
{
	if (wpParams.w <= 0.0 || grid.z <= 0.0 || grid.w < 2.0) return 0.0;  // sim not running yet
	float  n  = grid.w;
	float2 g  = (worldXY - grid.xy) / grid.z - 0.5;
	float2 gc = clamp(g, 0.0, n - 1.001);
	int2   i  = (int2)floor(gc);
	float2 f  = gc - i;
	float a = tex.Load(int3(i, 0));
	float b = tex.Load(int3(i + int2(1, 0), 0));
	float c = tex.Load(int3(i + int2(0, 1), 0));
	float d = tex.Load(int3(i + int2(1, 1), 0));
	float h = lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
	float2 edge = min(g, (n - 1) - g);
	return h * saturate(min(edge.x, edge.y) / 16.0);
}

float WP_HeightFine(float2 worldXY)   { return WP_SampleGrid(wpHeight, wpGrid, worldXY); }
float WP_HeightCoarse(float2 worldXY) { return wpWater.y > 0.0 ? WP_SampleGrid(wpHeight2, wpGrid2, worldXY) : 0.0; }

// Slightly blurred coarse height for geometry (5 taps, half a cell apart) so the
// surface between grid cells is smooth rather than faceted.
float WP_HeightCoarseSmooth(float2 worldXY)
{
	if (wpWater.y <= 0.0) return 0.0;
	float e = 0.5 * wpGrid2.z;
	return 0.4 * WP_SampleGrid(wpHeight2, wpGrid2, worldXY) +
	       0.15 * (WP_SampleGrid(wpHeight2, wpGrid2, worldXY + float2(e, 0)) + WP_SampleGrid(wpHeight2, wpGrid2, worldXY - float2(e, 0)) +
	               WP_SampleGrid(wpHeight2, wpGrid2, worldXY + float2(0, e)) + WP_SampleGrid(wpHeight2, wpGrid2, worldXY - float2(0, e)));
}

// Explosion rings: a smooth packet of ~3 crests travelling outward from each blast at
// wpBlast.x, spreading (1/sqrt r) and fading over time. Analytic, so it stays tall and
// smooth however far it travels. Returns height; slope gets dh/dx, dh/dy.
float WP_BlastCalc(float2 p, out float2 slope)
{
	slope = 0;
	const int n = (int)wpBlast.w;
	if (n <= 0 || wpParams.w <= 0.0) return 0.0;
	const float c   = max(wpBlast.x, 1.0);
	const float lam = max(wpBlast.y, 50.0);
	const float tau = max(wpBlast.z, 0.1);
	const float k   = 6.2831853 / lam;
	const float w   = 1.2 * lam;   // packet width
	const float r0  = 2.0 * lam;   // spreading reference radius
	const float ri  = 0.5 * lam;   // inner taper (no cone tip at the centre)
	float h = 0;
	[loop] for (int i = 0; i < n && i < 8; ++i) {
		const float4 b = wpBlasts[i];
		const float  t = wpParams.z - b.z;
		if (t <= 0.0) continue;
		const float2 d  = p - b.xy;
		const float  r2 = dot(d, d);
		const float  R  = c * t;
		if (r2 > (R + lam) * (R + lam)) continue;
		const float r  = sqrt(r2) + 1e-3;
		const float u  = r - R;              // < 0 behind the leading edge
		const float a  = (u + lam) / w;
		const float E  = exp(-a * a);
		const float S  = sqrt(r0 / (r0 + r));
		const float qi = (r / ri) * (r / ri);
		const float Q  = 1.0 - exp(-qi);
		const float A  = b.w * exp(-t / tau) * saturate(t * 4.0);
		const float cs = cos(k * u), sn = sin(k * u);
		h += A * Q * S * E * cs;
		const float dS = -0.5 * S / (r0 + r);
		const float dE = -2.0 * a / w * E;
		const float dQ = 2.0 * r / (ri * ri) * exp(-qi);
		const float dhdr = A * (dQ * S * E * cs + Q * (dS * E * cs + S * dE * cs - S * E * k * sn));
		slope += dhdr * d / r;
	}
	return h;
}

static float2 wpBlKey = float2(3.4e38, 3.4e38);
static float  wpBlH = 0;
static float2 wpBlS = 0;
float WP_Blast(float2 p, out float2 slope)
{
	if (!all(p == wpBlKey)) { wpBlH = WP_BlastCalc(p, wpBlS); wpBlKey = p; }
	slope = wpBlS;
	return wpBlH;
}

// Geometry displacement (world units) used by the vertex / domain / geometry shaders:
// coarse waves plus (optionally) the fine ripples, now that the mesh is dense enough.
float WP_Height(float2 worldXY)
{
	// Big swell: only moves the surface when SurfaceMoveLimit > 0 (default 0). Lifting the
	// whole sea makes the game's overlapping water meshes disagree (box outlines, flat gaps
	// in troughs); its full shape is in the lighting either way.
	float swellGeom = 0.0;
	if (wpSwellMix.w > 0.0) {
		float2 swellSlope;
		const float swell = WP_Swell(worldXY, swellSlope);
		const float H  = max(wpSwell.x, 1e-3);
		const float Hc = min(wpSwell.x, wpSwellMix.w);
		swellGeom = swell * (Hc / H) - 0.5 * Hc;
	}
	// Physics: wakes, bodies, landing rings, craters and explosion rings move the real
	// surface, soft-limited to WakeMoveLimit (tanh) so huge blasts stay sane.
	float sim = 0.0;
	if (wpWaves2.w > 0.0) {
		float2 blastSlope;
		const float blast = WP_Blast(worldXY, blastSlope);
		sim = (WP_HeightCoarseSmooth(worldXY) + WP_HeightFine(worldXY) * wpTess2.y) * wpParams.x * wpParams.w + blast * wpParams.x;
		sim = wpWaves2.w * tanh(sim / wpWaves2.w);
	}
	return swellGeom + sim;
}

// Surface slope (dh/dx, dh/dy) of both layers: coarse at its true slope so lighting
// matches the moving geometry, fine scaled by normalStrength.
float2 WP_SlopeCalc(float2 worldXY)
{
	float  e1 = max(wpGrid.z, 1.0);
	float2 s1 = float2(WP_HeightFine(worldXY + float2(e1, 0)) - WP_HeightFine(worldXY - float2(e1, 0)),
	                   WP_HeightFine(worldXY + float2(0, e1)) - WP_HeightFine(worldXY - float2(0, e1))) / (2.0 * e1);
	float2 s2 = 0;
	if (wpWater.y > 0.0) {
		float e2 = max(wpGrid2.z, 1.0);
		s2 = float2(WP_HeightCoarse(worldXY + float2(e2, 0)) - WP_HeightCoarse(worldXY - float2(e2, 0)),
		            WP_HeightCoarse(worldXY + float2(0, e2)) - WP_HeightCoarse(worldXY - float2(0, e2))) / (2.0 * e2);
	}
	float2 swellSlope;
	WP_Swell(worldXY, swellSlope);
	float2 blastSlope;
	WP_Blast(worldXY, blastSlope);
	return (s1 * wpParams.y + s2 * wpParams.x) * wpParams.w + swellSlope + blastSlope * wpParams.x;
}

static float2 wpSlKey = float2(3.4e38, 3.4e38);
static float2 wpSlV = 0;
float2 WP_Slope(float2 worldXY)
{
	if (!all(worldXY == wpSlKey)) { wpSlV = WP_SlopeCalc(worldXY); wpSlKey = worldXY; }
	return wpSlV;
}

float3 WP_Normal(float2 worldXY)
{
	float2 s = WP_Slope(worldXY);
	return normalize(float3(-s, 1.0));
}

// Blend the sim normal into an existing (world-space, z-up) water normal.
float3 WP_PerturbNormal(float3 n, float2 worldXY)
{
	float3 s = WP_Normal(worldXY);
	float3 r = normalize(float3(n.xy + s.xy, n.z * s.z));
	// Distance breakup fix: ripple detail that changes faster from pixel to pixel than the
	// screen can show (far water) turns into stripes and sparkle in the reflections. Flatten
	// it in proportion; the lost detail becomes roughness for the sun highlight (WP_Alpha).
	const float v = length(fwidth(r.xy));
	r.xy *= 1.0 / (1.0 + 3.0 * v);
	return normalize(r);
}

// Extra screen-space refraction offset from the simulated surface slope (same direction
// convention as the game's normal.xy offset), weaker with distance so far water doesn't smear.
float2 WP_RefractionOffset(float2 worldXY, float dist)
{
	return -WP_Slope(worldXY) * wpTess2.z * saturate(1500.0 / max(dist, 1.0));
}

// ---- Caustics: sunlight focused by the waves into moving bright lines on the bottom.
float2 WP_Hash2(float2 c)
{
	const float2 q = float2(dot(c, float2(127.1, 311.7)), dot(c, float2(269.5, 183.3)));
	return frac(sin(q) * 43758.5453);
}

// One animated Voronoi layer; bright on cell borders (where light converges).
float WP_CausticLayer(float2 p, float t)
{
	const float2 c = floor(p), f = frac(p);
	float d1 = 8.0, d2 = 8.0;
	[unroll] for (int j = -1; j <= 1; ++j) {
		[unroll] for (int i = -1; i <= 1; ++i) {
			const float2 g = float2(i, j);
			const float2 o = 0.5 + 0.42 * sin(t + 6.2831853 * WP_Hash2(c + g));
			const float2 r = g + o - f;
			const float  d = dot(r, r);
			d2 = min(d2, max(d1, d));
			d1 = min(d1, d);
		}
	}
	const float e = sqrt(d2) - sqrt(d1);
	return pow(saturate(1.0 - e * 3.2), 6.0);
}

// Bend the cell grid so the bright lines curve like real caustics instead of a straight net.
float2 WP_CausticWarp(float2 p, float t)
{
	return p + 0.32 * float2(sin(p.y * 1.9 + t * 0.7) + 0.5 * sin(p.x * 3.1 - t),
	                         sin(p.x * 1.7 - t * 0.6) + 0.5 * sin(p.y * 2.9 + t * 0.9));
}

// Caustic intensity at pattern coordinate p (world units / pattern size). Two warped layers,
// brightest where they cross, in slowly drifting patches.
float WP_CausticPattern(float2 p, float t)
{
	const float c1 = WP_CausticLayer(WP_CausticWarp(p, t) + float2(0.11, 0.07) * t, t * 0.9);
	const float c2 = WP_CausticLayer(WP_CausticWarp(p * 0.77 + 17.3, t * 1.1) + float2(-0.08, 0.05) * t, t * 1.1);
	const float patch = 0.55 + 0.45 * sin(p.x * 0.33 + t * 0.2) * sin(p.y * 0.39 - t * 0.15);
	return (0.6 * (c1 + c2) + 1.5 * c1 * c2) * patch;
}

// Applied to the final colour before the depth tint, so deeper caustics are also
// tinted by the water above them. surfRel = camera-relative surface position.
float3 WP_Caustics(float3 color, float3 surfRel, float3 sunLight)
{
	if (!wpHaveDepth || !wpHaveN || wpCaustic.x <= 0.0 || wpParams.w <= 0.0) return color;
	const float  sd     = max(length(surfRel), 1e-3);
	const float  ratio  = max(wpSceneDist / sd, 1.0);
	const float3 botRel = surfRel * ratio;                 // the bottom point seen through this pixel
	const float  depth  = max(surfRel.z - botRel.z, 0.0);  // vertical water depth over it
	const float  fade   = smoothstep(1.0, 15.0, depth) * exp(-depth / max(wpCaustic.z, 1.0)) *
	                      saturate(1.0 - sd / max(wpCaustic.w, 1.0));
	// The waves bend the light: shift the pattern by the surface slope, more in deeper water.
	const float2 slope = wpN.xy / max(wpN.z, 0.3);
	const float2 bot   = wpXY + (botRel.xy - surfRel.xy) + slope * depth * 0.75;
	const float  t     = wpParams.z;
	const float2 p     = bot / max(wpCaustic.y, 4.0);
	float I = WP_CausticPattern(p, t);
	// Wake and splash ripples focus light into bright moving bands.
	const float e   = max(wpGrid.z, 1.0);
	const float lap = (WP_HeightFine(wpXY + float2(e, 0)) + WP_HeightFine(wpXY - float2(e, 0)) +
	                   WP_HeightFine(wpXY + float2(0, e)) + WP_HeightFine(wpXY - float2(0, e)) -
	                   4.0 * WP_HeightFine(wpXY)) / (e * e);
	I *= clamp(1.0 - lap * depth * 0.5, 0.2, 3.0);
	// Far away the pattern is smaller than a pixel: blend to its average instead of shimmering.
	const float fw = length(fwidth(p));
	I = lerp(0.35, I, saturate(1.5 - fw * 2.0));
	const float  m    = max(max(sunLight.r, sunLight.g), sunLight.b);
	const float3 tint = sunLight / max(m, 1e-4) * saturate(m);
	return color * max(1.0 + wpCaustic.x * fade * (I * 1.8 - 0.15) * tint, 0.0);
}

// ---- Physical Fresnel and sun highlight ------------------------------------------------
// Water reflects ~2% looking straight down (index of refraction 1.333) and becomes a mirror
// at grazing angles. The game multiplies its Fresnel by the water type's "reflection amount"
// (0.2 for most water), so it never reflects more than ~20% even at the horizon.
// Roughness: the surface roughness from the INI, plus the slope variation of ripples that
// are too small to see at this distance (from how fast the normal changes between pixels).
// Distant water turns glossy-blurry instead of shimmering, and the sun's reflection stretches
// into a long glittering path.
static const float WP_F0 = 0.02;

float WP_Alpha(float3 n)
{
	const float  a0  = clamp(wpLook2.w, 0.01, 1.0);
	const float2 dx  = ddx(n.xy), dy = ddy(n.xy);
	const float  var = dot(dx, dx) + dot(dy, dy);
	return sqrt(saturate(a0 * a0 + min(2.0 * var, 0.5)));  // GGX alpha (= roughness^2 convention: alpha)
}

// vanillaF: the game's Fresnel x reflection amount, used when the feature is off.
float WP_Fresnel(float vanillaF)
{
	if (!wpHaveN || wpLook2.x <= 0.0 || wpParams.w <= 0.0) return vanillaF;
	const float NoV   = saturate(dot(wpN, wpV));
	const float rough = sqrt(WP_Alpha(wpN));
	// Rough water reflects less at grazing angles (waves hide each other).
	const float Fmax  = max(1.0 - rough, WP_F0);
	const float F     = WP_F0 + (Fmax - WP_F0) * pow(1.0 - NoV, 5.0);
	return lerp(vanillaF, saturate(F * wpLook2.y), saturate(wpLook2.x));
}

// vanillaSpec: the game's sun highlight (power curve x specular magnitude + sparkle).
// toCam / r0-r2 / sunDir / sunCol: same space and inputs as the game's own highlight.
float3 WP_SunSpecular(float3 vanillaSpec, float3 toCam, float4 r0, float4 r1, float4 r2, float4 sunDir, float4 sunCol)
{
	if (!wpHaveN || wpLook2.x <= 0.0 || wpParams.w <= 0.0) return vanillaSpec;
	const float4 n4  = float4(wpN, 1.0);
	const float3 N   = normalize(float3(dot(r0, n4), dot(r1, n4), dot(r2, n4)));
	const float3 V   = normalize(toCam);
	const float3 L   = normalize(sunDir.xyz);
	const float3 H   = normalize(L + V);
	const float  NoL = saturate(dot(N, L));
	const float  NoV = max(dot(N, V), 1e-3);
	const float  NoH = saturate(dot(N, H));
	const float  VoH = saturate(dot(V, H));
	const float  a   = WP_Alpha(wpN);
	const float  a2  = a * a;
	const float  dd  = NoH * NoH * (a2 - 1.0) + 1.0;
	const float  D   = a2 / (3.14159265 * dd * dd);                         // GGX distribution
	const float  k   = a * 0.5;
	const float  G   = (NoL / (NoL * (1.0 - k) + k)) * (NoV / (NoV * (1.0 - k) + k));  // Smith shadowing
	const float  F   = WP_F0 + (1.0 - WP_F0) * pow(1.0 - VoH, 5.0);
	const float  spec = D * G * F / (4.0 * NoV);                           // x NoL already folded in
	const float3 sun = sunCol.rgb * max(sunDir.w, 0.0);
	const float3 ours = sun * spec * wpLook2.z * (NoL > 0.0 ? 1.0 : 0.0);
	return lerp(vanillaSpec, ours, saturate(wpLook2.x));
}

// End-of-shader look: sun glitter + light through the waves (subsurface tint).
// Uses the game's own sun: sunDir = cb0[2] (xyz dir, w intensity), sunCol = cb0[3].
// toCam / viewRows reproduce the game's specular space (normal -> cb12 rows).
float3 WP_SunEffects(float3 toCam, float4 r0, float4 r1, float4 r2, float4 sunDir, float4 sunCol)
{
	if (!wpHaveN || wpParams.w <= 0.0) return 0;
	const float4 n4 = float4(wpN, 1.0);
	const float3 nv = normalize(float3(dot(r0, n4), dot(r1, n4), dot(r2, n4)));
	const float3 R  = reflect(-toCam, nv);
	const float  s  = saturate(dot(R, sunDir.xyz));
	const float3 sun = sunCol.rgb * max(sunDir.w, 0.0);

	// Glitter: a very sharp second highlight; rippled normals turn it into sparkles.
	const float glint = pow(s, max(wpLook.y, 1.0)) * wpLook.x * (1.0 - saturate(wpLook2.x));  // the physical highlight replaces it

	// Light through wave crests: strongest on raised water seen against the sun.
	float2 sl;
	const float swell = WP_Swell(wpXY, sl);
	const float hRaw  = WP_HeightCoarse(wpXY) * wpParams.x + swell;
	const float crest = saturate(0.5 + hRaw / max(2.0 * wpSwell.x + 20.0, 1.0));
	const float back  = pow(saturate(dot(-toCam, sunDir.xyz)), 3.0);
	const float side  = saturate(1.0 - wpN.z * 0.6);
	const float sss   = wpLook.z * crest * crest * (0.25 + 0.75 * back) * (0.5 + side);

	return sun * (glint + wpSSS.rgb * sss);
}

// ---- Foam --------------------------------------------------------------------------------
// White water on wave crests, choppy water, wakes and explosion waves; streaks along the
// current on rivers. How much depends on the kind of water and the wind (wpFoam.x): the sea
// is foamy, rivers semi-foamy, still water has none.
float WP_Hash1(float2 c) { return frac(sin(dot(c, float2(127.1, 311.7))) * 43758.5453); }

float WP_ValueNoise(float2 p)
{
	const float2 i = floor(p), f = frac(p);
	const float2 u = f * f * (3.0 - 2.0 * f);
	return lerp(lerp(WP_Hash1(i), WP_Hash1(i + float2(1, 0)), u.x),
	            lerp(WP_Hash1(i + float2(0, 1)), WP_Hash1(i + float2(1, 1)), u.x), u.y);
}

float WP_Fbm(float2 p)
{
	return 0.55 * WP_ValueNoise(p) + 0.3 * WP_ValueNoise(p * 2.03 + 7.1) + 0.15 * WP_ValueNoise(p * 4.11 + 3.7);
}

// ---- Foam pattern ------------------------------------------------------------------------
// Looks like river/surf foam: connected white sheets and veins with ragged, wispy edges and
// islands of dark water showing through, stretched along the flow and always shifting.
// Built from domain-warped noise (sheets), warped cell borders (veins around the dark
// islands) and fine noise eating at the edges. Two copies of it slide along the flow half a
// cycle apart and cross-fade, so it moves forever without smearing (flow-map technique).

// Distance to the nearest cell border: 0 on the border (veins), larger inside a cell.
float WP_CellEdge(float2 p)
{
	const float2 c = floor(p), f = frac(p);
	float d1 = 8.0, d2 = 8.0;
	[unroll] for (int j = -1; j <= 1; ++j) {
		[unroll] for (int i = -1; i <= 1; ++i) {
			const float2 g = float2(i, j);
			const float2 r = g + WP_Hash2(c + g) - f;
			const float  d = dot(r, r);
			d2 = min(d2, max(d1, d));
			d1 = min(d1, d);
		}
	}
	return sqrt(d2) - sqrt(d1);
}

// cover: how much foam (0 none, ~0.3 veins and streaks, ~1 mostly white water).
float WP_FoamField(float2 p, float t, float cover)
{
	// Warp the space with slow-moving noise: everything bends and churns.
	const float2 w  = float2(WP_Fbm(p * 0.45 + float2(1.7, 9.2) + t * 0.035), WP_Fbm(p * 0.45 + float2(8.3, 2.8) - t * 0.03));
	const float2 pw = p + (w - 0.5) * 1.8;
	const float  fine  = WP_ValueNoise(pw * 6.5 + t * 0.15);
	const float  mid   = WP_ValueNoise(pw * 2.3 + float2(5.5, 1.2));
	// White sheets with ragged edges and dark islands, plus a wispy fringe around them.
	const float  sheet = WP_Fbm(pw * 0.8) + (fine - 0.5) * 0.22;
	const float  th    = 1.02 - cover * 0.5;
	const float  s     = smoothstep(th, th + 0.08, sheet);
	const float  halo  = smoothstep(th - 0.12, th, sheet) * smoothstep(0.3, 0.7, fine) * 0.8;
	// Lace: broken veins of uneven width, only in patches, so clean dark water stays between.
	const float  patch = smoothstep(0.42, 0.62, WP_Fbm(pw * 0.3 + float2(11.3, 4.1)) + cover * 0.45 - 0.2);
	const float  edge  = WP_CellEdge(pw * 1.6 + 3.0 + float2(w.x * 1.4 + mid * 0.5, w.y * 1.4));
	const float  width = (0.03 + 0.1 * saturate(cover)) * (0.3 + 1.4 * mid);
	const float  vein  = (1.0 - smoothstep(width * 0.4, width, edge)) * patch * smoothstep(0.3, 0.55, fine * 0.5 + mid * 0.5);
	return saturate(max(max(s, vein), halo));
}

// ---- Foam ---------------------------------------------------------------------------
// Coverage (how much foam, 0..1) comes from: foam left behind breaking swell crests,
// explosion/landing rings, the lingering foam the plugin simulates (churned water, craters,
// rings; it dies away unevenly), river streaks and a strip where water meets shores, rocks
// and legs. Coverage then erodes the foam texture: the texture stores how long foam lasts
// at each spot, so thick coverage is solid white, thinner coverage tears into lace, veins
// and finally specks, the way real foam dies. Fine texture for weak/old foam, coarser for
// fresh foam. Two flowing copies cross-fade so it drifts with the current forever.
float2 WP_FoamTexAt(float2 uv)
{
	const float2 a = wpFoamTex.Sample(wpFoamSamp, uv);
	const float2 uvB = float2(uv.x * 0.825 - uv.y * 0.565, uv.x * 0.565 + uv.y * 0.825) * 0.43 + float2(0.31, 0.77);
	const float2 b = wpFoamTex.Sample(wpFoamSamp, uvB);
	return float2(a.x, b.x);  // fine, coarse survival values
}

float3 WP_Foam(float3 color, float3 toCam, float4 r0, float4 r1, float4 r2, float4 sunDir, float4 sunCol)
{
	if (!wpHaveN || wpParams.w <= 0.0) return color;
	const float t = wpParams.z;

	float2 sl;
	WP_Swell(wpXY, sl);
	const float crest = wpCrestOut, trail = wpTrailOut;
	float2 bsl;
	const float blast = abs(WP_Blast(wpXY, bsl)) * wpParams.x;
	const float field = wpFoam2.x > 0.0 ? WP_SampleGrid(wpFoamField, wpGrid2, wpXY) * wpFoam2.x : 0.0;

	// Shore / contact strip: shallow water along the view ray, turned into vertical depth.
	float shore = 0.0;
	if (wpFoam2.w > 0.0 && wpHaveDepth && wpSurfDist > 0.0) {
		const float depthV = max(wpSceneDist - wpSurfDist, 0.0) * abs(wpV.z);
		const float wob    = WP_GNoise(wpXY / 60.0 + t * 0.05);
		const float width  = wpFoam2.z * (0.6 + 0.25 * sin(t * 0.5 + wob * 6.0) + 0.6 * wob);
		shore = (1.0 - smoothstep(width * 0.5, width, depthV)) * smoothstep(0.0, width * 0.08, depthV) * wpFoam2.w;
		shore *= saturate(1.0 - wpSurfDist / 6000.0);
	}

	const float river = wpFoam.z * 0.5 * smoothstep(0.3, 0.8, WP_GNoise(wpXY / 400.0 + float2(t * 0.02, 0)));
	const float swellFoam = wpFoam.x * saturate(crest * 0.8 + trail * 1.5);
	const float ring = saturate((blast - 3.0) / 14.0);
	// Open-water foam (crests, lingering, rings, rivers) at half amount and half opacity;
	// the shore strip keeps its full amount and opacity.
	const float other = saturate(max(max(swellFoam, field), ring) + river) * 0.5;
	float cover = saturate(other + shore);
	if (cover <= 0.003) return color;
	const float alphaMul = lerp(0.5, 1.0, saturate(shore / max(other + shore, 1e-3)));

	float foam, detail = 0.85;
	if (wpFoam2.y > 0.0) {
		// Flow: along the current on rivers, a slow drift with the wind elsewhere.
		const float2 dir   = float2(cos(wpSwell.w), sin(wpSwell.w));
		const float2 uv0   = wpXY / max(wpFoam.y, 20.0);
		const float  speed = lerp(0.015, 0.12, saturate(wpFoam.z)) * max(wpFoam.w, 0.2);  // tiles per second
		const float  period = 8.0;
		const float  ph0 = frac(t / period), ph1 = frac(t / period + 0.5);
		const float  wgt = abs(1.0 - 2.0 * ph0);
		const float2 j0 = float2(WP_GHash(floor(t / period) + 0.37), WP_GHash(floor(t / period) + 9.1));
		const float2 j1 = float2(WP_GHash(floor(t / period + 0.5) + 5.11), WP_GHash(floor(t / period + 0.5) + 2.3));
		const float2 w  = sl * 0.15;  // waves squash and drag the foam a little
		const float2 A  = WP_FoamTexAt(uv0 - dir * speed * period * ph0 + j0 + w);
		const float2 B  = WP_FoamTexAt(uv0 - dir * speed * period * ph1 + j1 + w);
		const float2 sv = lerp(A, B, wgt);
		const float  S  = lerp(0.75 * sv.x + 0.25 * sv.y, 0.35 * sv.x + 0.65 * sv.y, cover);
		const float  th = 1.0 - cover;
		foam   = smoothstep(th - 0.03, th + 0.09, S);
		detail = 0.72 + 0.28 * smoothstep(th, th + 0.35, S);  // thicker = brighter, edges thin and grey
	} else {
		foam = WP_FoamField(wpXY / 90.0, t, cover);
	}

	// Light: foam is a rough white surface lit by sun and sky; thin foam lets water through.
	const float4 n4  = float4(wpN, 1.0);
	const float3 N   = normalize(float3(dot(r0, n4), dot(r1, n4), dot(r2, n4)));
	const float3 sun = sunCol.rgb * max(sunDir.w, 0.0);
	const float  amb = dot(color, float3(0.3, 0.59, 0.11));
	const float3 lit = sun * (0.3 + 0.55 * saturate(dot(N, normalize(sunDir.xyz)) * 0.7 + 0.3)) + max(amb * 1.4, 0.02);
	const float3 foamCol = lit * detail * lerp(float3(0.80, 0.86, 0.88), float3(0.95, 0.95, 0.93), detail);
	return lerp(color, foamCol, foam * alphaMul * lerp(0.6, 0.92, saturate((detail - 0.72) / 0.28)));
}

// Tessellation factor for an edge between two camera-relative world positions:
// subdivide to ~wpTess.x units per segment near the camera, fading to 1 by wpTess.z.
// How far out subdividing is useful. With the swell lighting-only (SurfaceMoveLimit 0) the
// surface only moves inside the wave simulation around the player, so stop there.
float2 WP_TessRange()
{
	float nearD = wpTess.y, farD = wpTess.z;
	if (wpSwellMix.w <= 0.0) {
		const float reach = 0.55 * max(wpGrid2.z * wpGrid2.w, wpGrid.z * wpGrid.w);
		farD  = min(farD, reach);
		nearD = min(nearD, reach * 0.75);
	}
	return float2(nearD, farD);
}

float WP_EdgeFactor(float3 a, float3 b)
{
	float len  = length(a - b);
	float dist = length(0.5 * (a + b));
	float f    = len / max(wpTess.x, 1.0);
	const float2 rng = WP_TessRange();
	float t    = saturate((dist - rng.x) / max(rng.y - rng.x, 1.0));
	return clamp(lerp(f, 1.0, t), 1.0, max(wpTess.w, 1.0));
}

// Geometry-shader split for one tessellated triangle: only as fine as needed to reach the
// target spacing (Spacing / GeometrySubdivision), and not at all outside the moving area.
int WP_GSSplit(float3 a, float3 b, float3 c)
{
	const int   nMax = clamp((int)wpTess2.x, 1, 4);
	const float e    = max(length(a - b), max(length(b - c), length(c - a)));
	const float d    = length((a + b + c) / 3.0);
	if (d > WP_TessRange().y) return 1;
	const float target = max(wpTess.x / nMax, 1.0);
	return clamp((int)ceil(e / target - 0.05), 1, nMax);
}
