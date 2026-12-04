ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[8], immediateIndexed
dcl_constantbuffer CB0[8], immediateIndexed
dcl_constantbuffer CB1[12], immediateIndexed
dcl_sampler s4
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t11
dcl_input_ps_siv linear noperspective v0.xy, position
dcl_input_ps linear v3.xy
dcl_input_ps linear v4.xyz
dcl_output o0.xyz
dcl_output o1
dcl_temps 4
  0: mul r0.xy, v0.xyxx, cb0[0].xyxx
  1: resinfo r0.zw, l(0.000000), t11.zwxy
  2: mul r0.xy, r0.zwzz, r0.xyxx
  3: round_ni r0.xy, r0.xyxx
  4: ftou r1.xy, r0.xyxx
  5: mov r1.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
  6: ld r0.z, r1.xyzw, t11.xywz
  7: mad r0.z, r0.z, l(255.000000), l(-3.000000)
  8: lt r0.z, |r0.z|, l(0.250000)
  9: add r1, r0.xyxy, l(0.000000, 1.000000, 1.000000, 0.000000)
 10: add r0.xy, r0.xyxx, l(1.000000, 1.000000, 0.000000, 0.000000)
 11: ftou r2.xy, r0.xyxx
 12: ftou r1, r1.zwxy
 13: mov r3.xy, r1.zwzz
 14: mov r3.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 15: ld r0.x, r3.xyzw, t11.wxyz
 16: mad r0.x, r0.x, l(255.000000), l(-3.000000)
 17: lt r0.x, |r0.x|, l(0.250000)
 18: and r0.x, r0.x, r0.z
 19: mov r1.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 20: ld r0.y, r1.xyzw, t11.xwyz
 21: mad r0.y, r0.y, l(255.000000), l(-3.000000)
 22: lt r0.y, |r0.y|, l(0.250000)
 23: and r0.x, r0.y, r0.x
 24: mov r2.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 25: ld r0.y, r2.xyzw, t11.xwyz
 26: mad r0.y, r0.y, l(255.000000), l(-3.000000)
 27: lt r0.y, |r0.y|, l(0.250000)
 28: and r0.x, r0.y, r0.x
 29: discard_nz r0.x
 30: mov r0.xyz, v4.xyzx
 31: mov r0.w, l(1.000000)
 32: dp4 r1.x, cb12[4].xyzw, r0.xyzw
 33: dp4 r1.y, cb12[5].xyzw, r0.xyzw
 34: dp4 r1.z, cb12[6].xyzw, r0.xyzw
 35: dp4 r0.x, cb12[7].xyzw, r0.xyzw
 36: div r0.xyz, r1.xyzx, r0.xxxx
 37: mad r0.xyz, r0.xyzx, l(0.500000, -0.500000, 1.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
 38: sample r1.xy, v3.xyxx, t4.xyzw, s4
 39: mad r1.zw, r1.xxxy, l(0.000000, 0.000000, 2.000000, 2.000000), l(0.000000, 0.000000, -1.000000, -1.000000)
 40: add r2.xy, r1.xyxx, r1.xyxx
 41: dp2 r0.w, r1.zwzz, r1.zwzz
 42: min r0.w, r0.w, l(1.000000)
 43: add r0.w, -r0.w, l(1.000000)
 44: sqrt r2.z, r0.w
 45: add r1.xyz, r2.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
 46: mul r1.xyz, r1.xyzx, cb1[9].xxxx
 47: mul r0.w, cb1[11].y, l(0.500000)
 48: mad r1.xyz, r0.wwww, r1.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 49: dp3 r0.w, r1.xyzx, r1.xyzx
 50: rsq r0.w, r0.w
 51: mul r1.xyz, r0.wwww, r1.xyzx
 52: mov r1.w, l(1.000000)
 53: dp4 r2.x, cb12[0].xyzw, r1.xyzw
 54: dp4 r2.y, cb12[1].xyzw, r1.xyzw
 55: dp4 r2.z, cb12[2].xyzw, r1.xyzw
 56: dp3 r0.w, -v4.xyzx, -v4.xyzx
 57: rsq r0.w, r0.w
 58: mul r1.xyz, r0.wwww, -v4.xyzx
 59: dp3 r0.w, -r1.xyzx, r2.xyzx
 60: add r0.w, r0.w, r0.w
 61: mad r1.xyz, r2.xyzx, -r0.wwww, -r1.xyzx
 62: mad r2.xyz, r1.xyzx, l(1000.000000, 1000.000000, 1000.000000, 0.000000), v4.xyzx
 63: lt r0.w, cb0[7].y, r1.z
 64: mov r2.w, l(1.000000)
 65: dp4 r1.x, cb12[4].xyzw, r2.xyzw
 66: dp4 r1.y, cb12[5].xyzw, r2.xyzw
 67: dp4 r1.z, cb12[6].xyzw, r2.xyzw
 68: dp4 r1.w, cb12[7].xyzw, r2.xyzw
 69: div r1.xyz, r1.xyzx, r1.wwww
 70: mad r2.xyz, r1.xyzx, l(0.500000, -0.500000, 1.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
 71: add r0.xyz, -r0.xyzx, r2.xyzx
 72: div r0.z, l(1.000000, 1.000000, 1.000000, 1.000000), r0.z
 73: mul r0.xy, r0.zzzz, r0.xyxx
 74: mad r1.xy, r1.xyxx, l(0.500000, -0.500000, 0.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
 75: mad r0.xy, -r1.zzzz, r0.xyxx, r1.xyxx
 76: mov r0.z, v4.z
 77: and r0.xyz, r0.xyzx, r0.wwww
 78: mov o0.xyz, r0.xyzx
 79: mov o1, r0.zzzz
 80: ret