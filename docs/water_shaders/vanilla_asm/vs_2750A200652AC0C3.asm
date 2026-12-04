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
dcl_output o4.xyz
dcl_output_siv o5.x, clip_distance
dcl_temps 3
  0: mov r0.xyz, v0.xyzx
  1: mov r0.w, l(1.000000)
  2: dp4 o0.x, cb2[3].xyzw, r0.xyzw
  3: dp4 o0.y, cb2[4].xyzw, r0.xyzw
  4: dp4 o0.z, cb2[5].xyzw, r0.xyzw
  5: dp4 o0.w, cb2[6].xyzw, r0.xyzw
  6: dp4 r1.z, cb2[2].xyzw, r0.xyzw
  7: dp4 r1.x, cb2[0].xyzw, r0.xyzw
  8: dp4 r1.y, cb2[1].xyzw, r0.xyzw
  9: dp3 r0.x, r1.xyzx, r1.xyzx
 10: sqrt o1.w, r0.x
 11: mov o1.xyz, r1.xyzx
 12: mov o2.xyz, r1.xyzx
 13: ne r0.x, l(0.000000, 0.000000, 0.000000, 0.000000), cb2[7].x
 14: add r2, r1.xyxy, cb12[35].xyxy
 15: div r2, r2.xyzw, cb1[2].xxyy
 16: movc r0, r0.xxxx, l(0.000000, 0.000000, 0.000000, 0.000000), r2.xyzw
 17: add o3, r0.xyzw, cb1[0].xyzw
 18: mov r1.w, l(1.000000)
 19: dp4 o4.x, cb12[0].xyzw, r1.xyzw
 20: dp4 o4.y, cb12[1].xyzw, r1.xyzw
 21: dp4 o4.z, cb12[2].xyzw, r1.xyzw
 22: add r0.xyz, r1.xyzx, -cb0[0].xyzx
 23: div r0.xyz, r0.xyzx, cb0[1].xyzx
 24: dp3 r0.x, r0.xyzx, r0.xyzx
 25: sqrt r0.x, r0.x
 26: add o5.x, r0.x, l(-1.000000)
 27: ret