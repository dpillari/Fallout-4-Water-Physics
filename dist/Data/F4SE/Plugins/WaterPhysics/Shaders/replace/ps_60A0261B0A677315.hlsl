// Auto-generated from Fallout 4 vanilla water PS (Shaders011.fxp) by WaterPhysics tools.
// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB1 : register(b1) { float4 cb1[14]; }
cbuffer CB2 : register(b2) { float4 cb2[18]; }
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
  float4 r0 = 0, r1 = 0, r2 = 0, r3 = 0;
  r0.x = dot(v1.xyz, v1.xyz);
  r0.x = rsqrt(r0.x);
  r0.xyz = r0.xxx * v1.xyz;
  r0.w = v1.w + -8192.0;
  r1.x = cb1[10].x + -8192.0;
  r0.w = saturate(r0.w / r1.x);
  r1.x = -cb1[11].w + cb1[11].z;
  r1.y = -cb1[11].w + 1.0;
  r1.x = 1.0 / r1.x;
  r1.x = saturate(r1.x * r1.y);
  r1.y = r1.x * -2.0 + 3.0;
  r1.x = r1.x * r1.x;
  r1.x = -r1.y * r1.x + 1.0;
  r1.x = r1.x * cb1[11].y;
  r1.yz = t4.Sample(s4, v3.xy).xy;
  r2.xy = r1.yz + r1.yz;
  r1.yz = r1.yz * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r1.y = dot(r1.yz, r1.yz);
  r1.y = min(r1.y, 1.0);
  r1.y = -r1.y + 1.0;
  r2.z = sqrt(r1.y);
  r1.yzw = r2.xyz + float3(-1.0, -1.0, -1.0);
  r1.yzw = cb1[9].xxx * r1.yzw + float3(0.0, 0.0, 1.0);
  r2.xy = t5.Sample(s5, v3.zw).xy;
  r2.xy = r2.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r2.w = dot(r2.xy, r2.xy);
  r2.w = min(r2.w, 1.0);
  r2.w = -r2.w + 1.0;
  r2.z = sqrt(r2.w);
  r3.xy = t6.Sample(s6, v4.xy).xy;
  r3.xy = r3.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r2.w = dot(r3.xy, r3.xy);
  r2.w = min(r2.w, 1.0);
  r2.w = -r2.w + 1.0;
  r3.z = sqrt(r2.w);
  r2.xyz = r2.xyz * cb1[9].yyy;
  r3.xyz = r3.xyz * cb1[9].zzz;
  r1.yzw = r2.xyz * r0.www + r1.yzw;
  r1.yzw = r3.xyz * r0.www + r1.yzw;
  r0.w = dot(r1.yzw, r1.yzw);
  r0.w = rsqrt(r0.w);
  r1.yzw = r1.yzw * r0.www + float3(-0.0, -0.0, -1.0);
  r1.xyz = r1.xxx * r1.yzw + float3(0.0, 0.0, 1.0);
  r0.w = dot(r1.xyz, r1.xyz);
  r0.w = rsqrt(r0.w);
  r1.xyz = r0.www * r1.xyz;
  // >>> WaterPhysics
  float2 wpWorldXY = v1.xy + cb12[35].xy;  // camera-relative position + camera position
  r1.xyz = WP_PerturbNormal(r1.xyz, wpWorldXY);
  wpN = r1.xyz; wpXY = wpWorldXY; wpHaveN = true;
  // <<< WaterPhysics
  r0.w = saturate(dot(-r0.xyz, r1.xyz));
  r0.w = -r0.w + 1.0;
  r1.w = -cb1[13].z + 1.0;
  r2.x = r0.w * r0.w;
  r2.x = r2.x * r2.x;
  r0.w = r0.w * r2.x;
  r0.w = r1.w * r0.w + cb1[13].z;
  r2.xyz = float3(0.0, 0.0, 0.0);
  r1.w = 0.0;
  [loop] while (true) {
    r2.w = asfloat(-(int)(asint(r1.w) >= 3));
    if (asuint(r2.w) != 0) break;
    r3.xyz = -cb12[35].xyz + cb2[asint(r1.w) + 6].xyz;
    r2.w = dot(r3.xyz, r3.xyz);
    r3.w = rsqrt(r2.w);
    r3.xyz = r3.xyz * r3.www + -r0.xyz;
    r3.w = dot(r3.xyz, r3.xyz);
    r3.w = rsqrt(r3.w);
    r3.xyz = r3.www * r3.xyz;
    r2.w = sqrt(r2.w);
    r2.w = saturate(r2.w / cb2[asint(r1.w) + 6].w);
    r2.w = -r2.w * r2.w + 1.0;
    r3.x = saturate(dot(r3.xyz, r1.xyz));
    r3.x = log2(r3.x);
    r3.x = r3.x * cb1[13].w;
    r3.x = exp2(r3.x);
    r3.xyz = r3.xxx * cb2[asint(r1.w) + 14].xyz;
    r2.xyz = r3.xyz * r2.www + r2.xyz;
    r1.w = asfloat(asint(r1.w) + 1);
  }
  o0.xyz = r0.www * r2.xyz;
  o0.w = 1.0;
  out_o0 = o0;
  return;
}
