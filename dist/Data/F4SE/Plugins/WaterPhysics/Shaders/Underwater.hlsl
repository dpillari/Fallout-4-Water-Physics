// Underwater.hlsl — replaces the game's underwater image-space pass (vanilla PS 52CBC283F577F6AA,
// which blends a blurred copy of the screen and fades everything to one fog colour).
//
// Same inputs as the vanilla pass:
//   t0 scene colour (HDR), t1 quarter-res blurred scene, t2 depth buffer, b2 the pass's parameters,
//   b12 the game's per-frame camera constants (inverse view-projection, camera position).
// Plus ours: b11 (WaterInject.hlsli), b3 sun direction/colour copied from the water draw.
//
// When the camera is not under a detected water surface this outputs exactly what the
// vanilla shader does, so any other use of this pass is unchanged.

#include "WaterInject.hlsli"

Texture2D<float4> t0 : register(t0);
Texture2D<float4> t1 : register(t1);
Texture2D<float4> t2 : register(t2);
SamplerState      s0 : register(s0);
SamplerState      s1 : register(s1);
SamplerState      s2 : register(s2);

cbuffer ISParams : register(b2) { float4 cb2[6]; }
cbuffer WPSun : register(b3) { float4 wpSunDir; float4 wpSunCol; }  // water shader's cb0[2], cb0[3]
cbuffer PerFrame : register(b12) { float4 cb12[47]; }

// ---- vanilla behaviour (instruction-for-instruction translation) -------------------------
float4 Vanilla(float2 uv)
{
	const float e    = 1.0 - t2.Sample(s2, uv).x;
	const float lin  = cb2[2].w / (e * cb2[2].z + cb2[2].y);
	const bool  mask = (0.00001 < e) || (cb2[1].w == 0.0);
	float blur = 0.0;
	if (lin < cb2[0].z && cb2[1].y != 0.0) blur = (cb2[0].z - lin) / cb2[0].x;
	if (cb2[0].z < lin && cb2[1].z != 0.0) blur = (lin - cb2[0].z) / cb2[0].y;
	blur = mask ? saturate(blur) * cb2[1].x : 0.0;
	float4 c = lerp(t0.Sample(s0, uv), t1.Sample(s1, uv * cb2[3].zw), blur);
	const float inv = 1.0 / (cb2[5].x - cb2[5].y);
	const float fog = saturate(lin * inv - inv * cb2[5].y) * cb2[4].w;
	c.xyz += fog * (cb2[4].xyz - c.xyz);
	return c;
}

// ---- helpers ----------------------------------------------------------------------------
// Screen uv + raw depth -> camera-relative world position (same maths as the water shader;
// depth <= 0.01 is the first-person range with its own matrix).
float3 Unproject(float2 uv, float d)
{
	const float4 ndc = float4(uv.x * 2.0 - 1.0, 1.0 - uv.y * 2.0, d <= 0.01 ? d * 100.0 : d * 1.01 - 0.01, 1.0);
	float4 r;
	if (d <= 0.01) r = float4(dot(cb12[24], ndc), dot(cb12[25], ndc), dot(cb12[26], ndc), dot(cb12[27], ndc));
	else           r = float4(dot(cb12[20], ndc), dot(cb12[21], ndc), dot(cb12[22], ndc), dot(cb12[23], ndc));
	return r.xyz / (abs(r.w) > 1e-6 ? r.w : 1e-6);
}

// Sun direction in world space (towards the sun). The water shader gets it in its
// lighting space; cb12[0..2] is the world -> lighting-space rotation, so apply its transpose.
float3 SunWorld()
{
	if (wpSunW.w > 0.0) return normalize(wpSunW.xyz);  // from the game's sky (preferred)
	const float3 s = wpSunDir.xyz;
	float3 w = cb12[0].xyz * s.x + cb12[1].xyz * s.y + cb12[2].xyz * s.z;
	const float l = length(w);
	w = (l > 0.5 && l < 2.0) ? w / l : normalize(float3(0.3, 0.2, 0.9));
	return w;
}

// Moving light beams (cheap, for the god-ray march): crossed, warped sine bands.
float Beam(float2 q, float t)
{
	const float a = sin(q.x + 0.6 * t + sin(q.y * 0.7 + 0.3 * t));
	const float b = sin(q.y * 1.13 - 0.5 * t + sin(q.x * 0.6 - 0.2 * t));
	const float c = sin((q.x + q.y) * 0.53 + 0.4 * t);
	return pow(saturate(0.5 + 0.5 * a * b), 5.0) + 0.35 * pow(saturate(0.5 + 0.5 * c * a), 6.0);
}

float4 main(float4 pos : SV_Position, float2 uv : TEXCOORD0) : SV_Target
{
	if (wpUnder.y <= 0.0 || wpParams.w <= 0.0) return Vanilla(uv);

	const float  t      = wpParams.z;
	const float  waterZ = wpUnder.x;
	const float3 cam    = cb12[35].xyz;

	// Refraction wobble instead of blur: the whole view gently wavers.
	const float2 wob = float2(sin(uv.y * 17.0 + t * 1.3) + 0.8 * sin((uv.x + uv.y) * 11.0 - t * 0.9) + 0.45 * sin(uv.y * 43.0 - uv.x * 9.0 + t * 2.3),
	                          cos(uv.x * 14.0 - t * 1.1) + 0.8 * sin((uv.x - uv.y) * 13.0 + t * 0.8) + 0.45 * cos(uv.x * 39.0 + uv.y * 7.0 - t * 2.1));
	const float2 suv = clamp(uv + wob * wpUnder2.z * 0.0035, 0.001, 0.999);

	const float  dRaw = t2.SampleLevel(s2, suv, 0).x;
	const bool   sky  = dRaw >= 0.99999;
	// Distance from the game's own depth linearisation (exactly what the vanilla fog uses);
	// the camera matrices are only used for the view direction.
	const float  eLin = 1.0 - dRaw;
	const float  linD = (eLin > 0.00001) ? cb2[2].w / (eLin * cb2[2].z + cb2[2].y) : 1e5;
	const float  fogD = (!sky && linD > 0.0 && linD < 1e6) ? linD : 1e5;
	const float3 fwd  = normalize(Unproject(float2(0.5, 0.5), 0.5));
	const float3 dir  = normalize(Unproject(suv, max(dRaw, 0.5)));
	const float  dist = fogD / max(dot(dir, fwd), 0.05);  // view depth -> distance along the ray
	const float3 rel  = dir * dist;
	const float3 P    = cam + rel;
	float4       col  = t0.SampleLevel(s0, suv, 0);

	const float3 sunW = SunWorld();
	const float3 sunRGB = wpSunW.w > 0.0 ? max(wpSunC.rgb, 0.0) : max(wpSunCol.rgb, 0.0) * max(wpSunDir.w, 0.0);
	const float  m      = max(max(sunRGB.r, sunRGB.g), sunRGB.b);
	const float3 sunTint = (m > 1e-4 ? sunRGB / m : 0.0) * saturate(m * 1.5) * smoothstep(0.02, 0.2, sunW.z);
	const float2 lean = sunW.xy / max(sunW.z, 0.25);  // horizontal shift per unit of height, towards the sun

	// ---- caustics on everything under the surface (floor, rocks, arms, NPCs) ----
	float3 N = normalize(cross(ddx(rel), ddy(rel)));
	N = dot(N, dir) > 0.0 ? -N : N;
	const float below = max(waterZ - P.z, 0.0);
	const float2 cp   = (P.xy + lean * below) / max(wpCaustic.y, 4.0);
	const float  c1   = WP_CausticLayer(cp + float2(0.11, 0.07) * t, t * 0.9);
	const float  c2   = WP_CausticLayer(cp * 0.83 + float2(-0.08, 0.05) * t + 17.3, t * 1.1);
	float        I    = 0.5 * (c1 + c2) + c1 * c2;
	I = lerp(0.35, I, saturate(1.5 - length(fwidth(cp)) * 2.0));
	const float cFade = (sky ? 0.0 : 1.5) * smoothstep(0.0, 8.0, below) * exp(-below / max(wpCaustic.z * 5.0, 1.0)) *
	                    saturate(1.0 - dist / max(wpCaustic.w, 1.0)) * saturate(dot(N, sunW) * 1.5 + 0.1);
	col.rgb *= max(1.0 + wpUnder2.x * cFade * (I * 1.8 - 0.15) * sunTint, 0.0);

	// ---- water colour: brightness follows the game's own underwater fog (so exposure, time
	// of day and each water body's mood stay right); hue from [Underwater] FogColor.
	const float3 lumW    = float3(0.299, 0.587, 0.114);
	const float3 gameFog = max(cb2[4].rgb, 0.0);
	const float  gameLum = max(dot(gameFog, lumW), 1e-4);
	const float3 ours    = wpUnderFog.rgb * (gameLum / max(dot(wpUnderFog.rgb, lumW), 1e-4)) * wpUnder.w;
	float3 fogCol = lerp(ours, gameFog, saturate(wpUnderFog.w));
	fogCol *= lerp(1.0, 0.55, saturate((waterZ - cam.z) / 2500.0));  // darker the deeper you dive

	// Red is absorbed first, then green: distant things turn blue-green, then fade out.
	// Beyond ~2.5x Clarity everything is lost in the murk.
	const float3 absorb = float3(2.2, 1.0, 0.8) / max(wpUnder.z, 50.0);
	const float3 T = exp(-absorb * fogD) * (1.0 - smoothstep(1.2, 2.5, fogD / max(wpUnder.z, 50.0)));
	col.rgb = col.rgb * T + fogCol * (1.0 - T);

	// ---- god rays: march the view ray, light where the moving beam pattern projects ----
	if (wpUnder2.y > 0.0 && max(sunTint.r, max(sunTint.g, sunTint.b)) > 0.001) {
		const int   steps = 20;
		const float maxL  = min(dist, 2.5 * wpUnder.z);
		const float jit   = frac(52.9829189 * frac(dot(pos.xy, float2(0.06711056, 0.00583715))));
		float acc = 0.0;
		[loop] for (int i = 0; i < steps; ++i) {
			const float  s = (i + jit) / steps * maxL;
			const float3 X = cam + dir * s;
			const float  h = waterZ - X.z;
			if (h <= 0.0) continue;
			acc += Beam((X.xy + lean * h) / 70.0, t) * exp(-s * absorb.g) * exp(-h / max(wpCaustic.z * 4.0, 1.0));
		}
		acc /= steps;
		const float phase = 0.35 + 2.0 * pow(saturate(dot(dir, sunW)), 4.0);
		col.rgb += fogCol * sunTint * (wpUnder2.y * 18.0 * acc * phase);
	}

	// ---- bubbles: small silvery spheres (total internal reflection makes their rims bright) ----
	float  tBest = dist;
	float3 nBest = 0;
	float  rBest = 0;
	const int nb = (int)wpUnder2.w;
	[loop] for (int k = 0; k < nb && k < 32; ++k) {
		const float4 B  = wpBubbles[k];
		const float3 oc = cam - B.xyz;
		const float  b  = dot(oc, dir);
		const float  h  = b * b - (dot(oc, oc) - B.w * B.w);
		if (h <= 0.0) continue;
		const float th = -b - sqrt(h);
		if (th > 1.0 && th < tBest) {
			tBest = th;
			nBest = normalize(cam + dir * th - B.xyz);
			rBest = B.w;
		}
	}
	if (rBest > 0.0) {
		const float  facing = saturate(dot(-dir, nBest));
		const float  rim    = pow(1.0 - facing, 2.5);
		const float  spec   = pow(saturate(dot(reflect(dir, nBest), sunW)), 60.0);
		// Lens: the bubble shows a slightly shifted, brighter view of what's behind it.
		const float2 luv    = clamp(suv + nBest.xy * 0.006 * saturate(rBest * 40.0 / tBest), 0.001, 0.999);
		const float3 behind = t0.SampleLevel(s0, luv, 0).rgb * T + fogCol * (1.0 - T);
		float3 bub = lerp(behind * 1.15, fogCol * 3.0 + gameLum * 2.0, rim * 0.85);
		bub += (sunTint + 0.3) * spec * gameLum * 25.0;
		col.rgb = lerp(col.rgb, bub, saturate(0.35 + 0.65 * rim + spec));
	}
	return col;
}
