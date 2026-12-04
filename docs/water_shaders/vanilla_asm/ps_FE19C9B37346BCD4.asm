ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[47], immediateIndexed
dcl_constantbuffer CB0[8], immediateIndexed
dcl_constantbuffer CB1[12], immediateIndexed
dcl_sampler s4
dcl_sampler s9
dcl_sampler s10
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t9
dcl_resource_texture2d (float,float,float,float) t10
dcl_input_ps_siv linear noperspective v0.xy, position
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
 54: mul r2.xy, v0.xyxx, cb0[0].xyxx
 55: min r2.xy, r2.xyxx, cb0[1].xyxx
 56: sample_l r3, r2.xyxx, t10.xyzw, s10, l(0.000000)
 57: sample_l r2, r2.xyxx, t9.xyzw, s9, l(0.000000)
 58: add r3, -r2.xyzw, r3.xyzw
 59: mad r2, cb0[7].xxxx, r3.xyzw, r2.xyzw
 60: add r2.xyz, -r0.xyzx, r2.xyzx
 61: mad r0.xyz, r2.wwww, r2.xyzx, r0.xyzx
 62: add r0.xyz, r0.xyzx, -cb1[2].xyzx
 63: mad r0.xyz, cb1[2].wwww, r0.xyzx, cb1[2].xyzx
 64: add r0.xyz, r1.xyzx, r0.xyzx
 65: dp3 r1.x, v4.xyzx, v4.xyzx
 66: sqrt r1.x, r1.x
 67: mad r1.x, r1.x, cb12[41].x, -cb12[41].z
 68: lt r1.y, l(0.750000), r1.x
 69: add r1.z, -cb12[43].w, l(1.000000)
 70: mov_sat r1.w, r1.x
 71: lt r1.x, r1.x, l(0.015000)
 72: add r2.x, r1.w, l(-0.750000)
 73: mul r2.x, r2.x, l(4.000000)
 74: mad r1.z, r2.x, r1.z, cb12[43].w
 75: min r1.z, r1.z, l(1.000000)
 76: movc r1.y, r1.y, r1.z, cb12[43].w
 77: log r1.z, r1.w
 78: mul r1.z, r1.z, cb12[42].w
 79: exp r1.z, r1.z
 80: min r1.y, r1.y, r1.z
 81: add r2.xyz, -cb12[43].xyzx, cb12[45].xyzx
 82: mad r2.xyz, r1.yyyy, r2.xyzx, cb12[43].xyzx
 83: add r3.xyz, -cb12[42].xyzx, cb12[44].xyzx
 84: mad r3.xyz, r1.yyyy, r3.xyzx, cb12[42].xyzx
 85: add r2.xyz, r2.xyzx, -r3.xyzx
 86: mov r4.xyz, v4.xyzx
 87: mov r4.w, l(1.000000)
 88: dp4 r1.z, cb12[14].xyzw, r4.xyzw
 89: add r1.z, r1.z, cb12[35].z
 90: mad_sat r4.xy, r1.zzzz, cb12[46].xyxx, -cb12[46].zwzz
 91: add r1.z, -r4.x, r4.y
 92: mad r1.z, r1.w, r1.z, r4.x
 93: mul r1.w, r1.w, l(66.666672)
 94: movc r1.x, r1.x, r1.w, l(1.000000)
 95: mad r2.xyz, r1.zzzz, r2.xyzx, r3.xyzx
 96: add r3.xyz, -r2.xyzx, cb0[3].xyzx
 97: mad r2.xyz, r0.wwww, r3.xyzx, r2.xyzx
 98: add r2.xyz, -r0.xyzx, r2.xyzx
 99: add r0.w, -r1.z, l(1.000000)
100: mad r0.w, r1.z, cb12[44].w, r0.w
101: mul r0.w, r0.w, r1.y
102: mul r0.w, r1.x, r0.w
103: mad o0.xyz, r0.wwww, r2.xyzx, r0.xyzx
104: mov o0.w, l(0.000000)
105: ret