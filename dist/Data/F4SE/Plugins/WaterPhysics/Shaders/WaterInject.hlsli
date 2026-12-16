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
};

// Per-pixel values handed from the normal hook to the end-of-shader effects.
static float3 wpN     = float3(0, 0, 1);  // final world-space water normal
static float2 wpXY    = float2(0, 0);     // world XY of this pixel
static bool   wpHaveN = false;
static float  wpSceneDist = 0.0;          // camera -> scene behind the water (captured from the game)
static bool   wpHaveDepth = false;

// Depth colour: tint by how much water the view ray passes through. Clear/greenish
// where thin (shallows, shore), deep blue where thick. Multiplicative, so the game's
// lighting, reflections and fog stay intact.
float3 WP_DepthColor(float3 color, float surfaceDist)
{
	if (!wpHaveDepth || wpDepth.x <= 0.0 || wpParams.w <= 0.0) return color;
	const float thick = max(wpSceneDist - surfaceDist, 0.0);
	const float d     = 1.0 - exp(-thick / max(wpDepth.y, 1.0));
	const float3 tint = lerp(wpShallow.rgb, wpDeep.rgb, d);
	return lerp(color, color * tint, wpDepth.x);
}

// ---- Ambient swell: 8 directional waves, deep-water dispersion, sharpened crests.
// Returns height (units) and writes the slope (dh/dx, dh/dy).
float WP_Swell(float2 p, out float2 slope)
{
	slope = 0;
	if (wpSwell.x <= 0.0 || wpParams.w <= 0.0) return 0.0;
	const float t     = wpParams.z * wpSwell2.x;
	const float sharp = max(wpSwell2.y, 1.0);
	float h = 0, norm = 0;
	[unroll] for (int i = 0; i < 8; ++i) {
		const float f    = i / 7.0;
		const float L    = lerp(wpSwell.z, wpSwell.y, f);              // longest -> shortest
		const float ang  = wpSwell.w + wpSwell2.z * (frac(i * 0.618034) * 2.0 - 1.0);
		const float2 d   = float2(cos(ang), sin(ang));
		const float k    = 6.2831853 / max(L, 1.0);
		const float w    = sqrt(9.81 * k / 0.0142857);                 // deep water, game units
		const float amp  = pow(L / max(wpSwell.z, 1.0), 0.7);
		const float ph   = k * dot(d, p) - w * t + i * 1.7;
		const float s01  = 0.5 + 0.5 * sin(ph);                         // 0..1
		const float sh   = pow(s01, sharp);                             // sharp crests, wide troughs
		const float dsh  = sharp * pow(max(s01, 1e-4), sharp - 1.0) * 0.5 * cos(ph) * k;
		h     += amp * (sh * 2.0 - 1.0);
		slope += amp * 2.0 * dsh * d;
		norm  += amp;
	}
	const float s = wpSwell.x / max(norm, 1e-4);
	slope *= s;
	return h * s;
}


Texture2D<float> wpHeight  : register(WP_SRV_REG);
Texture2D<float> wpHeight2 : register(WP_SRV2_REG);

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

// Geometry displacement (world units) used by the vertex / domain / geometry shaders:
// coarse waves plus (optionally) the fine ripples, now that the mesh is dense enough.
float WP_Height(float2 worldXY)
{
	float2 swellSlope;
	const float swell = WP_Swell(worldXY, swellSlope);
	return (WP_HeightCoarseSmooth(worldXY) + WP_HeightFine(worldXY) * wpTess2.y) * wpParams.x * wpParams.w + swell;
}

// Surface slope (dh/dx, dh/dy) of both layers: coarse at its true slope so lighting
// matches the moving geometry, fine scaled by normalStrength.
float2 WP_Slope(float2 worldXY)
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
	return (s1 * wpParams.y + s2 * wpParams.x) * wpParams.w + swellSlope;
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
	return normalize(float3(n.xy + s.xy, n.z * s.z));
}

// Extra screen-space refraction offset from the simulated surface slope (same direction
// convention as the game's normal.xy offset), weaker with distance so far water doesn't smear.
float2 WP_RefractionOffset(float2 worldXY, float dist)
{
	return -WP_Slope(worldXY) * wpTess2.z * saturate(1500.0 / max(dist, 1.0));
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
	const float glint = pow(s, max(wpLook.y, 1.0)) * wpLook.x;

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

// Tessellation factor for an edge between two camera-relative world positions:
// subdivide to ~wpTess.x units per segment near the camera, fading to 1 by wpTess.z.
float WP_EdgeFactor(float3 a, float3 b)
{
	float len  = length(a - b);
	float dist = length(0.5 * (a + b));
	float f    = len / max(wpTess.x, 1.0);
	float t    = saturate((dist - wpTess.y) / max(wpTess.z - wpTess.y, 1.0));
	return clamp(lerp(f, 1.0, t), 1.0, max(wpTess.w, 1.0));
}
