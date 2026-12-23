// Auto-generated from Fallout 4 vanilla water PS (Shaders011.fxp) by WaterPhysics tools.
// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB0 : register(b0) { float4 cb0[8]; }
cbuffer CB1 : register(b1) { float4 cb1[14]; }
cbuffer CB2 : register(b2) { float4 cb2[5]; }
cbuffer CB12 : register(b12) { float4 cb12[47]; }
Texture2D<float4> t1 : register(t1);
Texture2D<float4> t2 : register(t2);
Texture2D<float4> t4 : register(t4);
Texture2D<float4> t5 : register(t5);
Texture2D<float4> t6 : register(t6);
Texture2D<float4> t7 : register(t7);
Texture2D<float4> t9 : register(t9);
Texture2D<float4> t10 : register(t10);
Texture2D<float4> t11 : register(t11);
SamplerState s1 : register(s1);
SamplerState s2 : register(s2);
SamplerState s4 : register(s4);
SamplerState s5 : register(s5);
SamplerState s6 : register(s6);
SamplerState s7 : register(s7);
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
  float4 r0 = 0, r1 = 0, r2 = 0, r3 = 0, r4 = 0, r5 = 0, r6 = 0, r7 = 0, r8 = 0, r9 = 0;
  r0.x = dot(v1.xyz, v1.xyz);
  r0.x = rsqrt(r0.x);
  r0.xyz = r0.xxx * v1.xyz;
  r0.w = v1.w + -8192.0;
  r1.x = cb1[10].x + -8192.0;
  r0.w = saturate(r0.w / r1.x);
  r1.xy = v0.xy * cb0[0].xy;
  r1.z = t7.Sample(s7, r1.xy).x;
  r1.w = asfloat(-(int)(0.00999999978 >= r1.z));
  if (asuint(r1.w) != 0) {
    r2.z = r1.z * 100.0;
    r3.xyzw = cb12[24].xyzw;
    r4.xyzw = cb12[25].xyzw;
    r5.xyzw = cb12[26].xyzw;
    r6.xyzw = cb12[27].xyzw;
  } else {
    r2.z = r1.z * 1.00999999 + -0.00999999978;
    r3.xyzw = cb12[20].xyzw;
    r4.xyzw = cb12[21].xyzw;
    r5.xyzw = cb12[22].xyzw;
    r6.xyzw = cb12[23].xyzw;
  }
  r7.x = r1.x * cb0[0].z;
  r7.z = -r1.y * cb0[0].w + 1.0;
  r2.xy = r7.xz * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r2.w = 1.0;
  r3.x = dot(r3.xyzw, r2.xyzw);
  r3.y = dot(r4.xyzw, r2.xyzw);
  r3.z = dot(r5.xyzw, r2.xyzw);
  r1.z = dot(r6.xyzw, r2.xyzw);
  r2.xyz = r3.xyz / r1.zzz;
  r1.z = dot(r2.xyz, r2.xyz);
  r1.z = sqrt(r1.z);
  // >>> WaterPhysics
  wpSceneDist = r1.z; wpHaveDepth = true;  // camera -> scene behind the water
  // <<< WaterPhysics
  r2.xyz = -r0.xyz * r1.zzz;
  r1.z = dot(r2.xyz, cb2[4].xyz);
  r1.w = dot(r2.xyz, r2.xyz);
  r1.w = sqrt(r1.w);
  r2.x = cb2[4].w / r1.z;
  r2.x = -r2.x + 1.0;
  r1.w = r1.w * r2.x;
  r1.w = r1.w / cb1[10].w;
  r1.z = abs(r1.z) * r2.x;
  r1.z = r1.z / cb1[10].w;
  r1.zw = saturate(-r1.zw + float2(1.0, 1.0));
  r2.xy = -cb1[12].yz + cb1[12].xw;
  r1.w = r1.w + -cb1[12].y;
  r2.x = 1.0 / r2.x;
  r1.w = saturate(r1.w * r2.x);
  r2.x = r1.w * -2.0 + 3.0;
  r1.w = r1.w * r1.w;
  r1.w = -r2.x * r1.w + 1.0;
  r1.w = log2(r1.w);
  r1.w = r1.w * 0.330000013;
  r1.w = exp2(r1.w);
  r1.w = r1.w * r2.y + cb1[12].z;
  r2.x = -cb1[11].x + 1.0;
  r2.yz = r1.zz + -cb1[11].xw;
  r1.z = 1.0 / r2.x;
  r1.z = saturate(r1.z * r2.y);
  r2.x = r1.z * -2.0 + 3.0;
  r1.z = r1.z * r1.z;
  r1.z = r1.z * r2.x;
  r2.x = -cb1[11].w + cb1[11].z;
  r2.x = 1.0 / r2.x;
  r2.x = saturate(r2.x * r2.z);
  r2.y = r2.x * -2.0 + 3.0;
  r2.x = r2.x * r2.x;
  r2.x = -r2.y * r2.x + 1.0;
  r2.x = r2.x * cb1[11].y;
  r2.yz = t4.Sample(s4, v4.xy).xy;
  r3.xy = r2.yz + r2.yz;
  r2.yz = r2.yz * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r2.y = dot(r2.yz, r2.yz);
  r2.y = min(r2.y, 1.0);
  r2.y = -r2.y + 1.0;
  r3.z = sqrt(r2.y);
  r2.yzw = r3.xyz + float3(-1.0, -1.0, -1.0);
  r2.yzw = cb1[9].xxx * r2.yzw + float3(0.0, 0.0, 1.0);
  r3.xy = t5.Sample(s5, v4.zw).xy;
  r3.xy = r3.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r3.w = dot(r3.xy, r3.xy);
  r3.w = min(r3.w, 1.0);
  r3.w = -r3.w + 1.0;
  r3.z = sqrt(r3.w);
  r4.xy = t6.Sample(s6, v5.xy).xy;
  r4.xy = r4.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r3.w = dot(r4.xy, r4.xy);
  r3.w = min(r3.w, 1.0);
  r3.w = -r3.w + 1.0;
  r4.z = sqrt(r3.w);
  r3.xyz = r3.xyz * cb1[9].yyy;
  r4.xyz = r4.xyz * cb1[9].zzz;
  r2.yzw = r3.xyz * r0.www + r2.yzw;
  r2.yzw = r4.xyz * r0.www + r2.yzw;
  r3.x = dot(r2.yzw, r2.yzw);
  r3.x = rsqrt(r3.x);
  r3.yz = t2.Sample(s2, v6.xy).zw;
  r3.yz = r3.yz + float2(-0.5, -0.5);
  r4.xy = r3.yz * cb1[9].ww;
  r4.z = 0.0399999991;
  r3.y = dot(r4.xyz, r4.xyz);
  r3.y = rsqrt(r3.y);
  r3.yzw = r3.yyy * r4.xyz;
  r2.yzw = r2.yzw * r3.xxx + -r3.yzw;
  r2.yzw = r3.www * r2.yzw + r3.yzw;
  r2.yzw = r2.yzw + float3(-0.0, -0.0, -1.0);
  r2.xyz = r2.xxx * r2.yzw + float3(0.0, 0.0, 1.0);
  r2.w = dot(r2.xyz, r2.xyz);
  r2.w = rsqrt(r2.w);
  r2.xyz = r2.www * r2.xyz;
  // >>> WaterPhysics
  float2 wpWorldXY = v1.xy + cb12[35].xy;  // camera-relative position + camera position
  r2.xyz = WP_PerturbNormal(r2.xyz, wpWorldXY);
  wpN = r2.xyz; wpXY = wpWorldXY; wpHaveN = true; wpV = normalize(-v1.xyz);
  // <<< WaterPhysics
  r3.x = saturate(dot(-r0.xyz, r2.xyz));
  r3.x = -r3.x + 1.0;
  r3.y = -cb1[13].z + 1.0;
  r3.z = r3.x * r3.x;
  r3.z = r3.z * r3.z;
  r3.x = r3.z * r3.x;
  r3.x = r3.y * r3.x + cb1[13].z;
  r0.x = dot(r0.xyz, r2.xyz);
  r0.x = r0.x + r0.x;
  r0.x = r2.z * -r0.x + r0.z;
  r0.y = saturate(r0.x + 0.75);
  r3.yzw = -cb1[3].xyz + cb1[4].xyz;
  r3.yzw = r0.yyy * r3.yzw + cb1[3].xyz;
  r0.x = saturate(r0.x * 1.89999998 + 0.349999994);
  r4.xyz = -r3.yzw + cb1[5].xyz;
  r0.xyz = r0.xxx * r4.xyz + r3.yzw;
  r3.yz = min(r1.xy, cb0[1].xy);
  r4.xyzw = t9.SampleLevel(s9, r3.yz, 0.0).xyzw;
  r5.xyzw = t10.SampleLevel(s10, r3.yz, 0.0).xyzw;
  r5.xyzw = -r4.xyzw + r5.xyzw;
  r4.xyzw = cb0[7].xxxx * r5.xyzw + r4.xyzw;
  r3.yzw = -r0.xyz + r4.xyz;
  r0.xyz = r4.www * r3.yzw + r0.xyz;
  r3.yzw = r0.xyz + -cb1[2].xyz;
  r3.yzw = cb1[2].www * r3.yzw + cb1[2].xyz;
  float4 ri153 = 0;
  t11.GetDimensions(0x00000000u, ri153.x, ri153.y, ri153.w);
  r4.xy = ri153.xy;
  r4.z = r2.z * 0.0625;
  r4.zw = r2.xy * r4.zz;
  // >>> WaterPhysics
  float2 wpRefXY = v1.xy + cb12[35].xy;
  r4.zw += WP_RefractionOffset(wpRefXY, length(v1.xyz));  // waves bend what is seen through the water
  // <<< WaterPhysics
  r4.z = v0.x * cb0[0].x + -r4.z;
  r4.x = r4.x * r4.z;
  r5.x = asfloat((int)r4.x);
  r4.x = v0.y * cb0[0].y + r4.w;
  r4.x = r4.y * r4.x;
  r5.y = asfloat((int)r4.x);
  r4.xyz = t1.Sample(s1, r1.xy).xyz;
  r5.zw = float2(0.0, 0.0);
  r6.xyz = t1.Load(int3(asint(r5.xy), asint(r5.w))).xyz;
  r1.x = t11.Load(int3(asint(r5.xy), asint(r5.w))).w;
  r1.xy = r1.xx * float2(255.0, 255.0) + float2(-2.0, -3.0);
  r1.xy = asfloat(-(int2)(abs(r1.xy) < float2(0.25, 0.25)));
  r1.x = asfloat(asuint(r1.y) | asuint(r1.x));
  r4.xyz = (asuint(r1.xxx) != 0) ? r6.xyz : r4.xyz;
  r5.xyz = cb1[6].xyz + -cb1[7].xyz;
  r5.xyz = r4.xyz * r5.xyz + cb1[7].xyz;
  r1.x = -r1.w + 1.0;
  r5.xyz = -r4.xyz + r5.xyz;
  r1.xyw = r1.xxx * r5.xyz;
  r1.xyw = cb1[6].www * r1.xyw + r4.xyz;
  r4.xyz = v7.xyz;
  r4.w = 1.0;
  r4.x = dot(cb12[14].xyzw, r4.xyzw);
  r4.x = r4.x + cb12[35].z;
  r4.y = dot(v7.xyz, v7.xyz);
  r4.y = sqrt(r4.y);
  r4.y = r4.y * cb12[41].x + -cb12[41].z;
  r4.z = saturate(r4.y);
  r4.xw = saturate(r4.xx * cb12[46].xy + -cb12[46].zw);
  r4.w = -r4.x + r4.w;
  r4.x = r4.z * r4.w + r4.x;
  r4.w = asfloat(-(int)(0.75 < r4.y));
  r5.x = r4.z + -0.75;
  r5.x = r5.x * 4.0;
  r5.y = -cb12[43].w + 1.0;
  r5.x = r5.x * r5.y + cb12[43].w;
  r5.x = min(r5.x, 1.0);
  r4.w = (asuint(r4.w) != 0) ? r5.x : cb12[43].w;
  r4.y = asfloat(-(int)(r4.y < 0.0149999997));
  r5.x = r4.z * 66.6666718;
  r4.y = (asuint(r4.y) != 0) ? r5.x : 1.0;
  r4.z = log2(r4.z);
  r4.z = r4.z * cb12[42].w;
  r4.z = exp2(r4.z);
  r4.z = min(r4.w, r4.z);
  r4.w = -r4.x + 1.0;
  r4.w = r4.x * cb12[44].w + r4.w;
  r5.xyz = -cb12[42].xyz + cb12[44].xyz;
  r5.xyz = r4.zzz * r5.xyz + cb12[42].xyz;
  r7.xyz = -cb12[43].xyz + cb12[45].xyz;
  r7.xyz = r4.zzz * r7.xyz + cb12[43].xyz;
  r7.xyz = -r5.xyz + r7.xyz;
  r5.xyz = r4.xxx * r7.xyz + r5.xyz;
  r4.x = r4.w * r4.z;
  r4.x = r4.y * r4.x;
  r4.y = dot(-v7.xyz, -v7.xyz);
  r4.y = rsqrt(r4.y);
  r4.yzw = r4.yyy * -v7.xyz;
  r5.w = dot(-r4.yzw, cb0[2].xyz);
  r5.w = max(r5.w, 0.0);
  r5.w = log2(r5.w);
  r5.w = r5.w * cb0[3].w;
  r5.w = exp2(r5.w);
  r5.w = r5.w * cb0[2].w;
  r7.xyz = -r5.xyz + cb0[3].xyz;
  r5.xyz = r5.www * r7.xyz + r5.xyz;
  r7.xyz = cb0[2].www * cb0[3].xyz;
  r5.w = saturate(dot(r2.xyz, float3(-0.0989999995, -0.0989999995, 0.99000001)));
  r5.w = log2(r5.w);
  r5.w = r5.w * cb1[0].w;
  r5.w = exp2(r5.w);
  r8.xyz = r7.xyz * r5.www;
  r8.xyz = r8.xyz * cb1[10].zzz;
  r2.w = 1.0;
  r9.x = dot(cb12[0].xyzw, r2.xyzw);
  r9.y = dot(cb12[1].xyzw, r2.xyzw);
  r9.z = dot(cb12[2].xyzw, r2.xyzw);
  r2.x = dot(-r4.yzw, r9.xyz);
  r2.x = r2.x + r2.x;
  r2.xyz = r9.xyz * -r2.xxx + -r4.yzw;
  r2.x = saturate(dot(r2.xyz, cb0[2].xyz));
  r2.x = log2(r2.x);
  r2.x = r2.x * cb1[8].x;
  r2.x = exp2(r2.x);
  r2.xyz = r7.xyz * r2.xxx;
  // >>> WaterPhysics physical sun highlight
  r2.xyz = WP_SunSpecular(r2.xyz * cb1[1].www + r8.xyz, normalize(-v7.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);
  // >>> WaterPhysics physical Fresnel
  r2.w = WP_Fresnel(r3.x * cb1[8].y);
  r0.xyz = r0.xyz + -r1.xyw;
  r0.xyz = r2.www * r0.xyz + r1.xyw;
  r0.xyz = -r3.yzw + r0.xyz;
  r0.xyz = r0.www * r0.xyz + r3.yzw;
  r0.xyz = r2.xyz + r0.xyz;
  r1.xyw = -r0.xyz + r6.xyz;
  r0.xyz = r1.zzz * r1.xyw + r0.xyz;
  r1.xyz = -r0.xyz + r5.xyz;
  o0.xyz = r4.xxx * r1.xyz + r0.xyz;
  // >>> WaterPhysics
  o0.xyz = WP_Caustics(o0.xyz, v1.xyz, cb0[3].rgb * max(cb0[2].w, 0.0));  // light patterns on the bottom
  o0.xyz = WP_DepthColor(o0.xyz, length(v1.xyz));  // shallow/deep tint by water thickness
  o0.xyz += WP_SunEffects(normalize(-v7.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // glitter + light through waves
  o0.xyz = WP_Foam(o0.xyz, normalize(-v7.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // white water
  // <<< WaterPhysics
  o0.w = 0.0;
  out_o0 = o0;
  return;
}
