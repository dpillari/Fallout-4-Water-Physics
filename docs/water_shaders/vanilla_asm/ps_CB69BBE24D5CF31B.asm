ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[28], immediateIndexed
dcl_constantbuffer CB0[8], immediateIndexed
dcl_constantbuffer CB1[12], immediateIndexed
dcl_constantbuffer CB2[5], immediateIndexed
dcl_sampler s2
dcl_sampler s4
dcl_sampler s5
dcl_sampler s6
dcl_sampler s7
dcl_resource_texture2d (float,float,float,float) t2
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t5
dcl_resource_texture2d (float,float,float,float) t6
dcl_resource_texture2d (float,float,float,float) t7
dcl_input_ps_siv linear noperspective v0.xy, position
dcl_input_ps linear v1
dcl_input_ps linear v4
dcl_input_ps linear v5.xy
dcl_input_ps linear v6.xy
dcl_input_ps linear v7.xyz
dcl_output o0.xyz
dcl_output o1
dcl_temps 7
  0: dp3 r0.x, v1.xyzx, v1.xyzx
  1: rsq r0.x, r0.x
  2: mul r0.xyz, r0.xxxx, v1.xyzx
  3: add r0.w, v1.w, l(-8192.000000)
  4: add r1.x, cb1[10].x, l(-8192.000000)
  5: div_sat r0.w, r0.w, r1.x
  6: mul r1.xy, v0.xyxx, cb0[0].xyxx
  7: sample r1.z, r1.xyxx, t7.yzxw, s7
  8: ge r1.w, l(0.010000), r1.z
  9: if_nz r1.w
 10:   mul r2.z, r1.z, l(100.000000)
 11:   mov r3, cb12[24].xyzw
 12:   mov r4, cb12[25].xyzw
 13:   mov r5, cb12[26].xyzw
 14:   mov r6, cb12[27].xyzw
 15: else
 16:   mad r2.z, r1.z, l(1.010000), l(-0.010000)
 17:   mov r3, cb12[20].xyzw
 18:   mov r4, cb12[21].xyzw
 19:   mov r5, cb12[22].xyzw
 20:   mov r6, cb12[23].xyzw
 21: endif
 22: mul r1.x, r1.x, cb0[0].z
 23: mad r1.z, -r1.y, cb0[0].w, l(1.000000)
 24: mad r2.xy, r1.xzxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 25: mov r2.w, l(1.000000)
 26: dp4 r1.x, r3.xyzw, r2.xyzw
 27: dp4 r1.y, r4.xyzw, r2.xyzw
 28: dp4 r1.z, r5.xyzw, r2.xyzw
 29: dp4 r1.w, r6.xyzw, r2.xyzw
 30: div r1.xyz, r1.xyzx, r1.wwww
 31: dp3 r1.x, r1.xyzx, r1.xyzx
 32: sqrt r1.x, r1.x
 33: mul r0.xyz, -r0.xyzx, r1.xxxx
 34: dp3 r0.x, r0.xyzx, cb2[4].xyzx
 35: div r0.y, cb2[4].w, r0.x
 36: add r0.y, -r0.y, l(1.000000)
 37: mul r0.x, |r0.x|, r0.y
 38: div r0.x, r0.x, cb1[10].w
 39: add_sat r0.x, -r0.x, l(1.000000)
 40: add r0.y, -cb1[11].w, cb1[11].z
 41: add r0.x, r0.x, -cb1[11].w
 42: div r0.y, l(1.000000, 1.000000, 1.000000, 1.000000), r0.y
 43: mul_sat r0.x, r0.y, r0.x
 44: mad r0.y, r0.x, l(-2.000000), l(3.000000)
 45: mul r0.x, r0.x, r0.x
 46: mad r0.x, -r0.y, r0.x, l(1.000000)
 47: mul r0.x, r0.x, cb1[11].y
 48: mul r0.x, r0.x, l(0.500000)
 49: sample r0.yz, v4.xyxx, t4.zxyw, s4
 50: add r1.xy, r0.yzyy, r0.yzyy
 51: mad r0.yz, r0.yyzy, l(0.000000, 2.000000, 2.000000, 0.000000), l(0.000000, -1.000000, -1.000000, 0.000000)
 52: dp2 r0.y, r0.yzyy, r0.yzyy
 53: min r0.y, r0.y, l(1.000000)
 54: add r0.y, -r0.y, l(1.000000)
 55: sqrt r1.z, r0.y
 56: add r1.xyz, r1.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
 57: mad r1.xyz, cb1[9].xxxx, r1.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 58: sample r0.yz, v4.zwzz, t5.zxyw, s5
 59: mad r2.xy, r0.yzyy, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 60: dp2 r0.y, r2.xyxx, r2.xyxx
 61: min r0.y, r0.y, l(1.000000)
 62: add r0.y, -r0.y, l(1.000000)
 63: sqrt r2.z, r0.y
 64: sample r0.yz, v5.xyxx, t6.zxyw, s6
 65: mad r3.xy, r0.yzyy, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 66: dp2 r0.y, r3.xyxx, r3.xyxx
 67: min r0.y, r0.y, l(1.000000)
 68: add r0.y, -r0.y, l(1.000000)
 69: sqrt r3.z, r0.y
 70: mul r2.xyz, r2.xyzx, cb1[9].yyyy
 71: mul r3.xyz, r3.xyzx, cb1[9].zzzz
 72: mad r1.xyz, r2.xyzx, r0.wwww, r1.xyzx
 73: mad r0.yzw, r3.xxyz, r0.wwww, r1.xxyz
 74: dp3 r1.x, r0.yzwy, r0.yzwy
 75: rsq r1.x, r1.x
 76: sample r1.yz, v6.xyxx, t2.xzwy, s2
 77: add r1.yz, r1.yyzy, l(0.000000, -0.500000, -0.500000, 0.000000)
 78: mul r2.xy, r1.yzyy, cb1[9].wwww
 79: mov r2.zw, l(0.000000, 0.000000, 0.040000, 1.000000)
 80: dp3 r1.y, r2.xyzx, r2.xyzx
 81: rsq r1.y, r1.y
 82: mul r1.yzw, r1.yyyy, r2.xxyz
 83: mad r0.yzw, r0.yyzw, r1.xxxx, -r1.yyzw
 84: mad r0.yzw, r1.wwww, r0.yyzw, r1.yyzw
 85: add r0.yzw, r0.yyzw, l(0.000000, -2147483648, -2147483648, -1.000000)
 86: mad r0.xyz, r0.xxxx, r0.yzwy, l(0.000000, 0.000000, 1.000000, 0.000000)
 87: dp3 r0.w, r0.xyzx, r0.xyzx
 88: rsq r0.w, r0.w
 89: mul r0.xyz, r0.wwww, r0.xyzx
 90: dp3 r1.x, -v7.xyzx, -v7.xyzx
 91: rsq r1.x, r1.x
 92: mul r1.xyz, r1.xxxx, -v7.xyzx
 93: mov r0.w, l(1.000000)
 94: dp4 r2.x, cb12[0].xyzw, r0.xyzw
 95: dp4 r2.y, cb12[1].xyzw, r0.xyzw
 96: dp4 r2.z, cb12[2].xyzw, r0.xyzw
 97: dp3 r0.x, -r1.xyzx, r2.xyzx
 98: add r0.x, r0.x, r0.x
 99: mad r0.xyz, r2.xyzx, -r0.xxxx, -r1.xyzx
100: mov r1.xyz, v7.xyzx
101: mov r1.w, l(1.000000)
102: dp4 r2.x, cb12[4].xyzw, r1.xyzw
103: dp4 r2.y, cb12[5].xyzw, r1.xyzw
104: dp4 r2.z, cb12[6].xyzw, r1.xyzw
105: dp4 r0.w, cb12[7].xyzw, r1.xyzw
106: div r1.xyz, r2.xyzx, r0.wwww
107: lt r0.w, cb0[7].y, r0.z
108: mad r2.xyz, r0.xyzx, l(1000.000000, 1000.000000, 1000.000000, 0.000000), v7.xyzx
109: dp4 r0.x, cb12[4].xyzw, r2.xyzw
110: dp4 r0.y, cb12[5].xyzw, r2.xyzw
111: dp4 r0.z, cb12[6].xyzw, r2.xyzw
112: dp4 r1.w, cb12[7].xyzw, r2.xyzw
113: div r0.xyz, r0.xyzx, r1.wwww
114: mad r2.xy, r0.xyxx, l(0.500000, -0.500000, 0.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
115: mad r1.xyz, r1.xyzx, l(0.500000, -0.500000, 1.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
116: mad r3.xyz, r0.xyzx, l(0.500000, -0.500000, 1.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
117: add r1.xyz, -r1.xyzx, r3.xyzx
118: div r0.x, l(1.000000, 1.000000, 1.000000, 1.000000), r1.z
119: mul r0.xy, r0.xxxx, r1.xyxx
120: mad r0.xy, -r0.zzzz, r0.xyxx, r2.xyxx
121: mov r0.z, v7.z
122: and r0.xyz, r0.xyzx, r0.wwww
123: mov o1, r0.zzzz
124: mov o0.xyz, r0.xyzx
125: ret