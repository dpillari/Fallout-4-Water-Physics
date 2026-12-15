// Auto-generated from Fallout 4 vanilla water PS (Shaders011.fxp) by WaterPhysics tools.
// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB1 : register(b1) { float4 cb1[14]; }
cbuffer CB2 : register(b2) { float4 cb2[15]; }
cbuffer CB12 : register(b12) { float4 cb12[36]; }
Texture2D<float4> t4 : register(t4);
Texture2D<float4> t5 : register(t5);
Texture2D<float4> t6 : register(t6);
SamplerState s4 : register(s4);
SamplerState s5 : register(s5);
SamplerState s6 : register(s6);


void main(float4 in_v0 : SV_POSITION,
          float4 in_v1 : TEXCOORD0,
          float4 in_v2 : POSITION0,
          float4 in_v3 : TEXCOORD1,
          float4 in_v4 : TEXCOORD2,
          float3 in_v5 : TEXCOORD5,
          out float4 out_o0 : SV_Target0)
{
  float4 v0 = 0; v0 = (in_v0);
  float4 v1 = 0; v1 = (in_v1);
  float4 v2 = 0; v2 = (in_v2);
  float4 v3 = 0; v3 = (in_v3);
  float4 v4 = 0; v4 = (in_v4);
  float4 v5 = 0; v5.xyz = (in_v5);
  float4 o0 = 0;
  float4 r0 = 0, r1 = 0, r2 = 0;
  r0.xy = t4.Sample(s4, v3.xy).xy;
  r0.zw = r0.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r1.xy = r0.xy + r0.xy;
  r0.x = dot(r0.zw, r0.zw);
  r0.x = min(r0.x, 1.0);
  r0.x = -r0.x + 1.0;
  r1.z = sqrt(r0.x);
  r0.xyz = r1.xyz + float3(-1.0, -1.0, -1.0);
  r0.xyz = cb1[9].xxx * r0.xyz + float3(0.0, 0.0, 1.0);
  r1.xy = t5.Sample(s5, v3.zw).xy;
  r1.xy = r1.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r0.w = dot(r1.xy, r1.xy);
  r0.w = min(r0.w, 1.0);
  r0.w = -r0.w + 1.0;
  r1.z = sqrt(r0.w);
  r1.xyz = r1.xyz * cb1[9].yyy;
  r0.w = v1.w + -8192.0;
  r1.w = cb1[10].x + -8192.0;
  r0.w = saturate(r0.w / r1.w);
  r0.xyz = r1.xyz * r0.www + r0.xyz;
  r1.xy = t6.Sample(s6, v4.xy).xy;
  r1.xy = r1.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r1.w = dot(r1.xy, r1.xy);
  r1.w = min(r1.w, 1.0);
  r1.w = -r1.w + 1.0;
  r1.z = sqrt(r1.w);
  r1.xyz = r1.xyz * cb1[9].zzz;
  r0.xyz = r1.xyz * r0.www + r0.xyz;
  r0.w = dot(r0.xyz, r0.xyz);
  r0.w = rsqrt(r0.w);
  r0.xyz = r0.xyz * r0.www + float3(-0.0, -0.0, -1.0);
  r0.w = -cb1[11].w + cb1[11].z;
  r0.w = 1.0 / r0.w;
  r1.x = -cb1[11].w + 1.0;
  r0.w = saturate(r0.w * r1.x);
  r1.x = r0.w * -2.0 + 3.0;
  r0.w = r0.w * r0.w;
  r0.w = -r1.x * r0.w + 1.0;
  r0.w = r0.w * cb1[11].y;
  r0.xyz = r0.www * r0.xyz + float3(0.0, 0.0, 1.0);
  r0.w = dot(r0.xyz, r0.xyz);
  r0.w = rsqrt(r0.w);
  r0.xyz = r0.www * r0.xyz;
  // >>> WaterPhysics
  float2 wpWorldXY = v1.xy + cb12[35].xy;  // camera-relative position + camera position
  r0.xyz = WP_PerturbNormal(r0.xyz, wpWorldXY);
  wpN = r0.xyz; wpXY = wpWorldXY; wpHaveN = true;
  // <<< WaterPhysics
  r0.w = dot(v1.xyz, v1.xyz);
  r0.w = rsqrt(r0.w);
  r1.xyz = r0.www * v1.xyz;
  r2.xyz = -cb12[35].xyz + cb2[6].xyz;
  r0.w = dot(r2.xyz, r2.xyz);
  r1.w = rsqrt(r0.w);
  r0.w = sqrt(r0.w);
  r0.w = saturate(r0.w / cb2[6].w);
  r0.w = -r0.w * r0.w + 1.0;
  r2.xyz = r2.xyz * r1.www + -r1.xyz;
  r1.x = saturate(dot(-r1.xyz, r0.xyz));
  r1.x = -r1.x + 1.0;
  r1.y = dot(r2.xyz, r2.xyz);
  r1.y = rsqrt(r1.y);
  r1.yzw = r1.yyy * r2.xyz;
  r0.x = saturate(dot(r1.yzw, r0.xyz));
  r0.x = log2(r0.x);
  r0.x = r0.x * cb1[13].w;
  r0.x = exp2(r0.x);
  r0.xyz = r0.xxx * cb2[14].xyz;
  r0.xyz = r0.www * r0.xyz;
  r0.w = r1.x * r1.x;
  r0.w = r0.w * r0.w;
  r0.w = r0.w * r1.x;
  r1.x = -cb1[13].z + 1.0;
  r0.w = r1.x * r0.w + cb1[13].z;
  o0.xyz = r0.www * r0.xyz;
  o0.w = 1.0;
  out_o0 = o0;
  return;
}
