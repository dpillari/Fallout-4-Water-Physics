// Auto-generated from captured water PS (Shaders011.fxp) by WaterPhysics tools.
// Instruction-for-instruction translation; WaterPhysics code marked with >>> WaterPhysics.
#include "../WaterInject.hlsli"

cbuffer CB0 : register(b0) { float4 cb0[8]; }
cbuffer CB1 : register(b1) { float4 cb1[14]; }
cbuffer CB2 : register(b2) { float4 cb2[5]; }
cbuffer CB5 : register(b5) { float4 cb5[41]; }
cbuffer CB6 : register(b6) { float4 cb6[49]; }
cbuffer CB7 : register(b7) { float4 cb7[3]; }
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
TextureCube<float4> t30 : register(t30);
TextureCube<float4> t31 : register(t31);
TextureCube<float4> t32 : register(t32);
Texture2D<float4> t76 : register(t76);
Texture2D<float4> t77 : register(t77);
SamplerState s1 : register(s1);
SamplerState s2 : register(s2);
SamplerState s3 : register(s3);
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
  float4 r0 = 0, r1 = 0, r2 = 0, r3 = 0, r4 = 0, r5 = 0, r6 = 0, r7 = 0, r8 = 0, r9 = 0, r10 = 0, r11 = 0, r12 = 0, r13 = 0, r14 = 0;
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
  r2.yz = t4.SampleBias(s4, v4.xy, cb5[36].w).xy;
  r3.xy = r2.yz + r2.yz;
  r2.yz = r2.yz * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r2.y = dot(r2.yz, r2.yz);
  r2.y = min(r2.y, 1.0);
  r2.y = -r2.y + 1.0;
  r3.z = sqrt(r2.y);
  r2.yzw = r3.xyz + float3(-1.0, -1.0, -1.0);
  r2.yzw = cb1[9].xxx * r2.yzw + float3(0.0, 0.0, 1.0);
  r3.xy = t5.SampleBias(s5, v4.zw, cb5[36].w).xy;
  r3.xy = r3.xy * float2(2.0, 2.0) + float2(-1.0, -1.0);
  r3.w = dot(r3.xy, r3.xy);
  r3.w = min(r3.w, 1.0);
  r3.w = -r3.w + 1.0;
  r3.z = sqrt(r3.w);
  r4.xy = t6.SampleBias(s6, v5.xy, cb5[36].w).xy;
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
  float2 wpWorldXY = v1.xy + cb12[35].xy;  // camera-relative position + PosAdjust
  r2.xyz = WP_PerturbNormal(r2.xyz, wpWorldXY);
  wpN = r2.xyz; wpXY = wpWorldXY; wpHaveN = true; wpV = normalize(-v1.xyz);
  // <<< WaterPhysics
  r3.x = saturate(dot(-r0.xyz, r2.xyz));
  r3.x = -r3.x + 1.0;
  r3.y = cb1[8].y * cb1[13].z;
  r3.y = (asuint(cb7[2].x) != 0) ? r3.y : cb1[13].z;
  r3.z = -r3.y + 1.0;
  r3.w = r3.x * r3.x;
  r3.w = r3.w * r3.w;
  r3.x = r3.w * r3.x;
  r3.x = r3.z * r3.x + r3.y;
  r3.y = dot(r0.xyz, r2.xyz);
  r3.y = r3.y + r3.y;
  r3.yzw = r2.xyz * -r3.yyy + r0.xyz;
  r4.x = saturate(r3.w + 0.75);
  r4.yzw = -cb1[3].xyz + cb1[4].xyz;
  r4.xyz = r4.xxx * r4.yzw + cb1[3].xyz;
  r4.w = saturate(r3.w * 1.89999998 + 0.349999994);
  r5.xyz = -r4.xyz + cb1[5].xyz;
  r4.xyz = r4.www * r5.xyz + r4.xyz;
  uint4 ri146 = 0;
  t30.GetDimensions(0x00000000u, ri146.x, ri146.y, ri146.w);
  r4.w = asfloat(ri146.x);
  uint4 ri149 = 0;
  t31.GetDimensions(0x00000000u, ri149.x, ri149.y, ri149.w);
  r5.x = asfloat(ri149.x);
  r5.y = asfloat(-(int)(asint(cb7[2].x) != 0));
  r4.w = asfloat(-(int)(asint(r4.w) != 0));
  r4.w = asfloat(asuint(r4.w) & asuint(r5.y));
  r5.x = asfloat(-(int)(asint(r5.x) != 0));
  r4.w = asfloat(asuint(r4.w) & asuint(r5.x));
  if (asuint(r4.w) != 0) {
    uint4 ri158 = 0;
    t32.GetDimensions(0x00000000u, ri158.x, ri158.y, ri158.w);
    r4.w = asfloat(ri158.x);
    if (asuint(r4.w) != 0) {
      r4.xyz = t32.SampleLevel(s3, r3.yzw, 0.0).xyz;
    }
    if (asuint(cb5[35].w) != 0) {
      r6.xyz = t31.SampleLevel(s3, r3.yzw, 0.0).xyz;
    } else {
      r6.xyz = t30.SampleLevel(s3, r3.yzw, 0.0).xyz;
    }
    r4.w = saturate(v1.w * 0.0009765625);
    r5.x = asfloat(asuint(cb5[35].w) | asuint(cb5[36].z));
    r6.w = (asuint(r5.x) != 0) ? 0.0 : r4.w;
    r4.w = asfloat(-(int)(asint(cb7[0].x) == 6));
    if (asuint(r4.w) != 0) {
      r4.w = asfloat(-(int)(asint(cb7[0].y) == 1));
      r5.x = dot(r3.yzw, r3.yzw);
      r5.x = rsqrt(r5.x);
      r5.xzw = r3.yzw * r5.xxx;
      r7.xyz = r5.xzw * r5.xzw;
      r5.xzw = asfloat(-(int3)(r5.xzw >= float3(0.0, 0.0, 0.0)));
      r8.xyzw = (asuint(r5.xxzz) != 0) ? float4(1.0, 0.0, 0.0, 1.0) : float4(0.0, 1.0, 1.0, 0.0);
      r8.xyzw = r7.xxyy * r8.xyzw;
      r7.xyw = r8.zwz + r8.xyy;
      r5.x = asfloat(asuint(r5.w) & 0x3f800000u);
      r5.xzw = r7.zzz * r5.xxx + r7.xyw;
      r7.xyz = asfloat(asuint(r4.www) & asuint(r5.xzw));
      if (asuint(r4.w) == 0) {
        r4.w = asfloat(-(int)(asint(cb7[0].y) == 2));
        if (asuint(r4.w) != 0) {
          r7.xyz = t30.SampleLevel(s3, r3.yzw, 0.0).xyz;
          r5.x = asfloat(0xffffffffu);
        } else {
          r5.x = 0.0;
        }
        r4.w = asfloat(asuint(r4.w) & asuint(r5.x));
      } else {
        r4.w = asfloat(0xffffffffu);
      }
    } else {
      r7.xyz = float3(0.0, 0.0, 0.0);
      r4.w = 0.0;
    }
    r7.w = 0.0;
    r6.xyzw = (asuint(r4.wwww) != 0) ? r7.xyzw : r6.xyzw;
    r5.xzw = r4.xyz + -r6.xyz;
    r4.xyz = r6.www * r5.xzw + r6.xyz;
  }
  if (asuint(cb7[2].x) != 0) {
    r4.w = dot(r0.xyz, r3.yzw);
    r4.w = r4.w * 0.5 + 0.5;
    r0.xyz = r0.zzz * float3(-0.0, -0.0, -2.0) + r0.xyz;
    r0.x = dot(r0.xyz, r3.yzw);
    r0.x = r0.x * 0.5 + 0.5;
    r0.x = min(r4.w, r0.x);
    r0.x = sqrt(r0.x);
    r0.yz = r2.xy * float2(0.0500000007, 0.0500000007) + r1.xy;
    r0.yz = min(r0.yz, cb0[1].xy);
    r6.xyzw = t10.SampleLevel(s10, r0.yz, 0.0).xyzw;
    r7.xyzw = t9.SampleLevel(s9, r0.yz, 0.0).xyzw;
    r0.y = r0.x * 0.699999988;
    r7.xyzw = -r6.xyzw + r7.xyzw;
    r6.xyzw = r0.yyyy * r7.xyzw + r6.xyzw;
    r0.y = r0.w * r6.w;
    r0.x = saturate(r0.x * r0.y);
    r3.yzw = max(r6.xyz, float3(0.0, 0.0, 0.0));
    r3.yzw = -r4.xyz + r3.yzw;
    r0.xyz = r0.xxx * r3.yzw + r4.xyz;
  }
  if (asuint(r5.y) == 0) {
    r3.yz = min(r1.xy, cb0[1].xy);
    r5.xyzw = t9.SampleLevel(s9, r3.yz, 0.0).xyzw;
    r6.xyzw = t10.SampleLevel(s10, r3.yz, 0.0).xyzw;
    r6.xyzw = -r5.xyzw + r6.xyzw;
    r5.xyzw = cb0[7].xxxx * r6.xyzw + r5.xyzw;
    r3.yzw = -r4.xyz + r5.xyz;
    r0.xyz = r5.www * r3.yzw + r4.xyz;
  }
  r3.yzw = r0.xyz + -cb1[2].xyz;
  r3.yzw = cb1[2].www * r3.yzw + cb1[2].xyz;
  float4 ri239 = 0;
  t11.GetDimensions(0x00000000u, ri239.x, ri239.y, ri239.w);
  r4.xy = ri239.xy;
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
  r5.xyz = v7.xyz;
  r5.w = 1.0;
  r4.w = dot(cb12[14].xyzw, r5.xyzw);
  r4.w = r4.w + cb12[35].z;
  r5.x = dot(v7.xyz, v7.xyz);
  r5.x = sqrt(r5.x);
  r5.x = r5.x * cb12[41].x + -cb12[41].z;
  r5.y = saturate(r5.x);
  r5.zw = saturate(r4.ww * cb12[46].xy + -cb12[46].zw);
  r4.w = -r5.z + r5.w;
  r4.w = r5.y * r4.w + r5.z;
  r5.z = asfloat(-(int)(0.75 < r5.x));
  r5.w = r5.y + -0.75;
  r5.w = r5.w * 4.0;
  r6.x = -cb12[43].w + 1.0;
  r5.w = r5.w * r6.x + cb12[43].w;
  r5.w = min(r5.w, 1.0);
  r5.z = (asuint(r5.z) != 0) ? r5.w : cb12[43].w;
  r5.x = asfloat(-(int)(r5.x < 0.0149999997));
  r5.w = r5.y * 66.6666718;
  r5.x = (asuint(r5.x) != 0) ? r5.w : 1.0;
  r5.y = log2(r5.y);
  r5.y = r5.y * cb12[42].w;
  r5.y = exp2(r5.y);
  r5.y = min(r5.z, r5.y);
  r5.z = -r4.w + 1.0;
  r5.z = r4.w * cb12[44].w + r5.z;
  r6.xyz = -cb12[42].xyz + cb12[44].xyz;
  r6.xyz = r5.yyy * r6.xyz + cb12[42].xyz;
  r7.xyz = -cb12[43].xyz + cb12[45].xyz;
  r7.xyz = r5.yyy * r7.xyz + cb12[43].xyz;
  r7.xyz = -r6.xyz + r7.xyz;
  r6.xyz = r4.www * r7.xyz + r6.xyz;
  r4.w = r5.z * r5.y;
  r4.w = r5.x * r4.w;
  if (asuint(cb6[43].x) == 0) {
    r5.xyz = r6.xyz;
  }
  if (asuint(cb6[43].x) != 0) {
    r5.w = asfloat(-(int)(cb6[45].x != 0.0));
    if (asuint(r5.w) != 0) {
      r5.w = asfloat(-(int)(asuint(cb6[45].y) >= 0x00000002u));
      if (asuint(r5.w) != 0) {
        r7.x = cb5[38].x * cb6[48].x;
        r7.y = cb5[39].x * cb6[48].x;
        r7.z = cb5[40].x * cb6[48].x;
        r7.xyz = r7.xyz * cb6[43].www;
        if (asuint(cb5[35].w) == 0) {
          r8.xyzw = t77.Load(int3(int2(0, 0), 0)).xyzw;
          r9.xyzw = t77.Load(int3(int2(1, 0), 0)).xyzw;
          r10.xyzw = t77.Load(int3(int2(2, 0), 0)).xyzw;
          r5.w = dot(r8.yzw, r8.yzw);
          r5.w = rsqrt(r5.w);
          r11.xyz = r5.www * r8.wyz;
          r12.xyzw = r8.wyzx * float4(-1.0, -1.0, 1.0, 0.886226952);
          r5.w = dot(r12.xyz, r11.xyz);
          r5.w = abs(r5.w) / r8.x;
          r6.w = r5.w * r5.w;
          r6.w = r6.w * 0.600000024;
          r5.w = r5.w * 0.0799999982 + r6.w;
          r5.w = r5.w * r8.x;
          r5.w = r5.w * -0.0788478926 + r12.w;
          r8.x = max(r5.w, 0.0);
          r5.w = dot(r9.yzw, r9.yzw);
          r5.w = rsqrt(r5.w);
          r11.xyz = r5.www * r9.wyz;
          r12.xyzw = r9.wyzx * float4(-1.0, -1.0, 1.0, 0.886226952);
          r5.w = dot(r12.xyz, r11.xyz);
          r5.w = abs(r5.w) / r9.x;
          r6.w = r5.w * r5.w;
          r6.w = r6.w * 0.600000024;
          r5.w = r5.w * 0.0799999982 + r6.w;
          r5.w = r5.w * r9.x;
          r5.w = r5.w * -0.0788478926 + r12.w;
          r8.y = max(r5.w, 0.0);
          r5.w = dot(r10.yzw, r10.yzw);
          r5.w = rsqrt(r5.w);
          r9.xyz = r5.www * r10.wyz;
          r11.xyzw = r10.wyzx * float4(-1.0, -1.0, 1.0, 0.886226952);
          r5.w = dot(r11.xyz, r9.xyz);
          r5.w = abs(r5.w) / r10.x;
          r6.w = r5.w * r5.w;
          r6.w = r6.w * 0.600000024;
          r5.w = r5.w * 0.0799999982 + r6.w;
          r5.w = r5.w * r10.x;
          r5.w = r5.w * -0.0788478926 + r11.w;
          r8.z = max(r5.w, 0.0);
          r9.xyz = r8.xyz * float3(0.318309873, 0.318309873, 0.318309873);
          r5.w = dot(r9.xyz, float3(0.212500006, 0.715399981, 0.0720999986));
          r8.xyz = r8.xyz * float3(0.318309873, 0.318309873, 0.318309873) + -r5.www;
          r8.xyz = cb6[44].www * r8.xyz + r5.www;
          r8.xyz = max(r8.xyz, float3(0.0, 0.0, 0.0));
          r8.xyz = r8.xyz * cb6[44].yyy;
        } else {
          r8.xyz = float3(0.0, 0.0, 0.0);
        }
        r7.xyz = r7.xyz * float3(0.282094806, 0.282094806, 0.282094806) + r8.xyz;
      } else {
        r8.x = cb5[38].x * cb6[48].x;
        r8.y = cb5[39].x * cb6[48].x;
        r8.z = cb5[40].x * cb6[48].x;
        r8.xyz = r8.xyz * float3(0.282094806, 0.282094806, 0.282094806);
        r9.xyzw = t76.Load(int3(int2(0, 0), 0)).xyzw;
        r10.xyzw = t76.Load(int3(int2(1, 0), 0)).xyzw;
        r11.xyzw = t76.Load(int3(int2(2, 0), 0)).xyzw;
        r5.w = dot(r9.yzw, r9.yzw);
        r5.w = rsqrt(r5.w);
        r12.xyz = r5.www * r9.wyz;
        r13.xyzw = r9.wyzx * float4(-1.0, -1.0, 1.0, 0.886226952);
        r5.w = dot(r13.xyz, r12.xyz);
        r5.w = abs(r5.w) / r9.x;
        r6.w = r5.w * r5.w;
        r6.w = r6.w * 0.600000024;
        r5.w = r5.w * 0.0799999982 + r6.w;
        r5.w = r5.w * r9.x;
        r5.w = r5.w * -0.0788478926 + r13.w;
        r9.x = max(r5.w, 0.0);
        r5.w = dot(r10.yzw, r10.yzw);
        r5.w = rsqrt(r5.w);
        r12.xyz = r5.www * r10.wyz;
        r13.xyzw = r10.wyzx * float4(-1.0, -1.0, 1.0, 0.886226952);
        r5.w = dot(r13.xyz, r12.xyz);
        r5.w = abs(r5.w) / r10.x;
        r6.w = r5.w * r5.w;
        r6.w = r6.w * 0.600000024;
        r5.w = r5.w * 0.0799999982 + r6.w;
        r5.w = r5.w * r10.x;
        r5.w = r5.w * -0.0788478926 + r13.w;
        r9.y = max(r5.w, 0.0);
        r5.w = dot(r11.yzw, r11.yzw);
        r5.w = rsqrt(r5.w);
        r10.xyz = r5.www * r11.wyz;
        r12.xyzw = r11.wyzx * float4(-1.0, -1.0, 1.0, 0.886226952);
        r5.w = dot(r12.xyz, r10.xyz);
        r5.w = abs(r5.w) / r11.x;
        r6.w = r5.w * r5.w;
        r6.w = r6.w * 0.600000024;
        r5.w = r5.w * 0.0799999982 + r6.w;
        r5.w = r5.w * r11.x;
        r5.w = r5.w * -0.0788478926 + r12.w;
        r9.z = max(r5.w, 0.0);
        r10.xyz = r9.xyz * float3(0.318309873, 0.318309873, 0.318309873);
        r5.w = asfloat(-(int)(asint(cb6[45].y) == 1));
        r11.xyz = max(r10.xyz, float3(0.00100000005, 0.00100000005, 0.00100000005));
        r11.xyz = r8.xyz / r11.xyz;
        r11.xyz = r11.xyz + float3(-1.0, -1.0, -1.0);
        r11.xyz = cb6[43].www * r11.xyz + float3(1.0, 1.0, 1.0);
        r6.w = dot(r8.xyz, float3(0.212500006, 0.715399981, 0.0720999986));
        r7.w = dot(r10.xyz, float3(0.212500006, 0.715399981, 0.0720999986));
        r8.x = asfloat(-(int)(0.00100000005 < r7.w));
        r6.w = r6.w / r7.w;
        r6.w = r6.w + -1.0;
        r6.w = cb6[43].w * r6.w + 1.0;
        r6.w = (asuint(r8.x) != 0) ? r6.w : 1.0;
        r8.xyz = (asuint(r5.www) != 0) ? r11.xyz : r6.www;
        r9.xyz = r9.xyz * float3(0.318309873, 0.318309873, 0.318309873) + -r7.www;
        r9.xyz = cb6[44].zzz * r9.xyz + r7.www;
        r9.xyz = max(r9.xyz, float3(0.0, 0.0, 0.0));
        r9.xyz = r9.xyz * cb6[44].xxx;
        if (asuint(cb5[35].w) == 0) {
          r10.xyzw = t77.Load(int3(int2(0, 0), 0)).xyzw;
          r11.xyzw = t77.Load(int3(int2(1, 0), 0)).xyzw;
          r12.xyzw = t77.Load(int3(int2(2, 0), 0)).xyzw;
          r5.w = dot(r10.yzw, r10.yzw);
          r5.w = rsqrt(r5.w);
          r13.xyz = r5.www * r10.wyz;
          r14.xyzw = r10.wyzx * float4(-1.0, -1.0, 1.0, 0.886226952);
          r5.w = dot(r14.xyz, r13.xyz);
          r5.w = abs(r5.w) / r10.x;
          r6.w = r5.w * r5.w;
          r6.w = r6.w * 0.600000024;
          r5.w = r5.w * 0.0799999982 + r6.w;
          r5.w = r5.w * r10.x;
          r5.w = r5.w * -0.0788478926 + r14.w;
          r10.x = max(r5.w, 0.0);
          r5.w = dot(r11.yzw, r11.yzw);
          r5.w = rsqrt(r5.w);
          r13.xyz = r5.www * r11.wyz;
          r14.xyzw = r11.wyzx * float4(-1.0, -1.0, 1.0, 0.886226952);
          r5.w = dot(r14.xyz, r13.xyz);
          r5.w = abs(r5.w) / r11.x;
          r6.w = r5.w * r5.w;
          r6.w = r6.w * 0.600000024;
          r5.w = r5.w * 0.0799999982 + r6.w;
          r5.w = r5.w * r11.x;
          r5.w = r5.w * -0.0788478926 + r14.w;
          r10.y = max(r5.w, 0.0);
          r5.w = dot(r12.yzw, r12.yzw);
          r5.w = rsqrt(r5.w);
          r11.xyz = r5.www * r12.wyz;
          r13.xyzw = r12.wyzx * float4(-1.0, -1.0, 1.0, 0.886226952);
          r5.w = dot(r13.xyz, r11.xyz);
          r5.w = abs(r5.w) / r12.x;
          r6.w = r5.w * r5.w;
          r6.w = r6.w * 0.600000024;
          r5.w = r5.w * 0.0799999982 + r6.w;
          r5.w = r5.w * r12.x;
          r5.w = r5.w * -0.0788478926 + r13.w;
          r10.z = max(r5.w, 0.0);
          r11.xyz = r10.xyz * float3(0.318309873, 0.318309873, 0.318309873);
          r5.w = dot(r11.xyz, float3(0.212500006, 0.715399981, 0.0720999986));
          r10.xyz = r10.xyz * float3(0.318309873, 0.318309873, 0.318309873) + -r5.www;
          r10.xyz = cb6[44].www * r10.xyz + r5.www;
          r10.xyz = max(r10.xyz, float3(0.0, 0.0, 0.0));
          r10.xyz = r10.xyz * cb6[44].yyy;
        } else {
          r10.xyz = float3(0.0, 0.0, 0.0);
        }
        r7.xyz = r9.xyz * r8.xyz + r10.xyz;
      }
      r5.w = dot(r6.xyz, float3(0.212500006, 0.715399981, 0.0720999986));
      r6.w = dot(r7.xyz, float3(0.212500006, 0.715399981, 0.0720999986));
      r7.w = asfloat(-(int)(0.0 < r6.w));
      r5.w = r5.w / r6.w;
      r8.xyz = r5.www * r7.xyz;
      r8.xyz = (asuint(r7.www) != 0) ? r8.xyz : r6.xyz;
      r7.xyz = (asuint(cb6[43].yyy) != 0) ? r8.xyz : r7.xyz;
      r7.xyz = -r6.xyz + r7.xyz;
      r5.xyz = cb6[45].xxx * r7.xyz + r6.xyz;
    } else {
      r5.xyz = r6.xyz;
    }
  }
  r5.w = dot(-v7.xyz, -v7.xyz);
  r5.w = rsqrt(r5.w);
  r6.xyz = r5.www * -v7.xyz;
  r5.w = dot(-r6.xyz, cb0[2].xyz);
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
  r2.x = dot(-r6.xyz, r9.xyz);
  r2.x = r2.x + r2.x;
  r2.xyz = r9.xyz * -r2.xxx + -r6.xyz;
  r2.x = saturate(dot(r2.xyz, cb0[2].xyz));
  r2.x = log2(r2.x);
  r2.x = r2.x * cb1[8].x;
  r2.x = exp2(r2.x);
  r2.xyz = r7.xyz * r2.xxx;
  // >>> WaterPhysics physical sun highlight
  r2.xyz = WP_SunSpecular(r2.xyz * cb1[1].www + r8.xyz, normalize(-v7.xyz), cb12[0], cb12[1], cb12[2], cb0[2], cb0[3]);
  // >>> WaterPhysics physical Fresnel
  r2.w = WP_Fresnel(r3.x * cb1[8].y);
  r2.w = (asuint(cb7[2].x) != 0) ? r3.x : r2.w;
  r0.xyz = r0.xyz + -r1.xyw;
  r0.xyz = r2.www * r0.xyz + r1.xyw;
  r0.xyz = -r3.yzw + r0.xyz;
  r0.xyz = r0.www * r0.xyz + r3.yzw;
  r0.xyz = r2.xyz + r0.xyz;
  r1.xyw = -r0.xyz + r4.xyz;
  r0.xyz = r1.zzz * r1.xyw + r0.xyz;
  r1.xyz = -r0.xyz + r5.xyz;
  o0.xyz = r4.www * r1.xyz + r0.xyz;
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
