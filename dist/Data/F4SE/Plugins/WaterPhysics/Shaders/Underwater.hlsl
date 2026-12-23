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
	// High powers keep only the crests: thin, distinct shafts with dark gaps between them.
	// Only the very crests survive: a few thin, crisp shafts with dark water between them.
	return smoothstep(0.88, 0.97, 0.5 + 0.5 * a * b) + 0.5 * smoothstep(0.9, 0.98, 0.5 + 0.5 * c * a);
}

// ---- bubbles on the camera: little air bubbles streaming up the lens --------------------
// Three layers (large and close, small and far), each a grid of cells where some cells hold a
// rising, wobbling bubble: clear middle that magnifies slightly, bright rim, a highlight.
float3 WP_CameraBubbles(float3 col, float2 uv, float t)
{
	const float k = wpExtra.y;
	if (k <= 0.0) return col;
	float3 o = col;
	[unroll] for (int L = 0; L < 3; ++L) {
		const float cols = 7.0 + L * 6.0;
		const float rows = cols * 0.5625;                      // square cells on a 16:9 screen
		const float spd  = (0.10 + 0.06 * L) * rows;           // screen heights per second -> cells
		float2 g = float2(uv.x * cols, uv.y * rows + t * spd);
		const float2 cell = floor(g);
		const float2 rnd  = WP_Hash2(cell + float2(17.0 * L, 3.0 * L));
		if (rnd.x > 0.22) continue;                            // most cells are empty
		float2 f = frac(g);
		f.x += 0.12 * sin(t * (2.0 + 2.0 * rnd.y) + rnd.x * 40.0);  // wobble as it rises
		const float2 c  = 0.5 + 0.3 * (WP_Hash2(cell + 9.1) - 0.5);
		const float  r  = (0.10 + 0.14 * rnd.y) * (1.0 - 0.15 * L);
		const float  d  = length(f - c);
		const float  a  = 1.0 - smoothstep(r * 0.85, r, d);    // inside the bubble
		if (a <= 0.0) continue;
		const float  rim  = smoothstep(r * 0.55, r, d) * a;
		const float  spot = 1.0 - smoothstep(0.0, r * 0.35, length(f - c + float2(0.35, 0.35) * r));
		const float  fade = (1.0 - 0.3 * L) * k;
		o = lerp(o, o * 1.12 + rim * 0.35 * (o + 0.05) + spot * 0.5, a * 0.55 * fade);
	}
	return o;
}

float4 main(float4 pos : SV_Position, float2 uv : TEXCOORD0) : SV_Target
{
	if (wpUnder.y <= 0.0 || wpParams.w <= 0.0) return Vanilla(uv);

	const float  t      = wpParams.z;
	const float  waterZ = wpUnder.x;
	const int    debugView = (int)wpSunC.w;
	// The game draws relative to a reference point (cb12[35]) near the camera; the eye itself is
	// where the inverse projection sends the clip-space point (0,0,1,0).
	const float4 eyeH   = float4(cb12[20].z, cb12[21].z, cb12[22].z, cb12[23].z);
	const float3 eyeRel = abs(eyeH.w) > 1e-6 ? eyeH.xyz / eyeH.w : 0.0;
	// The eye, from the inverse projection (exact); the game's camera node only as a fallback.
	const bool   eyeOk  = all(abs(eyeRel) < 1000.0) && abs(eyeH.w) > 1e-6;
	float3       cam    = eyeOk ? cb12[35].xyz + eyeRel : (wpCam.w > 0.0 ? wpCam.xyz : cb12[35].xyz);
	const int    camSrc = (int)wpExtra.x;
	if (camSrc == 1 && wpCam.w > 0.0) cam = wpCam.xyz;
	else if (camSrc == 2) cam = cb12[35].xyz;
	const float  camZRaw = cam.z;
	cam.z = min(cam.z, waterZ - 2.0);  // this pass only runs with the camera under water

	// Refraction wobble instead of blur: the whole view wavers.
	const float2 wob = float2(sin(uv.y * 17.0 + t * 1.3) + 0.8 * sin((uv.x + uv.y) * 11.0 - t * 0.9) + 0.45 * sin(uv.y * 43.0 - uv.x * 9.0 + t * 2.3),
	                          cos(uv.x * 14.0 - t * 1.1) + 0.8 * sin((uv.x - uv.y) * 13.0 + t * 0.8) + 0.45 * cos(uv.x * 39.0 + uv.y * 7.0 - t * 2.1));
	const float2 suv = clamp(uv + wob * wpUnder2.z * 0.0035, 0.001, 0.999);

	const float  dRaw = t2.SampleLevel(s2, suv, 0).x;
	const bool   sky  = dRaw >= 0.99999;
	// Distance: the game's own smooth depth formula (what its fog uses) everywhere - no
	// switch between depth ranges, so no seam - scaled to world units once via the matrix.
	// View directions from two widely separated points on each pixel's ray (never from a point
	// right next to the eye, where a tiny eye error flips the direction).
	const float3 c0 = Unproject(float2(0.5, 0.5), 0.02), c1 = Unproject(float2(0.5, 0.5), 0.98);
	const bool   farIs1 = length(c1 - eyeRel) > length(c0 - eyeRel);
	const float3 fwd   = normalize(farIs1 ? c1 - c0 : c0 - c1);
	const float3 p0 = Unproject(suv, 0.02), p1 = Unproject(suv, 0.98);
	const float3 dir   = normalize(farIs1 ? p1 - p0 : p0 - p1);
	const float  dRef  = farIs1 ? 0.98 : 0.02;  // the far one: depth scale is measured there
	const float  eRef  = 1.0 - dRef;
	const float  linRef = cb2[2].w / (eRef * cb2[2].z + cb2[2].y);
	const float  zRef  = dot((farIs1 ? c1 : c0) - eyeRel, fwd);
	const float  kLin  = (linRef > 1e-4 && zRef > 0.0 && zRef < 1e7) ? zRef / linRef : 1.0;
	const float  eLin  = 1.0 - dRaw;
	const float  linD  = (eLin > 0.00001) ? cb2[2].w / (eLin * cb2[2].z + cb2[2].y) * kLin : 1e5;
	const float  fogD  = (!sky && linD > 0.0 && linD < 1e6) ? linD : 1e5;
	const float  dist  = sky ? 1e5 : fogD / max(dot(dir, fwd), 0.05);
	const float  distFog = dist;
	const float  linRay  = dist;
	const float3 rel   = dir * dist;
	const float3 P     = cam + rel;
	float4       col  = t0.SampleLevel(s0, suv, 0);
	if (debugView == 5) return t0.SampleLevel(s0, uv, 0) * 3.0;  // the game's own image, untouched (brightened)
	if (debugView == 6) return float4(frac(fogD / 250.0), 0.0, 0.0, 1.0);  // camera-distance bands (~3.5 m)

	// ===== Simple mode (default): refraction + colour + fog by distance from the camera only =====
	// Nothing here depends on world height, the water surface or view angle - just how far
	// each pixel is from the camera, like the game's own fog. (Debug=99 = the full effect stack.)
	if (debugView != 99) {
		const float3 lw   = float3(0.299, 0.587, 0.114);
		const float3 gF   = max(cb2[4].rgb, 0.0);
		const float  gL   = max(dot(gF, lw), 1e-4);
		float3 fc = wpUnderFog.rgb * (gL / max(dot(wpUnderFog.rgb, lw), 1e-4)) * wpUnder.w;
		fc = lerp(fc, gF, saturate(wpUnderFog.w));
		const float3 fcTop = fc;  // the water colour near the surface (caustic light isn't dimmed by camera depth)
		// Deeper camera = darker water overall (uniform over the screen, changes smoothly as you dive).
		const float dD = wpCam.w > 0.0 ? wpCam.w : 850.0;
		fc *= lerp(0.15, 1.0, exp(-max(waterZ - camZRaw, 0.0) / dD));
		// Straight-line distance from the camera, measured in Clarity units.
		const float  e    = sky ? 1e5 : fogD / max(dot(dir, fwd), 0.05);
		const float  k    = e / max(wpUnder.z, 50.0);
		// Smooth exponential fog; red fades first, so things go blue-green before they vanish.
		const float3 Tm   = exp(-float3(1.6, 1.0, 0.85) * k * 1.2);
		// The far murk settles darker than the near haze, also smoothly with distance.
		const float3 far  = fc * lerp(1.0, 0.45, 1.0 - exp(-k * 0.6));
		const float3 filt = saturate(wpUnderFog.rgb / max(max(wpUnderFog.r, wpUnderFog.g), max(wpUnderFog.b, 1e-4)));
		float3 o = col.rgb * lerp(1.0, filt, 0.35);

		// ---- caustics ([Underwater] Caustics): rippling sunlight on the floor ----
		// Only smooth fades: with camera distance (like the fog), with depth below the surface,
		// and by how much the ground faces up. No on/off tests, so no edges.
		float cDbg = 0.0;
		// World position of the scene: the game's own linear depth (what its fog compares against
		// fog distances in game units) along this pixel's view direction. No extra scale.
		const float  linW = (eLin > 0.00001) ? cb2[2].w / (eLin * cb2[2].z + cb2[2].y) : 1e5;
		const float  eW   = sky ? 1e5 : linW / max(dot(dir, fwd), 0.05);
		const float3 relW = dir * eW;
		const float3 Pw   = cam + relW;
		if (debugView == 2) {  // world grid: should lie flat on the ground and stay put as the camera moves
			const float2 g = frac(Pw.xy / 100.0);
			const float  b = frac(max(waterZ - Pw.z, 0.0) / 100.0);
			return float4(g.x, g.y, b, 1.0) * (sky ? 0.0 : 1.0);
		}
		if (wpUnder2.x > 0.0 && !sky) {
			const float3 sW    = SunWorld();
			const float3 sRGB  = wpSunW.w > 0.0 ? max(wpSunC.rgb, 0.0) : max(wpSunCol.rgb, 0.0) * max(wpSunDir.w, 0.0);
			const float  sm    = max(max(sRGB.r, sRGB.g), sRGB.b);
			const float3 sTint = (sm > 1e-4 ? sRGB / sm : 0.0) * saturate(sm * 1.5) * smoothstep(0.02, 0.2, sW.z);
			const float2 sH    = sW.xy * (1.0 / 1.333);                         // refracted sunlight
			const float2 lean  = sH / sqrt(max(1.0 - dot(sH, sH), 0.05));
			float3 Nn = normalize(cross(ddx(relW), ddy(relW)));
			Nn = dot(Nn, dir) > 0.0 ? -Nn : Nn;
			const float  up    = smoothstep(0.1, 0.7, Nn.z);
			const float  bel   = max(waterZ - Pw.z, 0.0);
			const float2 cuv   = (Pw.xy + lean * bel) / max(wpCaustic.y, 4.0);
			float        I     = WP_CausticPattern(cuv, t);
			I = lerp(0.35, I, saturate(1.5 - length(fwidth(cuv)) * 2.0));          // calm down where too fine to resolve
			const float fade = up * smoothstep(0.0, 60.0, bel) * exp(-bel / max(wpCaustic.z * 8.0, 1.0)) * exp(-k * 1.2);
			cDbg = fade * max(I * 1.8 - 0.2, 0.0);
			const float cL = wpUnder2.x * cDbg;
			o = o * (1.0 + 2.0 * cL * sTint) + fcTop * sTint * (6.0 * cL);
		}
		if (debugView == 1) return float4(cDbg.xxx, 1.0);  // caustic light only

		o = o * Tm + far * (1.0 - Tm);
		if (debugView == 8) return float4(1.0 - Tm.g, frac(k), 0.0, 1.0);  // R = fog amount, G = distance bands

		return float4(WP_CameraBubbles(o, uv, t), 1.0);
	}

	// Where the view ray leaves the water through the surface (looking up), if before the scene.
	const float tS      = dir.z > 0.0005 ? max(waterZ - cam.z, 0.0) / dir.z : 1e9;
	const bool  surface = tS < dist + 40.0;
	const float pathLen = surface ? tS : distFog;  // distance travelled through water

	const float3 sunW = SunWorld();
	const float3 sunRGB = wpSunW.w > 0.0 ? max(wpSunC.rgb, 0.0) : max(wpSunCol.rgb, 0.0) * max(wpSunDir.w, 0.0);
	const float  m      = max(max(sunRGB.r, sunRGB.g), sunRGB.b);
	const float3 sunTint = (m > 1e-4 ? sunRGB / m : 0.0) * saturate(m * 1.5) * smoothstep(0.02, 0.2, sunW.z);
	// Sunlight bends steeper as it enters the water (Snell): underwater shafts point along the
	// refracted direction, back up towards the sun. Horizontal shift per unit of depth:
	const float2 sunH  = sunW.xy * (1.0 / 1.333);
	const float2 lean  = sunH / sqrt(max(1.0 - dot(sunH, sunH), 0.05));

	// ---- water colour: brightness follows the game's own underwater fog (exposure, time of
	// day, each water body's mood); hue from [Underwater] Color.
	const float3 lumW    = float3(0.299, 0.587, 0.114);
	const float3 gameFog = max(cb2[4].rgb, 0.0);
	const float  gameLum = max(dot(gameFog, lumW), 1e-4);
	const float3 ours    = wpUnderFog.rgb * (gameLum / max(dot(wpUnderFog.rgb, lumW), 1e-4)) * wpUnder.w;
	float3 fogCol = lerp(ours, gameFog, saturate(wpUnderFog.w));
	// Light fades with depth: the murk around you is darker the deeper you are.
	const float darkD  = wpCam.w > 0.0 ? wpCam.w : 500.0;
	const float camLit = exp(-max(waterZ - cam.z, 0.0) / darkD);
	fogCol *= lerp(0.08, 1.0, camLit);
	fogCol *= lerp(0.75, 1.6, smoothstep(-0.3, 0.8, dir.z));  // brighter looking up toward the light, darker looking down

	// ---- caustics on everything under the surface (floor, rocks, you, NPCs) ----
	float3 N = normalize(cross(ddx(rel), ddy(rel)));
	N = dot(N, dir) > 0.0 ? -N : N;
	const float below = max(waterZ - P.z, 0.0);
	const float2 cp   = (P.xy + lean * below) / max(wpCaustic.y, 4.0);
	float        I    = WP_CausticPattern(cp, t);
	I = lerp(0.35, I, saturate(1.5 - length(fwidth(cp)) * 2.0));
	// Smooth fades only: up from the waterline, down with depth, out with distance.
	const float cFade = (sky ? 0.0 : 1.0) * smoothstep(0.0, 60.0, below) * exp(-below / max(wpCaustic.z * 8.0, 1.0)) *
	                    exp(-dist / max(wpCaustic.w, 1.0)) * (0.3 + 0.7 * smoothstep(-0.2, 0.6, N.z));
	const float cLight = wpUnder2.x * cFade * max(I * 1.8 - 0.2, 0.0);
	// Light adds to dark surfaces as well as brightening lit ones.
	// Water scatters light: shadows aren't as stark, and the view softens with distance
	// (the game's blurred copy of the screen), so hard shadow edges blend into the haze.
	if (!sky) {
		const float3 soft = t1.SampleLevel(s1, suv * cb2[3].zw, 0).rgb;
		col.rgb = lerp(col.rgb, soft, smoothstep(600.0, 2500.0, dist) * 0.6);  // sharp up close
		col.rgb += fogCol * 0.08 * exp(-below / darkD);
	}
	// Caustics mostly add their own light, so they carry on into shade and fade smoothly.
	col.rgb = col.rgb * (1.0 + 0.8 * cLight * sunTint) + fogCol * sunTint * (3.0 * cLight);

	// ---- looking up at the surface: Snell's window ----
	// Within ~48 degrees of straight up the outside world shows through (wavy, bright);
	// beyond that the surface is a mirror of the dark water below (total internal reflection).
	if (surface) {
		const float2 hitXY = cam.xy + dir.xy * tS;
		const float2 sl    = WP_Slope(hitXY);
		const float3 n     = normalize(float3(-sl, 1.0));
		const float  cosI  = saturate(dot(dir, n));
		const float  sinT  = 1.333 * sqrt(saturate(1.0 - cosI * cosI));
		const float  win   = 1.0 - smoothstep(0.7, 1.0, sinT);  // soft edge to the window of sky
		const float2 ruv   = clamp(suv + sl * 0.06, 0.001, 0.999);
		float3 through     = t0.SampleLevel(s0, ruv, 0).rgb;
		const float3 outDir = refract(dir, -n, 1.333);
		const float  sunGlow = pow(saturate(dot(outDir, sunW)), 400.0) * 30.0 + pow(saturate(dot(outDir, sunW)), 20.0) * 1.5;
		through = through * 1.1 + (sunTint + 0.2) * sunGlow * gameLum * 4.0;
		// Beyond the window the surface mirrors the water below: murky blue-green with a faint,
		// wavy reflection of the scene - not black.
		const float3 mirror = fogCol;  // same as the surrounding murk: no visible patches
		// A bright rim at the edge of the window.
		const float  rim = smoothstep(0.75, 0.95, sinT) * win;
		col.rgb = lerp(mirror, through + fogCol * rim * 1.5, win);
		// From deeper down the surface dissolves into the murk; it only shows when you're near it.
		col.rgb = lerp(col.rgb, fogCol, smoothstep(60.0, 420.0, tS));
	}

	// ---- the water itself tints everything, even close up ----
	const float3 filt = saturate(wpUnderFog.rgb / max(max(wpUnderFog.r, wpUnderFog.g), max(wpUnderFog.b, 1e-4)));
	// ...and every surface is darker the deeper it sits below the surface.
	const float objLit = (sky || surface) ? camLit : exp(-below / darkD);
	col.rgb *= lerp(1.0, filt, 0.4) * lerp(0.25, 1.0, objLit);  // never fully black: softer steps between shallow and deep ground

	// ---- absorption along the path through water: red goes first, then green ----
	const float3 absorb = float3(2.2, 1.0, 0.8) / max(wpUnder.z, 50.0);
	const float  pc = pathLen / max(wpUnder.z, 50.0);
	const float3 T = exp(-absorb * pathLen) * (1.0 - smoothstep(0.5, 2.5, pc));
	float dbgRay = 0.0;
	// Far away the haze settles to a deep, dark blue (darker looking sideways/down than up).
	const float3 farCol = fogCol * lerp(1.0, lerp(0.2, 0.6, smoothstep(-0.2, 0.7, dir.z)), smoothstep(0.3, 2.5, pc));
	col.rgb = col.rgb * T + farCol * (1.0 - T);

	// ---- god rays: march the view ray, light where the moving beam pattern projects ----
	if (wpUnder2.y > 0.0 && max(sunTint.r, max(sunTint.g, sunTint.b)) > 0.001) {
		const int   steps = 32;
		const float maxL  = min(pathLen, 2.5 * wpUnder.z);
		const float jit   = frac(52.9829189 * frac(dot(pos.xy, float2(0.06711056, 0.00583715))));
		float acc = 0.0;
		[loop] for (int i = 0; i < steps; ++i) {
			const float  s = (i + jit) / steps * maxL;
			const float3 X = cam + dir * s;
			const float  h = waterZ - X.z;
			if (h <= 0.0) continue;
			acc += smoothstep(20.0, 120.0, s) * Beam((X.xy + lean * h) / 60.0, t) * exp(-s * absorb.g) * exp(-h / max(wpCaustic.z * 6.0, 1.0));
		}
		acc /= steps;
		const float phase = 0.3 + 4.0 * pow(saturate(dot(dir, sunW)), 3.0) + 1.5 * smoothstep(0.0, 0.9, dir.z);  // strongest looking up into the light
		col.rgb += fogCol * sunTint * (wpUnder2.y * 9.0 * acc * phase);
		dbgRay = acc * phase;
	}

	// ---- bubbles: small silvery spheres (total internal reflection makes their rims bright) ----
	float  tBest = pathLen;
	float3 nBest = 0;
	float  rBest = 0;
	const int nb = (int)wpUnder2.w;
	[loop] for (int k = 0; k < nb && k < 128; ++k) {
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
		const float3 Tb     = exp(-absorb * tBest);
		const float2 luv    = clamp(suv + nBest.xy * 0.006 * saturate(rBest * 40.0 / tBest), 0.001, 0.999);
		const float3 behind = t0.SampleLevel(s0, luv, 0).rgb * T + fogCol * (1.0 - T);
		float3 bub = lerp(behind * 1.15, fogCol * 3.0 + gameLum * 2.0, rim * 0.85);
		bub += (sunTint + 0.3) * spec * gameLum * 6.0;
		bub = bub * Tb + fogCol * (1.0 - Tb);
		col.rgb = lerp(col.rgb, bub, saturate(0.35 + 0.65 * rim + 0.5 * spec) * smoothstep(12.0, 40.0, tBest));
	}

	// ---- troubleshooting views ([Underwater] Debug) ----
	if (debugView == 7) return float4(saturate(dbgRay * 4.0), T.g, objLit, 1.0);  // red god rays, green water clarity, blue depth light
	if (debugView == 1) return float4(cLight.xxx * sunTint + (surface ? float3(0, 0, 0.3) : 0.0), 1.0);
	if (debugView == 2) return float4(frac(below / 200.0), saturate(dist / 4000.0), surface ? 1.0 : 0.0, 1.0);
	if (debugView == 3) return float4(saturate((waterZ - camZRaw) / 500.0), saturate((waterZ - cb12[35].z) / 500.0), saturate(length(eyeRel) / 200.0), 1.0);
	if (debugView == 4) return float4(frac(dist / 500.0), dRaw <= 0.01 ? 1.0 : 0.0, saturate(kLin / 4.0), 1.0);  // distance bands, depth-range split, scale
	col.rgb = WP_CameraBubbles(col.rgb, uv, t);
	return col;
}
