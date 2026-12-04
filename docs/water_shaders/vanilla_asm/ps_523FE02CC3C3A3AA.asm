ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[28], immediateIndexed
dcl_constantbuffer CB0[8], immediateIndexed
dcl_constantbuffer CB1[12], immediateIndexed
dcl_constantbuffer CB2[5], immediateIndexed
dcl_sampler s4
dcl_sampler s5
dcl_sampler s6
dcl_sampler s7
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t5
dcl_resource_texture2d (float,float,float,float) t6
dcl_resource_texture2d (float,float,float,float) t7
dcl_resource_texture2d (float,float,float,float) t11
dcl_input_ps_siv linear noperspective v0.xy, position
dcl_input_ps linear v1
dcl_input_ps linear v4
dcl_input_ps linear v5.xy
dcl_input_ps linear v6.xyz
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
  7: resinfo r1.zw, l(0.000000), t11.zwxy
  8: mul r1.zw, r1.zzzw, r1.xxxy
  9: round_ni r1.zw, r1.zzzw
 10: ftou r2.xy, r1.zwzz
 11: add r3, r1.zwzw, l(0.000000, 1.000000, 1.000000, 0.000000)
 12: ftou r3, r3.zwxy
 13: add r1.zw, r1.zzzw, l(0.000000, 0.000000, 1.000000, 1.000000)
 14: ftou r4.xy, r1.zwzz
 15: mov r2.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 16: ld r1.z, r2.xyzw, t11.xywz
 17: mov r2.xy, r3.zwzz
 18: mov r2.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 19: ld r1.w, r2.xyzw, t11.xyzw
 20: mov r3.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 21: ld r2.x, r3.xyzw, t11.wxyz
 22: mov r4.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 23: ld r2.y, r4.xyzw, t11.xwyz
 24: mad r1.z, r1.z, l(255.000000), l(-3.000000)
 25: mad r1.w, r1.w, l(255.000000), l(-3.000000)
 26: lt r1.zw, |r1.zzzw|, l(0.000000, 0.000000, 0.250000, 0.250000)
 27: mad r2.x, r2.x, l(255.000000), l(-3.000000)
 28: mad r2.y, r2.y, l(255.000000), l(-3.000000)
 29: lt r2.xy, |r2.xyxx|, l(0.250000, 0.250000, 0.000000, 0.000000)
 30: and r1.z, r1.w, r1.z
 31: and r1.z, r2.x, r1.z
 32: and r1.z, r2.y, r1.z
 33: discard_nz r1.z
 34: sample r1.z, r1.xyxx, t7.yzxw, s7
 35: ge r1.w, l(0.010000), r1.z
 36: if_nz r1.w
 37:   mul r2.z, r1.z, l(100.000000)
 38:   mov r3, cb12[24].xyzw
 39:   mov r4, cb12[25].xyzw
 40:   mov r5, cb12[26].xyzw
 41:   mov r6, cb12[27].xyzw
 42: else
 43:   mad r2.z, r1.z, l(1.010000), l(-0.010000)
 44:   mov r3, cb12[20].xyzw
 45:   mov r4, cb12[21].xyzw
 46:   mov r5, cb12[22].xyzw
 47:   mov r6, cb12[23].xyzw
 48: endif
 49: mul r1.x, r1.x, cb0[0].z
 50: mad r1.z, -r1.y, cb0[0].w, l(1.000000)
 51: mad r2.xy, r1.xzxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 52: mov r2.w, l(1.000000)
 53: dp4 r1.x, r3.xyzw, r2.xyzw
 54: dp4 r1.y, r4.xyzw, r2.xyzw
 55: dp4 r1.z, r5.xyzw, r2.xyzw
 56: dp4 r1.w, r6.xyzw, r2.xyzw
 57: div r1.xyz, r1.xyzx, r1.wwww
 58: dp3 r1.x, r1.xyzx, r1.xyzx
 59: sqrt r1.x, r1.x
 60: mul r0.xyz, -r0.xyzx, r1.xxxx
 61: dp3 r0.x, r0.xyzx, cb2[4].xyzx
 62: div r0.y, cb2[4].w, r0.x
 63: add r0.y, -r0.y, l(1.000000)
 64: mul r0.x, |r0.x|, r0.y
 65: div r0.x, r0.x, cb1[10].w
 66: add_sat r0.x, -r0.x, l(1.000000)
 67: add r0.y, -cb1[11].w, cb1[11].z
 68: add r0.x, r0.x, -cb1[11].w
 69: div r0.y, l(1.000000, 1.000000, 1.000000, 1.000000), r0.y
 70: mul_sat r0.x, r0.y, r0.x
 71: mad r0.y, r0.x, l(-2.000000), l(3.000000)
 72: mul r0.x, r0.x, r0.x
 73: mad r0.x, -r0.y, r0.x, l(1.000000)
 74: mul r0.x, r0.x, cb1[11].y
 75: mul r0.x, r0.x, l(0.500000)
 76: sample r0.yz, v4.xyxx, t4.zxyw, s4
 77: add r1.xy, r0.yzyy, r0.yzyy
 78: mad r0.yz, r0.yyzy, l(0.000000, 2.000000, 2.000000, 0.000000), l(0.000000, -1.000000, -1.000000, 0.000000)
 79: dp2 r0.y, r0.yzyy, r0.yzyy
 80: min r0.y, r0.y, l(1.000000)
 81: add r0.y, -r0.y, l(1.000000)
 82: sqrt r1.z, r0.y
 83: add r1.xyz, r1.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
 84: mad r1.xyz, cb1[9].xxxx, r1.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 85: sample r0.yz, v4.zwzz, t5.zxyw, s5
 86: mad r2.xy, r0.yzyy, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 87: dp2 r0.y, r2.xyxx, r2.xyxx
 88: min r0.y, r0.y, l(1.000000)
 89: add r0.y, -r0.y, l(1.000000)
 90: sqrt r2.z, r0.y
 91: sample r0.yz, v5.xyxx, t6.zxyw, s6
 92: mad r3.xy, r0.yzyy, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 93: dp2 r0.y, r3.xyxx, r3.xyxx
 94: min r0.y, r0.y, l(1.000000)
 95: add r0.y, -r0.y, l(1.000000)
 96: sqrt r3.z, r0.y
 97: mul r2.xyz, r2.xyzx, cb1[9].yyyy
 98: mul r3.xyz, r3.xyzx, cb1[9].zzzz
 99: mad r1.xyz, r2.xyzx, r0.wwww, r1.xyzx
100: mad r0.yzw, r3.xxyz, r0.wwww, r1.xxyz
101: dp3 r1.x, r0.yzwy, r0.yzwy
102: rsq r1.x, r1.x
103: mad r0.yzw, r0.yyzw, r1.xxxx, l(0.000000, -2147483648, -2147483648, -1.000000)
104: mad r0.xyz, r0.xxxx, r0.yzwy, l(0.000000, 0.000000, 1.000000, 0.000000)
105: dp3 r0.w, r0.xyzx, r0.xyzx
106: rsq r0.w, r0.w
107: mul r0.xyz, r0.wwww, r0.xyzx
108: dp3 r1.x, -v6.xyzx, -v6.xyzx
109: rsq r1.x, r1.x
110: mul r1.xyz, r1.xxxx, -v6.xyzx
111: mov r0.w, l(1.000000)
112: dp4 r2.x, cb12[0].xyzw, r0.xyzw
113: dp4 r2.y, cb12[1].xyzw, r0.xyzw
114: dp4 r2.z, cb12[2].xyzw, r0.xyzw
115: dp3 r0.x, -r1.xyzx, r2.xyzx
116: add r0.x, r0.x, r0.x
117: mad r0.xyz, r2.xyzx, -r0.xxxx, -r1.xyzx
118: mov r1.xyz, v6.xyzx
119: mov r1.w, l(1.000000)
120: dp4 r2.x, cb12[4].xyzw, r1.xyzw
121: dp4 r2.y, cb12[5].xyzw, r1.xyzw
122: dp4 r2.z, cb12[6].xyzw, r1.xyzw
123: dp4 r0.w, cb12[7].xyzw, r1.xyzw
124: div r1.xyz, r2.xyzx, r0.wwww
125: lt r0.w, cb0[7].y, r0.z
126: mad r2.xyz, r0.xyzx, l(1000.000000, 1000.000000, 1000.000000, 0.000000), v6.xyzx
127: mov r2.w, l(1.000000)
128: dp4 r0.x, cb12[4].xyzw, r2.xyzw
129: dp4 r0.y, cb12[5].xyzw, r2.xyzw
130: dp4 r0.z, cb12[6].xyzw, r2.xyzw
131: dp4 r1.w, cb12[7].xyzw, r2.xyzw
132: div r0.xyz, r0.xyzx, r1.wwww
133: mad r2.xy, r0.xyxx, l(0.500000, -0.500000, 0.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
134: mad r1.xyz, r1.xyzx, l(0.500000, -0.500000, 1.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
135: mad r3.xyz, r0.xyzx, l(0.500000, -0.500000, 1.000000, 0.000000), l(0.500000, 0.500000, 0.000000, 0.000000)
136: add r1.xyz, -r1.xyzx, r3.xyzx
137: div r0.x, l(1.000000, 1.000000, 1.000000, 1.000000), r1.z
138: mul r0.xy, r0.xxxx, r1.xyxx
139: mad r0.xy, -r0.zzzz, r0.xyxx, r2.xyxx
140: mov r0.z, v6.z
141: and r0.xyz, r0.xyzx, r0.wwww
142: mov o1, r0.zzzz
143: mov o0.xyz, r0.xyzx
144: ret