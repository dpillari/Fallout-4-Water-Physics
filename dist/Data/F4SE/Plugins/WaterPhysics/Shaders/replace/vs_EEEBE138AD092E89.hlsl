// Auto-generated from Fallout 4 vanilla water VS (Shaders011.fxp) by WaterPhysics tools.
// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB0 : register(b0) { float4 cb0[2]; }
cbuffer CB1 : register(b1) { float4 cb1[3]; }
cbuffer CB2 : register(b2) { float4 cb2[8]; }
cbuffer CB12 : register(b12) { float4 cb12[36]; }


void main(float4 in_v0 : POSITION0,
          out float4 out_o0 : SV_POSITION,
          out float4 out_o1 : TEXCOORD0,
          out float4 out_o2 : POSITION0,
          out float4 out_o3 : TEXCOORD1,
          out float4 out_o4 : TEXCOORD2,
          out float3 out_o5 : TEXCOORD5,
          out float out_o6 : SV_ClipDistance0)
{
  float4 v0 = 0; v0 = (in_v0);
  float4 o0 = 0;
  float4 o1 = 0;
  float4 o2 = 0;
  float4 o3 = 0;
  float4 o4 = 0;
  float4 o5 = 0;
  float4 o6 = 0;
  float4 r0 = 0, r1 = 0, r2 = 0, r3 = 0;
  r0.xyz = v0.xyz;
  r0.w = 1.0;
  // >>> WaterPhysics
  float3 wpRel = float3(dot(cb2[0], r0), dot(cb2[1], r0), dot(cb2[2], r0));  // camera-relative world
  float wpH = WP_Height(wpRel.xy + cb12[35].xy);  // cb12[35] = camera world position
  r0.z += wpH / (abs(cb2[2].z) > 1e-4 ? cb2[2].z : 1.0);  // world-space lift -> object space
  // <<< WaterPhysics
  r1.x = dot(cb2[6].xyzw, r0.xyzw);
  o0.w = r1.x;
  o4.z = r1.x;
  o0.x = dot(cb2[3].xyzw, r0.xyzw);
  o0.y = dot(cb2[4].xyzw, r0.xyzw);
  o0.z = dot(cb2[5].xyzw, r0.xyzw);
  r1.z = dot(cb2[2].xyzw, r0.xyzw);
  r1.x = dot(cb2[0].xyzw, r0.xyzw);
  r1.y = dot(cb2[1].xyzw, r0.xyzw);
  r0.x = dot(r1.xyz, r1.xyz);
  o1.w = sqrt(r0.x);
  o1.xyz = r1.xyz;
  o2.xyz = r1.xyz;
  r0.x = asfloat(-(int)(0.0 != cb2[7].x));
  r0.yz = r1.xy + cb12[35].xy;
  r2.xyzw = r0.yzyz / cb1[2].xxyy;
  r3.zw = r0.yz / cb1[2].zz;
  r3.xy = r2.zw;
  r0.yz = (asuint(r0.xx) != 0) ? float2(0.0, 0.0) : r2.xy;
  r2.xyzw = (asuint(r0.xxxx) != 0) ? float4(0.0, 0.0, 0.0, 0.0) : r3.xyzw;
  o3.xy = r0.yz + cb1[0].xy;
  o3.zw = r2.xy + cb1[0].zw;
  o4.xy = r2.zw + cb1[1].xy;
  o4.w = 0.0;
  r1.w = 1.0;
  o5.x = dot(cb12[0].xyzw, r1.xyzw);
  o5.y = dot(cb12[1].xyzw, r1.xyzw);
  o5.z = dot(cb12[2].xyzw, r1.xyzw);
  r0.xyz = r1.xyz + -cb0[0].xyz;
  r0.xyz = r0.xyz / cb0[1].xyz;
  r0.x = dot(r0.xyz, r0.xyz);
  r0.x = sqrt(r0.x);
  o6.x = r0.x + -1.0;
  out_o0 = o0;
  out_o1 = o1;
  out_o2 = o2;
  out_o3 = o3;
  out_o4 = o4;
  out_o5 = o5.xyz;
  out_o6 = o6.x;
  return;
}
