// Auto-generated from Fallout 4 vanilla water VS (Shaders011.fxp) by WaterPhysics tools.
// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB1 : register(b1) { float4 cb1[3]; }
cbuffer CB2 : register(b2) { float4 cb2[8]; }
cbuffer CB12 : register(b12) { float4 cb12[36]; }


void main(float4 in_v0 : POSITION0,
          float2 in_v1 : TEXCOORD0,
          float4 in_v2 : COLOR0,
          out float4 out_o0 : SV_POSITION,
          out float4 out_o1 : TEXCOORD0,
          out float4 out_o2 : POSITION0,
          out float4 out_o3 : TEXCOORD4,
          out float4 out_o4 : TEXCOORD1,
          out float4 out_o5 : TEXCOORD2,
          out float3 out_o6 : TEXCOORD3,
          out float3 out_o7 : TEXCOORD5)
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
  float wpH = WP_Height(wpRel.xy + cb12[35].xy);  // cb12[35] = camera world position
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
