vs_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[36], immediateIndexed
dcl_constantbuffer CB0[2], immediateIndexed
dcl_constantbuffer CB1[3], immediateIndexed
dcl_constantbuffer CB2[8], immediateIndexed
dcl_input v0.xyz
dcl_output_siv o0, position
dcl_output o1
dcl_output o2.xyz
dcl_output o3
dcl_output o4
dcl_output o5.xyz
dcl_output_siv o6.x, clip_distance
dcl_temps 4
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
 15: ne r0.x, l(0.000000, 0.000000, 0.000000, 0.000000), cb2[7].x
 16: add r0.yz, r1.xxyx, cb12[35].xxyx
 17: div r2, r0.yzyz, cb1[2].xxyy
 18: div r3.zw, r0.yyyz, cb1[2].zzzz
 19: mov r3.xy, r2.zwzz
 20: movc r0.yz, r0.xxxx, l(0.000000, 0.000000, 0.000000, 0.000000), r2.xxyx
 21: movc r2, r0.xxxx, l(0.000000, 0.000000, 0.000000, 0.000000), r3.xyzw
 22: add o3.xy, r0.yzyy, cb1[0].xyxx
 23: add o3.zw, r2.xxxy, cb1[0].zzzw
 24: add o4.xy, r2.zwzz, cb1[1].xyxx
 25: mov o4.w, l(0.000000)
 26: mov r1.w, l(1.000000)
 27: dp4 o5.x, cb12[0].xyzw, r1.xyzw
 28: dp4 o5.y, cb12[1].xyzw, r1.xyzw
 29: dp4 o5.z, cb12[2].xyzw, r1.xyzw
 30: add r0.xyz, r1.xyzx, -cb0[0].xyzx
 31: div r0.xyz, r0.xyzx, cb0[1].xyzx
 32: dp3 r0.x, r0.xyzx, r0.xyzx
 33: sqrt r0.x, r0.x
 34: add o6.x, r0.x, l(-1.000000)
 35: ret