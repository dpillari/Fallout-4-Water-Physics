ps_5_0
dcl_globalFlags 0x1
dcl_constantbuffer CB12[47], immediateIndexed
dcl_constantbuffer CB0[4], immediateIndexed
dcl_constantbuffer CB1[14], immediateIndexed
dcl_sampler s1
dcl_sampler s4
dcl_sampler s5
dcl_sampler s6
dcl_resource_texture2d (float,float,float,float) t1
dcl_resource_texture2d (float,float,float,float) t4
dcl_resource_texture2d (float,float,float,float) t5
dcl_resource_texture2d (float,float,float,float) t6
dcl_resource_texture2d (float,float,float,float) t11
dcl_input_ps_siv linear noperspective v0.xy, position
dcl_input_ps linear v1
dcl_input_ps linear v4
dcl_input_ps linear v5.xy
dcl_input_ps linear v6.xyz
dcl_output o0
dcl_temps 6
  0: sample r0.xy, v5.xyxx, t6.xyzw, s6
  1: mad r0.xy, r0.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
  2: dp2 r0.w, r0.xyxx, r0.xyxx
  3: min r0.w, r0.w, l(1.000000)
  4: add r0.w, -r0.w, l(1.000000)
  5: sqrt r0.z, r0.w
  6: mul r0.xyz, r0.xyzx, cb1[9].zzzz
  7: sample r1.xy, v4.xyxx, t4.xyzw, s4
  8: mad r1.zw, r1.xxxy, l(0.000000, 0.000000, 2.000000, 2.000000), l(0.000000, 0.000000, -1.000000, -1.000000)
  9: add r2.xy, r1.xyxx, r1.xyxx
 10: dp2 r0.w, r1.zwzz, r1.zwzz
 11: min r0.w, r0.w, l(1.000000)
 12: add r0.w, -r0.w, l(1.000000)
 13: sqrt r2.z, r0.w
 14: add r1.xyz, r2.xyzx, l(-1.000000, -1.000000, -1.000000, 0.000000)
 15: mad r1.xyz, cb1[9].xxxx, r1.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 16: sample r2.xy, v4.zwzz, t5.xyzw, s5
 17: mad r2.xy, r2.xyxx, l(2.000000, 2.000000, 0.000000, 0.000000), l(-1.000000, -1.000000, 0.000000, 0.000000)
 18: dp2 r0.w, r2.xyxx, r2.xyxx
 19: min r0.w, r0.w, l(1.000000)
 20: add r0.w, -r0.w, l(1.000000)
 21: sqrt r2.z, r0.w
 22: mul r2.xyz, r2.xyzx, cb1[9].yyyy
 23: add r0.w, v1.w, l(-8192.000000)
 24: add r1.w, cb1[10].x, l(-8192.000000)
 25: div_sat r0.w, r0.w, r1.w
 26: mad r1.xyz, r2.xyzx, r0.wwww, r1.xyzx
 27: mad r0.xyz, r0.xyzx, r0.wwww, r1.xyzx
 28: dp3 r1.x, r0.xyzx, r0.xyzx
 29: rsq r1.x, r1.x
 30: mad r0.xyz, r0.xyzx, r1.xxxx, l(-2147483648, -2147483648, -1.000000, 0.000000)
 31: add r1.x, r0.w, l(-1.000000)
 32: add r1.y, -cb1[8].z, l(1.000000)
 33: mad_sat r1.x, -r1.x, r1.y, cb1[8].z
 34: add r1.y, -r1.x, l(1.000000)
 35: add r1.x, r1.x, -cb1[12].y
 36: add r1.yz, r1.yyyy, -cb1[11].xxwx
 37: add r1.w, -cb1[11].w, cb1[11].z
 38: div r1.w, l(1.000000, 1.000000, 1.000000, 1.000000), r1.w
 39: mul_sat r1.z, r1.w, r1.z
 40: mad r1.w, r1.z, l(-2.000000), l(3.000000)
 41: mul r1.z, r1.z, r1.z
 42: mad r1.z, -r1.w, r1.z, l(1.000000)
 43: mul r1.z, r1.z, cb1[11].y
 44: mad r0.xyz, r1.zzzz, r0.xyzx, l(0.000000, 0.000000, 1.000000, 0.000000)
 45: dp3 r1.z, r0.xyzx, r0.xyzx
 46: rsq r1.z, r1.z
 47: mul r2.xyz, r0.xyzx, r1.zzzz
 48: mul r0.x, r2.z, l(0.062500)
 49: mul r0.xy, r2.xyxx, r0.xxxx
 50: mad r0.x, v0.x, cb0[0].x, -r0.x
 51: mad r0.y, v0.y, cb0[0].y, r0.y
 52: resinfo r1.zw, l(0.000000), t11.zwxy
 53: mul r0.xy, r0.xyxx, r1.zwzz
 54: ftoi r3.xy, r0.xyxx
 55: mov r3.zw, l(0.000000, 0.000000, 0.000000, 0.000000)
 56: ld r0.x, r3.xyzw, t11.wxyz
 57: ld r3.xyz, r3.xyww, t1.xyzw
 58: mad r0.xy, r0.xxxx, l(255.000000, 255.000000, 0.000000, 0.000000), l(-2.000000, -3.000000, 0.000000, 0.000000)
 59: lt r0.xy, |r0.xyxx|, l(0.250000, 0.250000, 0.000000, 0.000000)
 60: or r0.x, r0.y, r0.x
 61: mul r0.yz, v0.xxyx, cb0[0].xxyx
 62: sample r4.xyz, r0.yzyy, t1.xyzw, s1
 63: movc r0.xyz, r0.xxxx, r3.xyzx, r4.xyzx
 64: add r4.xyz, cb1[6].xyzx, -cb1[7].xyzx
 65: mad r4.xyz, r0.xyzx, r4.xyzx, cb1[7].xyzx
 66: add r4.xyz, -r0.xyzx, r4.xyzx
 67: add r1.zw, -cb1[12].yyyz, cb1[12].xxxw
 68: div r1.z, l(1.000000, 1.000000, 1.000000, 1.000000), r1.z
 69: mul_sat r1.x, r1.z, r1.x
 70: mad r1.z, r1.x, l(-2.000000), l(3.000000)
 71: mul r1.x, r1.x, r1.x
 72: mad r1.x, -r1.z, r1.x, l(1.000000)
 73: log r1.x, r1.x
 74: mul r1.x, r1.x, l(0.330000)
 75: exp r1.x, r1.x
 76: mad r1.x, r1.x, r1.w, cb1[12].z
 77: add r1.x, -r1.x, l(1.000000)
 78: mul r1.xzw, r4.xxyz, r1.xxxx
 79: mad r0.xyz, cb1[6].wwww, r1.xzwx, r0.xyzx
 80: dp3 r1.x, v1.xyzx, v1.xyzx
 81: rsq r1.x, r1.x
 82: mul r1.xzw, r1.xxxx, v1.xxyz
 83: dp3 r3.w, r1.xzwx, r2.xyzx
 84: add r3.w, r3.w, r3.w
 85: mad r3.w, r2.z, -r3.w, r1.w
 86: dp3_sat r1.x, -r1.xzwx, r2.xyzx
 87: add r1.x, -r1.x, l(1.000000)
 88: mad_sat r1.z, r3.w, l(1.900000), l(0.350000)
 89: add_sat r1.w, r3.w, l(0.750000)
 90: add r4.xyz, -cb1[3].xyzx, cb1[4].xyzx
 91: mad r4.xyz, r1.wwww, r4.xyzx, cb1[3].xyzx
 92: add r5.xyz, -r4.xyzx, cb1[5].xyzx
 93: mad r4.xyz, r1.zzzz, r5.xyzx, r4.xyzx
 94: add r5.xyz, -r0.xyzx, r4.xyzx
 95: add r4.xyz, r4.xyzx, -cb1[2].xyzx
 96: mad r4.xyz, cb1[2].wwww, r4.xyzx, cb1[2].xyzx
 97: mul r1.z, r1.x, r1.x
 98: mul r1.z, r1.z, r1.z
 99: mul r1.x, r1.z, r1.x
100: add r1.z, -cb1[13].z, l(1.000000)
101: mad r1.x, r1.z, r1.x, cb1[13].z
102: mul r1.x, r1.x, cb1[8].y
103: mad r0.xyz, r1.xxxx, r5.xyzx, r0.xyzx
104: add r0.xyz, -r4.xyzx, r0.xyzx
105: mad r0.xyz, r0.wwww, r0.xyzx, r4.xyzx
106: mov r2.w, l(1.000000)
107: dp4 r4.x, cb12[0].xyzw, r2.xyzw
108: dp4 r4.y, cb12[1].xyzw, r2.xyzw
109: dp4 r4.z, cb12[2].xyzw, r2.xyzw
110: dp3_sat r0.w, r2.xyzx, l(-0.099000, -0.099000, 0.990000, 0.000000)
111: log r0.w, r0.w
112: mul r0.w, r0.w, cb1[0].w
113: exp r0.w, r0.w
114: dp3 r1.x, -v6.xyzx, -v6.xyzx
115: rsq r1.x, r1.x
116: mul r1.xzw, r1.xxxx, -v6.xxyz
117: dp3 r2.x, -r1.xzwx, r4.xyzx
118: add r2.x, r2.x, r2.x
119: mad r2.xyz, r4.xyzx, -r2.xxxx, -r1.xzwx
120: dp3 r1.x, -r1.xzwx, cb0[2].xyzx
121: max r1.x, r1.x, l(0.000000)
122: log r1.x, r1.x
123: mul r1.x, r1.x, cb0[3].w
124: exp r1.x, r1.x
125: mul r1.x, r1.x, cb0[2].w
126: dp3_sat r1.z, r2.xyzx, cb0[2].xyzx
127: log r1.z, r1.z
128: mul r1.z, r1.z, cb1[8].x
129: exp r1.z, r1.z
130: mul r2.xyz, cb0[2].wwww, cb0[3].xyzx
131: mul r4.xyz, r1.zzzz, r2.xyzx
132: mul r2.xyz, r0.wwww, r2.xyzx
133: mul r2.xyz, r2.xyzx, cb1[10].zzzz
134: mad r2.xyz, r4.xyzx, cb1[1].wwww, r2.xyzx
135: add r0.xyz, r0.xyzx, r2.xyzx
136: add r2.xyz, -r0.xyzx, r3.xyzx
137: add r0.w, -cb1[11].x, l(1.000000)
138: div r0.w, l(1.000000, 1.000000, 1.000000, 1.000000), r0.w
139: mul_sat r0.w, r0.w, r1.y
140: mad r1.y, r0.w, l(-2.000000), l(3.000000)
141: mul r0.w, r0.w, r0.w
142: mul r0.w, r0.w, r1.y
143: mad r0.xyz, r0.wwww, r2.xyzx, r0.xyzx
144: dp3 r0.w, v6.xyzx, v6.xyzx
145: sqrt r0.w, r0.w
146: mad r0.w, r0.w, cb12[41].x, -cb12[41].z
147: lt r1.y, l(0.750000), r0.w
148: add r1.z, -cb12[43].w, l(1.000000)
149: mov_sat r1.w, r0.w
150: lt r0.w, r0.w, l(0.015000)
151: add r2.x, r1.w, l(-0.750000)
152: mul r2.x, r2.x, l(4.000000)
153: mad r1.z, r2.x, r1.z, cb12[43].w
154: min r1.z, r1.z, l(1.000000)
155: movc r1.y, r1.y, r1.z, cb12[43].w
156: log r1.z, r1.w
157: mul r1.z, r1.z, cb12[42].w
158: exp r1.z, r1.z
159: min r1.y, r1.y, r1.z
160: add r2.xyz, -cb12[43].xyzx, cb12[45].xyzx
161: mad r2.xyz, r1.yyyy, r2.xyzx, cb12[43].xyzx
162: add r3.xyz, -cb12[42].xyzx, cb12[44].xyzx
163: mad r3.xyz, r1.yyyy, r3.xyzx, cb12[42].xyzx
164: add r2.xyz, r2.xyzx, -r3.xyzx
165: mov r4.xyz, v6.xyzx
166: mov r4.w, l(1.000000)
167: dp4 r1.z, cb12[14].xyzw, r4.xyzw
168: add r1.z, r1.z, cb12[35].z
169: mad_sat r4.xy, r1.zzzz, cb12[46].xyxx, -cb12[46].zwzz
170: add r1.z, -r4.x, r4.y
171: mad r1.z, r1.w, r1.z, r4.x
172: mul r1.w, r1.w, l(66.666672)
173: movc r0.w, r0.w, r1.w, l(1.000000)
174: mad r2.xyz, r1.zzzz, r2.xyzx, r3.xyzx
175: add r3.xyz, -r2.xyzx, cb0[3].xyzx
176: mad r2.xyz, r1.xxxx, r3.xyzx, r2.xyzx
177: add r2.xyz, -r0.xyzx, r2.xyzx
178: add r1.x, -r1.z, l(1.000000)
179: mad r1.x, r1.z, cb12[44].w, r1.x
180: mul r1.x, r1.x, r1.y
181: mul r0.w, r0.w, r1.x
182: mad o0.xyz, r0.wwww, r2.xyzx, r0.xyzx
183: mov o0.w, l(0.000000)
184: ret