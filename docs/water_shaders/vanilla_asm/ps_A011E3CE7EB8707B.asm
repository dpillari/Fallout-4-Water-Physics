ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[47], immediateIndexed
dcl_constantbuffer CB0[8], immediateIndexed
dcl_constantbuffer CB1[14], immediateIndexed
dcl_sampler s1
dcl_sampler s4
dcl_sampler s5
dcl_sampler s6
dcl_sampler s9
dcl_sampler s10
dcl_resource_texture2d (float,float,float,float) t1
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t5
dcl_resource_texture2d (float,float,float,float) t6
dcl_resource_texture2d (float,float,float,float) t9
dcl_resource_texture2d (float,float,float,float) t10
dcl_resource_texture2d (float,float,float,float) t11
dcl_input_ps_siv linear noperspective v0.xy, position
dcl_input_ps linear v1
dcl_input_ps linear v4
dcl_input_ps linear v5.xy
dcl_input_ps linear v6.z
dcl_input_ps linear v7.xyz
dcl_output o0
dcl_temps 7
  0: add r0.x, v6.z, -cb1[12].y
  1: add r0.yz, -cb1[12].yyzy, cb1[12].xxwx
  2: div r0.y, l(1.000000, 1.000000, 1.000000, 1.000000), r0.y
  3: mul_sat r0.x, r0.y, r0.x
  4: mad r0.y, r0.x, l(-2.000000), l(3.000000)
  5: mul r0.x, r0.x, r0.x
  6: mad r0.x, -r0.y, r0.x, l(1.000000)
  7: log r0.x, r0.x
  8: mul r0.x, r0.x, l(0.330000)
  9: exp r0.x, r0.x
 10: mad r0.x, r0.x, r0.z, cb1[12].z
 11: add r0.x, -r0.x, l(1.000000)
 12: sample r0.yz, v5.xyxx, t6.zxyw, s6
 13: mad r1.xy, r0.yzyy, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 14: dp2 r0.y, r1.xyxx, r1.xyxx
 15: min r0.y, r0.y, l(1.000000)
 16: add r0.y, -r0.y, l(1.000000)
 17: sqrt r1.z, r0.y
 18: mul r0.yzw, r1.xxyz, cb1[9].zzzz
 19: sample r1.xy, v4.xyxx, t4.xyzw, s4
 20: mad r1.zw, r1.xxxy, l(0.000000, 0.000000, 2.000000, 2.000000), l(0.000000, 0.000000, -1.000000, -1.000000)
 21: add r2.xy, r1.xyxx, r1.xyxx
 22: dp2 r1.x, r1.zwzz, r1.zwzz
 23: min r1.x, r1.x, l(1.000000)
 24: add r1.x, -r1.x, l(1.000000)
 25: sqrt r2.z, r1.x
 26: add r1.xyz, r2.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
 27: mad r1.xyz, cb1[9].xxxx, r1.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 28: sample r2.xy, v4.zwzz, t5.xyzw, s5
 29: mad r2.xy, r2.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 30: dp2 r1.w, r2.xyxx, r2.xyxx
 31: min r1.w, r1.w, l(1.000000)
 32: add r1.w, -r1.w, l(1.000000)
 33: sqrt r2.z, r1.w
 34: mul r2.xyz, r2.xyzx, cb1[9].yyyy
 35: add r1.w, v1.w, l(-8192.000000)
 36: add r2.w, cb1[10].x, l(-8192.000000)
 37: div_sat r1.w, r1.w, r2.w
 38: mad r1.xyz, r2.xyzx, r1.wwww, r1.xyzx
 39: mad r0.yzw, r0.yyzw, r1.wwww, r1.xxyz
 40: dp3 r1.x, r0.yzwy, r0.yzwy
 41: rsq r1.x, r1.x
 42: mad r0.yzw, r0.yyzw, r1.xxxx, l(0.000000, -2147483648, -2147483648, -1.000000)
 43: add r1.x, -cb1[11].w, cb1[11].z
 44: div r1.x, l(1.000000, 1.000000, 1.000000, 1.000000), r1.x
 45: add r1.yz, v6.zzzz, -cb1[11].xxwx
 46: mul_sat r1.x, r1.x, r1.z
 47: mad r1.z, r1.x, l(-2.000000), l(3.000000)
 48: mul r1.x, r1.x, r1.x
 49: mad r1.x, -r1.z, r1.x, l(1.000000)
 50: mul r1.x, r1.x, cb1[11].y
 51: mad r0.yzw, r1.xxxx, r0.yyzw, l(0.000000, 0.000000, 0.000000, 1.000000)
 52: dp3 r1.x, r0.yzwy, r0.yzwy
 53: rsq r1.x, r1.x
 54: mul r2.xyz, r0.yzwy, r1.xxxx
 55: mul r0.y, r2.z, l(0.062500)
 56: mul r0.yz, r2.xxyx, r0.yyyy
 57: mad r0.y, v0.x, cb0[0].x, -r0.y
 58: mad r0.z, v0.y, cb0[0].y, r0.z
 59: resinfo r1.xz, l(0.000000), t11.xzyw
 60: mul r0.yz, r0.yyzy, r1.xxzx
 61: ftoi r3.xy, r0.yzyy
 62: mov r3.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 63: ld r0.y, r3.xyzw, t11.xwyz
 64: ld r3.xyz, r3.xyww, t1.xyzw
 65: mad r0.yz, r0.yyyy, l(0.000000, 255.000000, 255.000000, 0.000000), l(0.000000, -2.000000, -3.000000, 0.000000)
 66: lt r0.yz, |r0.yyzy|, l(0.000000, 0.250000, 0.250000, 0.000000)
 67: or r0.y, r0.z, r0.y
 68: mul r0.zw, v0.xxxy, cb0[0].xxxy
 69: sample r4.xyz, r0.zwzz, t1.xyzw, s1
 70: min r0.zw, r0.zzzw, cb0[1].xxxy
 71: movc r4.xyz, r0.yyyy, r3.xyzx, r4.xyzx
 72: add r5.xyz, cb1[6].xyzx, -cb1[7].xyzx
 73: mad r5.xyz, r4.xyzx, r5.xyzx, cb1[7].xyzx
 74: add r5.xyz, -r4.xyzx, r5.xyzx
 75: mul r5.xyz, r0.xxxx, r5.xyzx
 76: mad r4.xyz, cb1[6].wwww, r5.xyzx, r4.xyzx
 77: sample_l r5, r0.zwzz, t10.xyzw, s10, l(0.000000)
 78: sample_l r0, r0.zwzz, t9.xyzw, s9, l(0.000000)
 79: add r5, -r0.xyzw, r5.xyzw
 80: mad r0, cb0[7].xxxx, r5.xyzw, r0.xyzw
 81: dp3 r1.x, v1.xyzx, v1.xyzx
 82: rsq r1.x, r1.x
 83: mul r5.xyz, r1.xxxx, v1.xyzx
 84: dp3 r1.x, r5.xyzx, r2.xyzx
 85: add r1.x, r1.x, r1.x
 86: mad r1.x, r2.z, -r1.x, r5.z
 87: dp3_sat r1.z, -r5.xyzx, r2.xyzx
 88: add r1.z, -r1.z, l(1.000000)
 89: mad_sat r3.w, r1.x, l(1.900000), l(0.350000)
 90: add_sat r1.x, r1.x, l(0.750000)
 91: add r5.xyz, -cb1[3].xyzx, cb1[4].xyzx
 92: mad r5.xyz, r1.xxxx, r5.xyzx, cb1[3].xyzx
 93: add r6.xyz, -r5.xyzx, cb1[5].xyzx
 94: mad r5.xyz, r3.wwww, r6.xyzx, r5.xyzx
 95: add r0.xyz, r0.xyzx, -r5.xyzx
 96: mad r0.xyz, r0.wwww, r0.xyzx, r5.xyzx
 97: add r5.xyz, -r4.xyzx, r0.xyzx
 98: add r0.xyz, r0.xyzx, -cb1[2].xyzx
 99: mad r0.xyz, cb1[2].wwww, r0.xyzx, cb1[2].xyzx
100: mul r0.w, r1.z, r1.z
101: mul r0.w, r0.w, r0.w
102: mul r0.w, r0.w, r1.z
103: add r1.x, -cb1[13].z, l(1.000000)
104: mad r0.w, r1.x, r0.w, cb1[13].z
105: mul r0.w, r0.w, cb1[8].y
106: mad r4.xyz, r0.wwww, r5.xyzx, r4.xyzx
107: add r4.xyz, -r0.xyzx, r4.xyzx
108: mad r0.xyz, r1.wwww, r4.xyzx, r0.xyzx
109: mov r2.w, l(1.000000)
110: dp4 r4.x, cb12[0].xyzw, r2.xyzw
111: dp4 r4.y, cb12[1].xyzw, r2.xyzw
112: dp4 r4.z, cb12[2].xyzw, r2.xyzw
113: dp3_sat r0.w, r2.xyzx, l(-0.099000, -0.099000, 0.990000, 0.000000)
114: log r0.w, r0.w
115: mul r0.w, r0.w, cb1[0].w
116: exp r0.w, r0.w
117: dp3 r1.x, -v7.xyzx, -v7.xyzx
118: rsq r1.x, r1.x
119: mul r1.xzw, r1.xxxx, -v7.xxyz
120: dp3 r2.x, -r1.xzwx, r4.xyzx
121: add r2.x, r2.x, r2.x
122: mad r2.xyz, r4.xyzx, -r2.xxxx, -r1.xzwx
123: dp3 r1.x, -r1.xzwx, cb0[2].xyzx
124: max r1.x, r1.x, l(0.000000)
125: log r1.x, r1.x
126: mul r1.x, r1.x, cb0[3].w
127: exp r1.x, r1.x
128: mul r1.x, r1.x, cb0[2].w
129: dp3_sat r1.z, r2.xyzx, cb0[2].xyzx
130: log r1.z, r1.z
131: mul r1.z, r1.z, cb1[8].x
132: exp r1.z, r1.z
133: mul r2.xyz, cb0[2].wwww, cb0[3].xyzx
134: mul r4.xyz, r1.zzzz, r2.xyzx
135: mul r2.xyz, r0.wwww, r2.xyzx
136: mul r2.xyz, r2.xyzx, cb1[10].zzzz
137: mad r2.xyz, r4.xyzx, cb1[1].wwww, r2.xyzx
138: add r0.xyz, r0.xyzx, r2.xyzx
139: add r2.xyz, -r0.xyzx, r3.xyzx
140: add r0.w, -cb1[11].x, l(1.000000)
141: div r0.w, l(1.000000, 1.000000, 1.000000, 1.000000), r0.w
142: mul_sat r0.w, r0.w, r1.y
143: mad r1.y, r0.w, l(-2.000000), l(3.000000)
144: mul r0.w, r0.w, r0.w
145: mul r0.w, r0.w, r1.y
146: mad r0.xyz, r0.wwww, r2.xyzx, r0.xyzx
147: dp3 r0.w, v7.xyzx, v7.xyzx
148: sqrt r0.w, r0.w
149: mad r0.w, r0.w, cb12[41].x, -cb12[41].z
150: lt r1.y, l(0.750000), r0.w
151: add r1.z, -cb12[43].w, l(1.000000)
152: mov_sat r1.w, r0.w
153: lt r0.w, r0.w, l(0.015000)
154: add r2.x, r1.w, l(-0.750000)
155: mul r2.x, r2.x, l(4.000000)
156: mad r1.z, r2.x, r1.z, cb12[43].w
157: min r1.z, r1.z, l(1.000000)
158: movc r1.y, r1.y, r1.z, cb12[43].w
159: log r1.z, r1.w
160: mul r1.z, r1.z, cb12[42].w
161: exp r1.z, r1.z
162: min r1.y, r1.y, r1.z
163: add r2.xyz, -cb12[43].xyzx, cb12[45].xyzx
164: mad r2.xyz, r1.yyyy, r2.xyzx, cb12[43].xyzx
165: add r3.xyz, -cb12[42].xyzx, cb12[44].xyzx
166: mad r3.xyz, r1.yyyy, r3.xyzx, cb12[42].xyzx
167: add r2.xyz, r2.xyzx, -r3.xyzx
168: mov r4.xyz, v7.xyzx
169: mov r4.w, l(1.000000)
170: dp4 r1.z, cb12[14].xyzw, r4.xyzw
171: add r1.z, r1.z, cb12[35].z
172: mad_sat r4.xy, r1.zzzz, cb12[46].xyxx, -cb12[46].zwzz
173: add r1.z, -r4.x, r4.y
174: mad r1.z, r1.w, r1.z, r4.x
175: mul r1.w, r1.w, l(66.666672)
176: movc r0.w, r0.w, r1.w, l(1.000000)
177: mad r2.xyz, r1.zzzz, r2.xyzx, r3.xyzx
178: add r3.xyz, -r2.xyzx, cb0[3].xyzx
179: mad r2.xyz, r1.xxxx, r3.xyzx, r2.xyzx
180: add r2.xyz, -r0.xyzx, r2.xyzx
181: add r1.x, -r1.z, l(1.000000)
182: mad r1.x, r1.z, cb12[44].w, r1.x
183: mul r1.x, r1.x, r1.y
184: mul r0.w, r0.w, r1.x
185: mad o0.xyz, r0.wwww, r2.xyzx, r0.xyzx
186: mov o0.w, l(0.000000)
187: ret