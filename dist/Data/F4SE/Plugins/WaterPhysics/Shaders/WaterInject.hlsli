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
};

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
	return (WP_HeightCoarseSmooth(worldXY) + WP_HeightFine(worldXY) * wpTess2.y) * wpParams.x * wpParams.w;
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
	return (s1 * wpParams.y + s2 * wpParams.x) * wpParams.w;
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
