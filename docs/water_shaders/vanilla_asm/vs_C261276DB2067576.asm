vs_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[36], immediateIndexed
dcl_constantbuffer CB1[3], immediateIndexed
dcl_constantbuffer CB2[8], immediateIndexed
dcl_input v0.xyz
dcl_input v1.xy
dcl_output_siv o0, position
dcl_output o1
dcl_output o2.xyz
dcl_output o3
dcl_output o4
dcl_output o5.xyz
dcl_temps 5
  0: mov r0.xyz, v0.xyzx
  1: mov r0.w, l(1.000000)
  2: dp4 r1.x, cb2[6].xyzw, r0.xyzw
  3: mov o0.w, r1.x
  4: mov o4.z, r1.x
  5: dp4 o0.x, cb2[3].xyzw, r0.xyzw
  6: dp4 o0.y, cb2[4].xyzw, r0.xyzw
  7: dp4 o0.z, cb2[5].xyzw, r0.xyzw
  8: dp4 r1.z, cb2[2].xyzw, r0.xyzw
  9: dp4 r1.x, cb2[0].xyzw, r0.xyzw
 10: dp4 r1.y, cb2[1].xyzw, r0.xyzw
 11: dp3 r0.x, r1.xyzx, r1.xyzx
 12: sqrt o1.w, r0.x
 13: mov o1.xyz, r1.xyzx
 14: mov o2.xyz, r1.xyzx
 15: mul r0.xyz, cb1[2].xyzx, l(0.001000, 0.001000, 0.001000, 0.000000)
 16: div r2.zw, v1.xxxy, r0.zzzz
 17: div r0, v1.xyxy, r0.xxyy
 18: mov r2.xy, r0.zwzz
 19: add r0.zw, r1.xxxy, cb12[35].xxxy
 20: div r3.zw, r0.zzzw, cb1[2].zzzz
 21: div r4, r0.zwzw, cb1[2].xxyy
 22: mov r3.xy, r4.zwzz
 23: ne r0.z, l(0.000000, 0.000000, 0.000000, 0.000000), cb2[7].x
 24: movc r2, r0.zzzz, r2.xyzw, r3.xyzw
 25: movc r0.xy, r0.zzzz, r0.xyxx, r4.xyxx
 26: add o3.xy, r0.xyxx, cb1[0].xyxx
 27: add o3.zw, r2.xxxy, cb1[0].zzzw
 28: add o4.xy, r2.zwzz, cb1[1].xyxx
 29: mov o4.w, l(0.000000)
 30: mov r1.w, l(1.000000)
 31: dp4 o5.x, cb12[0].xyzw, r1.xyzw
 32: dp4 o5.y, cb12[1].xyzw, r1.xyzw
 33: dp4 o5.z, cb12[2].xyzw, r1.xyzw
 34: ret