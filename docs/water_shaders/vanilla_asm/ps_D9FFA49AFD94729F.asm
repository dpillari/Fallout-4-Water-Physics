ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[47], immediateIndexed
dcl_constantbuffer CB0[4], immediateIndexed
dcl_constantbuffer CB1[14], immediateIndexed
dcl_constantbuffer CB2[5], immediateIndexed
dcl_sampler s1
dcl_sampler s2
dcl_sampler s4
dcl_sampler s5
dcl_sampler s6
dcl_sampler s7
dcl_resource_texture2d (float,float,float,float) t1
dcl_resource_texture2d (float,float,float,float) t2
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t5
dcl_resource_texture2d (float,float,float,float) t6
dcl_resource_texture2d (float,float,float,float) t7
dcl_resource_texture2d (float,float,float,float) t11
dcl_input_ps_siv linear noperspective v0.xy, position
dcl_input_ps linear v1
dcl_input_ps linear v4
dcl_input_ps linear v5.xy
dcl_input_ps linear v6.xy
dcl_input_ps linear v7.xyz
dcl_output o0
dcl_temps 8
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
 22: mul r7.x, r1.x, cb0[0].z
 23: mad r7.z, -r1.y, cb0[0].w, l(1.000000)
 24: mad r2.xy, r7.xzxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 25: mov r2.w, l(1.000000)
 26: dp4 r3.x, r3.xyzw, r2.xyzw
 27: dp4 r3.y, r4.xyzw, r2.xyzw
 28: dp4 r3.z, r5.xyzw, r2.xyzw
 29: dp4 r1.z, r6.xyzw, r2.xyzw
 30: div r2.xyz, r3.xyzx, r1.zzzz
 31: dp3 r1.z, r2.xyzx, r2.xyzx
 32: sqrt r1.z, r1.z
 33: mul r2.xyz, -r0.xyzx, r1.zzzz
 34: dp3 r1.z, r2.xyzx, cb2[4].xyzx
 35: dp3 r1.w, r2.xyzx, r2.xyzx
 36: sqrt r1.w, r1.w
 37: div r2.x, cb2[4].w, r1.z
 38: add r2.x, -r2.x, l(1.000000)
 39: mul r1.w, r1.w, r2.x
 40: div r1.w, r1.w, cb1[10].w
 41: mul r1.z, |r1.z|, r2.x
 42: div r1.z, r1.z, cb1[10].w
 43: add_sat r1.zw, -r1.zzzw, l(0.000000, 0.000000, 1.000000, 1.000000)
 44: add r2.xy, -cb1[12].yzyy, cb1[12].xwxx
 45: add r1.w, r1.w, -cb1[12].y
 46: div r2.x, l(1.000000, 1.000000, 1.000000, 1.000000), r2.x
 47: mul_sat r1.w, r1.w, r2.x
 48: mad r2.x, r1.w, l(-2.000000), l(3.000000)
 49: mul r1.w, r1.w, r1.w
 50: mad r1.w, -r2.x, r1.w, l(1.000000)
 51: log r1.w, r1.w
 52: mul r1.w, r1.w, l(0.330000)
 53: exp r1.w, r1.w
 54: mad r1.w, r1.w, r2.y, cb1[12].z
 55: add r2.x, -cb1[11].x, l(1.000000)
 56: add r2.yz, r1.zzzz, -cb1[11].xxwx
 57: div r1.z, l(1.000000, 1.000000, 1.000000, 1.000000), r2.x
 58: mul_sat r1.z, r1.z, r2.y
 59: mad r2.x, r1.z, l(-2.000000), l(3.000000)
 60: mul r1.z, r1.z, r1.z
 61: mul r1.z, r1.z, r2.x
 62: add r2.x, -cb1[11].w, cb1[11].z
 63: div r2.x, l(1.000000, 1.000000, 1.000000, 1.000000), r2.x
 64: mul_sat r2.x, r2.x, r2.z
 65: mad r2.y, r2.x, l(-2.000000), l(3.000000)
 66: mul r2.x, r2.x, r2.x
 67: mad r2.x, -r2.y, r2.x, l(1.000000)
 68: mul r2.x, r2.x, cb1[11].y
 69: sample r2.yz, v4.xyxx, t4.zxyw, s4
 70: add r3.xy, r2.yzyy, r2.yzyy
 71: mad r2.yz, r2.yyzy, l(0.000000, 2.000000, 2.000000, 0.000000), l(0.000000, -1.000000, -1.000000, 0.000000)
 72: dp2 r2.y, r2.yzyy, r2.yzyy
 73: min r2.y, r2.y, l(1.000000)
 74: add r2.y, -r2.y, l(1.000000)
 75: sqrt r3.z, r2.y
 76: add r2.yzw, r3.xxyz, l(0.000000, -1.000000, -1.000000, -1.000000)
 77: mad r2.yzw, cb1[9].xxxx, r2.yyzw, l(0.000000, 0.000000, 0.000000, 1.000000)
 78: sample r3.xy, v4.zwzz, t5.xyzw, s5
 79: mad r3.xy, r3.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 80: dp2 r3.w, r3.xyxx, r3.xyxx
 81: min r3.w, r3.w, l(1.000000)
 82: add r3.w, -r3.w, l(1.000000)
 83: sqrt r3.z, r3.w
 84: sample r4.xy, v5.xyxx, t6.xyzw, s6
 85: mad r4.xy, r4.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 86: dp2 r3.w, r4.xyxx, r4.xyxx
 87: min r3.w, r3.w, l(1.000000)
 88: add r3.w, -r3.w, l(1.000000)
 89: sqrt r4.z, r3.w
 90: mul r3.xyz, r3.xyzx, cb1[9].yyyy
 91: mul r4.xyz, r4.xyzx, cb1[9].zzzz
 92: mad r2.yzw, r3.xxyz, r0.wwww, r2.yyzw
 93: mad r2.yzw, r4.xxyz, r0.wwww, r2.yyzw
 94: dp3 r3.x, r2.yzwy, r2.yzwy
 95: rsq r3.x, r3.x
 96: sample r3.yz, v6.xyxx, t2.xzwy, s2
 97: add r3.yz, r3.yyzy, l(0.000000, -0.500000, -0.500000, 0.000000)
 98: mul r4.xy, r3.yzyy, cb1[9].wwww
 99: mov r4.z, l(0.040000)
100: dp3 r3.y, r4.xyzx, r4.xyzx
101: rsq r3.y, r3.y
102: mul r3.yzw, r3.yyyy, r4.xxyz
103: mad r2.yzw, r2.yyzw, r3.xxxx, -r3.yyzw
104: mad r2.yzw, r3.wwww, r2.yyzw, r3.yyzw
105: add r2.yzw, r2.yyzw, l(0.000000, -2147483648, -2147483648, -1.000000)
106: mad r2.xyz, r2.xxxx, r2.yzwy, l(0.000000, 0.000000, 1.000000, 0.000000)
107: dp3 r2.w, r2.xyzx, r2.xyzx
108: rsq r2.w, r2.w
109: mul r2.xyz, r2.wwww, r2.xyzx
110: dp3_sat r2.w, -r0.xyzx, r2.xyzx
111: add r2.w, -r2.w, l(1.000000)
112: add r3.x, -cb1[13].z, l(1.000000)
113: mul r3.y, r2.w, r2.w
114: mul r3.y, r3.y, r3.y
115: mul r2.w, r2.w, r3.y
116: mad r2.w, r3.x, r2.w, cb1[13].z
117: dp3 r0.x, r0.xyzx, r2.xyzx
118: add r0.x, r0.x, r0.x
119: mad r0.x, r2.z, -r0.x, r0.z
120: add_sat r0.y, r0.x, l(0.750000)
121: add r3.xyz, -cb1[3].xyzx, cb1[4].xyzx
122: mad r3.xyz, r0.yyyy, r3.xyzx, cb1[3].xyzx
123: mad_sat r0.x, r0.x, l(1.900000), l(0.350000)
124: add r4.xyz, -r3.xyzx, cb1[5].xyzx
125: mad r0.xyz, r0.xxxx, r4.xyzx, r3.xyzx
126: add r3.xyz, r0.xyzx, -cb1[2].xyzx
127: mad r3.xyz, cb1[2].wwww, r3.xyzx, cb1[2].xyzx
128: resinfo r4.xy, l(0.000000), t11.xyzw
129: mul r2.z, r2.z, l(0.062500)
130: mul r2.xy, r2.xyxx, r2.zzzz
131: mad r2.x, v0.x, cb0[0].x, -r2.x
132: mul r2.x, r4.x, r2.x
133: ftoi r5.x, r2.x
134: mad r2.x, v0.y, cb0[0].y, r2.y
135: mul r2.x, r4.y, r2.x
136: ftoi r5.y, r2.x
137: sample r2.xyz, r1.xyxx, t1.xyzw, s1
138: mov r5.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
139: ld r4.xyz, r5.xyww, t1.xyzw
140: ld r1.x, r5.xyzw, t11.wxyz
141: mad r1.xy, r1.xxxx, l(255.000000, 255.000000, 0.000000, 0.000000), l(-2.000000, -3.000000, 0.000000, 0.000000)
142: lt r1.xy, |r1.xyxx|, l(0.250000, 0.250000, 0.000000, 0.000000)
143: or r1.x, r1.y, r1.x
144: movc r2.xyz, r1.xxxx, r4.xyzx, r2.xyzx
145: add r5.xyz, cb1[6].xyzx, -cb1[7].xyzx
146: mad r5.xyz, r2.xyzx, r5.xyzx, cb1[7].xyzx
147: add r1.x, -r1.w, l(1.000000)
148: add r5.xyz, -r2.xyzx, r5.xyzx
149: mul r1.xyw, r1.xxxx, r5.xyxz
150: mad r1.xyw, cb1[6].wwww, r1.xyxw, r2.xyxz
151: mov r5.xyz, v7.xyzx
152: mov r5.w, l(1.000000)
153: dp4 r2.x, cb12[14].xyzw, r5.xyzw
154: add r2.x, r2.x, cb12[35].z
155: dp3 r2.y, v7.xyzx, v7.xyzx
156: sqrt r2.y, r2.y
157: mad r2.y, r2.y, cb12[41].x, -cb12[41].z
158: mov_sat r2.z, r2.y
159: mad_sat r5.xy, r2.xxxx, cb12[46].xyxx, -cb12[46].zwzz
160: add r2.x, -r5.x, r5.y
161: mad r2.x, r2.z, r2.x, r5.x
162: lt r3.w, l(0.750000), r2.y
163: add r4.w, r2.z, l(-0.750000)
164: mul r4.w, r4.w, l(4.000000)
165: add r5.x, -cb12[43].w, l(1.000000)
166: mad r4.w, r4.w, r5.x, cb12[43].w
167: min r4.w, r4.w, l(1.000000)
168: movc r3.w, r3.w, r4.w, cb12[43].w
169: lt r2.y, r2.y, l(0.015000)
170: mul r4.w, r2.z, l(66.666672)
171: movc r2.y, r2.y, r4.w, l(1.000000)
172: log r2.z, r2.z
173: mul r2.z, r2.z, cb12[42].w
174: exp r2.z, r2.z
175: min r2.z, r3.w, r2.z
176: add r3.w, -r2.x, l(1.000000)
177: mad r3.w, r2.x, cb12[44].w, r3.w
178: add r5.xyz, -cb12[42].xyzx, cb12[44].xyzx
179: mad r5.xyz, r2.zzzz, r5.xyzx, cb12[42].xyzx
180: add r6.xyz, -cb12[43].xyzx, cb12[45].xyzx
181: mad r6.xyz, r2.zzzz, r6.xyzx, cb12[43].xyzx
182: add r6.xyz, -r5.xyzx, r6.xyzx
183: mad r5.xyz, r2.xxxx, r6.xyzx, r5.xyzx
184: mul r2.x, r2.z, r3.w
185: mul r2.x, r2.y, r2.x
186: dp3 r2.y, -v7.xyzx, -v7.xyzx
187: rsq r2.y, r2.y
188: mul r6.xyz, r2.yyyy, -v7.xyzx
189: dp3 r2.y, -r6.xyzx, cb0[2].xyzx
190: max r2.y, r2.y, l(0.000000)
191: log r2.y, r2.y
192: mul r2.y, r2.y, cb0[3].w
193: exp r2.y, r2.y
194: mul r2.y, r2.y, cb0[2].w
195: add r6.xyz, -r5.xyzx, cb0[3].xyzx
196: mad r5.xyz, r2.yyyy, r6.xyzx, r5.xyzx
197: mul r2.y, r2.w, cb1[8].y
198: add r0.xyz, r0.xyzx, -r1.xywx
199: mad r0.xyz, r2.yyyy, r0.xyzx, r1.xywx
200: add r0.xyz, -r3.xyzx, r0.xyzx
201: mad r0.xyz, r0.wwww, r0.xyzx, r3.xyzx
202: add r1.xyw, -r0.xyxz, r4.xyxz
203: mad r0.xyz, r1.zzzz, r1.xywx, r0.xyzx
204: add r1.xyz, -r0.xyzx, r5.xyzx
205: mad o0.xyz, r2.xxxx, r1.xyzx, r0.xyzx
206: mov o0.w, l(0.000000)
207: ret