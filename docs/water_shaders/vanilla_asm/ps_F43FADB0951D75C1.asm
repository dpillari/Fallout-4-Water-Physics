ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[36], immediateIndexed
dcl_constantbuffer CB1[14], immediateIndexed
dcl_constantbuffer CB2[19], dynamicIndexed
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
dcl_temps 4
  0: dp3 r0.x, v1.xyzx, v1.xyzx
  1: rsq r0.x, r0.x
  2: mul r0.xyz, r0.xxxx, v1.xyzx
  3: add r0.w, v1.w, l(-8192.000000)
  4: add r1.x, cb1[10].x, l(-8192.000000)
  5: div_sat r0.w, r0.w, r1.x
  6: sample r1.xy, v3.xyxx, t4.xyzw, s4
  7: add r2.xy, r1.xyxx, r1.xyxx
  8: mad r1.xy, r1.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
  9: dp2 r1.x, r1.xyxx, r1.xyxx
 10: min r1.x, r1.x, l(1.000000)
 11: add r1.x, -r1.x, l(1.000000)
 12: sqrt r2.z, r1.x
 13: add r1.xyz, r2.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
 14: mad r1.xyz, cb1[9].xxxx, r1.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 15: sample r2.xy, v3.zwzz, t5.xyzw, s5
 16: mad r2.xy, r2.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 17: dp2 r1.w, r2.xyxx, r2.xyxx
 18: min r1.w, r1.w, l(1.000000)
 19: add r1.w, -r1.w, l(1.000000)
 20: sqrt r2.z, r1.w
 21: sample r3.xy, v4.xyxx, t6.xyzw, s6
 22: mad r3.xy, r3.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 23: dp2 r1.w, r3.xyxx, r3.xyxx
 24: min r1.w, r1.w, l(1.000000)
 25: add r1.w, -r1.w, l(1.000000)
 26: sqrt r3.z, r1.w
 27: mul r2.xyz, r2.xyzx, cb1[9].yyyy
 28: mul r3.xyz, r3.xyzx, cb1[9].zzzz
 29: mad r1.xyz, r2.xyzx, r0.wwww, r1.xyzx
 30: mad r1.xyz, r3.xyzx, r0.wwww, r1.xyzx
 31: dp3 r0.w, r1.xyzx, r1.xyzx
 32: rsq r0.w, r0.w
 33: mad r1.xyz, r1.xyzx, r0.wwww, l(-2147483648, -2147483648, -1.000000, 0.000000)
 34: mad r1.xyz, cb1[11].yyyy, r1.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 35: dp3 r0.w, r1.xyzx, r1.xyzx
 36: rsq r0.w, r0.w
 37: mul r1.xyz, r0.wwww, r1.xyzx
 38: dp3_sat r0.w, -r0.xyzx, -r1.xyzx
 39: add r0.w, -r0.w, l(1.000000)
 40: add r1.w, -cb1[13].z, l(1.000000)
 41: mul r2.x, r0.w, r0.w
 42: mul r2.x, r2.x, r2.x
 43: mul r0.w, r0.w, r2.x
 44: mad r0.w, r1.w, r0.w, cb1[13].z
 45: mov r2.xyz, l(0.000000, 0.000000, 0.000000, 0.000000)
 46: mov r1.w, l(0.000000)
 47: loop
 48:   ige r2.w, r1.w, l(4)
 49:   breakc_nz r2.w
 50:   add r3.xyz, -cb12[35].xyzx, cb2[r1.w + 6].xyzx
 51:   dp3 r2.w, r3.xyzx, r3.xyzx
 52:   rsq r3.w, r2.w
 53:   mad r3.xyz, r3.xyzx, r3.wwww, -r0.xyzx
 54:   dp3 r3.w, r3.xyzx, r3.xyzx
 55:   rsq r3.w, r3.w
 56:   mul r3.xyz, r3.wwww, r3.xyzx
 57:   sqrt r2.w, r2.w
 58:   div_sat r2.w, r2.w, cb2[r1.w + 6].w
 59:   mad r2.w, -r2.w, r2.w, l(1.000000)
 60:   dp3_sat r3.x, r3.xyzx, r1.xyzx
 61:   log r3.x, r3.x
 62:   mul r3.x, r3.x, cb1[13].w
 63:   exp r3.x, r3.x
 64:   mul r3.xyz, r3.xxxx, cb2[r1.w + 14].xyzx
 65:   mad r2.xyz, r3.xyzx, r2.wwww, r2.xyzx
 66:   iadd r1.w, r1.w, l(1)
 67: endloop
 68: mul o0.xyz, r0.wwww, r2.xyzx
 69: mov o0.w, l(1.000000)
 70: ret