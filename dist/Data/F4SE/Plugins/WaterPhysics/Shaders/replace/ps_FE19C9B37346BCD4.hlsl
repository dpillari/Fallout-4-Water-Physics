// Auto-generated from Fallout 4 vanilla water PS (Shaders011.fxp) by WaterPhysics tools.
// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB0 : register(b0) { float4 cb0[8]; }
cbuffer CB1 : register(b1) { float4 cb1[12]; }
cbuffer CB12 : register(b12) { float4 cb12[47]; }
Texture2D<float4> t4 : register(t4);
Texture2D<float4> t9 : register(t9);
Texture2D<float4> t10 : register(t10);
SamplerState s4 : register(s4);
SamplerState s9 : register(s9);
SamplerState s10 : register(s10);


void main(float4 in_v0 : SV_POSITION,
          float4 in_v1 : TEXCOORD0,
          float4 in_v2 : POSITION0,
          float4 in_v3 : TEXCOORD1,
          float3 in_v4 : TEXCOORD5,
          out float4 out_o0 : SV_Target0)
{
  float4 v0 = 0; v0 = (in_v0);
  float4 v1 = 0; v1 = (in_v1);
  float4 v2 = 0; v2 = (in_v2);
  float4 v3 = 0; v3 = (in_v3);
  float4 v4 = 0; v4.xyz = (in_v4);
  float4 o0 = 0;
  float4 r0 = 0, r1 = 0, r2 = 0, r3 = 0, r4 = 0;
  r0.xy = t4.Sample(s4, v3.xy).xy;
  r0.zw = r0.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r1.xy = r0.xy + r0.xy;
  r0.x = dot(r0.zw, r0.zw);
  r0.x = min(r0.x, 1.0);
  r0.x = -r0.x + 1.0;
  r1.z = sqrt(r0.x);
  r0.xyz = r1.xyz + float3(-1.0, -1.0, -1.0);
  r0.xyz = r0.xyz * cb1[9].xxx;
  r0.xyz = cb1[11].yyy * r0.xyz + float3(0.0, 0.0, 1.0);
  r0.w = dot(r0.xyz, r0.xyz);
  r0.w = rsqrt(r0.w);
  r0.xyz = r0.www * r0.xyz;
  // >>> WaterPhysics
  float2 wpWorldXY = v1.xy + cb12[35].xy;  // camera-relative position + camera position
  r0.xyz = WP_PerturbNormal(r0.xyz, wpWorldXY);
  wpN = r0.xyz; wpXY = wpWorldXY; wpHaveN = true; wpV = normalize(-v1.xyz);
  // <<< WaterPhysics
  r0.w = 1.0;
  r1.x = dot(cb12[0].xyzw, r0.xyzw);
  r1.y = dot(cb12[1].xyzw, r0.xyzw);
  r1.z = dot(cb12[2].xyzw, r0.xyzw);
  r0.w = dot(-v4.xyz, -v4.xyz);
  r0.w = rsqrt(r0.w);
  r2.xyz = r0.www * -v4.xyz;
  r0.w = dot(-r2.xyz, r1.xyz);
  r0.w = r0.w + r0.w;
  r1.xyz = r1.xyz * -r0.www + -r2.xyz;
  r0.w = dot(-r2.xyz, cb0[2].xyz);
  r0.w = max(r0.w, 0.0);
  r0.w = log2(r0.w);
  r0.w = r0.w * cb0[3].w;
  r0.w = exp2(r0.w);
  r0.w = r0.w * cb0[2].w;
  r1.x = saturate(dot(r1.xyz, cb0[2].xyz));
  r1.x = log2(r1.x);
  r1.x = r1.x * cb1[8].x;
  r1.x = exp2(r1.x);
  r1.yzw = cb0[2].www * cb0[3].xyz;
  r2.xyz = r1.yzw * r1.xxx;
  r1.x = saturate(dot(r0.xyz, float3(-0.0989999995, -0.0989999995, 0.99000001)));
  r1.x = log2(r1.x);
  r1.x = r1.x * cb1[0].w;
  r1.x = exp2(r1.x);
  r1.xyz = r1.yzw * r1.xxx;
  r1.xyz = r1.xyz * cb1[10].zzz;
  // >>> WaterPhysics physical sun highlight
  r1.xyz = WP_SunSpecular(r2.xyz * cb1[1].www + r1.xyz, normalize(-v4.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);
  r1.w = dot(v1.xyz, v1.xyz);
  r1.w = rsqrt(r1.w);
  r2.xyz = r1.www * v1.xyz;
  r0.x = dot(r2.xyz, r0.xyz);
  r0.x = r0.x + r0.x;
  r0.x = r0.z * -r0.x + r2.z;
  r0.y = saturate(r0.x * 1.89999998 + 0.349999994);
  r0.x = saturate(r0.x + 0.75);
  r2.xyz = -cb1[3].xyz + cb1[4].xyz;
  r2.xyz = r0.xxx * r2.xyz + cb1[3].xyz;
  r3.xyz = -r2.xyz + cb1[5].xyz;
  r0.xyz = r0.yyy * r3.xyz + r2.xyz;
  r2.xy = v0.xy * cb0[0].xy;
  r2.xy = min(r2.xy, cb0[1].xy);
  r3.xyzw = t10.SampleLevel(s10, r2.xy, 0.0).xyzw;
  r2.xyzw = t9.SampleLevel(s9, r2.xy, 0.0).xyzw;
  r3.xyzw = -r2.xyzw + r3.xyzw;
  r2.xyzw = cb0[7].xxxx * r3.xyzw + r2.xyzw;
  r2.xyz = -r0.xyz + r2.xyz;
  r0.xyz = r2.www * r2.xyz + r0.xyz;
  r0.xyz = r0.xyz + -cb1[2].xyz;
  r0.xyz = cb1[2].www * r0.xyz + cb1[2].xyz;
  r0.xyz = r1.xyz + r0.xyz;
  r1.x = dot(v4.xyz, v4.xyz);
  r1.x = sqrt(r1.x);
  r1.x = r1.x * cb12[41].x + -cb12[41].z;
  r1.y = asfloat(-(int)(0.75 < r1.x));
  r1.z = -cb12[43].w + 1.0;
  r1.w = saturate(r1.x);
  r1.x = asfloat(-(int)(r1.x < 0.0149999997));
  r2.x = r1.w + -0.75;
  r2.x = r2.x * 4.0;
  r1.z = r2.x * r1.z + cb12[43].w;
  r1.z = min(r1.z, 1.0);
  r1.y = (asuint(r1.y) != 0) ? r1.z : cb12[43].w;
  r1.z = log2(r1.w);
  r1.z = r1.z * cb12[42].w;
  r1.z = exp2(r1.z);
  r1.y = min(r1.y, r1.z);
  r2.xyz = -cb12[43].xyz + cb12[45].xyz;
  r2.xyz = r1.yyy * r2.xyz + cb12[43].xyz;
  r3.xyz = -cb12[42].xyz + cb12[44].xyz;
  r3.xyz = r1.yyy * r3.xyz + cb12[42].xyz;
  r2.xyz = r2.xyz + -r3.xyz;
  r4.xyz = v4.xyz;
  r4.w = 1.0;
  r1.z = dot(cb12[14].xyzw, r4.xyzw);
  r1.z = r1.z + cb12[35].z;
  r4.xy = saturate(r1.zz * cb12[46].xy + -cb12[46].zw);
  r1.z = -r4.x + r4.y;
  r1.z = r1.w * r1.z + r4.x;
  r1.w = r1.w * 66.6666718;
  r1.x = (asuint(r1.x) != 0) ? r1.w : 1.0;
  r2.xyz = r1.zzz * r2.xyz + r3.xyz;
  r3.xyz = -r2.xyz + cb0[3].xyz;
  r2.xyz = r0.www * r3.xyz + r2.xyz;
  r2.xyz = -r0.xyz + r2.xyz;
  r0.w = -r1.z + 1.0;
  r0.w = r1.z * cb12[44].w + r0.w;
  r0.w = r0.w * r1.y;
  r0.w = r1.x * r0.w;
  o0.xyz = r0.www * r2.xyz + r0.xyz;
  // >>> WaterPhysics
  o0.xyz = WP_Caustics(o0.xyz, v1.xyz, cb0[3].rgb * max(cb0[2].w, 0.0));  // light patterns on the bottom
  o0.xyz = WP_DepthColor(o0.xyz, length(v1.xyz));  // shallow/deep tint by water thickness
  o0.xyz += WP_SunEffects(normalize(-v4.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // glitter + light through waves
  o0.xyz = WP_Foam(o0.xyz, normalize(-v4.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // white water
  // <<< WaterPhysics
  o0.w = 0.0;
  out_o0 = o0;
  return;
}
