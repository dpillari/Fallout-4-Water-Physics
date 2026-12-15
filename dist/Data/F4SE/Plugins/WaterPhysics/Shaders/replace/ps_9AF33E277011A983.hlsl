// Auto-generated from Fallout 4 vanilla water PS (Shaders011.fxp) by WaterPhysics tools.
// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB0 : register(b0) { float4 cb0[8]; }
cbuffer CB1 : register(b1) { float4 cb1[14]; }
cbuffer CB12 : register(b12) { float4 cb12[36]; }  // per-frame globals (camera position at [35])
Texture2D<float4> t1 : register(t1);
Texture2D<float4> t2 : register(t2);
Texture2D<float4> t4 : register(t4);
Texture2D<float4> t5 : register(t5);
Texture2D<float4> t6 : register(t6);
Texture2D<float4> t9 : register(t9);
Texture2D<float4> t10 : register(t10);
Texture2D<float4> t11 : register(t11);
SamplerState s1 : register(s1);
SamplerState s2 : register(s2);
SamplerState s4 : register(s4);
SamplerState s5 : register(s5);
SamplerState s6 : register(s6);
SamplerState s9 : register(s9);
SamplerState s10 : register(s10);


void main(float4 in_v0 : SV_POSITION,
          float4 in_v1 : TEXCOORD0,
          float4 in_v2 : POSITION0,
          float4 in_v3 : TEXCOORD4,
          float4 in_v4 : TEXCOORD1,
          float4 in_v5 : TEXCOORD2,
          float3 in_v6 : TEXCOORD3,
          float3 in_v7 : TEXCOORD5,
          out float4 out_o0 : SV_Target0)
{
  float4 v0 = 0; v0 = (in_v0);
  float4 v1 = 0; v1 = (in_v1);
  float4 v2 = 0; v2 = (in_v2);
  float4 v3 = 0; v3 = (in_v3);
  float4 v4 = 0; v4 = (in_v4);
  float4 v5 = 0; v5 = (in_v5);
  float4 v6 = 0; v6.xyz = (in_v6);
  float4 v7 = 0; v7.xyz = (in_v7);
  float4 o0 = 0;
  float4 r0 = 0, r1 = 0, r2 = 0, r3 = 0, r4 = 0;
  r0.xy = t4.Sample(s4, v4.xy).xy;
  r0.zw = r0.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r1.xy = r0.xy + r0.xy;
  r0.x = dot(r0.zw, r0.zw);
  r0.x = min(r0.x, 1.0);
  r0.x = -r0.x + 1.0;
  r1.z = sqrt(r0.x);
  r0.xyz = r1.xyz + float3(-1.0, -1.0, -1.0);
  r0.xyz = cb1[9].xxx * r0.xyz + float3(0.0, 0.0, 1.0);
  r1.xy = t5.Sample(s5, v4.zw).xy;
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
  r1.xy = t6.Sample(s6, v5.xy).xy;
  r1.xy = r1.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r1.w = dot(r1.xy, r1.xy);
  r1.w = min(r1.w, 1.0);
  r1.w = -r1.w + 1.0;
  r1.z = sqrt(r1.w);
  r1.xyz = r1.xyz * cb1[9].zzz;
  r0.xyz = r1.xyz * r0.www + r0.xyz;
  r0.w = dot(r0.xyz, r0.xyz);
  r0.w = rsqrt(r0.w);
  r1.xy = t2.Sample(s2, v6.xy).zw;
  r1.xy = r1.xy + float2(-0.5, -0.5);
  r1.xy = r1.xy * cb1[9].ww;
  r1.z = 0.0399999991;
  r1.w = dot(r1.xyz, r1.xyz);
  r1.w = rsqrt(r1.w);
  r1.xyz = r1.www * r1.xyz;
  r0.xyz = r0.xyz * r0.www + -r1.xyz;
  r0.xyz = r1.zzz * r0.xyz + r1.xyz;
  r0.xyz = r0.xyz + float3(-0.0, -0.0, -1.0);
  r0.xyz = cb1[11].yyy * r0.xyz + float3(0.0, 0.0, 1.0);
  r0.w = dot(r0.xyz, r0.xyz);
  r0.w = rsqrt(r0.w);
  r0.xyz = r0.www * r0.xyz;
  // >>> WaterPhysics
  float2 wpWorldXY = v1.xy + cb12[35].xy;  // camera-relative position + camera position
  r0.xyz = WP_PerturbNormal(r0.xyz, wpWorldXY);
  wpN = r0.xyz; wpXY = wpWorldXY; wpHaveN = true;
  // <<< WaterPhysics
  r0.w = r0.z * 0.0625;
  r1.xy = r0.xy * r0.ww;
  // >>> WaterPhysics
  float2 wpRefXY = v1.xy + cb12[35].xy;
  r1.xy += WP_RefractionOffset(wpRefXY, length(v1.xyz));  // waves bend what is seen through the water
  // <<< WaterPhysics
  r0.w = v0.x * cb0[0].x + -r1.x;
  r1.x = v0.y * cb0[0].y + r1.y;
  float4 ri67 = 0;
  t11.GetDimensions(0x00000000u, ri67.x, ri67.y, ri67.w);
  r1.yz = ri67.xy;
  r0.w = r0.w * r1.y;
  r1.x = r1.z * r1.x;
  r1.y = asfloat((int)r1.x);
  r1.x = asfloat((int)r0.w);
  r1.zw = float2(0.0, 0.0);
  r0.w = t11.Load(int3(asint(r1.xy), asint(r1.w))).w;
  r1.xyz = t1.Load(int3(asint(r1.xy), asint(r1.w))).xyz;
  r2.xy = r0.ww * float2(255.0, 255.0) + float2(-2.0, -3.0);
  r2.xy = asfloat(-(int2)(abs(r2.xy) < float2(0.25, 0.25)));
  r0.w = asfloat(asuint(r2.y) | asuint(r2.x));
  r2.xy = v0.xy * cb0[0].xy;
  r3.xyz = t1.Sample(s1, r2.xy).xyz;
  r2.xy = min(r2.xy, cb0[1].xy);
  r1.xyz = (asuint(r0.www) != 0) ? r1.xyz : r3.xyz;
  r3.xyzw = t10.SampleLevel(s10, r2.xy, 0.0).xyzw;
  r2.xyzw = t9.SampleLevel(s9, r2.xy, 0.0).xyzw;
  r3.xyzw = -r2.xyzw + r3.xyzw;
  r2.xyzw = cb0[7].xxxx * r3.xyzw + r2.xyzw;
  r0.w = dot(v1.xyz, v1.xyz);
  r0.w = rsqrt(r0.w);
  r3.xyz = r0.www * v1.xyz;
  r0.w = dot(r3.xyz, r0.xyz);
  r0.w = r0.w + r0.w;
  r0.w = r0.z * -r0.w + r3.z;
  r0.x = saturate(dot(-r3.xyz, -r0.xyz));
  r0.x = -r0.x + 1.0;
  r0.y = saturate(r0.w * 1.89999998 + 0.349999994);
  r0.z = saturate(r0.w + 0.75);
  r3.xyz = -cb1[3].xyz + cb1[4].xyz;
  r3.xyz = r0.zzz * r3.xyz + cb1[3].xyz;
  r4.xyz = -r3.xyz + cb1[5].xyz;
  r0.yzw = r0.yyy * r4.xyz + r3.xyz;
  r2.xyz = -r0.yzw + r2.xyz;
  r0.yzw = r2.www * r2.xyz + r0.yzw;
  r0.yzw = r0.yzw + -cb1[0].xyz;
  r0.yzw = r0.yzw * float3(0.5, 0.5, 0.5) + cb1[0].xyz;
  r1.xyz = -r0.yzw + r1.xyz;
  r1.w = r0.x * r0.x;
  r1.w = r1.w * r1.w;
  r0.x = r0.x * r1.w;
  r1.w = -cb1[13].z + 1.0;
  r0.x = r1.w * r0.x + cb1[13].z;
  r0.x = -r0.x + 1.0;
  o0.xyz = r0.xxx * r1.xyz + r0.yzw;
  o0.w = 0.0;
  out_o0 = o0;
  return;
}
