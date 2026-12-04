ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB0[8], immediateIndexed
dcl_constantbuffer CB1[14], immediateIndexed
dcl_sampler s1
dcl_sampler s4
dcl_sampler s5
dcl_sampler s6
dcl_sampler s9
dcl_sampler s10
dcl_resource_texture2d (float,float,float,float) t1
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t5
dcl_resource_texture2d (float,float,float,float) t6
dcl_resource_texture2d (float,float,float,float) t9
dcl_resource_texture2d (float,float,float,float) t10
dcl_resource_texture2d (float,float,float,float) t11
dcl_input_ps_siv linear noperspective v0.xy, position
dcl_input_ps linear v1
dcl_input_ps linear v4
dcl_input_ps linear v5.xy
dcl_output o0
dcl_temps 5
  0: sample r0.xy, v4.xyxx, t4.xyzw, s4
  1: mad r0.zw, r0.xxxy, l(0.000000, 0.000000, 2.000000, 2.000000), l(0.000000, 0.000000, -1.000000, -1.000000)
  2: add r1.xy, r0.xyxx, r0.xyxx
  3: dp2 r0.x, r0.zwzz, r0.zwzz
  4: min r0.x, r0.x, l(1.000000)
  5: add r0.x, -r0.x, l(1.000000)
  6: sqrt r1.z, r0.x
  7: add r0.xyz, r1.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
  8: mad r0.xyz, cb1[9].xxxx, r0.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
  9: sample r1.xy, v4.zwzz, t5.xyzw, s5
 10: mad r1.xy, r1.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 11: dp2 r0.w, r1.xyxx, r1.xyxx
 12: min r0.w, r0.w, l(1.000000)
 13: add r0.w, -r0.w, l(1.000000)
 14: sqrt r1.z, r0.w
 15: mul r1.xyz, r1.xyzx, cb1[9].yyyy
 16: add r0.w, v1.w, l(-8192.000000)
 17: add r1.w, cb1[10].x, l(-8192.000000)
 18: div_sat r0.w, r0.w, r1.w
 19: mad r0.xyz, r1.xyzx, r0.wwww, r0.xyzx
 20: sample r1.xy, v5.xyxx, t6.xyzw, s6
 21: mad r1.xy, r1.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 22: dp2 r1.w, r1.xyxx, r1.xyxx
 23: min r1.w, r1.w, l(1.000000)
 24: add r1.w, -r1.w, l(1.000000)
 25: sqrt r1.z, r1.w
 26: mul r1.xyz, r1.xyzx, cb1[9].zzzz
 27: mad r0.xyz, r1.xyzx, r0.wwww, r0.xyzx
 28: dp3 r0.w, r0.xyzx, r0.xyzx
 29: rsq r0.w, r0.w
 30: mad r0.xyz, r0.xyzx, r0.wwww, l(-2147483648, -2147483648, -1.000000, 0.000000)
 31: mad r0.xyz, cb1[11].yyyy, r0.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 32: dp3 r0.w, r0.xyzx, r0.xyzx
 33: rsq r0.w, r0.w
 34: mul r0.xyz, r0.wwww, r0.xyzx
 35: mul r0.w, r0.z, l(0.062500)
 36: mul r1.xy, r0.xyxx, r0.wwww
 37: mad r0.w, v0.x, cb0[0].x, -r1.x
 38: mad r1.x, v0.y, cb0[0].y, r1.y
 39: resinfo r1.yz, l(0.000000), t11.zxyw
 40: mul r0.w, r0.w, r1.y
 41: mul r1.x, r1.z, r1.x
 42: ftoi r1.y, r1.x
 43: ftoi r1.x, r0.w
 44: mov r1.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 45: ld r0.w, r1.xyzw, t11.xyzw
 46: ld r1.xyz, r1.xyww, t1.xyzw
 47: mad r2.xy, r0.wwww, l(255.000000, 255.000000, 0.000000, 0.000000), l(-2.000000, -3.000000, 0.000000, 0.000000)
 48: lt r2.xy, |r2.xyxx|, l(0.250000, 0.250000, 0.000000, 0.000000)
 49: or r0.w, r2.y, r2.x
 50: mul r2.xy, v0.xyxx, cb0[0].xyxx
 51: sample r3.xyz, r2.xyxx, t1.xyzw, s1
 52: min r2.xy, r2.xyxx, cb0[1].xyxx
 53: movc r1.xyz, r0.wwww, r1.xyzx, r3.xyzx
 54: sample_l r3, r2.xyxx, t10.xyzw, s10, l(0.000000)
 55: sample_l r2, r2.xyxx, t9.xyzw, s9, l(0.000000)
 56: add r3, -r2.xyzw, r3.xyzw
 57: mad r2, cb0[7].xxxx, r3.xyzw, r2.xyzw
 58: dp3 r0.w, v1.xyzx, v1.xyzx
 59: rsq r0.w, r0.w
 60: mul r3.xyz, r0.wwww, v1.xyzx
 61: dp3 r0.w, r3.xyzx, r0.xyzx
 62: add r0.w, r0.w, r0.w
 63: mad r0.w, r0.z, -r0.w, r3.z
 64: dp3_sat r0.x, -r3.xyzx, -r0.xyzx
 65: add r0.x, -r0.x, l(1.000000)
 66: mad_sat r0.y, r0.w, l(1.900000), l(0.350000)
 67: add_sat r0.z, r0.w, l(0.750000)
 68: add r3.xyz, -cb1[3].xyzx, cb1[4].xyzx
 69: mad r3.xyz, r0.zzzz, r3.xyzx, cb1[3].xyzx
 70: add r4.xyz, -r3.xyzx, cb1[5].xyzx
 71: mad r0.yzw, r0.yyyy, r4.xxyz, r3.xxyz
 72: add r2.xyz, -r0.yzwy, r2.xyzx
 73: mad r0.yzw, r2.wwww, r2.xxyz, r0.yyzw
 74: add r0.yzw, r0.yyzw, -cb1[0].xxyz
 75: mad r0.yzw, r0.yyzw, l(0.000000, 0.500000, 0.500000, 0.500000), cb1[0].xxyz
 76: add r1.xyz, -r0.yzwy, r1.xyzx
 77: mul r1.w, r0.x, r0.x
 78: mul r1.w, r1.w, r1.w
 79: mul r0.x, r0.x, r1.w
 80: add r1.w, -cb1[13].z, l(1.000000)
 81: mad r0.x, r1.w, r0.x, cb1[13].z
 82: add r0.x, -r0.x, l(1.000000)
 83: mad o0.xyz, r0.xxxx, r1.xyzx, r0.yzwy
 84: mov o0.w, l(0.000000)
 85: ret