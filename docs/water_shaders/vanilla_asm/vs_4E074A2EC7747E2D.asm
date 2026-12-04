vs_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB2[7], immediateIndexed
dcl_input v0.xyz
dcl_output_siv o0, position
dcl_output o1
dcl_output o2.xyz
dcl_output o3
dcl_temps 2
  0: mov r0.xyz, v0.xyzx
  1: mov r0.w, l(1.000000)
  2: dp4 o0.x, cb2[3].xyzw, r0.xyzw
  3: dp4 o0.y, cb2[4].xyzw, r0.xyzw
  4: dp4 o0.z, cb2[5].xyzw, r0.xyzw
  5: dp4 o0.w, cb2[6].xyzw, r0.xyzw
  6: dp4 r1.x, cb2[0].xyzw, r0.xyzw
  7: dp4 r1.y, cb2[1].xyzw, r0.xyzw
  8: dp4 r1.z, cb2[2].xyzw, r0.xyzw
  9: mov o3, r0.xyzw
 10: dp3 r0.x, r1.xyzx, r1.xyzx
 11: sqrt o1.w, r0.x
 12: mov o1.xyz, r1.xyzx
 13: mov o2.xyz, r1.xyzx
 14: ret