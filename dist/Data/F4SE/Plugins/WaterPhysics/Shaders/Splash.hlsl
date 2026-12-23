// WaterPhysics shader splashes: bullet, grenade and mini nuke splashes drawn on the GPU.
//
// One instanced draw of camera-facing quads. The plugin only sends where and when each
// splash started; every particle's motion is worked out here from its launch values
// (ballistic flight under gravity), so the CPU does nothing per frame.
//
// Per splash: spray sheets (the rising and collapsing column), droplets (fly out and fall
// back into the water) and mist puffs (drift with the wind and fade). Drawn right after the
// water, depth-tested against the scene, never writing depth.

#include "WaterInject.hlsli"

cbuffer PerFrame : register(b12) { float4 cb12[47]; }  // the game's per-frame camera buffer

#define WP_MAX_SPLASH 32
cbuffer WPSplash : register(b13)
{
	float4 spA[WP_MAX_SPLASH];  // x, y, water z, start time
	float4 spB[WP_MAX_SPLASH];  // column height (units), seed, kind (0 bullet, 1 grenade, 2 mini nuke), brightness
	float4 spG;                 // x: splash count, y: mist strength, z: -, w: -
};

static const uint kPer = 256;  // particles per splash (instances)

struct VOut
{
	float4 pos  : SV_Position;
	float2 uv   : TEXCOORD0;
	float4 col  : TEXCOORD1;   // rgb light, a opacity
	float4 info : TEXCOORD2;   // type (0 sheet, 1 droplet, 2 mist), seed, age, -
};

float H1(float n) { return frac(sin(n) * 43758.5453); }

float4x4 Inverse(float4x4 m)
{
	float n11 = m[0][0], n12 = m[1][0], n13 = m[2][0], n14 = m[3][0];
	float n21 = m[0][1], n22 = m[1][1], n23 = m[2][1], n24 = m[3][1];
	float n31 = m[0][2], n32 = m[1][2], n33 = m[2][2], n34 = m[3][2];
	float n41 = m[0][3], n42 = m[1][3], n43 = m[2][3], n44 = m[3][3];

	float t11 = n23 * n34 * n42 - n24 * n33 * n42 + n24 * n32 * n43 - n22 * n34 * n43 - n23 * n32 * n44 + n22 * n33 * n44;
	float t12 = n14 * n33 * n42 - n13 * n34 * n42 - n14 * n32 * n43 + n12 * n34 * n43 + n13 * n32 * n44 - n12 * n33 * n44;
	float t13 = n13 * n24 * n42 - n14 * n23 * n42 + n14 * n22 * n43 - n12 * n24 * n43 - n13 * n22 * n44 + n12 * n23 * n44;
	float t14 = n14 * n23 * n32 - n13 * n24 * n32 - n14 * n22 * n33 + n12 * n24 * n33 + n13 * n22 * n34 - n12 * n23 * n34;

	float det  = n11 * t11 + n21 * t12 + n31 * t13 + n41 * t14;
	float idet = 1.0 / det;

	float4x4 r;
	r[0][0] = t11 * idet;
	r[0][1] = (n24 * n33 * n41 - n23 * n34 * n41 - n24 * n31 * n43 + n21 * n34 * n43 + n23 * n31 * n44 - n21 * n33 * n44) * idet;
	r[0][2] = (n22 * n34 * n41 - n24 * n32 * n41 + n24 * n31 * n42 - n21 * n34 * n42 - n22 * n31 * n44 + n21 * n32 * n44) * idet;
	r[0][3] = (n23 * n32 * n41 - n22 * n33 * n41 - n23 * n31 * n42 + n21 * n33 * n42 + n22 * n31 * n43 - n21 * n32 * n43) * idet;
	r[1][0] = t12 * idet;
	r[1][1] = (n13 * n34 * n41 - n14 * n33 * n41 + n14 * n31 * n43 - n11 * n34 * n43 - n13 * n31 * n44 + n11 * n33 * n44) * idet;
	r[1][2] = (n14 * n32 * n41 - n12 * n34 * n41 - n14 * n31 * n42 + n11 * n34 * n42 + n12 * n31 * n44 - n11 * n32 * n44) * idet;
	r[1][3] = (n12 * n33 * n41 - n13 * n32 * n41 + n13 * n31 * n42 - n11 * n33 * n42 - n12 * n31 * n43 + n11 * n32 * n43) * idet;
	r[2][0] = t13 * idet;
	r[2][1] = (n14 * n23 * n41 - n13 * n24 * n41 - n14 * n21 * n43 + n11 * n24 * n43 + n13 * n21 * n44 - n11 * n23 * n44) * idet;
	r[2][2] = (n12 * n24 * n41 - n14 * n22 * n41 + n14 * n21 * n42 - n11 * n24 * n42 - n12 * n21 * n44 + n11 * n22 * n44) * idet;
	r[2][3] = (n13 * n22 * n41 - n12 * n23 * n41 - n13 * n21 * n42 + n11 * n23 * n42 + n12 * n21 * n43 - n11 * n22 * n43) * idet;
	r[3][0] = t14 * idet;
	r[3][1] = (n13 * n24 * n31 - n14 * n23 * n31 + n14 * n21 * n33 - n11 * n24 * n33 - n13 * n21 * n34 + n11 * n23 * n34) * idet;
	r[3][2] = (n14 * n22 * n31 - n12 * n24 * n31 - n14 * n21 * n32 + n11 * n24 * n32 + n12 * n21 * n34 - n11 * n22 * n34) * idet;
	r[3][3] = (n12 * n23 * n31 - n13 * n22 * n31 + n13 * n21 * n32 - n11 * n23 * n32 - n12 * n21 * n33 + n11 * n22 * n33) * idet;
	return r;
}

VOut VSMain(uint vid : SV_VertexID, uint iid : SV_InstanceID)
{
	static const float2 C[6] = { float2(-1, -1), float2(1, -1), float2(1, 1), float2(-1, -1), float2(1, 1), float2(-1, 1) };
	VOut o;
	o.pos  = float4(0, 0, -2, 1);  // outside the view: dropped
	o.uv   = C[vid % 6];
	o.col  = 0;
	o.info = 0;

	const uint si = iid / kPer, pi = iid % kPer;
	if (si >= (uint)spG.x) return o;
	const float4 A = spA[si], B = spB[si];
	const float  t = wpParams.z - A.w;
	if (t < 0.0) return o;

	const float  H    = max(B.x, 5.0);
	const float  kind = B.z;
	const float  seed = B.y * 17.0 + pi * 1.6180339;
	const float  g    = 686.0;                           // gravity, units/s^2
	const float  v0   = sqrt(2.0 * g * H);               // launch speed that reaches H
	const float  lifeC = 2.0 * v0 / g;                   // column up and down
	const float3 base = A.xyz;
	const float2 wind = float2(cos(wpSwell.w), sin(wpSwell.w)) * 35.0;
	const float  r1 = H1(seed * 12.9898), r2 = H1(seed * 78.233), r3 = H1(seed * 37.719), r4 = H1(seed * 91.317), r5 = H1(seed * 5.137);

	const uint nCol  = kind < 0.5 ? 2 : (kind < 1.5 ? 10 : 16);
	const uint nDrop = kind < 0.5 ? 26 : (kind < 1.5 ? 150 : 180);
	const uint nMist = kind < 0.5 ? 0 : (uint)((kind < 1.5 ? 28.0 : 60.0) * saturate(spG.y));

	float3 P;
	float  sx, sy, alpha, type;
	bool   cyl = false;
	if (pi < nCol) {
		// Spray sheet: a ragged vertical sheet from the water up to the column top.
		type = 0.0;
		const float v   = v0 * (0.7 + 0.4 * r1);
		const float top = max(v * t - 0.5 * g * t * t, 0.0);
		const float life = 2.0 * v / g;
		if (t > life * 1.05 || top < 1.0) return o;
		const float ang = r2 * 6.2831853;
		const float off = H * 0.05 * r3;
		const float k   = t / life;
		P  = float3(base.xy + float2(cos(ang), sin(ang)) * off, base.z + top * 0.5);
		sx = H * (0.07 + 0.07 * r4) * (1.0 + 1.2 * k);
		sy = top * 0.5 + 2.0;
		alpha = (0.55 + 0.3 * r5) * (1.0 - smoothstep(0.5, 1.0, k)) * smoothstep(0.0, 0.04, t);
		cyl = true;
	} else if (pi < nCol + nDrop) {
		// Droplet: thrown up and out, falls back into the water.
		type = 1.0;
		const float delay = r4 * 0.3 * lifeC * 0.5;
		const float td = t - delay;
		if (td < 0.0) return o;
		const float ang = r1 * 6.2831853;
		const float vr  = v0 * (0.08 + 0.42 * r2);
		const float vz  = v0 * (0.25 + 0.7 * r3);
		const float z   = vz * td - 0.5 * g * td * td;
		if (z < -1.0) return o;  // back in the water
		P  = base + float3(cos(ang) * vr * td + wind.x * td * 0.3, sin(ang) * vr * td + wind.y * td * 0.3, z);
		sx = sy = max(1.0, H * 0.011) * (0.5 + r5);
		alpha = 0.85;
	} else if (pi < nCol + nDrop + nMist) {
		// Mist puff: rises off the column, spreads, drifts with the wind and fades.
		type = 2.0;
		const float tm  = t - lifeC * (0.12 + 0.35 * r1);
		const float dur = (kind > 1.5 ? 6.0 : 3.5) + 2.0 * r2;
		if (tm < 0.0 || tm > dur) return o;
		const float ang = r4 * 6.2831853;
		const float rad = H * 0.3 * r5;
		P  = base + float3(cos(ang) * rad + wind.x * tm, sin(ang) * rad + wind.y * tm, H * (0.35 + 0.6 * r3) + 15.0 * tm);
		sx = sy = H * (0.10 + 0.10 * H1(seed * 7.7)) * (1.0 + 0.45 * tm);
		alpha = 0.2 * saturate(spG.y) * (1.0 - tm / dur) * smoothstep(0.0, 0.5, tm);
	} else {
		return o;
	}

	// Camera: the game's inverse view-projection (screen -> camera-relative world) and the
	// reference point everything is drawn relative to (cb12[35]).
	const float4x4 inv  = float4x4(cb12[20], cb12[21], cb12[22], cb12[23]);
	const float4   eyeH = float4(cb12[20].z, cb12[21].z, cb12[22].z, cb12[23].z);
	const float3   eye  = abs(eyeH.w) > 1e-6 ? eyeH.xyz / eyeH.w : 0.0;
	const float3   rel  = P - cb12[35].xyz;
	const float3   view = normalize(rel - eye);
	float3 right = cross(view, float3(0, 0, 1));
	right = dot(right, right) > 1e-6 ? normalize(right) : float3(1, 0, 0);
	const float3 up = cyl ? float3(0, 0, 1) : normalize(cross(right, view));

	// Don't let a puff fill the screen when the camera is inside it.
	const float dist = length(rel - eye);
	if (type > 1.5) alpha *= saturate((dist - sx * 0.6) / max(sx, 1.0));

	const float3   corner = rel + right * (o.uv.x * sx) + up * (o.uv.y * sy);
	const float4x4 fwd    = Inverse(inv);
	const float4   c      = mul(fwd, float4(corner, 1.0));
	// The game's depth: the inverse matrix expects z' = d * 1.01 - 0.01.
	const float    d      = (c.z / c.w + 0.01) / 1.01;
	o.pos = float4(c.xy, d * c.w, c.w);

	// Light: sunlit white water, brighter looking towards the sun (light through the spray).
	const float3 sunDir = wpSunW.w > 0.0 ? normalize(wpSunW.xyz) : normalize(float3(0.3, 0.2, 0.9));
	const float3 sunCol = wpSunW.w > 0.0 ? max(wpSunC.rgb, 0.0) : float3(0.8, 0.8, 0.75);
	const float  through = saturate(dot(-view, -sunDir) * 0.5 + 0.5);
	const float  facing  = saturate(sunDir.z * 0.6 + 0.4);
	o.col.rgb = sunCol * (0.25 + 0.45 * facing + 0.5 * through * through) * B.w + 0.05;
	o.col.a   = saturate(alpha);
	o.info    = float4(type, H1(seed * 3.1) * 50.0, t, 0);
	return o;
}

float4 PSMain(VOut i) : SV_Target
{
	const float2 uv = i.uv;
	const float  seed = i.info.y, t = i.info.z;
	float a;
	if (i.info.x < 0.5) {
		// Sheet: ragged vertical streaks, thin at the edges, torn at the top.
		const float n1 = WP_GNoise(float2(uv.x * 4.0 + seed, uv.y * 1.2 - t * 1.5));
		const float n2 = WP_GNoise(float2(uv.x * 11.0 - seed, uv.y * 3.0 - t * 2.5));
		const float edge = 1.0 - smoothstep(0.35 + 0.3 * n1, 1.0, abs(uv.x));
		const float top  = 1.0 - smoothstep(0.35 + 0.4 * n2, 1.0, uv.y);
		const float foot = smoothstep(-1.0, -0.9, uv.y);
		a = edge * top * foot * (0.55 + 0.45 * smoothstep(0.3, 0.7, n2));
	} else if (i.info.x < 1.5) {
		// Droplet: a small round bead with a bright core.
		const float r = length(uv);
		a = (1.0 - smoothstep(0.45, 1.0, r)) * (0.7 + 0.3 * (1.0 - smoothstep(0.0, 0.4, r)));
	} else {
		// Mist: a soft lumpy puff.
		const float r = length(uv);
		const float n = WP_GNoise(uv * 2.2 + seed + t * 0.15);
		a = (1.0 - smoothstep(0.15, 1.0, r + (n - 0.5) * 0.35));
	}
	a *= i.col.a;
	if (a < 0.003) discard;
	return float4(i.col.rgb * a, a);  // premultiplied
}
