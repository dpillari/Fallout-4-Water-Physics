vs_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[36], immediateIndexed
dcl_constantbuffer CB1[3], immediateIndexed
dcl_constantbuffer CB2[8], immediateIndexed
dcl_input v0.xyz
dcl_input v1.xy
dcl_input v2.w
dcl_output_siv o0, position
dcl_output o1
dcl_output o2.xyz
dcl_output o3
dcl_output o4
dcl_output o5
dcl_output o6.xyz
dcl_output o7.xyz
dcl_temps 5
  0: mov r0.xyz, v0.xyzx
  1: mov r0.w, l(1.000000)
  2: dp4 r1.x, cb2[6].xyzw, r0.xyzw
  3: mov o0.w, r1.x
  4: mov o5.z, r1.x
  5: dp4 o0.x, cb2[3].xyzw, r0.xyzw
  6: dp4 o0.y, cb2[4].xyzw, r0.xyzw
  7: dp4 o0.z, cb2[5].xyzw, r0.xyzw
  8: dp4 r1.z, cb2[2].xyzw, r0.xyzw
  9: dp4 r1.x, cb2[0].xyzw, r0.xyzw
 10: dp4 r1.y, cb2[1].xyzw, r0.xyzw
 11: mov o3, r0.xyzw
 12: dp3 r0.x, r1.xyzx, r1.xyzx
 13: sqrt o1.w, r0.x
 14: mov o1.xyz, r1.xyzx
 15: mov o2.xyz, r1.xyzx
 16: mul r0.xyz, cb1[2].xyzx, l(0.001000, 0.001000, 0.001000, 0.000000)
 17: div r2.zw, v1.xxxy, r0.zzzz
 18: div r0, v1.xyxy, r0.xxyy
 19: mov r2.xy, r0.zwzz
 20: add r0.zw, r1.xxxy, cb12[35].xxxy
 21: div r3.zw, r0.zzzw, cb1[2].zzzz
 22: div r4, r0.zwzw, cb1[2].xxyy
 23: mov r3.xy, r4.zwzz
 24: ne r0.z, l(0.000000, 0.000000, 0.000000, 0.000000), cb2[7].x
 25: movc r2, r0.zzzz, r2.xyzw, r3.xyzw
 26: movc r0.xy, r0.zzzz, r0.xyxx, r4.xyxx
 27: add o4.xy, r0.xyxx, cb1[0].xyxx
 28: add o4.zw, r2.xxxy, cb1[0].zzzw
 29: add o5.xy, r2.zwzz, cb1[1].xyxx
 30: mov o5.w, l(0.000000)
 31: mov o6.xy, l(0.000000, 0.000000, 0.000000, 0.000000)
 32: mov o6.z, v2.w
 33: mov r1.w, l(1.000000)
 34: dp4 o7.x, cb12[0].xyzw, r1.xyzw
 35: dp4 o7.y, cb12[1].xyzw, r1.xyzw
 36: dp4 o7.z, cb12[2].xyzw, r1.xyzw
 37: ret