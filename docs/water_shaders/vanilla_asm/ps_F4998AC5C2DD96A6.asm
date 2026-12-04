ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[36], immediateIndexed
dcl_constantbuffer CB1[14], immediateIndexed
dcl_constantbuffer CB2[17], dynamicIndexed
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
  6: add r1.x, -cb1[11].w, cb1[11].z
  7: add r1.y, -cb1[11].w, l(1.000000)
  8: div r1.x, l(1.000000, 1.000000, 1.000000, 1.000000), r1.x
  9: mul_sat r1.x, r1.x, r1.y
 10: mad r1.y, r1.x, l(-2.000000), l(3.000000)
 11: mul r1.x, r1.x, r1.x
 12: mad r1.x, -r1.y, r1.x, l(1.000000)
 13: mul r1.x, r1.x, cb1[11].y
 14: sample r1.yz, v3.xyxx, t4.zxyw, s4
 15: add r2.xy, r1.yzyy, r1.yzyy
 16: mad r1.yz, r1.yyzy, l(0.000000, 2.000000, 2.000000, 0.000000), l(0.000000, -1.000000, -1.000000, 0.000000)
 17: dp2 r1.y, r1.yzyy, r1.yzyy
 18: min r1.y, r1.y, l(1.000000)
 19: add r1.y, -r1.y, l(1.000000)
 20: sqrt r2.z, r1.y
 21: add r1.yzw, r2.xxyz, l(0.000000, -1.000000, -1.000000, -1.000000)
 22: mad r1.yzw, cb1[9].xxxx, r1.yyzw, l(0.000000, 0.000000, 0.000000, 1.000000)
 23: sample r2.xy, v3.zwzz, t5.xyzw, s5
 24: mad r2.xy, r2.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 25: dp2 r2.w, r2.xyxx, r2.xyxx
 26: min r2.w, r2.w, l(1.000000)
 27: add r2.w, -r2.w, l(1.000000)
 28: sqrt r2.z, r2.w
 29: sample r3.xy, v4.xyxx, t6.xyzw, s6
 30: mad r3.xy, r3.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 31: dp2 r2.w, r3.xyxx, r3.xyxx
 32: min r2.w, r2.w, l(1.000000)
 33: add r2.w, -r2.w, l(1.000000)
 34: sqrt r3.z, r2.w
 35: mul r2.xyz, r2.xyzx, cb1[9].yyyy
 36: mul r3.xyz, r3.xyzx, cb1[9].zzzz
 37: mad r1.yzw, r2.xxyz, r0.wwww, r1.yyzw
 38: mad r1.yzw, r3.xxyz, r0.wwww, r1.yyzw
 39: dp3 r0.w, r1.yzwy, r1.yzwy
 40: rsq r0.w, r0.w
 41: mad r1.yzw, r1.yyzw, r0.wwww, l(0.000000, -2147483648, -2147483648, -1.000000)
 42: mad r1.xyz, r1.xxxx, r1.yzwy, l(0.000000, 0.000000, 1.000000, 0.000000)
 43: dp3 r0.w, r1.xyzx, r1.xyzx
 44: rsq r0.w, r0.w
 45: mul r1.xyz, r0.wwww, r1.xyzx
 46: dp3_sat r0.w, -r0.xyzx, r1.xyzx
 47: add r0.w, -r0.w, l(1.000000)
 48: add r1.w, -cb1[13].z, l(1.000000)
 49: mul r2.x, r0.w, r0.w
 50: mul r2.x, r2.x, r2.x
 51: mul r0.w, r0.w, r2.x
 52: mad r0.w, r1.w, r0.w, cb1[13].z
 53: mov r2.xyz, l(0.000000, 0.000000, 0.000000, 0.000000)
 54: mov r1.w, l(0.000000)
 55: loop
 56:   ige r2.w, r1.w, l(2)
 57:   breakc_nz r2.w
 58:   add r3.xyz, -cb12[35].xyzx, cb2[r1.w + 6].xyzx
 59:   dp3 r2.w, r3.xyzx, r3.xyzx
 60:   rsq r3.w, r2.w
 61:   mad r3.xyz, r3.xyzx, r3.wwww, -r0.xyzx
 62:   dp3 r3.w, r3.xyzx, r3.xyzx
 63:   rsq r3.w, r3.w
 64:   mul r3.xyz, r3.wwww, r3.xyzx
 65:   sqrt r2.w, r2.w
 66:   div_sat r2.w, r2.w, cb2[r1.w + 6].w
 67:   mad r2.w, -r2.w, r2.w, l(1.000000)
 68:   dp3_sat r3.x, r3.xyzx, r1.xyzx
 69:   log r3.x, r3.x
 70:   mul r3.x, r3.x, cb1[13].w
 71:   exp r3.x, r3.x
 72:   mul r3.xyz, r3.xxxx, cb2[r1.w + 14].xyzx
 73:   mad r2.xyz, r3.xyzx, r2.wwww, r2.xyzx
 74:   iadd r1.w, r1.w, l(1)
 75: endloop
 76: mul o0.xyz, r0.wwww, r2.xyzx
 77: mov o0.w, l(1.000000)
 78: ret