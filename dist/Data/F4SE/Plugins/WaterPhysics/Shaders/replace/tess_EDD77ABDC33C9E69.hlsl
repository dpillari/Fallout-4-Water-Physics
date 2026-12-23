// Auto-generated from Fallout 4 vanilla water VS (Shaders011.fxp) by WaterPhysics tools.
// Tessellation set: VSMain/HSMain/DSMain. Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB1 : register(b1) { float4 cb1[3]; }
cbuffer CB2 : register(b2) { float4 cb2[8]; }
cbuffer CB12 : register(b12) { float4 cb12[36]; }


void WP_OrigVS(float4 in_v0, float2 in_v1, float4 in_v2, out float4 out_o0, out float4 out_o1, out float4 out_o2, out float4 out_o3, out float4 out_o4, out float4 out_o5, out float3 out_o6, out float3 out_o7)
{
  float4 v0 = 0; v0 = (in_v0);
  float4 v1 = 0; v1.xy = (in_v1);
  float4 v2 = 0; v2 = (in_v2);
  float4 o0 = 0;
  float4 o1 = 0;
  float4 o2 = 0;
  float4 o3 = 0;
  float4 o4 = 0;
  float4 o5 = 0;
  float4 o6 = 0;
  float4 o7 = 0;
  float4 r0 = 0, r1 = 0, r2 = 0, r3 = 0, r4 = 0;
  r0.xyz = v0.xyz;
  r0.w = 1.0;
  // >>> WaterPhysics
  float3 wpRel = float3(dot(cb2[0], r0), dot(cb2[1], r0), dot(cb2[2], r0));  // camera-relative world
  float wpH = WP_Height(wpRel.xy + cb12[35].xy);  // cb12[35] = PosAdjust (camera world position)
  r0.z += wpH / (abs(cb2[2].z) > 1e-4 ? cb2[2].z : 1.0);  // world-space lift -> object space
  // <<< WaterPhysics
  r1.x = dot(cb2[6].xyzw, r0.xyzw);
  o0.w = r1.x;
  o5.z = r1.x;
  o0.x = dot(cb2[3].xyzw, r0.xyzw);
  o0.y = dot(cb2[4].xyzw, r0.xyzw);
  o0.z = dot(cb2[5].xyzw, r0.xyzw);
  r1.z = dot(cb2[2].xyzw, r0.xyzw);
  r1.x = dot(cb2[0].xyzw, r0.xyzw);
  r1.y = dot(cb2[1].xyzw, r0.xyzw);
  o3.xyzw = r0.xyzw;
  r0.x = dot(r1.xyz, r1.xyz);
  o1.w = sqrt(r0.x);
  o1.xyz = r1.xyz;
  o2.xyz = r1.xyz;
  r0.xyz = cb1[2].xyz * float3(0.00100000005, 0.00100000005, 0.00100000005);
  r2.zw = v1.xy / r0.zz;
  r0.xyzw = v1.xyxy / r0.xxyy;
  r2.xy = r0.zw;
  r0.zw = r1.xy + cb12[35].xy;
  r3.zw = r0.zw / cb1[2].zz;
  r4.xyzw = r0.zwzw / cb1[2].xxyy;
  r3.xy = r4.zw;
  r0.z = asfloat(-(int)(0.0 != cb2[7].x));
  r2.xyzw = (asuint(r0.zzzz) != 0) ? r2.xyzw : r3.xyzw;
  r0.xy = (asuint(r0.zz) != 0) ? r0.xy : r4.xy;
  o4.xy = r0.xy + cb1[0].xy;
  o4.zw = r2.xy + cb1[0].zw;
  o5.xy = r2.zw + cb1[1].xy;
  o5.w = 0.0;
  o6.xy = float2(0.0, 0.0);
  o6.z = v2.w;
  r1.w = 1.0;
  o7.x = dot(cb12[0].xyzw, r1.xyzw);
  o7.y = dot(cb12[1].xyzw, r1.xyzw);
  o7.z = dot(cb12[2].xyzw, r1.xyzw);
  out_o0 = o0;
  out_o1 = o1;
  out_o2 = o2;
  out_o3 = o3;
  out_o4 = o4;
  out_o5 = o5;
  out_o6 = o6.xyz;
  out_o7 = o7.xyz;
  return;
}

// ---------------------------------------------------------------- tessellation
#ifndef WP_TESS_TOPOLOGY
#define WP_TESS_TOPOLOGY "triangle_cw"
#endif

struct WP_CP
{
	float4 v0 : WPCP0;
	float2 v1 : WPCP1;
	float4 v2 : WPCP2;
};

struct WP_DSOut
{
	float4 o0 : SV_POSITION;
	float4 o1 : TEXCOORD0;
	float4 o2 : POSITION0;
	float4 o3 : TEXCOORD4;
	float4 o4 : TEXCOORD1;
	float4 o5 : TEXCOORD2;
	float3 o6 : TEXCOORD3;
	float3 o7 : TEXCOORD5;
};

struct WP_HSConst
{
	float edges[3] : SV_TessFactor;
	float inside   : SV_InsideTessFactor;
};

WP_CP VSMain(float4 in_v0 : POSITION0, float2 in_v1 : TEXCOORD0, float4 in_v2 : COLOR0)
{
	WP_CP c;
	c.v0 = in_v0;
	c.v1 = in_v1;
	c.v2 = in_v2;
	return c;
}

float3 WP_RelWorld(float3 objPos)
{
	float4 p = float4(objPos, 1.0);
	return float3(dot(cb2[0], p), dot(cb2[1], p), dot(cb2[2], p));
}

WP_HSConst WP_HSConstFn(InputPatch<WP_CP, 3> p)
{
	float3 w0 = WP_RelWorld(p[0].v0.xyz);
	float3 w1 = WP_RelWorld(p[1].v0.xyz);
	float3 w2 = WP_RelWorld(p[2].v0.xyz);
	WP_HSConst o;
	o.edges[0] = WP_EdgeFactor(w1, w2);   // edge opposite control point 0
	o.edges[1] = WP_EdgeFactor(w2, w0);
	o.edges[2] = WP_EdgeFactor(w0, w1);
	o.inside   = max(o.edges[0], max(o.edges[1], o.edges[2]));
	return o;
}

[domain("tri")]
[partitioning("fractional_odd")]
[outputtopology(WP_TESS_TOPOLOGY)]
[outputcontrolpoints(3)]
[patchconstantfunc("WP_HSConstFn")]
[maxtessfactor(64.0)]
WP_CP HSMain(InputPatch<WP_CP, 3> p, uint i : SV_OutputControlPointID)
{
	return p[i];
}

[domain("tri")]
WP_DSOut DSMain(WP_HSConst pc, float3 bary : SV_DomainLocation, const OutputPatch<WP_CP, 3> p)
{
	WP_DSOut o;
	float4 iv0 = p[0].v0 * bary.x + p[1].v0 * bary.y + p[2].v0 * bary.z;
	float2 iv1 = p[0].v1 * bary.x + p[1].v1 * bary.y + p[2].v1 * bary.z;
	float4 iv2 = p[0].v2 * bary.x + p[1].v2 * bary.y + p[2].v2 * bary.z;
	WP_OrigVS(iv0, iv1, iv2, o.o0, o.o1, o.o2, o.o3, o.o4, o.o5, o.o6, o.o7);
	return o;
}

// ---- geometry-shader refinement (finer than the 64-per-edge tessellation limit)
// DSMainGS only interpolates the inputs; GSMain splits each tessellated triangle into
// an n x n grid (n = wpTess2.x, 1..4) and runs the original VS code on every vertex.
[domain("tri")]
WP_CP DSMainGS(WP_HSConst pc, float3 bary : SV_DomainLocation, const OutputPatch<WP_CP, 3> p)
{
	WP_CP c;
	c.v0 = p[0].v0 * bary.x + p[1].v0 * bary.y + p[2].v0 * bary.z;
	c.v1 = p[0].v1 * bary.x + p[1].v1 * bary.y + p[2].v1 * bary.z;
	c.v2 = p[0].v2 * bary.x + p[1].v2 * bary.y + p[2].v2 * bary.z;
	return c;
}

WP_CP WP_LerpCP(WP_CP a, WP_CP b, WP_CP c, float u, float v)
{
	WP_CP o;
	o.v0 = a.v0 + (b.v0 - a.v0) * u + (c.v0 - a.v0) * v;
	o.v1 = a.v1 + (b.v1 - a.v1) * u + (c.v1 - a.v1) * v;
	o.v2 = a.v2 + (b.v2 - a.v2) * u + (c.v2 - a.v2) * v;
	return o;
}

void WP_EmitCP(WP_CP p, inout TriangleStream<WP_DSOut> os)
{
	WP_DSOut o;
	WP_OrigVS(p.v0, p.v1, p.v2, o.o0, o.o1, o.o2, o.o3, o.o4, o.o5, o.o6, o.o7);
	os.Append(o);
}

// Rows step toward t[1], columns toward t[2]; strips B0,T0,B1,T1,...,Bk keep the
// winding of the input triangle. 4x4 = 4 strips, 9+7+5+3 = 24 vertices.
[maxvertexcount(24)]
void GSMain(triangle WP_CP t[3], inout TriangleStream<WP_DSOut> os)
{
	const int   n   = WP_GSSplit(WP_RelWorld(t[0].v0.xyz), WP_RelWorld(t[1].v0.xyz), WP_RelWorld(t[2].v0.xyz));
	const float inv = 1.0 / n;
	[loop] for (int j = 0; j < n; ++j) {
		const int k = n - j;
		[loop] for (int i = 0; i < k; ++i) {
			WP_EmitCP(WP_LerpCP(t[0], t[1], t[2], j * inv, i * inv), os);        // bottom row
			WP_EmitCP(WP_LerpCP(t[0], t[1], t[2], (j + 1) * inv, i * inv), os);  // top row
		}
		WP_EmitCP(WP_LerpCP(t[0], t[1], t[2], j * inv, k * inv), os);            // last bottom
		os.RestartStrip();
	}
}
