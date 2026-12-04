ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[8], immediateIndexed
dcl_constantbuffer CB0[8], immediateIndexed
dcl_constantbuffer CB1[12], immediateIndexed
dcl_sampler s4
dcl_sampler s5
dcl_sampler s6
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t5
dcl_resource_texture2d (float,float,float,float) t6
dcl_resource_texture2d (float,float,float,float) t11
dcl_input_ps linear v1.w
dcl_input_ps linear v3
dcl_input_ps linear v4.xy
dcl_input_ps linear v5.xyz
dcl_output o0.xyz
dcl_output o1
dcl_temps 4
  0: mov r0.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
  1: resinfo r1.xy, l(0.000000), t11.xyzw
  2: mul r1.xy, r1.xyxx, cb0[0].xyxx
  3: round_ni r1.xy, r1.xyxx
  4: ftou r0.xy, r1.xyxx
  5: ld r0.x, r0.xyzw, t11.wxyz
  6: mad r0.x, r0.x, l(255.000000), l(-3.000000)
  7: lt r0.x, |r0.x|, l(0.250000)
  8: add r2, r1.xyxy, l(0.000000, 1.000000, 1.000000, 0.000000)
  9: add r0.yz, r1.xxyx, l(0.000000, 1.000000, 1.000000, 0.000000)
 10: ftou r1.xy, r0.yzyy
 11: ftou r2, r2.zwxy
 12: mov r3.xy, r2.zwzz
 13: mov r3.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 14: ld r0.y, r3.xyzw, t11.xwyz
 15: mad r0.y, r0.y, l(255.000000), l(-3.000000)
 16: lt r0.y, |r0.y|, l(0.250000)
 17: and r0.x, r0.y, r0.x
 18: mov r2.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 19: ld r0.y, r2.xyzw, t11.xwyz
 20: mad r0.y, r0.y, l(255.000000), l(-3.000000)
 21: lt r0.y, |r0.y|, l(0.250000)
 22: and r0.x, r0.y, r0.x
 23: mov r1.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 24: ld r0.y, r1.xyzw, t11.xwyz
 25: mad r0.y, r0.y, l(255.000000), l(-3.000000)
 26: lt r0.y, |r0.y|, l(0.250000)
 27: and r0.x, r0.y, r0.x
 28: discard_nz r0.x
 29: sample r0.xy, v3.xyxx, t4.xyzw, s4
 30: mad r0.zw, r0.xxxy, l(0.000000, 0.000000, 2.000000, 2.000000), l(0.000000, 0.000000, -1.000000, -1.000000)
 31: add r1.xy, r0.xyxx, r0.xyxx
 32: dp2 r0.x, r0.zwzz, r0.zwzz
 33: min r0.x, r0.x, l(1.000000)
 34: add r0.x, -r0.x, l(1.000000)
 35: sqrt r1.z, r0.x
 36: add r0.xyz, r1.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
 37: mad r0.xyz, cb1[9].xxxx, r0.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 38: sample r1.xy, v3.zwzz, t5.xyzw, s5
 39: mad r1.xy, r1.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 40: dp2 r0.w, r1.xyxx, r1.xyxx
 41: min r0.w, r0.w, l(1.000000)
 42: add r0.w, -r0.w, l(1.000000)
 43: sqrt r1.z, r0.w
 44: mul r1.xyz, r1.xyzx, cb1[9].yyyy
 45: add r0.w, v1.w, l(-8192.000000)
 46: add r1.w, cb1[10].x, l(-8192.000000)
 47: div_sat r0.w, r0.w, r1.w
 48: mad r0.xyz, r1.xyzx, r0.wwww, r0.xyzx
 49: sample r1.xy, v4.xyxx, t6.xyzw, s6
 50: mad r1.xy, r1.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 51: dp2 r1.w, r1.xyxx, r1.xyxx
 52: min r1.w, r1.w, l(1.000000)
 53: add r1.w, -r1.w, l(1.000000)
 54: sqrt r1.z, r1.w
 55: mul r1.xyz, r1.xyzx, cb1[9].zzzz
 56: mad r0.xyz, r1.xyzx, r0.wwww, r0.xyzx
 57: dp3 r0.w, r0.xyzx, r0.xyzx
 58: rsq r0.w, r0.w
 59: mad r0.xyz, r0.xyzx, r0.wwww, l(-2147483648, -2147483648, -1.000000, 0.000000)
 60: mul r0.w, cb1[11].y, l(0.500000)
 61: mad r0.xyz, r0.wwww, r0.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 62: dp3 r0.w, r0.xyzx, r0.xyzx
 63: rsq r0.w, r0.w
 64: mul r0.xyz, r0.wwww, r0.xyzx
 65: mov r0.w, l(1.000000)
 66: dp4 r1.x, cb12[0].xyzw, r0.xyzw
 67: dp4 r1.y, cb12[1].xyzw, r0.xyzw
 68: dp4 r1.z, cb12[2].xyzw, r0.xyzw
 69: dp3 r0.x, -v5.xyzx, -v5.xyzx
 70: rsq r0.x, r0.x
 71: mul r0.xyz, r0.xxxx, -v5.xyzx
 72: dp3 r0.w, -r0.xyzx, r1.xyzx
 73: add r0.w, r0.w, r0.w
 74: mad r0.xyz, r1.xyzx, -r0.wwww, -r0.xyzx
 75: mad r1.xyz, r0.xyzx, l(1000.000000, 1000.000000, 1000.000000, 0.000000), v5.xyzx
 76: lt r0.x, cb0[7].y, r0.z
 77: mov r1.w, l(1.000000)
 78: dp4 r2.x, cb12[4].xyzw, r1.xyzw
 79: dp4 r2.y, cb12[5].xyzw, r1.xyzw
 80: dp4 r2.z, cb12[6].xyzw, r1.xyzw
 81: dp4 r0.y, cb12[7].xyzw, r1.xyzw
 82: div r0.yzw, r2.xxyz, r0.yyyy
 83: mad r1.xyz, r0.yzwy, l(0.500000, -0.500000, 1.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
 84: mov r2.xyz, v5.xyzx
 85: mov r2.w, l(1.000000)
 86: dp4 r3.x, cb12[4].xyzw, r2.xyzw
 87: dp4 r3.y, cb12[5].xyzw, r2.xyzw
 88: dp4 r3.z, cb12[6].xyzw, r2.xyzw
 89: dp4 r1.w, cb12[7].xyzw, r2.xyzw
 90: div r2.xyz, r3.xyzx, r1.wwww
 91: mad r2.xyz, r2.xyzx, l(0.500000, -0.500000, 1.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
 92: add r1.xyz, r1.xyzx, -r2.xyzx
 93: div r1.z, l(1.000000, 1.000000, 1.000000, 1.000000), r1.z
 94: mul r1.xy, r1.zzzz, r1.xyxx
 95: mad r0.yz, r0.yyzy, l(0.000000, 0.500000, -0.500000, 0.000000), l(0.000000, 0.500000, 0.500000, 0.000000)
 96: mad r1.xy, -r0.wwww, r1.xyxx, r0.yzyy
 97: mov r1.z, v5.z
 98: and r0.xyz, r0.xxxx, r1.xyzx
 99: mov o0.xyz, r0.xyzx
100: mov o1, r0.zzzz
101: ret