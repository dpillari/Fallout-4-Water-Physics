ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[36], immediateIndexed
dcl_constantbuffer CB1[14], immediateIndexed
dcl_constantbuffer CB2[15], immediateIndexed
dcl_sampler s4
dcl_sampler s5
dcl_sampler s6
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t5
dcl_resource_texture2d (float,float,float,float) t6
dcl_input_ps linear v1
dcl_input_ps linear v3
dcl_input_ps linear v4.xy
dcl_output o0
dcl_temps 3
  0: sample r0.xy, v3.xyxx, t4.xyzw, s4
  1: mad r0.zw, r0.xxxy, l(0.000000, 0.000000, 2.000000, 2.000000), l(0.000000, 0.000000, -1.000000, -1.000000)
  2: add r1.xy, r0.xyxx, r0.xyxx
  3: dp2 r0.x, r0.zwzz, r0.zwzz
  4: min r0.x, r0.x, l(1.000000)
  5: add r0.x, -r0.x, l(1.000000)
  6: sqrt r1.z, r0.x
  7: add r0.xyz, r1.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
  8: mad r0.xyz, cb1[9].xxxx, r0.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
  9: sample r1.xy, v3.zwzz, t5.xyzw, s5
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
 20: sample r1.xy, v4.xyxx, t6.xyzw, s6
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
 31: add r0.w, -cb1[11].w, cb1[11].z
 32: div r0.w, l(1.000000, 1.000000, 1.000000, 1.000000), r0.w
 33: add r1.x, -cb1[11].w, l(1.000000)
 34: mul_sat r0.w, r0.w, r1.x
 35: mad r1.x, r0.w, l(-2.000000), l(3.000000)
 36: mul r0.w, r0.w, r0.w
 37: mad r0.w, -r1.x, r0.w, l(1.000000)
 38: mul r0.w, r0.w, cb1[11].y
 39: mad r0.xyz, r0.wwww, r0.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 40: dp3 r0.w, r0.xyzx, r0.xyzx
 41: rsq r0.w, r0.w
 42: mul r0.xyz, r0.wwww, r0.xyzx
 43: dp3 r0.w, v1.xyzx, v1.xyzx
 44: rsq r0.w, r0.w
 45: mul r1.xyz, r0.wwww, v1.xyzx
 46: add r2.xyz, -cb12[35].xyzx, cb2[6].xyzx
 47: dp3 r0.w, r2.xyzx, r2.xyzx
 48: rsq r1.w, r0.w
 49: sqrt r0.w, r0.w
 50: div_sat r0.w, r0.w, cb2[6].w
 51: mad r0.w, -r0.w, r0.w, l(1.000000)
 52: mad r2.xyz, r2.xyzx, r1.wwww, -r1.xyzx
 53: dp3_sat r1.x, -r1.xyzx, r0.xyzx
 54: add r1.x, -r1.x, l(1.000000)
 55: dp3 r1.y, r2.xyzx, r2.xyzx
 56: rsq r1.y, r1.y
 57: mul r1.yzw, r1.yyyy, r2.xxyz
 58: dp3_sat r0.x, r1.yzwy, r0.xyzx
 59: log r0.x, r0.x
 60: mul r0.x, r0.x, cb1[13].w
 61: exp r0.x, r0.x
 62: mul r0.xyz, r0.xxxx, cb2[14].xyzx
 63: mul r0.xyz, r0.wwww, r0.xyzx
 64: mul r0.w, r1.x, r1.x
 65: mul r0.w, r0.w, r0.w
 66: mul r0.w, r0.w, r1.x
 67: add r1.x, -cb1[13].z, l(1.000000)
 68: mad r0.w, r1.x, r0.w, cb1[13].z
 69: mul o0.xyz, r0.wwww, r0.xyzx
 70: mov o0.w, l(1.000000)
 71: ret