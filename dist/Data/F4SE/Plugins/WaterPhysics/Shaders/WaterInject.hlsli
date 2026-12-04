// WaterInject.hlsli — include this in replacement water shaders.
// WP_SRV_REG / WP_CB_REG are set by the plugin from WaterPhysics.ini.
#ifndef WP_SRV_REG
#define WP_SRV_REG t64
#endif
#ifndef WP_CB_REG
#define WP_CB_REG b11   // b12 = game per-frame, b13 = Community Shaders shared data
#endif

cbuffer WaterPhysicsCB : register(WP_CB_REG)
{
	float4 wpGrid;    // originX, originY, cellSize, gridSize   (world units)
	float4 wpParams;  // heightScale, normalStrength, time, enabled
	float4 wpWater;   // waterZ, -, -, -
	float4 wpPad;
};

Texture2D<float> wpHeight : register(WP_SRV_REG);

// Height offset (world units) at a world-space XY. Fades to 0 at the grid edge.
float WP_Height(float2 worldXY)
{
	if (wpParams.w <= 0.0 || wpGrid.z <= 0.0 || wpGrid.w < 2.0) return 0.0;  // sim not running yet
	float  n  = wpGrid.w;
	float2 g  = (worldXY - wpGrid.xy) / wpGrid.z - 0.5;
	float2 gc = clamp(g, 0.0, n - 1.001);
	int2   i  = (int2)floor(gc);
	float2 f  = gc - i;
	float a = wpHeight.Load(int3(i, 0));
	float b = wpHeight.Load(int3(i + int2(1, 0), 0));
	float c = wpHeight.Load(int3(i + int2(0, 1), 0));
	float d = wpHeight.Load(int3(i + int2(1, 1), 0));
	float h = lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);

	float2 edge = min(g, (n - 1) - g);                    // cells from nearest edge
	float  fade = saturate(min(edge.x, edge.y) / 16.0);
	return h * fade * wpParams.x * wpParams.w;
}

// Surface normal (z-up, world space) from the heightfield.
float3 WP_Normal(float2 worldXY)
{
	float e  = max(wpGrid.z, 1.0);
	float hx = WP_Height(worldXY + float2(e, 0)) - WP_Height(worldXY - float2(e, 0));
	float hy = WP_Height(worldXY + float2(0, e)) - WP_Height(worldXY - float2(0, e));
	return normalize(float3(-hx * wpParams.y, -hy * wpParams.y, 2.0 * e));
}

// Blend the sim normal into an existing (world-space, z-up) water normal.
float3 WP_PerturbNormal(float3 n, float2 worldXY)
{
	float3 s = WP_Normal(worldXY);
	return normalize(float3(n.xy + s.xy, n.z * s.z));
}
