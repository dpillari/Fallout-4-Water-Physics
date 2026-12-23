// Auto-generated from Fallout 4 vanilla water PS (Shaders011.fxp) by WaterPhysics tools.
// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB0 : register(b0) { float4 cb0[8]; }
cbuffer CB1 : register(b1) { float4 cb1[14]; }
cbuffer CB12 : register(b12) { float4 cb12[47]; }
Texture2D<float4> t1 : register(t1);
Texture2D<float4> t4 : register(t4);
Texture2D<float4> t5 : register(t5);
Texture2D<float4> t6 : register(t6);
Texture2D<float4> t9 : register(t9);
Texture2D<float4> t10 : register(t10);
Texture2D<float4> t11 : register(t11);
SamplerState s1 : register(s1);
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
          float3 in_v6 : TEXCOORD5,
          out float4 out_o0 : SV_Target0)
{
  float4 v0 = 0; v0 = (in_v0);
  float4 v1 = 0; v1 = (in_v1);
  float4 v2 = 0; v2 = (in_v2);
  float4 v3 = 0; v3 = (in_v3);
  float4 v4 = 0; v4 = (in_v4);
  float4 v5 = 0; v5 = (in_v5);
  float4 v6 = 0; v6.xyz = (in_v6);
  float4 o0 = 0;
  float4 r0 = 0, r1 = 0, r2 = 0, r3 = 0, r4 = 0, r5 = 0, r6 = 0;
  r0.xy = t6.Sample(s6, v5.xy).xy;
  r0.xy = r0.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r0.w = dot(r0.xy, r0.xy);
  r0.w = min(r0.w, 1.0);
  r0.w = -r0.w + 1.0;
  r0.z = sqrt(r0.w);
  r0.xyz = r0.xyz * cb1[9].zzz;
  r1.xy = t4.Sample(s4, v4.xy).xy;
  r1.zw = r1.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r2.xy = r1.xy + r1.xy;
  r0.w = dot(r1.zw, r1.zw);
  r0.w = min(r0.w, 1.0);
  r0.w = -r0.w + 1.0;
  r2.z = sqrt(r0.w);
  r1.xyz = r2.xyz + float3(-1.0, -1.0, -1.0);
  r1.xyz = cb1[9].xxx * r1.xyz + float3(0.0, 0.0, 1.0);
  r2.xy = t5.Sample(s5, v4.zw).xy;
  r2.xy = r2.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r0.w = dot(r2.xy, r2.xy);
  r0.w = min(r0.w, 1.0);
  r0.w = -r0.w + 1.0;
  r2.z = sqrt(r0.w);
  r2.xyz = r2.xyz * cb1[9].yyy;
  r0.w = v1.w + -8192.0;
  r1.w = cb1[10].x + -8192.0;
  r0.w = saturate(r0.w / r1.w);
  r1.xyz = r2.xyz * r0.www + r1.xyz;
  r0.xyz = r0.xyz * r0.www + r1.xyz;
  r1.x = dot(r0.xyz, r0.xyz);
  r1.x = rsqrt(r1.x);
  r0.xyz = r0.xyz * r1.xxx + float3(-0.0, -0.0, -1.0);
  r1.x = r0.w + -1.0;
  r1.y = -cb1[8].z + 1.0;
  r1.x = saturate(-r1.x * r1.y + cb1[8].z);
  r1.y = -r1.x + 1.0;
  r1.x = r1.x + -cb1[12].y;
  r1.yz = r1.yy + -cb1[11].xw;
  r1.w = -cb1[11].w + cb1[11].z;
  r1.w = 1.0 / r1.w;
  r1.z = saturate(r1.w * r1.z);
  r1.w = r1.z * -2.0 + 3.0;
  r1.z = r1.z * r1.z;
  r1.z = -r1.w * r1.z + 1.0;
  r1.z = r1.z * cb1[11].y;
  r0.xyz = r1.zzz * r0.xyz + float3(0.0, 0.0, 1.0);
  r1.z = dot(r0.xyz, r0.xyz);
  r1.z = rsqrt(r1.z);
  r2.xyz = r0.xyz * r1.zzz;
  // >>> WaterPhysics
  float2 wpWorldXY = v1.xy + cb12[35].xy;  // camera-relative position + camera position
  r2.xyz = WP_PerturbNormal(r2.xyz, wpWorldXY);
  wpN = r2.xyz; wpXY = wpWorldXY; wpHaveN = true; wpV = normalize(-v1.xyz);
  // <<< WaterPhysics
  r0.x = r2.z * 0.0625;
  r0.xy = r2.xy * r0.xx;
  // >>> WaterPhysics
  float2 wpRefXY = v1.xy + cb12[35].xy;
  r0.xy += WP_RefractionOffset(wpRefXY, length(v1.xyz));  // waves bend what is seen through the water
  // <<< WaterPhysics
  r0.x = v0.x * cb0[0].x + -r0.x;
  r0.y = v0.y * cb0[0].y + r0.y;
  float4 ri70 = 0;
  t11.GetDimensions(0x00000000u, ri70.x, ri70.y, ri70.w);
  r1.zw = ri70.xy;
  r0.xy = r0.xy * r1.zw;
  r3.xy = asfloat((int2)r0.xy);
  r3.zw = float2(0.0, 0.0);
  r0.x = t11.Load(int3(asint(r3.xy), asint(r3.w))).w;
  r3.xyz = t1.Load(int3(asint(r3.xy), asint(r3.w))).xyz;
  r0.xy = r0.xx * float2(255.0, 255.0) + float2(-2.0, -3.0);
  r0.xy = asfloat(-(int2)(abs(r0.xy) < float2(0.25, 0.25)));
  r0.x = asfloat(asuint(r0.y) | asuint(r0.x));
  r0.yz = v0.xy * cb0[0].xy;
  r4.xyz = t1.Sample(s1, r0.yz).xyz;
  r0.yz = min(r0.yz, cb0[1].xy);
  r4.xyz = (asuint(r0.xxx) != 0) ? r3.xyz : r4.xyz;
  r5.xyz = cb1[6].xyz + -cb1[7].xyz;
  r5.xyz = r4.xyz * r5.xyz + cb1[7].xyz;
  r5.xyz = -r4.xyz + r5.xyz;
  r1.zw = -cb1[12].yz + cb1[12].xw;
  r0.x = 1.0 / r1.z;
  r0.x = saturate(r0.x * r1.x);
  r1.x = r0.x * -2.0 + 3.0;
  r0.x = r0.x * r0.x;
  r0.x = -r1.x * r0.x + 1.0;
  r0.x = log2(r0.x);
  r0.x = r0.x * 0.330000013;
  r0.x = exp2(r0.x);
  r0.x = r0.x * r1.w + cb1[12].z;
  r0.x = -r0.x + 1.0;
  r1.xzw = r5.xyz * r0.xxx;
  r1.xzw = cb1[6].www * r1.xzw + r4.xyz;
  r4.xyzw = t10.SampleLevel(s10, r0.yz, 0.0).xyzw;
  r5.xyzw = t9.SampleLevel(s9, r0.yz, 0.0).xyzw;
  r4.xyzw = r4.xyzw + -r5.xyzw;
  r4.xyzw = cb0[7].xxxx * r4.xyzw + r5.xyzw;
  r0.x = dot(v1.xyz, v1.xyz);
  r0.x = rsqrt(r0.x);
  r0.xyz = r0.xxx * v1.xyz;
  r3.w = dot(r0.xyz, r2.xyz);
  r3.w = r3.w + r3.w;
  r3.w = r2.z * -r3.w + r0.z;
  r0.x = saturate(dot(-r0.xyz, r2.xyz));
  r0.x = -r0.x + 1.0;
  r0.y = saturate(r3.w * 1.89999998 + 0.349999994);
  r0.z = saturate(r3.w + 0.75);
  r5.xyz = -cb1[3].xyz + cb1[4].xyz;
  r5.xyz = r0.zzz * r5.xyz + cb1[3].xyz;
  r6.xyz = -r5.xyz + cb1[5].xyz;
  r5.xyz = r0.yyy * r6.xyz + r5.xyz;
  r4.xyz = r4.xyz + -r5.xyz;
  r4.xyz = r4.www * r4.xyz + r5.xyz;
  r5.xyz = -r1.xzw + r4.xyz;
  r4.xyz = r4.xyz + -cb1[2].xyz;
  r4.xyz = cb1[2].www * r4.xyz + cb1[2].xyz;
  r0.y = r0.x * r0.x;
  r0.y = r0.y * r0.y;
  r0.x = r0.y * r0.x;
  r0.y = -cb1[13].z + 1.0;
  r0.x = r0.y * r0.x + cb1[13].z;
  // >>> WaterPhysics physical Fresnel
  r0.x = WP_Fresnel(r0.x * cb1[8].y);
  r0.xyz = r0.xxx * r5.xyz + r1.xzw;
  r0.xyz = -r4.xyz + r0.xyz;
  r0.xyz = r0.www * r0.xyz + r4.xyz;
  r2.w = 1.0;
  r4.x = dot(cb12[0].xyzw, r2.xyzw);
  r4.y = dot(cb12[1].xyzw, r2.xyzw);
  r4.z = dot(cb12[2].xyzw, r2.xyzw);
  r0.w = saturate(dot(r2.xyz, float3(-0.0989999995, -0.0989999995, 0.99000001)));
  r0.w = log2(r0.w);
  r0.w = r0.w * cb1[0].w;
  r0.w = exp2(r0.w);
  r1.x = dot(-v6.xyz, -v6.xyz);
  r1.x = rsqrt(r1.x);
  r1.xzw = r1.xxx * -v6.xyz;
  r2.x = dot(-r1.xzw, r4.xyz);
  r2.x = r2.x + r2.x;
  r2.xyz = r4.xyz * -r2.xxx + -r1.xzw;
  r1.x = dot(-r1.xzw, cb0[2].xyz);
  r1.x = max(r1.x, 0.0);
  r1.x = log2(r1.x);
  r1.x = r1.x * cb0[3].w;
  r1.x = exp2(r1.x);
  r1.x = r1.x * cb0[2].w;
  r1.z = saturate(dot(r2.xyz, cb0[2].xyz));
  r1.z = log2(r1.z);
  r1.z = r1.z * cb1[8].x;
  r1.z = exp2(r1.z);
  r2.xyz = cb0[2].www * cb0[3].xyz;
  r4.xyz = r1.zzz * r2.xyz;
  r2.xyz = r0.www * r2.xyz;
  r2.xyz = r2.xyz * cb1[10].zzz;
  // >>> WaterPhysics physical sun highlight
  r2.xyz = WP_SunSpecular(r4.xyz * cb1[1].www + r2.xyz, normalize(-v6.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);
  r0.xyz = r0.xyz + r2.xyz;
  r2.xyz = -r0.xyz + r3.xyz;
  r0.w = -cb1[11].x + 1.0;
  r0.w = 1.0 / r0.w;
  r0.w = saturate(r0.w * r1.y);
  r1.y = r0.w * -2.0 + 3.0;
  r0.w = r0.w * r0.w;
  r0.w = r0.w * r1.y;
  r0.xyz = r0.www * r2.xyz + r0.xyz;
  r0.w = dot(v6.xyz, v6.xyz);
  r0.w = sqrt(r0.w);
  r0.w = r0.w * cb12[41].x + -cb12[41].z;
  r1.y = asfloat(-(int)(0.75 < r0.w));
  r1.z = -cb12[43].w + 1.0;
  r1.w = saturate(r0.w);
  r0.w = asfloat(-(int)(r0.w < 0.0149999997));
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
  r4.xyz = v6.xyz;
  r4.w = 1.0;
  r1.z = dot(cb12[14].xyzw, r4.xyzw);
  r1.z = r1.z + cb12[35].z;
  r4.xy = saturate(r1.zz * cb12[46].xy + -cb12[46].zw);
  r1.z = -r4.x + r4.y;
  r1.z = r1.w * r1.z + r4.x;
  r1.w = r1.w * 66.6666718;
  r0.w = (asuint(r0.w) != 0) ? r1.w : 1.0;
  r2.xyz = r1.zzz * r2.xyz + r3.xyz;
  r3.xyz = -r2.xyz + cb0[3].xyz;
  r2.xyz = r1.xxx * r3.xyz + r2.xyz;
  r2.xyz = -r0.xyz + r2.xyz;
  r1.x = -r1.z + 1.0;
  r1.x = r1.z * cb12[44].w + r1.x;
  r1.x = r1.x * r1.y;
  r0.w = r0.w * r1.x;
  o0.xyz = r0.www * r2.xyz + r0.xyz;
  // >>> WaterPhysics
  o0.xyz = WP_Caustics(o0.xyz, v1.xyz, cb0[3].rgb * max(cb0[2].w, 0.0));  // light patterns on the bottom
  o0.xyz = WP_DepthColor(o0.xyz, length(v1.xyz));  // shallow/deep tint by water thickness
  o0.xyz += WP_SunEffects(normalize(-v6.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // glitter + light through waves
  o0.xyz = WP_Foam(o0.xyz, normalize(-v6.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);  // white water
  // <<< WaterPhysics
  o0.w = 0.0;
  out_o0 = o0;
  return;
}
