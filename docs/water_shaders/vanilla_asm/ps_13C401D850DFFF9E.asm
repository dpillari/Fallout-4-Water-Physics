ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[47], immediateIndexed
dcl_constantbuffer CB0[4], immediateIndexed
dcl_constantbuffer CB1[12], immediateIndexed
dcl_sampler s4
dcl_resource_texture2d (float,float,float,float) t4
dcl_input_ps linear v1.xyz
dcl_input_ps linear v3.xy
dcl_input_ps linear v4.xyz
dcl_output o0
dcl_temps 5
  0: sample r0.xy, v3.xyxx, t4.xyzw, s4
  1: mad r0.zw, r0.xxxy, l(0.000000, 0.000000, 2.000000, 2.000000), l(0.000000, 0.000000, -1.000000, -1.000000)
  2: add r1.xy, r0.xyxx, r0.xyxx
  3: dp2 r0.x, r0.zwzz, r0.zwzz
  4: min r0.x, r0.x, l(1.000000)
  5: add r0.x, -r0.x, l(1.000000)
  6: sqrt r1.z, r0.x
  7: add r0.xyz, r1.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
  8: mul r0.xyz, r0.xyzx, cb1[9].xxxx
  9: mad r0.xyz, cb1[11].yyyy, r0.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 10: dp3 r0.w, r0.xyzx, r0.xyzx
 11: rsq r0.w, r0.w
 12: mul r0.xyz, r0.wwww, r0.xyzx
 13: mov r0.w, l(1.000000)
 14: dp4 r1.x, cb12[0].xyzw, r0.xyzw
 15: dp4 r1.y, cb12[1].xyzw, r0.xyzw
 16: dp4 r1.z, cb12[2].xyzw, r0.xyzw
 17: dp3 r0.w, -v4.xyzx, -v4.xyzx
 18: rsq r0.w, r0.w
 19: mul r2.xyz, r0.wwww, -v4.xyzx
 20: dp3 r0.w, -r2.xyzx, r1.xyzx
 21: add r0.w, r0.w, r0.w
 22: mad r1.xyz, r1.xyzx, -r0.wwww, -r2.xyzx
 23: dp3 r0.w, -r2.xyzx, cb0[2].xyzx
 24: max r0.w, r0.w, l(0.000000)
 25: log r0.w, r0.w
 26: mul r0.w, r0.w, cb0[3].w
 27: exp r0.w, r0.w
 28: mul r0.w, r0.w, cb0[2].w
 29: dp3_sat r1.x, r1.xyzx, cb0[2].xyzx
 30: log r1.x, r1.x
 31: mul r1.x, r1.x, cb1[8].x
 32: exp r1.x, r1.x
 33: mul r1.yzw, cb0[2].wwww, cb0[3].xxyz
 34: mul r2.xyz, r1.yzwy, r1.xxxx
 35: dp3_sat r1.x, r0.xyzx, l(-0.099000, -0.099000, 0.990000, 0.000000)
 36: log r1.x, r1.x
 37: mul r1.x, r1.x, cb1[0].w
 38: exp r1.x, r1.x
 39: mul r1.xyz, r1.yzwy, r1.xxxx
 40: mul r1.xyz, r1.xyzx, cb1[10].zzzz
 41: mad r1.xyz, r2.xyzx, cb1[1].wwww, r1.xyzx
 42: dp3 r1.w, v1.xyzx, v1.xyzx
 43: rsq r1.w, r1.w
 44: mul r2.xyz, r1.wwww, v1.xyzx
 45: dp3 r0.x, r2.xyzx, r0.xyzx
 46: add r0.x, r0.x, r0.x
 47: mad r0.x, r0.z, -r0.x, r2.z
 48: mad_sat r0.y, r0.x, l(1.900000), l(0.350000)
 49: add_sat r0.x, r0.x, l(0.750000)
 50: add r2.xyz, -cb1[3].xyzx, cb1[4].xyzx
 51: mad r2.xyz, r0.xxxx, r2.xyzx, cb1[3].xyzx
 52: add r3.xyz, -r2.xyzx, cb1[5].xyzx
 53: mad r0.xyz, r0.yyyy, r3.xyzx, r2.xyzx
 54: add r0.xyz, r0.xyzx, -cb1[2].xyzx
 55: mad r0.xyz, cb1[2].wwww, r0.xyzx, cb1[2].xyzx
 56: add r0.xyz, r1.xyzx, r0.xyzx
 57: dp3 r1.x, v4.xyzx, v4.xyzx
 58: sqrt r1.x, r1.x
 59: mad r1.x, r1.x, cb12[41].x, -cb12[41].z
 60: lt r1.y, l(0.750000), r1.x
 61: add r1.z, -cb12[43].w, l(1.000000)
 62: mov_sat r1.w, r1.x
 63: lt r1.x, r1.x, l(0.015000)
 64: add r2.x, r1.w, l(-0.750000)
 65: mul r2.x, r2.x, l(4.000000)
 66: mad r1.z, r2.x, r1.z, cb12[43].w
 67: min r1.z, r1.z, l(1.000000)
 68: movc r1.y, r1.y, r1.z, cb12[43].w
 69: log r1.z, r1.w
 70: mul r1.z, r1.z, cb12[42].w
 71: exp r1.z, r1.z
 72: min r1.y, r1.y, r1.z
 73: add r2.xyz, -cb12[43].xyzx, cb12[45].xyzx
 74: mad r2.xyz, r1.yyyy, r2.xyzx, cb12[43].xyzx
 75: add r3.xyz, -cb12[42].xyzx, cb12[44].xyzx
 76: mad r3.xyz, r1.yyyy, r3.xyzx, cb12[42].xyzx
 77: add r2.xyz, r2.xyzx, -r3.xyzx
 78: mov r4.xyz, v4.xyzx
 79: mov r4.w, l(1.000000)
 80: dp4 r1.z, cb12[14].xyzw, r4.xyzw
 81: add r1.z, r1.z, cb12[35].z
 82: mad_sat r4.xy, r1.zzzz, cb12[46].xyxx, -cb12[46].zwzz
 83: add r1.z, -r4.x, r4.y
 84: mad r1.z, r1.w, r1.z, r4.x
 85: mul r1.w, r1.w, l(66.666672)
 86: movc r1.x, r1.x, r1.w, l(1.000000)
 87: mad r2.xyz, r1.zzzz, r2.xyzx, r3.xyzx
 88: add r3.xyz, -r2.xyzx, cb0[3].xyzx
 89: mad r2.xyz, r0.wwww, r3.xyzx, r2.xyzx
 90: add r2.xyz, -r0.xyzx, r2.xyzx
 91: add r0.w, -r1.z, l(1.000000)
 92: mad r0.w, r1.z, cb12[44].w, r0.w
 93: mul r0.w, r0.w, r1.y
 94: mul r0.w, r1.x, r0.w
 95: mad o0.xyz, r0.wwww, r2.xyzx, r0.xyzx
 96: mov o0.w, l(0.000000)
 97: ret