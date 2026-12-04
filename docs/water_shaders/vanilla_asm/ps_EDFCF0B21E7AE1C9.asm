ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[28], immediateIndexed
dcl_constantbuffer CB0[1], immediateIndexed
dcl_constantbuffer CB1[14], immediateIndexed
dcl_constantbuffer CB2[5], immediateIndexed
dcl_sampler s7
dcl_resource_texture2d (float,float,float,float) t7
dcl_input_ps_siv linear noperspective v0.xy, position
dcl_input_ps linear v1.xyz
dcl_output o0
dcl_temps 7
  0: dp3 r0.x, v1.xyzx, v1.xyzx
  1: rsq r0.x, r0.x
  2: mul r0.xyz, r0.xxxx, v1.xyzx
  3: mul r1.xy, v0.xyxx, cb0[0].xyxx
  4: sample r0.w, r1.xyxx, t7.yzwx, s7
  5: ge r1.z, l(0.010000), r0.w
  6: if_nz r1.z
  7:   mul r2.z, r0.w, l(100.000000)
  8:   mov r3, cb12[24].xyzw
  9:   mov r4, cb12[25].xyzw
 10:   mov r5, cb12[26].xyzw
 11:   mov r6, cb12[27].xyzw
 12: else
 13:   mad r2.z, r0.w, l(1.010000), l(-0.010000)
 14:   mov r3, cb12[20].xyzw
 15:   mov r4, cb12[21].xyzw
 16:   mov r5, cb12[22].xyzw
 17:   mov r6, cb12[23].xyzw
 18: endif
 19: mul r1.x, r1.x, cb0[0].z
 20: mad r1.z, -r1.y, cb0[0].w, l(1.000000)
 21: mad r2.xy, r1.xzxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 22: mov r2.w, l(1.000000)
 23: dp4 r1.x, r3.xyzw, r2.xyzw
 24: dp4 r1.y, r4.xyzw, r2.xyzw
 25: dp4 r1.z, r5.xyzw, r2.xyzw
 26: dp4 r0.w, r6.xyzw, r2.xyzw
 27: div r1.xyz, r1.xyzx, r0.wwww
 28: dp3 r0.w, r1.xyzx, r1.xyzx
 29: sqrt r0.w, r0.w
 30: mul r0.xyz, r0.wwww, -r0.xyzx
 31: dp3 r0.w, r0.xyzx, cb2[4].xyzx
 32: dp3 r0.x, r0.xyzx, r0.xyzx
 33: sqrt r0.x, r0.x
 34: div r0.y, cb2[4].w, r0.w
 35: add r0.y, -r0.y, l(1.000000)
 36: mul r0.x, r0.x, r0.y
 37: div r0.x, r0.x, cb1[10].w
 38: mul r0.y, |r0.w|, r0.y
 39: div r0.y, r0.y, cb1[10].w
 40: add_sat r0.xy, -r0.xyxx, l(1.000000, 1.000000, 0.000000, 0.000000)
 41: add r0.zw, -cb1[12].yyyz, cb1[12].xxxw
 42: add r0.x, r0.x, -cb1[12].y
 43: div r0.z, l(1.000000, 1.000000, 1.000000, 1.000000), r0.z
 44: mul_sat r0.x, r0.z, r0.x
 45: mad r0.z, r0.x, l(-2.000000), l(3.000000)
 46: mul r0.x, r0.x, r0.x
 47: mad r0.x, -r0.z, r0.x, l(1.000000)
 48: log r0.x, r0.x
 49: mul r0.x, r0.x, l(0.330000)
 50: exp r0.x, r0.x
 51: mad o0.w, r0.x, r0.w, cb1[12].z
 52: add r0.x, -cb1[13].y, cb1[13].x
 53: add r0.y, r0.y, -cb1[13].y
 54: div r0.x, l(1.000000, 1.000000, 1.000000, 1.000000), r0.x
 55: mul_sat r0.x, r0.x, r0.y
 56: mad r0.y, r0.x, l(-2.000000), l(3.000000)
 57: mul r0.x, r0.x, r0.x
 58: mul r0.x, r0.x, r0.y
 59: add r0.yzw, cb1[0].xxyz, -cb1[1].xxyz
 60: mad o0.xyz, r0.xxxx, r0.yzwy, cb1[1].xyzx
 61: ret