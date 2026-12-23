#include "WaterRender.h"
#include "WaterTypes.h"

#include "Config.h"
#include "D3DHooks.h"
#include "GameGlue.h"
#include "Log.h"

#include <Windows.h>
#include <d3dcompiler.h>
#include <wrl/client.h>

#include <algorithm>
#include <cstring>
#include <fstream>
#include <atomic>
#include <unordered_map>
#include <atomic>
#include <cmath>
#include <chrono>
#include <cstring>
#include <fstream>
#include <thread>
#include <format>
#include <mutex>
#include <random>
#include <unordered_map>
#include <vector>

using Microsoft::WRL::ComPtr;

namespace wp::render
{
	namespace
	{
		// Must match cbuffer WaterPhysicsCB in shaders/WaterInject.hlsli
		struct alignas(16) CBData
		{
			float grid[4];    // originX, originY, cellSize, gridSize
			float params[4];  // heightScale, normalStrength, time, enabled
			float water[4];   // waterZ, coarseEnabled, 0, 0
			float tess[4];    // spacing, near, far, maxFactor
			float grid2[4];   // coarse layer: originX, originY, cellSize, gridSize
			float tess2[4];   // gsSubdiv, fineGeometryScale, refractionStrength, 0
			float swell[4];   // height, shortest wavelength, longest wavelength, wind angle (rad)
			float swell2[4];  // speed, crest sharpness, direction spread (rad), 0
			float look[4];    // glitter strength, glitter sharpness, subsurface strength, 0
			float sss[4];     // subsurface colour rgb, 0
			float depth[4];   // depth colour strength, depth scale, 0, 0
			float shallow[4]; // shallow tint rgb
			float deep[4];    // deep tint rgb
			float blast[4];   // ring speed, wavelength, fade time, active count
			float blasts[8][4];  // x, y, start time, height
			float caustic[4];    // strength, pattern size, fade depth, max distance
			float under[4];      // water height above camera, active, clarity, brightness
			float underFog[4];   // colour rgb, game colour blend
			float under2[4];     // caustics, god rays, distortion, bubble count
			float bubbles[128][4];  // world xyz, radius
			float sunW[4];         // world sun direction, valid
			float sunC[4];         // sun colour x strength
			float cam[4];          // camera world position, depth darkness (0 = camera unknown)
			float extra[4];        // x: underwater camera source (0 auto/matrix, 1 game camera node, 2 PosAdjust only)
			float look2[4];        // physical sun + Fresnel: on (0..1), reflection strength, sun highlight strength, surface roughness
			float swellB[4];       // incoming swell pattern: height, shortest, longest, angle
			float swellB2[4];      // incoming: -, sharpness, spread, -
			float swellPhA[8];     // per-wave phases of the current pattern (radians)
			float swellPhB[8];     // per-wave phases of the incoming pattern
			float swellMix[4];     // cross-fade 0..1, anchor x, anchor y, -
			float foam[4];         // amount, pattern size, river streaks, flow speed
			float foam2[4];        // lingering foam strength, foam texture loaded (0/1), shore strip width, shore strip strength
			float waves2[4];       // wave groups strength, group size, crest bend (units), wake move limit (units)
		};

		// ---- Swell patterns -------------------------------------------------------------
		// The shader sums 8 travelling waves. Their phases are kept here in double precision
		// (relative to an anchor near the player) so a change of speed never makes the
		// pattern race, and a change of wavelength/direction cross-fades to a new pattern
		// instead of sliding the old one across the water.
		struct SwellShape
		{
			float shortest{ 150 }, longest{ 1400 }, angle{ 0 }, speed{ 1 }, sharp{ 2.5f }, spread{ 1 };
		};
		struct SwellSet
		{
			SwellShape shape;
			double     clock{ 0 };  // wave time: advances by dt x speed
		};
		SwellSet g_swA, g_swB;
		float    g_swMix{ 0 };
		bool     g_swFading{ false }, g_swHave{ false };
		double   g_swLastTime{ -1 };

		bool ShapeDiffers(const SwellShape& a_a, const SwellShape& a_b)
		{
			auto rel = [](float x, float y) { return std::fabs(x - y) > 0.03f * std::max(std::fabs(x), std::fabs(y)) + 1e-3f; };
			float da = std::fmod(std::fabs(a_a.angle - a_b.angle), 6.2831853f);
			da = std::min(da, 6.2831853f - da);
			return da > 0.12f || rel(a_a.shortest, a_b.shortest) || rel(a_a.longest, a_b.longest) ||
			       std::fabs(a_a.sharp - a_b.sharp) > 0.05f || std::fabs(a_a.spread - a_b.spread) > 0.05f;
		}

		// Same wave set as WP_SwellSet in WaterInject.hlsli.
		void SwellPhases(const SwellSet& a_s, double a_ax, double a_ay, float* a_out)
		{
			constexpr double kTwoPi = 6.283185307179586;
			for (int i = 0; i < 8; ++i) {
				const double f = i / 7.0;
				const double L = std::max(1.0, static_cast<double>(a_s.shape.longest) + (a_s.shape.shortest - a_s.shape.longest) * f);
				const double fr = i * 0.618034 - std::floor(i * 0.618034);
				const double ang = a_s.shape.angle + a_s.shape.spread * (fr * 2.0 - 1.0);
				const double k = kTwoPi / L;
				const double w = std::sqrt(9.81 * k / 0.0142857);  // deep water, game units
				double ph = k * (std::cos(ang) * a_ax + std::sin(ang) * a_ay) - w * a_s.clock + i * 1.7;
				ph = std::fmod(ph, kTwoPi);
				if (ph < 0) ph += kTwoPi;
				a_out[i] = static_cast<float>(ph);
			}
		}

		void SwellUpdate(const SwellShape& a_target, float a_speed, double a_now)
		{
			const double dt = g_swLastTime < 0 ? 0.0 : std::clamp(a_now - g_swLastTime, 0.0, 0.25);
			g_swLastTime = a_now;
			if (!g_swHave) {
				g_swA = { a_target, 0.0 };
				g_swHave = true;
			}
			// Speed changes are safe (the clock just ticks faster), so they apply at once.
			g_swA.clock += dt * std::max(g_swA.shape.speed, 0.0f);
			g_swB.clock += dt * std::max(g_swB.shape.speed, 0.0f);
			g_swA.shape.speed = a_speed;
			if (g_swFading) {
				g_swB.shape.speed = a_speed;
				g_swMix = std::min(1.0f, g_swMix + static_cast<float>(dt) / 4.0f);  // ~4 s cross-fade
				if (g_swMix >= 1.0f) {
					g_swA = g_swB;
					g_swMix = 0.0f;
					g_swFading = false;
				} else if (g_swMix < 0.15f && ShapeDiffers(g_swB.shape, a_target)) {
					g_swB.shape = a_target;  // barely visible yet: retarget instead of queueing
					g_swB.shape.speed = a_speed;
				}
			} else if (ShapeDiffers(g_swA.shape, a_target)) {
				g_swB = { a_target, 0.0 };
				g_swB.shape.speed = a_speed;
				g_swMix = 0.0f;
				g_swFading = true;
			}
		}

		struct Blast { float x, y, start, height; };

		// ---- underwater ----
		struct Bubble { float x, y, z, r, age, phase; };
		std::vector<Bubble>             g_bubbles;          // render thread only
		bool                            g_underActive{ false };
		float                           g_underWaterZ{ 0.0f };
		float                           g_breathTimer{ 0.0f };
		float                           g_floorEst{ 1e9f };       // lowest point the player has been in this water
		float                           g_ventClock{ 0.0f };
		ComPtr<ID3D11PixelShader>       g_underPS;          // Shaders/Underwater.hlsl
		ComPtr<ID3D11Buffer>            g_sunCB;            // copy of the water shader's cb0 (sun direction/colour)
		std::atomic<std::uint64_t>      g_underDraws{ 0 };

		// The scene camera (the game's per-frame b12 block) as seen by the water draw. The
		// underwater pass is a full-screen effect and may get a different camera in b12, so
		// it is given this instead: a copy taken this frame if water was drawn, else the
		// water draw's own buffer (if it is a separate buffer), else the last copy.
		ComPtr<ID3D11Buffer>            g_camCopy;
		UINT                            g_camCopySize{ 0 };
		ComPtr<ID3D11Buffer>            g_sceneCB12;
		std::uint64_t                   g_frameNo{ 0 };
		std::uint64_t                   g_camCopyFrame{ ~0ull };
		ComPtr<ID3D11Buffer>            g_camStage;         // CPU readback of the scene camera (log only)
		int                             g_camStageState{ 0 };  // 0 idle, >0 frames since copy
		float                           g_dbgPosAdj[3]{}, g_dbgEye[3]{};
		bool                            g_dbgCamValid{ false };
		std::string                     g_camSource{ "none" };
		std::vector<Blast> g_blasts;  // render thread only

		ID3D11Device*                    g_dev{};
		ComPtr<ID3D11Texture2D>          g_tex;
		ComPtr<ID3D11ShaderResourceView> g_srv;
		ComPtr<ID3D11Buffer>             g_cb;

		ComPtr<ID3D11Texture2D>          g_tex2;  // coarse layer
		ComPtr<ID3D11ShaderResourceView> g_srv2;
		ComPtr<ID3D11Texture2D>          g_tex3;  // lingering foam (coarse grid)
		ComPtr<ID3D11ShaderResourceView> g_srv3;
		ComPtr<ID3D11ShaderResourceView> g_foamTexSRV;  // Foam.bin
		ComPtr<ID3D11SamplerState>       g_foamSamp;
		constexpr UINT                   kFoamSampler = 15;

		std::unique_ptr<WaterSim>       g_sim;
		std::unique_ptr<WaterSim>       g_sim2;  // coarse layer (geometry)
		std::mutex                      g_snapMutex;
		std::shared_ptr<const WaterSim> g_snapshot;

		double                                g_accum{ 0 }, g_time{ 0 };
		std::chrono::steady_clock::time_point g_last;
		bool                                  g_havePlayer{ false };
		Vec3                                  g_lastPlayer;
		std::mt19937                          g_rng{ 1234 };

		// ---- Shader splashes (Shaders/Splash.hlsl) ----
		struct Splash
		{
			float x, y, z, start, height, seed, kind, bright;
		};
		struct DelayedRipple
		{
			float x, y, due, radius, strength;
		};
		constexpr int                          kMaxSplash = 32;
		constexpr UINT                         kSplashPer = 256;  // must match Splash.hlsl
		constexpr UINT                         kSplashCBSlot = 13;
		std::mutex                             g_splashMutex;
		std::vector<Splash>                    g_splashNew;   // from game threads, not started yet
		std::vector<Splash>                    g_splashes;    // render thread
		std::vector<DelayedRipple>             g_delayed;     // render thread
		ComPtr<ID3D11VertexShader>             g_splashVS;
		ComPtr<ID3D11PixelShader>              g_splashPS;
		ComPtr<ID3D11Buffer>                   g_splashCB;
		ComPtr<ID3D11BlendState>               g_splashBlend;
		ComPtr<ID3D11DepthStencilState>        g_splashDepth;
		ComPtr<ID3D11RasterizerState>          g_splashRaster;
		ComPtr<ID3D11RenderTargetView>         g_splashRTV;
		ComPtr<ID3D11DepthStencilView>         g_splashDSV;
		bool                                   g_splashPending{ false };
		std::uint64_t                          g_splashFrame{ ~0ull };
		std::uint32_t                          g_splashSeed{ 1 };
		std::atomic<int>                       g_splashDrawn{ 0 };
		std::atomic<int>                       g_splashSpawned{ 0 };
		int                                    g_splashLogged{ 0 };
		bool                                  g_dirty{ false };

		std::unordered_map<std::uint64_t, ComPtr<ID3D11VertexShader>> g_replVS;
		std::unordered_map<std::uint64_t, ComPtr<ID3D11PixelShader>>  g_replPS;
		std::mutex                                                    g_replMutex;
		std::atomic<unsigned>                                         g_replGeneration{ 0 };

		struct TessSet
		{
			ComPtr<ID3D11VertexShader> vs;
			ComPtr<ID3D11HullShader>   hs;
			ComPtr<ID3D11DomainShader>   ds;
			ComPtr<ID3D11DomainShader>   dsGS;  // passthrough DS feeding the geometry shader
			ComPtr<ID3D11GeometryShader> gs;
		};
		std::unordered_map<std::uint64_t, TessSet> g_tess;  // by original water VS hash
		std::atomic<std::uint64_t>                 g_tessDraws{ 0 };

		std::filesystem::path ShaderDir() { return log::BaseDir() / "Shaders"; }

		// ---- Precompiled shaders (Shaders/compiled, built by GitHub with the default ini) ----
		// manifest.txt lists each source's FNV-1a hash (shader file + WaterInject.hlsli, as
		// tools/shader_manifest.py computes it). A .cso is used only if that hash still
		// matches and the slots/topology are the defaults it was built with; otherwise the
		// shader is compiled here as before (edited shaders, changed ini).
		std::mutex                                     g_preMutex;
		std::unordered_map<std::string, std::uint64_t> g_preManifest;
		bool                                           g_preLoaded = false;
		std::atomic<int>                               g_preUsed{ 0 };

		std::uint64_t Fnv1a(const std::filesystem::path& a_file, std::uint64_t a_h)
		{
			std::ifstream f(a_file, std::ios::binary);
			if (!f) return 0;
			char buf[65536];
			while (f) {
				f.read(buf, sizeof(buf));
				const auto n = f.gcount();
				for (std::streamsize i = 0; i < n; ++i) {
					a_h ^= static_cast<std::uint8_t>(buf[i]);
					a_h *= 0x100000001b3ull;
				}
			}
			return a_h;
		}

		ComPtr<ID3DBlob> LoadPrecompiled(const std::filesystem::path& a_file, const char* a_entry)
		{
			const auto& cfg = Config::Get();
			if (cfg.srvSlot != 64 || cfg.cbSlot != 11 || cfg.tessTopology != "triangle_cw") return nullptr;
			const auto dir = ShaderDir() / "compiled";
			{
				std::lock_guard l(g_preMutex);
				if (!g_preLoaded) {
					g_preLoaded = true;
					std::ifstream m(dir / "manifest.txt");
					std::string   name, hex;
					while (m >> name >> hex) g_preManifest[name] = std::strtoull(hex.c_str(), nullptr, 16);
				}
			}
			const auto stem = a_file.stem().string();
			std::uint64_t want = 0;
			{
				std::lock_guard l(g_preMutex);
				auto it = g_preManifest.find(stem);
				if (it == g_preManifest.end()) return nullptr;
				want = it->second;
			}
			const std::uint64_t h = Fnv1a(ShaderDir() / "WaterInject.hlsli", Fnv1a(a_file, 0xcbf29ce484222325ull));
			if (h != want) return nullptr;
			const auto cso = dir / std::format("{}.{}.cso", stem, a_entry);
			ComPtr<ID3DBlob> blob;
			if (!std::filesystem::exists(cso) || FAILED(D3DReadFileToBlob(cso.wstring().c_str(), &blob))) return nullptr;
			++g_preUsed;
			return blob;
		}

		ComPtr<ID3DBlob> Compile(const std::filesystem::path& a_file, const char* a_target, const char* a_entry = "main")
		{
			if (auto pre = LoadPrecompiled(a_file, a_entry)) return pre;
			const auto& cfg = Config::Get();
			const auto  srv = std::format("t{}", cfg.srvSlot);
			const auto  srv2 = std::format("t{}", cfg.srvSlot + 1);
			const auto  srv3 = std::format("t{}", cfg.srvSlot + 2);
			const auto  srv4 = std::format("t{}", cfg.srvSlot + 3);
			const auto  smp = std::format("s{}", kFoamSampler);
			const auto  cb = std::format("b{}", cfg.cbSlot);
			const auto  topo = std::format("\"{}\"", cfg.tessTopology);
			const D3D_SHADER_MACRO defines[] = {
				{ "WP_SRV_REG", srv.c_str() },
				{ "WP_SRV2_REG", srv2.c_str() },
				{ "WP_SRV3_REG", srv3.c_str() },
				{ "WP_SRV4_REG", srv4.c_str() },
				{ "WP_SAMP_REG", smp.c_str() },
				{ "WP_CB_REG", cb.c_str() },
				{ "WP_TESS_TOPOLOGY", topo.c_str() },
				{ nullptr, nullptr }
			};
			ComPtr<ID3DBlob> code, err;
			const HRESULT    hr = D3DCompileFromFile(a_file.wstring().c_str(), defines, D3D_COMPILE_STANDARD_FILE_INCLUDE,
				   a_entry, a_target, D3DCOMPILE_OPTIMIZATION_LEVEL3, 0, &code, &err);
			if (FAILED(hr)) {
				log::error("compile {} ({}) failed: {}", a_file.string(), a_entry, err ? static_cast<const char*>(err->GetBufferPointer()) : "no message");
				return nullptr;
			}
			return code;
		}

		void UploadCB(ID3D11DeviceContext* a_ctx)
		{
			const auto& cfg = Config::Get();
			CBData      d{};
			d.grid[0] = g_sim->OriginX();
			d.grid[1] = g_sim->OriginY();
			d.grid[2] = g_sim->Settings().cellSize;
			d.grid[3] = static_cast<float>(g_sim->Settings().gridSize);
			d.params[0] = cfg.heightScale;
			d.params[1] = cfg.normalStrength;
			d.params[2] = static_cast<float>(g_time);
			d.params[3] = 1.0f;
			d.water[0] = cfg.waterZ;
			d.water[1] = (cfg.coarseEnabled && g_sim2) ? 1.0f : 0.0f;
			d.tess[0] = cfg.tessSpacing;
			d.tess[1] = cfg.tessNear;
			d.tess[2] = cfg.tessFar;
			d.tess[3] = cfg.tessMaxFactor;
			d.tess2[0] = static_cast<float>(cfg.gsSubdiv);
			d.tess2[1] = cfg.fineGeometryScale;
			d.tess2[2] = cfg.refractionStrength;
			constexpr float kDeg = 0.01745329f;
			// Waves: per kind of water + weather wind when auto-detection is on, else [Swell].
			watertype::Look wl;
			const bool      autoLook = watertype::GetLook(wl);
			if (!autoLook) {
				wl.height = cfg.swellHeight;
				wl.shortest = cfg.swellMinWavelength;
				wl.longest = cfg.swellMaxWavelength;
				wl.speed = cfg.swellSpeed;
				wl.sharpness = cfg.swellSharpness;
				wl.roughness = cfg.surfaceRoughness;
				wl.angle = cfg.windAngle * kDeg;
				wl.foam = cfg.foamAmount;
				wl.streak = 0.0f;
			}
			d.foam[0] = std::max(wl.foam * cfg.foamStrength, 0.0f);
			d.foam[1] = cfg.foamScale;
			d.foam[2] = std::clamp(wl.streak, 0.0f, 1.0f);
			d.foam[3] = wl.speed;
			d.foam2[0] = g_srv3 ? std::max(cfg.foamStrength, 0.0f) : 0.0f;
			d.foam2[1] = g_foamTexSRV ? 1.0f : 0.0f;
			d.foam2[2] = std::max(cfg.shoreFoamWidth, 0.0f);
			d.foam2[3] = std::max(cfg.shoreFoam * cfg.foamStrength, 0.0f);
			d.waves2[0] = std::clamp(cfg.waveGroups, 0.0f, 1.0f);
			d.waves2[1] = std::max(cfg.waveGroupSize, 100.0f);
			d.waves2[2] = std::max(cfg.crestWarp, 0.0f);
			d.waves2[3] = std::max(cfg.wakeMoveLimit, 0.0f);
			{
				SwellShape target;
				target.shortest = wl.shortest;
				target.longest = std::max(wl.longest, wl.shortest);
				target.angle = wl.angle;
				target.sharp = wl.sharpness;
				target.spread = cfg.swellSpread * kDeg;
				SwellUpdate(target, wl.speed, g_time);
				// Anchor near the player (whole 4096-unit steps); phases are relative to it.
				Vec3   pp{};
				double ax = 0, ay = 0;
				if (game::GetPlayerPosition(pp)) {
					ax = std::floor(pp.x / 4096.0) * 4096.0;
					ay = std::floor(pp.y / 4096.0) * 4096.0;
				}
				auto put = [&](const SwellSet& a_s, float* a_sw, float* a_sw2, float* a_ph) {
					a_sw[0] = wl.height;
					a_sw[1] = a_s.shape.shortest;
					a_sw[2] = a_s.shape.longest;
					a_sw[3] = a_s.shape.angle;
					a_sw2[0] = a_s.shape.speed;
					a_sw2[1] = a_s.shape.sharp;
					a_sw2[2] = a_s.shape.spread;
					SwellPhases(a_s, ax, ay, a_ph);
				};
				put(g_swA, d.swell, d.swell2, d.swellPhA);
				put(g_swFading ? g_swB : g_swA, d.swellB, d.swellB2, d.swellPhB);
				d.swellMix[0] = g_swFading ? g_swMix : 0.0f;
				d.swellMix[1] = static_cast<float>(ax);
				d.swellMix[2] = static_cast<float>(ay);
				d.swellMix[3] = std::max(cfg.surfaceMoveLimit, 0.0f);
			}
			d.look[0] = cfg.glitterStrength;
			d.look[1] = cfg.glitterSharpness;
			d.look[2] = cfg.subsurfaceStrength;
			d.look2[0] = cfg.physicalSun ? 1.0f : 0.0f;
			d.look2[1] = cfg.reflectionStrength;
			d.look2[2] = cfg.sunHighlight;
			d.look2[3] = autoLook ? wl.roughness * (cfg.surfaceRoughness / 0.06f) : cfg.surfaceRoughness;  // INI roughness scales the per-water value
			d.sss[0] = cfg.subsurfaceColor[0];
			d.sss[1] = cfg.subsurfaceColor[1];
			d.sss[2] = cfg.subsurfaceColor[2];
			d.depth[0] = cfg.depthColorStrength;
			d.depth[1] = std::max(cfg.depthScale, 1.0f);
			{
				// Drop rings that have faded out; newest last.
				const float life = 3.5f * std::max(cfg.explosionWaveFade, 0.1f);
				std::erase_if(g_blasts, [&](const Blast& b) { return static_cast<float>(g_time) - b.start > life; });
				d.blast[0] = cfg.explosionWaveSpeed;
				d.blast[1] = cfg.explosionWavelength;
				d.blast[2] = cfg.explosionWaveFade;
				const int n = static_cast<int>(std::min<std::size_t>(g_blasts.size(), 8));
				d.blast[3] = static_cast<float>(n);
				for (int i = 0; i < n; ++i) {
					const auto& b = g_blasts[g_blasts.size() - n + i];
					d.blasts[i][0] = b.x;
					d.blasts[i][1] = b.y;
					d.blasts[i][2] = b.start;
					d.blasts[i][3] = b.height;
				}
			}
			d.caustic[0] = cfg.causticStrength;
			d.caustic[1] = cfg.causticScale;
			d.caustic[2] = cfg.causticFadeDepth;
			d.caustic[3] = cfg.causticMaxDistance;
			if (game::SunInfo s; game::GetSun(s)) {
				for (int i = 0; i < 3; ++i) {
					d.sunW[i] = s.dir[i];
					d.sunC[i] = s.color[i];
				}
				d.sunW[3] = 1.0f;
			}
			d.sunC[3] = static_cast<float>(cfg.underwaterDebug);
			d.extra[0] = static_cast<float>(cfg.underwaterCameraSource);
			d.extra[1] = std::max(cfg.cameraBubbles, 0.0f);
			if (Vec3 c; game::GetCameraPosition(c)) {
				d.cam[0] = c.x;
				d.cam[1] = c.y;
				d.cam[2] = c.z;
				d.cam[3] = std::max(cfg.underwaterDepthDarkness, 1.0f);
			}
			d.under[0] = g_underWaterZ;
			d.under[1] = (cfg.underwaterEnabled && g_underActive) ? 1.0f : 0.0f;
			d.under[2] = cfg.underwaterClarity;
			d.under[3] = cfg.underwaterBrightness;
			for (int i = 0; i < 3; ++i) d.underFog[i] = cfg.underwaterColor[i];
			d.underFog[3] = cfg.underwaterGameFogBlend;
			d.under2[0] = cfg.underwaterCaustics * std::max(cfg.causticStrength, 0.0f) / 0.8f;
			d.under2[1] = cfg.underwaterGodRays;
			d.under2[2] = cfg.underwaterDistortion;
			{
				// The 128 bubbles nearest the point halfway between the camera and the player (in third
				// person that covers the player and NPCs, not just the lens). Bubbles still below the
				// lowest point the player has reached are probably underground: skip them.
				std::vector<const Bubble*> closest;
				closest.reserve(g_bubbles.size());
				for (const auto& b : g_bubbles)
					if (b.z > g_floorEst - 15.0f) closest.push_back(&b);
				Vec3 pp{}, cpos{}, ppos{};
				const bool hc = game::GetCameraPosition(cpos), hp = game::GetPlayerPosition(ppos);
				if (hc && hp) pp = Vec3{ (cpos.x + ppos.x) * 0.5f, (cpos.y + ppos.y) * 0.5f, (cpos.z + ppos.z + 100.0f) * 0.5f };
				else pp = hc ? cpos : ppos;
				const bool havePos = hc || hp;
				if (havePos && closest.size() > 128) {
					std::nth_element(closest.begin(), closest.begin() + 128, closest.end(), [&](const Bubble* a, const Bubble* b) {
						return std::hypot(a->x - pp.x, a->y - pp.y, a->z - pp.z) < std::hypot(b->x - pp.x, b->y - pp.y, b->z - pp.z);
					});
				}
				const int nb = cfg.underwaterBubbles ? static_cast<int>(std::min<std::size_t>(closest.size(), 128)) : 0;
				d.under2[3] = static_cast<float>(nb);
				for (int i = 0; i < nb; ++i) {
					const auto& b = *closest[i];
					d.bubbles[i][0] = b.x;
					d.bubbles[i][1] = b.y;
					d.bubbles[i][2] = b.z;
					d.bubbles[i][3] = b.r;
				}
			}
			for (int i = 0; i < 3; ++i) {
				d.shallow[i] = cfg.shallowTint[i];
				d.deep[i] = cfg.deepTint[i];
			}
			if (g_sim2) {
				d.grid2[0] = g_sim2->OriginX();
				d.grid2[1] = g_sim2->OriginY();
				d.grid2[2] = g_sim2->Settings().cellSize;
				d.grid2[3] = static_cast<float>(g_sim2->Settings().gridSize);
			}
			D3D11_MAPPED_SUBRESOURCE m{};
			if (SUCCEEDED(a_ctx->Map(g_cb.Get(), 0, D3D11_MAP_WRITE_DISCARD, 0, &m))) {
				memcpy(m.pData, &d, sizeof(d));
				a_ctx->Unmap(g_cb.Get(), 0);
			}
		}

		void UploadHeights(ID3D11DeviceContext* a_ctx, const WaterSim& a_sim, ID3D11Texture2D* a_tex, bool a_foam = false)
		{
			if (!a_tex) return;
			const int                n = a_sim.Settings().gridSize;
			const float*             src = a_foam ? a_sim.FoamData() : a_sim.HeightData();
			if (!src) return;
			D3D11_MAPPED_SUBRESOURCE m{};
			if (FAILED(a_ctx->Map(a_tex, 0, D3D11_MAP_WRITE_DISCARD, 0, &m))) return;
			for (int y = 0; y < n; ++y) {
				memcpy(static_cast<std::uint8_t*>(m.pData) + static_cast<std::size_t>(y) * m.RowPitch, src + static_cast<std::size_t>(y) * n, n * sizeof(float));
			}
			a_ctx->Unmap(a_tex, 0);
		}

		// Foam.bin: tileable foam texture made by tools/make_foam_texture.py (R = how long foam
		// survives at that spot, G = bubble brightness), with its whole mip chain.
		void LoadFoamTexture()
		{
			const auto    path = log::BaseDir() / "Foam.bin";
			std::ifstream f(path, std::ios::binary);
			if (!f) {
				log::warn("foam texture {} not found; foam uses the simple pattern", path.string());
				return;
			}
			char          magic[4]{};
			std::uint32_t size = 0, mipCount = 0;
			f.read(magic, 4);
			f.read(reinterpret_cast<char*>(&size), 4);
			f.read(reinterpret_cast<char*>(&mipCount), 4);
			if (!f || std::memcmp(magic, "WPFM", 4) != 0 || size < 4 || size > 4096 || mipCount < 1 || mipCount > 13) {
				log::warn("foam texture {} is not valid", path.string());
				return;
			}
			std::vector<std::vector<std::uint8_t>> levels;
			std::vector<D3D11_SUBRESOURCE_DATA>    init;
			std::uint32_t                          s = size;
			for (std::uint32_t m = 0; m < mipCount; ++m, s = std::max<std::uint32_t>(1u, s / 2)) {
				levels.emplace_back(static_cast<std::size_t>(s) * s * 2);
				f.read(reinterpret_cast<char*>(levels.back().data()), static_cast<std::streamsize>(levels.back().size()));
				if (!f) {
					log::warn("foam texture {} is truncated", path.string());
					return;
				}
				init.push_back({ levels.back().data(), s * 2, 0 });
			}
			for (std::uint32_t m = 0; m < mipCount; ++m) init[m].pSysMem = levels[m].data();  // vector may have moved
			D3D11_TEXTURE2D_DESC td{};
			td.Width = td.Height = size;
			td.MipLevels = mipCount;
			td.ArraySize = 1;
			td.Format = DXGI_FORMAT_R8G8_UNORM;
			td.SampleDesc.Count = 1;
			td.Usage = D3D11_USAGE_IMMUTABLE;
			td.BindFlags = D3D11_BIND_SHADER_RESOURCE;
			ComPtr<ID3D11Texture2D> tex;
			if (FAILED(g_dev->CreateTexture2D(&td, init.data(), &tex)) || FAILED(g_dev->CreateShaderResourceView(tex.Get(), nullptr, &g_foamTexSRV))) {
				log::warn("could not create the foam texture");
				g_foamTexSRV.Reset();
				return;
			}
			D3D11_SAMPLER_DESC sd{};
			sd.Filter = D3D11_FILTER_ANISOTROPIC;
			sd.AddressU = sd.AddressV = sd.AddressW = D3D11_TEXTURE_ADDRESS_WRAP;
			sd.MaxAnisotropy = 8;
			sd.ComparisonFunc = D3D11_COMPARISON_NEVER;
			sd.MaxLOD = D3D11_FLOAT32_MAX;
			if (FAILED(g_dev->CreateSamplerState(&sd, &g_foamSamp))) {
				log::warn("could not create the foam sampler");
				g_foamTexSRV.Reset();
				return;
			}
			log::info("foam texture loaded: {}x{}, {} mips", size, size, mipCount);
		}

		void CreateSplashStates()
		{
			D3D11_BUFFER_DESC bd{};
			bd.ByteWidth = (kMaxSplash * 2 + 1) * 16;
			bd.Usage = D3D11_USAGE_DYNAMIC;
			bd.BindFlags = D3D11_BIND_CONSTANT_BUFFER;
			bd.CPUAccessFlags = D3D11_CPU_ACCESS_WRITE;
			g_dev->CreateBuffer(&bd, nullptr, &g_splashCB);
			D3D11_BLEND_DESC bl{};
			auto& rt = bl.RenderTarget[0];
			rt.BlendEnable = TRUE;
			rt.SrcBlend = D3D11_BLEND_ONE;  // premultiplied alpha
			rt.DestBlend = D3D11_BLEND_INV_SRC_ALPHA;
			rt.BlendOp = D3D11_BLEND_OP_ADD;
			rt.SrcBlendAlpha = D3D11_BLEND_ZERO;
			rt.DestBlendAlpha = D3D11_BLEND_ONE;
			rt.BlendOpAlpha = D3D11_BLEND_OP_ADD;
			rt.RenderTargetWriteMask = D3D11_COLOR_WRITE_ENABLE_RED | D3D11_COLOR_WRITE_ENABLE_GREEN | D3D11_COLOR_WRITE_ENABLE_BLUE;
			g_dev->CreateBlendState(&bl, &g_splashBlend);
			D3D11_DEPTH_STENCIL_DESC ds{};
			ds.DepthEnable = TRUE;
			ds.DepthWriteMask = D3D11_DEPTH_WRITE_MASK_ZERO;  // tested against the scene, never written
			ds.DepthFunc = D3D11_COMPARISON_LESS_EQUAL;
			g_dev->CreateDepthStencilState(&ds, &g_splashDepth);
			D3D11_RASTERIZER_DESC rs{};
			rs.FillMode = D3D11_FILL_SOLID;
			rs.CullMode = D3D11_CULL_NONE;
			rs.DepthClipEnable = TRUE;
			g_dev->CreateRasterizerState(&rs, &g_splashRaster);
		}

		float SplashLife(const Splash& a_s)
		{
			const float v0 = std::sqrt(2.0f * 686.0f * std::max(a_s.height, 5.0f));
			return 2.0f * v0 / 686.0f * 1.3f + (a_s.kind > 1.5f ? 9.0f : (a_s.kind > 0.5f ? 6.5f : 0.3f));
		}

		// Render thread, once per frame: start new splashes, schedule the ripples where their
		// droplets fall back, retire finished ones, upload the list.
		void SplashFrame(ID3D11DeviceContext* a_ctx)
		{
			std::vector<Splash> fresh;
			{
				std::lock_guard l(g_splashMutex);
				fresh.swap(g_splashNew);
			}
			std::uniform_real_distribution<float> u(0.0f, 1.0f);
			for (auto& s : fresh) {
				s.start = static_cast<float>(g_time);
				if (s.kind > 0.5f) {
					const float v0 = std::sqrt(2.0f * 686.0f * s.height);
					const int   n = s.kind > 1.5f ? 18 : 12;
					for (int i = 0; i < n; ++i) {
						const float vr = v0 * (0.08f + 0.42f * u(g_rng)), vz = v0 * (0.25f + 0.7f * u(g_rng));
						const float tf = 2.0f * vz / 686.0f, a = u(g_rng) * 6.2831853f;
						g_delayed.push_back({ s.x + std::cos(a) * vr * tf, s.y + std::sin(a) * vr * tf, s.start + tf,
							std::clamp(s.height * 0.02f, 6.0f, 18.0f), -1.5f });
					}
				}
				if (static_cast<int>(g_splashes.size()) >= kMaxSplash) g_splashes.erase(g_splashes.begin());
				g_splashes.push_back(s);
			}
			std::erase_if(g_splashes, [](const Splash& a_s) { return static_cast<float>(g_time) - a_s.start > SplashLife(a_s); });
			if (g_splashes.empty() || !g_splashCB) return;
			D3D11_MAPPED_SUBRESOURCE m{};
			if (FAILED(a_ctx->Map(g_splashCB.Get(), 0, D3D11_MAP_WRITE_DISCARD, 0, &m))) return;
			auto*       f = static_cast<float*>(m.pData);
			const auto& cfg = Config::Get();
			std::memset(f, 0, (kMaxSplash * 2 + 1) * 16);
			for (std::size_t i = 0; i < g_splashes.size(); ++i) {
				const auto& s = g_splashes[i];
				float*      a = f + i * 4;
				float*      b = f + (kMaxSplash + i) * 4;
				a[0] = s.x; a[1] = s.y; a[2] = s.z; a[3] = s.start;
				b[0] = s.height; b[1] = s.seed; b[2] = s.kind; b[3] = s.bright * cfg.splashBrightness;
			}
			float* gl = f + kMaxSplash * 2 * 4;
			gl[0] = static_cast<float>(g_splashes.size());
			gl[1] = std::max(cfg.splashMist, 0.0f);
			a_ctx->Unmap(g_splashCB.Get(), 0);
		}

		bool CreateHeightTexture(int a_n, ComPtr<ID3D11Texture2D>& a_tex, ComPtr<ID3D11ShaderResourceView>& a_srv)
		{
			D3D11_TEXTURE2D_DESC td{};
			td.Width = td.Height = a_n;
			td.MipLevels = td.ArraySize = 1;
			td.Format = DXGI_FORMAT_R32_FLOAT;
			td.SampleDesc.Count = 1;
			td.Usage = D3D11_USAGE_DYNAMIC;
			td.BindFlags = D3D11_BIND_SHADER_RESOURCE;
			td.CPUAccessFlags = D3D11_CPU_ACCESS_WRITE;
			return SUCCEEDED(g_dev->CreateTexture2D(&td, nullptr, &a_tex)) && SUCCEEDED(g_dev->CreateShaderResourceView(a_tex.Get(), nullptr, &a_srv));
		}

		// Water surface above a point under water: the lowest detected plane above it.
		bool WaterAbove(float a_z, float& a_out);

		void SpawnBubbles(float a_x, float a_y, float a_z, float a_spread, int a_n, float a_rMin, float a_rMax)
		{
			std::uniform_real_distribution<float> u(0.0f, 1.0f);
			for (int i = 0; i < a_n; ++i) {
				if (g_bubbles.size() >= 1500) g_bubbles.erase(g_bubbles.begin());
				g_bubbles.push_back({ a_x + (u(g_rng) - 0.5f) * a_spread, a_y + (u(g_rng) - 0.5f) * a_spread,
					a_z + (u(g_rng) - 0.5f) * a_spread * 0.5f, 0.55f * (a_rMin + (a_rMax - a_rMin) * u(g_rng) * u(g_rng) * u(g_rng)), 0.0f, u(g_rng) * 6.28f });
			}
		}

		// Camera-under-water state and bubbles (60 Hz, render thread).
		void UnderwaterStep(const Config& a_cfg)
		{
			const float dt = 1.0f / std::max(1.0f, a_cfg.stepsPerSecond);
			Vec3        p;
			const bool  havePlayer = game::GetPlayerPosition(p);
			float       wz = 0.0f;
			const float headZ = p.z + a_cfg.headHeight;
			const bool  wasActive = g_underActive;
			// The game's own water surface at the player; detected planes only as a fallback.
			bool haveWater = game::GetPlayerWaterHeight(wz);
			if (!haveWater && !game::GameSaysNoWater()) haveWater = WaterAbove(headZ + 5.0f, wz);  // guess only if the game can't tell
			g_underActive = havePlayer && haveWater && headZ < wz - 5.0f;
			if (g_underActive) g_underWaterZ = wz;

			std::uniform_real_distribution<float> u(0.0f, 1.0f);
			auto spawn = [&](float a_x, float a_y, float a_z, float a_spread, int a_n, float a_rMin, float a_rMax) {
				SpawnBubbles(a_x, a_y, a_z, a_spread, a_n, a_rMin, a_rMax);
			};
			if (g_underActive && a_cfg.underwaterBubbles) {
				// Bubble vents fixed in the world: the water is split into cells and about one in four
				// has a vent at a fixed spot, each with its own rate. Streams start below the lowest
				// point the player has been (hidden underground) so they come up out of the floor.
				g_floorEst = std::min(g_floorEst, p.z);
				g_ventClock += dt;
				{
					constexpr float cell = 380.0f;
					constexpr int   reach = 4;  // cells each way (~1500 units)
					const int cx = static_cast<int>(std::floor(p.x / cell)), cy = static_cast<int>(std::floor(p.y / cell));
					const float startZ = std::min(g_floorEst, p.z) - 40.0f;  // just under the floor: out within a second or two
					for (int iy = cy - reach; iy <= cy + reach; ++iy)
						for (int ix = cx - reach; ix <= cx + reach; ++ix) {
							std::uint32_t h = static_cast<std::uint32_t>(ix) * 73856093u ^ static_cast<std::uint32_t>(iy) * 19349663u;
							auto nxt = [&h]() { h ^= h << 13; h ^= h >> 17; h ^= h << 5; return (h & 0xFFFFFF) / 16777216.0f; };
							nxt();
							if (nxt() > 0.27f) continue;  // no vent in this cell
							const float vx = (ix + 0.15f + 0.7f * nxt()) * cell, vy = (iy + 0.15f + 0.7f * nxt()) * cell;
							const float baseRate = 0.4f + 2.6f * nxt() * nxt();  // mostly trickles, a few strong
							const float burstPhase = nxt() * 20.0f, sizeK = 0.6f + 0.8f * nxt();
							// Now and then a vent burps a burst.
							const float cyc = std::fmod(g_ventClock + burstPhase, 14.0f);
							const float r   = baseRate * (cyc < 1.2f ? 6.0f : 1.0f) * dt;
							if (u(g_rng) < r)
								spawn(vx, vy, startZ - u(g_rng) * 30.0f, 10.0f, 1, 0.6f * sizeK, 3.2f * sizeK);
						}
				}
				const float rate = 4.0f * dt;  // a few strays drifting up anywhere
				for (int k = (u(g_rng) < rate - std::floor(rate)) ? 1 + static_cast<int>(rate) : static_cast<int>(rate); k > 0; --k) {
					const float ang = u(g_rng) * 6.2832f, rr = 60.0f + u(g_rng) * u(g_rng) * 900.0f;  // more close by
					const float z = std::min(headZ - 400.0f + u(g_rng) * 500.0f, wz - 20.0f);
					spawn(p.x + std::cos(ang) * rr, p.y + std::sin(ang) * rr, z, 4.0f, 1 + static_cast<int>(u(g_rng) * 2.5f), 0.8f, 3.5f);
				}
				// Fine specks of bubbles drifting just under the surface.
				Vec3 cpos{};
				if (!game::GetCameraPosition(cpos)) cpos = Vec3{ p.x, p.y, headZ };
				for (int k = static_cast<int>(12.0f * dt + u(g_rng)); k > 0; --k) {
					const float ang = u(g_rng) * 6.2832f, rr = 40.0f + u(g_rng) * u(g_rng) * 600.0f;
					spawn(cpos.x + std::cos(ang) * rr, cpos.y + std::sin(ang) * rr, wz - 20.0f - u(g_rng) * 180.0f, 2.0f, 1, 0.35f, 1.4f);
				}
			}
			if (g_underActive && a_cfg.underwaterBubbles) {
				if (!wasActive) {
					spawn(p.x, p.y, headZ - 40.0f, 110.0f, 48, 2.0f, 9.0f);  // diving in
					g_floorEst = p.z;
				}
				g_breathTimer -= dt;
				if (g_breathTimer <= 0.0f) {  // breathing out every few seconds
					g_breathTimer = 2.5f + 1.5f * u(g_rng);
					spawn(p.x, p.y, headZ + 5.0f, 28.0f, 8 + static_cast<int>(u(g_rng) * 6.0f), 1.0f, 4.0f);
				}
				if (g_havePlayer) {  // a trail while swimming
					const float sp = std::hypot(p.x - g_lastPlayer.x, p.y - g_lastPlayer.y) / dt;
					if (sp > 60.0f && u(g_rng) < std::min(sp / 1500.0f, 0.5f)) spawn(p.x, p.y, p.z + a_cfg.headHeight * 0.5f, 60.0f, 2, 1.2f, 4.0f);
				}
			}
			// Rise (bigger = faster), wobble, grow a little; pop at the surface.
			const float surf = g_underWaterZ;
			std::erase_if(g_bubbles, [&](Bubble& b) {
				b.age += dt;
				b.z += (25.0f + b.r * 9.0f) * dt;
				b.x += std::sin(b.age * 7.0f + b.phase) * b.r * 3.0f * dt;
				b.y += std::cos(b.age * 6.0f + b.phase) * b.r * 3.0f * dt;
				b.r *= 1.0f + 0.02f * dt;
				return b.age > 120.0f || b.z + b.r > surf || !g_underActive;
			});
		}

		void SimStep()
		{
			const auto& cfg = Config::Get();
			UnderwaterStep(cfg);  // before the player's last position is updated (swim speed)

			// Coarse layer: bodies at least one cell wide so they can't slip between cell
			// centres; its DisplacementScale compensates for the extra volume.
			auto coarseR = [&](float r) { return g_sim2 ? std::max(r, g_sim2->Settings().cellSize) : r; };
			// Large bodies displace much more volume (~r^3) than looks right; scale them down.
			auto bodyScale = [&](float r) { return r > cfg.bodyReferenceRadius ? std::pow(cfg.bodyReferenceRadius / r, 1.5f) : 1.0f; };

			Vec3 p;
			if (game::GetPlayerPosition(p)) {
				g_sim->Recenter(p.x, p.y);
				if (g_sim2) g_sim2->Recenter(p.x, p.y);
				float waterZ = 0.0f;
				if (!game::GetPlayerWaterHeight(waterZ))
					waterZ = game::GameSaysNoWater() ? -1.0e7f : game::GetWaterHeight(p, cfg.waterZ);  // no water: no wake
				// Player as a sphere centred ~half a radius above the feet.
				Vec3 c{ p.x, p.y, p.z + cfg.playerRadius * 0.5f };
				const Vec3 from = g_havePlayer ? g_lastPlayer : c;
				g_sim->MoveSphere(from, c, cfg.playerRadius, waterZ);
				if (g_sim2) g_sim2->MoveSphere(from, c, coarseR(cfg.playerRadius), waterZ);

				// Splash: moving vertically through the surface (jumping in, dropping,
				// climbing out) pushes water proportional to vertical speed.
				if (g_havePlayer && g_sim2 && cfg.splashStrength > 0.0f) {
					const float vz = c.z - from.z;  // units per step
					const float R = coarseR(cfg.playerRadius);
					const bool  crossing = (c.z - R) < waterZ && (c.z + R) > waterZ;
					if (crossing && std::fabs(vz) > 0.5f && std::fabs(vz) < 200.0f) {
						// Wide, capped push: a narrow strong impulse makes a sharp spike.
						// Measured offline: +-0.35 over a few steps gives a ~40 cm trough with
						// slope ~0.3; the slow coarse layer amplifies velocity pushes a lot.
						const float strength = std::clamp(vz * cfg.splashStrength, -0.35f, 0.35f);
						g_sim2->AddImpulse(c.x, c.y, R * 3.5f, strength);
						g_sim->AddImpulse(c.x, c.y, cfg.playerRadius * 1.5f, std::clamp(vz * 0.3f, -2.0f, 2.0f));
					}
				}
				g_lastPlayer = c;
				g_havePlayer = true;
			}

			for (const auto& m : game::DrainSphereMoves()) {
				// Submerged NPCs / creatures breathe out and leave a trail while swimming.
				if (g_underActive && cfg.underwaterBubbles && m.to.z + m.radius < m.waterZ - 10.0f) {
					std::uniform_real_distribution<float> u(0.0f, 1.0f);
					const float top = m.to.z + m.radius * 0.8f;
					if (u(g_rng) < 1.0f / (cfg.stepsPerSecond * 3.0f)) SpawnBubbles(m.to.x, m.to.y, top, 30.0f, 8 + static_cast<int>(u(g_rng) * 8.0f), 1.2f, 5.0f);
					// A few always streaming off the body, all around it (front, back, sides).
					if (u(g_rng) < 0.12f) SpawnBubbles(m.to.x, m.to.y, m.to.z, m.radius * 2.2f, 1, 0.8f, 3.0f);
					const float sp = std::hypot(m.to.x - m.from.x, m.to.y - m.from.y) * cfg.stepsPerSecond;
					if (sp > 60.0f && u(g_rng) < std::min(sp / 1500.0f, 0.4f)) SpawnBubbles(m.from.x, m.from.y, m.to.z, m.radius * 1.5f, 2, 1.0f, 3.5f);
				}
				g_sim->MoveSphere(m.from, m.to, m.radius, m.waterZ, bodyScale(m.radius));
				if (g_sim2) g_sim2->MoveSphere(m.from, m.to, coarseR(m.radius), m.waterZ, bodyScale(m.radius));
			}
			// Droplets from shader splashes landing back in the water.
			for (auto it = g_delayed.begin(); it != g_delayed.end();) {
				if (static_cast<float>(g_time) >= it->due) {
					g_sim->AddImpulse(it->x, it->y, it->radius, it->strength);
					it = g_delayed.erase(it);
				} else {
					++it;
				}
			}
			for (const auto& i : game::DrainImpulses()) {
				if (i.radius > 0.0f) g_sim->AddImpulse(i.x, i.y, i.radius, i.strength);
				if (i.craterRadius > 0.0f && g_sim2) g_sim2->AddCrater(i.x, i.y, i.craterRadius, i.craterDepth);
				if (i.craterRadius > 0.0f && g_sim2 && cfg.foamImpacts > 0.0f)  // churned water at the impact
					g_sim2->AddFoam(i.x, i.y, i.craterRadius * 1.1f, std::min(1.3f, 0.35f + i.ringHeight / 40.0f) * cfg.foamImpacts);
				if (i.ringHeight > 0.0f) {
					if (g_blasts.size() >= 8) g_blasts.erase(g_blasts.begin());
					g_blasts.push_back({ i.x, i.y, static_cast<float>(g_time), i.ringHeight });
				}
			}

			g_sim->Step();
			if (g_sim2) {
				g_sim2->Step();
				// Lingering foam: explosion rings leave a foamy band behind their front,
				// churning water adds foam, everything dies away over FoamLifetime.
				const float sps = std::max(1.0f, cfg.stepsPerSecond);
				if (cfg.foamImpacts > 0.0f) {
					const float lam = std::max(cfg.explosionWavelength, 50.0f);
					for (const auto& b : g_blasts) {
						const float t = static_cast<float>(g_time) - b.start;
						if (t <= 0.0f) continue;
						const float fade = std::exp(-t / std::max(cfg.explosionWaveFade, 0.1f));
						const float amt = std::min(b.height / 30.0f, 1.5f) * fade * cfg.foamImpacts * 2.5f / sps;
						if (amt > 0.0005f) g_sim2->AddFoamRing(b.x, b.y, std::max(cfg.explosionWaveSpeed * t - lam, 0.0f), lam * 0.45f, amt);
					}
				}
				const float decay = std::exp(-0.693147f / (std::max(cfg.foamLifetime, 0.2f) * sps));
				g_sim2->FoamStep(decay, 0.25f * std::max(cfg.foamTurbulence, 0.0f), 0.35f, 0.04f);
			}
		}
	}

	namespace
	{
		// ---- Water plane height detection --------------------------------------
		// Each water draw's VS gets the world matrix in cb2 (row 2 = Z) and the
		// camera position (PosAdjust) in cb12[35]. Water mesh vertices sit at object
		// z = 0, so the plane's world height = cb2[2].w + cb12[35].z. We copy those two
		// float4 rows to a staging buffer and read them a couple of frames later.
		constexpr int kPlaneSlots = 8;   // water draws sampled per frame
		constexpr int kRing = 3;         // frames in flight
		ComPtr<ID3D11Buffer> g_planeStaging[kRing];
		int                  g_planeCount[kRing]{};
		std::uint64_t        g_planeFrame = 0;
		int                  g_planeWritten = 0;
		std::mutex           g_planeMutex;
		std::vector<float>   g_planeHeights;   // latest detected water heights (world z)

		void CreatePlaneStaging()
		{
			D3D11_BUFFER_DESC bd{};
			bd.ByteWidth = kPlaneSlots * 32;
			bd.Usage = D3D11_USAGE_STAGING;
			bd.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
			for (auto& b : g_planeStaging) g_dev->CreateBuffer(&bd, nullptr, &b);
		}

		void SamplePlane(ID3D11DeviceContext* a_ctx)
		{
			const int slot = static_cast<int>(g_planeFrame % kRing);
			if (!g_planeStaging[slot] || g_planeWritten >= kPlaneSlots) return;
			ID3D11Buffer* cb2 = nullptr;
			ID3D11Buffer* cb12 = nullptr;
			a_ctx->VSGetConstantBuffers(2, 1, &cb2);
			a_ctx->VSGetConstantBuffers(12, 1, &cb12);
			if (cb2 && cb12) {
				const D3D11_BOX row2{ 32, 0, 0, 48, 1, 1 };     // cb2[2]
				const D3D11_BOX row35{ 560, 0, 0, 576, 1, 1 };  // cb12[35] = PosAdjust
				const UINT      base = g_planeWritten * 32;
				a_ctx->CopySubresourceRegion(g_planeStaging[slot].Get(), 0, base, 0, 0, cb2, 0, &row2);
				a_ctx->CopySubresourceRegion(g_planeStaging[slot].Get(), 0, base + 16, 0, 0, cb12, 0, &row35);
				g_planeCount[slot] = ++g_planeWritten;
			}
			if (cb2) cb2->Release();
			if (cb12) cb12->Release();
		}

		// Called once per frame (before this frame's samples): read the slot written
		// two frames ago without stalling, then start a new slot.
		void ResolvePlanes(ID3D11DeviceContext* a_ctx)
		{
			++g_planeFrame;
			const int next = static_cast<int>(g_planeFrame % kRing);
			const int ready = static_cast<int>((g_planeFrame + 1) % kRing);  // oldest
			g_planeWritten = 0;
			g_planeCount[next] = 0;
			if (!g_planeStaging[ready] || g_planeCount[ready] == 0) return;
			D3D11_MAPPED_SUBRESOURCE m{};
			if (FAILED(a_ctx->Map(g_planeStaging[ready].Get(), 0, D3D11_MAP_READ, D3D11_MAP_FLAG_DO_NOT_WAIT, &m))) return;
			std::vector<float> heights;
			const auto*        f = static_cast<const float*>(m.pData);
			for (int i = 0; i < g_planeCount[ready]; ++i) {
				const float h = f[i * 8 + 3] + f[i * 8 + 4 + 2];  // cb2[2].w + PosAdjust.z
				if (std::isfinite(h) && std::fabs(h) < 1.0e6f) heights.push_back(h);
			}
			a_ctx->Unmap(g_planeStaging[ready].Get(), 0);
			g_planeCount[ready] = 0;
			if (!heights.empty()) {
				std::lock_guard l(g_planeMutex);
				g_planeHeights = std::move(heights);
			}
		}
	}

	namespace
	{
		bool WaterAbove(float a_z, float& a_out)
		{
			std::lock_guard l(g_planeMutex);
			bool found = false;
			for (float h : g_planeHeights) {
				if (h < a_z || h - a_z > 8000.0f) continue;
				if (!found || h < a_out) a_out = h;
				found = true;
			}
			return found;
		}
	}

	bool WaterHeightNear(const Vec3& a_pos, float& a_out)
	{
		std::lock_guard l(g_planeMutex);
		bool  found = false;
		float best = 0.0f;
		for (float h : g_planeHeights) {
			// The player's feet are below the surface when wading/swimming (up to ~2 m),
			// and slightly above when standing at the edge.
			const float d = h - a_pos.z;
			if (d < -60.0f || d > 300.0f) continue;
			if (!found || std::fabs(d) < std::fabs(best - a_pos.z)) {
				best = h;
				found = true;
			}
		}
		if (found) a_out = best;
		return found;
	}

	std::vector<float> DetectedWaterHeights()
	{
		std::lock_guard l(g_planeMutex);
		return g_planeHeights;
	}

	void Init(ID3D11Device* a_device, ID3D11DeviceContext*)
	{
		g_dev = a_device;
		const auto& cfg = Config::Get();
		g_sim = std::make_unique<WaterSim>(cfg.sim);
		const int n = g_sim->Settings().gridSize;

		if (!CreateHeightTexture(n, g_tex, g_srv)) log::error("failed to create height texture");
		if (cfg.coarseEnabled) {
			g_sim2 = std::make_unique<WaterSim>(cfg.coarse);
			if (!CreateHeightTexture(g_sim2->Settings().gridSize, g_tex2, g_srv2)) {
				log::error("failed to create coarse height texture; coarse waves off");
				g_sim2.reset();
			} else if (!CreateHeightTexture(g_sim2->Settings().gridSize, g_tex3, g_srv3)) {
				log::warn("failed to create foam texture; lingering foam off");
			}
		}

		D3D11_BUFFER_DESC bd{};
		bd.ByteWidth = sizeof(CBData);
		bd.Usage = D3D11_USAGE_DYNAMIC;
		bd.BindFlags = D3D11_BIND_CONSTANT_BUFFER;
		bd.CPUAccessFlags = D3D11_CPU_ACCESS_WRITE;
		if (FAILED(g_dev->CreateBuffer(&bd, nullptr, &g_cb))) log::error("failed to create constant buffer");

		CreatePlaneStaging();
		LoadFoamTexture();
		CreateSplashStates();
		{
			D3D11_BUFFER_DESC sb{};
			sb.ByteWidth = 256;
			sb.Usage = D3D11_USAGE_DEFAULT;
			sb.BindFlags = D3D11_BIND_CONSTANT_BUFFER;
			if (FAILED(g_dev->CreateBuffer(&sb, nullptr, &g_sunCB))) log::error("failed to create sun constant buffer");
		}
		g_last = std::chrono::steady_clock::now();
		ReloadShaders();
		log::info("render init: fine {}x{} at t{}, coarse {} at t{}, cbuffer at b{}", n, n, cfg.srvSlot,
			g_sim2 ? std::format("{0}x{0}", g_sim2->Settings().gridSize) : std::string("off"), cfg.srvSlot + 1, cfg.cbSlot);
	}

	void Frame(ID3D11DeviceContext* a_ctx)
	{
		if (!g_sim || !g_tex) return;
		++g_frameNo;
		ResolvePlanes(a_ctx);
		SplashFrame(a_ctx);
		const auto now = std::chrono::steady_clock::now();
		double     dt = std::chrono::duration<double>(now - g_last).count();
		g_last = now;
		dt = std::min(dt, 0.25);  // after a loading screen, don't try to catch up
		if (game::IsPaused()) return;

		const double step = 1.0 / std::max(1.0f, Config::Get().stepsPerSecond);
		g_accum += dt;
		int steps = 0;
		while (g_accum >= step && steps < 8) {
			SimStep();
			g_accum -= step;
			g_time += step;
			++steps;
		}
		if (steps > 0) {
			{
				auto snap = std::make_shared<const WaterSim>(*g_sim);
				std::lock_guard l(g_snapMutex);
				g_snapshot = std::move(snap);
			}
			UploadHeights(a_ctx, *g_sim, g_tex.Get());
			if (g_sim2) UploadHeights(a_ctx, *g_sim2, g_tex2.Get());
			if (g_sim2 && g_tex3) UploadHeights(a_ctx, *g_sim2, g_tex3.Get(), true);
			UploadCB(a_ctx);
		}
	}

	// Copy the scene camera (b12) for the underwater pass, once per frame.
	void CaptureSceneCamera(ID3D11DeviceContext* a_ctx)
	{
		if (!g_dev) return;
	if (g_camCopyFrame != g_frameNo) {
		ID3D11Buffer* cb12 = nullptr;
		a_ctx->PSGetConstantBuffers(12, 1, &cb12);
		if (cb12) {
			D3D11_BUFFER_DESC bd{};
			cb12->GetDesc(&bd);
			if (bd.ByteWidth >= 576 && bd.ByteWidth <= 4096) {
				if (!g_camCopy || g_camCopySize != bd.ByteWidth) {
					D3D11_BUFFER_DESC cd{};
					cd.ByteWidth = bd.ByteWidth;
					cd.Usage = D3D11_USAGE_DEFAULT;
					cd.BindFlags = D3D11_BIND_CONSTANT_BUFFER;
					g_camCopy.Reset();
					if (SUCCEEDED(g_dev->CreateBuffer(&cd, nullptr, &g_camCopy))) g_camCopySize = bd.ByteWidth;
				}
				if (g_camCopy) {
					const D3D11_BOX box{ 0, 0, 0, bd.ByteWidth, 1, 1 };
					a_ctx->CopySubresourceRegion(g_camCopy.Get(), 0, 0, 0, 0, cb12, 0, &box);
					g_camCopyFrame = g_frameNo;
					// Every ~second read the camera back on the CPU (a few frames later, no stall) for the log.
					if (!g_camStage || g_camStageState == 0) {
						D3D11_BUFFER_DESC sd{};
						sd.ByteWidth = bd.ByteWidth;
						sd.Usage = D3D11_USAGE_STAGING;
						sd.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
						if (!g_camStage) g_dev->CreateBuffer(&sd, nullptr, &g_camStage);
						if (g_camStage && (g_frameNo % 60) == 0) {
							a_ctx->CopySubresourceRegion(g_camStage.Get(), 0, 0, 0, 0, cb12, 0, &box);
							g_camStageState = 1;
						}
					} else if (++g_camStageState > 3) {
						D3D11_MAPPED_SUBRESOURCE ms{};
						if (SUCCEEDED(a_ctx->Map(g_camStage.Get(), 0, D3D11_MAP_READ, D3D11_MAP_FLAG_DO_NOT_WAIT, &ms))) {
							const float* f = static_cast<const float*>(ms.pData);
							auto at = [f](int r, int c) { return f[r * 4 + c]; };
							const float w = at(23, 2);
							for (int i = 0; i < 3; ++i) {
								g_dbgPosAdj[i] = at(35, i);
								g_dbgEye[i] = std::abs(w) > 1e-6f ? at(20 + i, 2) / w : 0.0f;
							}
							g_dbgCamValid = true;
							a_ctx->Unmap(g_camStage.Get(), 0);
							g_camStageState = 0;
						} else if (g_camStageState > 30) g_camStageState = 0;
					}
				}
				g_sceneCB12 = cb12;
			}
			cb12->Release();
		}
	}
	}

	bool BindForWaterDraw(ID3D11DeviceContext* a_ctx, std::uint64_t a_vs, std::uint64_t a_ps,
		ID3D11VertexShader* a_vsPtr, ID3D11PixelShader* a_psPtr, Restore& a_r)
	{
		if (!g_srv || !g_cb) return false;
		SamplePlane(a_ctx);
		CaptureSceneCamera(a_ctx);
		if (g_sunCB) {  // sun direction/colour for the underwater pass (water shader's cb0 rows 2-3)
			ID3D11Buffer* cb0 = nullptr;
			a_ctx->PSGetConstantBuffers(0, 1, &cb0);
			if (cb0) {
				D3D11_BUFFER_DESC bd{};
				cb0->GetDesc(&bd);
				if (bd.ByteWidth >= 64) {
					const D3D11_BOX box{ 0, 0, 0, std::min<UINT>(bd.ByteWidth, 256), 1, 1 };
					a_ctx->CopySubresourceRegion(g_sunCB.Get(), 0, 0, 0, 0, cb0, 0, &box);
				}
				cb0->Release();
			}
		}
		const auto& cfg = Config::Get();
		const UINT  t = static_cast<UINT>(cfg.srvSlot);
		const UINT  b = static_cast<UINT>(cfg.cbSlot);

		// Save whatever the game had in our slots so later draws are untouched.
		a_ctx->VSGetShaderResources(t, 4, a_r.vsSRV);
		a_ctx->PSGetShaderResources(t, 4, a_r.psSRV);
		a_ctx->PSGetSamplers(kFoamSampler, 1, &a_r.psSamp);
		a_ctx->VSGetConstantBuffers(b, 1, &a_r.vsCB);
		a_ctx->PSGetConstantBuffers(b, 1, &a_r.psCB);

		ID3D11ShaderResourceView* srvs[4] = { g_srv.Get(), g_srv2.Get(), g_srv3.Get(), g_foamTexSRV.Get() };
		ID3D11Buffer*             cb = g_cb.Get();
		a_ctx->VSSetShaderResources(t, 4, srvs);
		a_ctx->PSSetShaderResources(t, 4, srvs);
		if (g_foamSamp) {
			ID3D11SamplerState* smp = g_foamSamp.Get();
			a_ctx->PSSetSamplers(kFoamSampler, 1, &smp);
		}
		a_ctx->VSSetConstantBuffers(b, 1, &cb);
		a_ctx->PSSetConstantBuffers(b, 1, &cb);

		std::lock_guard l(g_replMutex);

		// Tessellated path: patch list + our VS/HS/DS (DS runs the original VS code).
		D3D11_PRIMITIVE_TOPOLOGY topo{};
		a_ctx->IAGetPrimitiveTopology(&topo);
		auto tessIt = g_tess.find(a_vs);
		if (cfg.tessEnabled && tessIt != g_tess.end() && topo == D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST) {
			a_r.tess = true;
			a_r.topology = topo;
			a_ctx->HSGetShader(&a_r.hs, nullptr, nullptr);
			a_ctx->DSGetShader(&a_r.ds, nullptr, nullptr);
			a_ctx->HSGetConstantBuffers(0, 14, a_r.hsCB);
			a_ctx->DSGetConstantBuffers(0, 14, a_r.dsCB);
			a_ctx->DSGetShaderResources(t, 4, a_r.dsSRV);
			a_ctx->GSGetShader(&a_r.gs, nullptr, nullptr);
			a_ctx->GSGetConstantBuffers(0, 14, a_r.gsCB);
			a_ctx->GSGetShaderResources(t, 4, a_r.gsSRV);
			const bool useGS = cfg.gsSubdiv > 1 && tessIt->second.gs && tessIt->second.dsGS;

			// HS/DS see the same constant buffers the game gave the VS (+ ours).
			ID3D11Buffer* vsCBs[14]{};
			a_ctx->VSGetConstantBuffers(0, 14, vsCBs);
			a_ctx->HSSetConstantBuffers(0, 14, vsCBs);
			a_ctx->DSSetConstantBuffers(0, 14, vsCBs);
			a_ctx->GSSetConstantBuffers(0, 14, vsCBs);
			for (auto* c : vsCBs)
				if (c) c->Release();
			a_ctx->DSSetShaderResources(t, 4, srvs);
			a_ctx->GSSetShaderResources(t, 4, srvs);

			a_r.origVS = a_vsPtr;
			a_r.swappedVS = true;
			d3d::SetVSRaw(a_ctx, tessIt->second.vs.Get());
			a_ctx->HSSetShader(tessIt->second.hs.Get(), nullptr, 0);
			a_ctx->DSSetShader(useGS ? tessIt->second.dsGS.Get() : tessIt->second.ds.Get(), nullptr, 0);
			a_ctx->GSSetShader(useGS ? tessIt->second.gs.Get() : nullptr, nullptr, 0);
			a_ctx->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_3_CONTROL_POINT_PATCHLIST);
			++g_tessDraws;
		} else if (auto it = g_replVS.find(a_vs); it != g_replVS.end()) {
			a_r.origVS = a_vsPtr;
			a_r.swappedVS = true;
			d3d::SetVSRaw(a_ctx, it->second.Get());
		}
		if (auto it = g_replPS.find(a_ps); it != g_replPS.end()) {
			a_r.origPS = a_psPtr;
			a_r.swappedPS = true;
			d3d::SetPSRaw(a_ctx, it->second.Get());
		}
		return true;
	}

	void AfterWaterDraw(ID3D11DeviceContext* a_ctx, Restore& a_r)
	{
		const auto& cfg = Config::Get();
		const UINT  t = static_cast<UINT>(cfg.srvSlot);
		const UINT  b = static_cast<UINT>(cfg.cbSlot);
		auto        release = [](IUnknown* p) { if (p) p->Release(); };

		a_ctx->VSSetShaderResources(t, 4, a_r.vsSRV);
		a_ctx->PSSetShaderResources(t, 4, a_r.psSRV);
		a_ctx->PSSetSamplers(kFoamSampler, 1, &a_r.psSamp);
		release(a_r.psSamp);
		a_r.psSamp = nullptr;
		a_ctx->VSSetConstantBuffers(b, 1, &a_r.vsCB);
		a_ctx->PSSetConstantBuffers(b, 1, &a_r.psCB);
		for (auto* p : a_r.vsSRV) release(p);
		for (auto* p : a_r.psSRV) release(p);
		release(a_r.vsCB);
		release(a_r.psCB);

		if (a_r.tess) {
			a_ctx->IASetPrimitiveTopology(a_r.topology);
			a_ctx->HSSetShader(a_r.hs, nullptr, 0);
			a_ctx->DSSetShader(a_r.ds, nullptr, 0);
			a_ctx->HSSetConstantBuffers(0, 14, a_r.hsCB);
			a_ctx->DSSetConstantBuffers(0, 14, a_r.dsCB);
			a_ctx->DSSetShaderResources(t, 4, a_r.dsSRV);
			a_ctx->GSSetShader(a_r.gs, nullptr, 0);
			a_ctx->GSSetConstantBuffers(0, 14, a_r.gsCB);
			a_ctx->GSSetShaderResources(t, 4, a_r.gsSRV);
			release(a_r.gs);
			for (auto* p : a_r.gsCB) release(p);
			for (auto* p : a_r.gsSRV) release(p);
			release(a_r.hs);
			release(a_r.ds);
			for (auto* p : a_r.hsCB) release(p);
			for (auto* p : a_r.dsCB) release(p);
			for (auto* p : a_r.dsSRV) release(p);
		}
		if (a_r.swappedVS) d3d::SetVSRaw(a_ctx, a_r.origVS);
		if (a_r.swappedPS) d3d::SetPSRaw(a_ctx, a_r.origPS);
	}

	std::uint64_t TakeTessDrawCount() { return g_tessDraws.exchange(0); }

	bool UnderwaterReady()
	{
		std::lock_guard l(g_replMutex);
		return g_underPS && g_underActive && Config::Get().underwaterEnabled;
	}

	// ---------------------------------------------------------------------------------------
	// Underwater snapshot (Shift+F10): the exact inputs of one underwater pass, saved to disk so
	// the shader can be run offline on real data. Written once, synchronously (a short hitch).
	// ---------------------------------------------------------------------------------------
	namespace
	{
		std::atomic<bool> g_snapRequested{ false };

		void SnapTexture(ID3D11DeviceContext* a_ctx, ID3D11ShaderResourceView* a_srv, const std::filesystem::path& a_file, std::string& a_info, const char* a_name)
		{
			if (!a_srv) { a_info += std::format("{}: none\n", a_name); return; }
			D3D11_SHADER_RESOURCE_VIEW_DESC vd{};
			a_srv->GetDesc(&vd);
			ComPtr<ID3D11Resource> res;
			a_srv->GetResource(&res);
			ComPtr<ID3D11Texture2D> tex;
			if (FAILED(res.As(&tex))) { a_info += std::format("{}: not a 2D texture (view dim {})\n", a_name, (int)vd.ViewDimension); return; }
			D3D11_TEXTURE2D_DESC td{};
			tex->GetDesc(&td);
			a_info += std::format("{}: {}x{} resource format {} view format {} mips {} array {} samples {} bind 0x{:X}\n", a_name, td.Width, td.Height,
				(int)td.Format, (int)vd.Format, td.MipLevels, td.ArraySize, td.SampleDesc.Count, td.BindFlags);
			if (td.SampleDesc.Count > 1) { a_info += "  (multisampled: not saved)\n"; return; }
			D3D11_TEXTURE2D_DESC sd = td;
			sd.MipLevels = 1;
			sd.ArraySize = 1;
			sd.Usage = D3D11_USAGE_STAGING;
			sd.BindFlags = 0;
			sd.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
			sd.MiscFlags = 0;
			ComPtr<ID3D11Texture2D> st;
			if (FAILED(g_dev->CreateTexture2D(&sd, nullptr, &st))) { a_info += "  (staging copy failed)\n"; return; }
			a_ctx->CopySubresourceRegion(st.Get(), 0, 0, 0, 0, tex.Get(), 0, nullptr);
			D3D11_MAPPED_SUBRESOURCE ms{};
			if (FAILED(a_ctx->Map(st.Get(), 0, D3D11_MAP_READ, 0, &ms))) { a_info += "  (map failed)\n"; return; }
			std::ofstream f(a_file, std::ios::binary);
			f.write(static_cast<const char*>(ms.pData), static_cast<std::streamsize>(ms.RowPitch) * td.Height);
			a_ctx->Unmap(st.Get(), 0);
			a_info += std::format("  saved {} (row pitch {})\n", a_file.filename().string(), ms.RowPitch);
		}

		void SnapBuffer(ID3D11DeviceContext* a_ctx, ID3D11Buffer* a_buf, const std::filesystem::path& a_file, std::string& a_info, const std::string& a_name)
		{
			if (!a_buf) { a_info += std::format("{}: none\n", a_name); return; }
			D3D11_BUFFER_DESC bd{};
			a_buf->GetDesc(&bd);
			D3D11_BUFFER_DESC sd{};
			sd.ByteWidth = bd.ByteWidth;
			sd.Usage = D3D11_USAGE_STAGING;
			sd.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
			ComPtr<ID3D11Buffer> st;
			if (FAILED(g_dev->CreateBuffer(&sd, nullptr, &st))) { a_info += std::format("{}: staging failed\n", a_name); return; }
			a_ctx->CopyResource(st.Get(), a_buf);
			D3D11_MAPPED_SUBRESOURCE ms{};
			if (FAILED(a_ctx->Map(st.Get(), 0, D3D11_MAP_READ, 0, &ms))) { a_info += std::format("{}: map failed\n", a_name); return; }
			std::ofstream f(a_file, std::ios::binary);
			f.write(static_cast<const char*>(ms.pData), bd.ByteWidth);
			a_ctx->Unmap(st.Get(), 0);
			a_info += std::format("{}: {} bytes -> {}\n", a_name, bd.ByteWidth, a_file.filename().string());
		}

		void TakeUnderwaterSnapshot(ID3D11DeviceContext* a_ctx)
		{
			const auto stamp = std::chrono::duration_cast<std::chrono::seconds>(std::chrono::system_clock::now().time_since_epoch()).count();
			const auto dir = log::BaseDir() / std::format("snapshot_{}", stamp);
			std::error_code ec;
			std::filesystem::create_directories(dir, ec);
			std::string info = "WaterPhysics underwater snapshot (inputs of the underwater pass, before our overrides)\n";
			D3D11_VIEWPORT vp{};
			UINT nvp = 1;
			a_ctx->RSGetViewports(&nvp, &vp);
			info += std::format("viewport {} {} {}x{}\n", vp.TopLeftX, vp.TopLeftY, vp.Width, vp.Height);
			ID3D11ShaderResourceView* srv[8]{};
			a_ctx->PSGetShaderResources(0, 8, srv);
			for (int i = 0; i < 8; ++i) {
				SnapTexture(a_ctx, srv[i], dir / std::format("t{}.bin", i), info, std::format("t{}", i).c_str());
				if (srv[i]) srv[i]->Release();
			}
			ID3D11Buffer* cbs[14]{};
			a_ctx->PSGetConstantBuffers(0, 14, cbs);
			for (int i = 0; i < 14; ++i) {
				SnapBuffer(a_ctx, cbs[i], dir / std::format("cb{}.bin", i), info, std::format("cb{}", i));
				if (cbs[i]) cbs[i]->Release();
			}
			SnapBuffer(a_ctx, g_camCopy.Get(), dir / "cb12_watercopy.bin", info, "cb12 copied from the water draw");
			SnapBuffer(a_ctx, g_cb.Get(), dir / "cb11_ours.bin", info, "our cbuffer (b11)");
			SnapBuffer(a_ctx, g_sunCB.Get(), dir / "cb3_sun.bin", info, "sun copy (b3)");
			Vec3 pl{}, cn{};
			if (game::GetPlayerPosition(pl)) info += std::format("player feet {} {} {}\n", pl.x, pl.y, pl.z);
			if (game::GetCameraPosition(cn)) info += std::format("game camera node {} {} {}\n", cn.x, cn.y, cn.z);
			info += std::format("water surface {}\n", g_underWaterZ);
			std::ofstream(dir / "info.txt") << info;
			log::info("underwater snapshot saved to {}", dir.string());
		}
	}

	void RequestUnderwaterSnapshot() { g_snapRequested = true; log::info("underwater snapshot requested (taken on the next underwater frame)"); }

	bool BindUnderwater(ID3D11DeviceContext* a_ctx, ID3D11PixelShader* a_psPtr, Restore& a_r)
	{
		if (g_snapRequested.exchange(false) && g_dev) TakeUnderwaterSnapshot(a_ctx);
		if (!g_cb || !g_sunCB || !Config::Get().underwaterEnabled) return false;
		ID3D11PixelShader* ps = nullptr;
		{
			std::lock_guard l(g_replMutex);
			ps = g_underPS.Get();
		}
		if (!ps) return false;
		const auto& cfg = Config::Get();
		const UINT  t = static_cast<UINT>(cfg.srvSlot);
		const UINT  b = static_cast<UINT>(cfg.cbSlot);
		a_ctx->PSGetShaderResources(t, 2, a_r.psSRV);
		a_ctx->PSGetConstantBuffers(b, 1, &a_r.psCB);
		a_ctx->PSGetConstantBuffers(3, 1, &a_r.sunCB);
		a_ctx->PSGetConstantBuffers(12, 1, &a_r.cb12);
		{
			ID3D11Buffer* cam = nullptr;
			if (g_camCopy && g_camCopyFrame == g_frameNo) {
				cam = g_camCopy.Get();
				g_camSource = "copy from this frame's water draw";
			} else if (g_sceneCB12 && g_sceneCB12.Get() != a_r.cb12) {
				cam = g_sceneCB12.Get();
				g_camSource = "water draw's camera buffer (no water drawn this frame)";
			} else if (g_camCopy) {
				cam = g_camCopy.Get();
				g_camSource = "last copy (no water drawn this frame)";
			} else {
				g_camSource = "game's (no water drawn yet)";
			}
			g_camSource += (g_sceneCB12 && g_sceneCB12.Get() == a_r.cb12) ? ", pass shares the water's buffer" : ", pass has its own buffer";
			if (cam) a_ctx->PSSetConstantBuffers(12, 1, &cam);
		}
		ID3D11ShaderResourceView* srvs[2] = { g_srv.Get(), g_srv2.Get() };
		ID3D11Buffer*             cb = g_cb.Get();
		ID3D11Buffer*             sun = g_sunCB.Get();
		a_ctx->PSSetShaderResources(t, 2, srvs);
		a_ctx->PSSetConstantBuffers(b, 1, &cb);
		a_ctx->PSSetConstantBuffers(3, 1, &sun);
		a_r.origPS = a_psPtr;
		a_r.swappedPS = true;
		a_r.underwater = true;
		d3d::SetPSRaw(a_ctx, ps);
		++g_underDraws;
		return true;
	}

	void AfterUnderwater(ID3D11DeviceContext* a_ctx, Restore& a_r)
	{
		const auto& cfg = Config::Get();
		a_ctx->PSSetShaderResources(static_cast<UINT>(cfg.srvSlot), 2, a_r.psSRV);
		a_ctx->PSSetConstantBuffers(static_cast<UINT>(cfg.cbSlot), 1, &a_r.psCB);
		a_ctx->PSSetConstantBuffers(3, 1, &a_r.sunCB);
		a_ctx->PSSetConstantBuffers(12, 1, &a_r.cb12);
		if (a_r.cb12) { a_r.cb12->Release(); a_r.cb12 = nullptr; }
		for (auto*& p : a_r.psSRV)
			if (p) { p->Release(); p = nullptr; }
		if (a_r.psCB) { a_r.psCB->Release(); a_r.psCB = nullptr; }
		if (a_r.sunCB) { a_r.sunCB->Release(); a_r.sunCB = nullptr; }
		if (a_r.swappedPS) d3d::SetPSRaw(a_ctx, a_r.origPS);
	}

	std::string UnderwaterStatus()
	{
		game::SunInfo s;
		const bool    sun = game::GetSun(s);
		std::string camDbg = "camera readback: none yet";
		{
			Vec3 pl{}, cn{};
			const bool hp = game::GetPlayerPosition(pl), hc = game::GetCameraPosition(cn);
			if (g_dbgCamValid) {
				const float sx = g_dbgPosAdj[0] + g_dbgEye[0], sy = g_dbgPosAdj[1] + g_dbgEye[1], sz = g_dbgPosAdj[2] + g_dbgEye[2];
				camDbg = std::format("shader camera (PosAdjust+eye) {:.0f} {:.0f} {:.0f} [PosAdjust {:.0f} {:.0f} {:.0f}, eye {:.1f} {:.1f} {:.1f}]", sx, sy, sz,
					g_dbgPosAdj[0], g_dbgPosAdj[1], g_dbgPosAdj[2], g_dbgEye[0], g_dbgEye[1], g_dbgEye[2]);
				if (hc) camDbg += std::format(" | game camera node {:.0f} {:.0f} {:.0f} (off by {:.0f})", cn.x, cn.y, cn.z, std::hypot(sx - cn.x, sy - cn.y, sz - cn.z));
				if (hp) camDbg += std::format(" | player feet {:.0f} {:.0f} {:.0f} (shader camera to player {:.0f})", pl.x, pl.y, pl.z, std::hypot(sx - pl.x, sy - pl.y));
			}
		}
		return std::format("splashes: {} started, {} active, drawn {} frames | ", g_splashSpawned.load(), g_splashes.size(), g_splashDrawn.load()) + std::format("underwater: {} (surface {:.0f}, {}) passes={} bubbles={} | camera: {} | {} | sun {}", g_underActive ? "yes" : "no", g_underWaterZ,
			game::PlayerWaterDebug(), g_underDraws.exchange(0), g_bubbles.size(), g_camSource, camDbg,
			sun ? std::format("dir {:.2f} {:.2f} {:.2f} colour {:.2f} {:.2f} {:.2f}", s.dir[0], s.dir[1], s.dir[2], s.color[0], s.color[1], s.color[2]) : std::string("not found"));
	}

	void ReloadShaders()
	{
		if (!g_dev) return;
		// Compile on a worker thread so the game doesn't freeze; until a shader is ready,
		// that water variant simply draws vanilla. A newer reload cancels an older one.
		const unsigned gen = ++g_replGeneration;
		g_preUsed = 0;
		{
			std::lock_guard l(g_replMutex);
			g_replVS.clear();
			g_replPS.clear();
			g_tess.clear();
		}
		const auto vsList = Config::Get().waterVS;
		const auto psList = Config::Get().waterPS;
		std::thread([gen, vsList, psList] {
			const auto dir = ShaderDir() / "replace";
			int        ok = 0, failed = 0;
			// Underwater first: it is one shader, and the water variants take minutes in total.
			if (g_replGeneration == gen) {
				const auto uf = ShaderDir() / "Underwater.hlsl";
				ComPtr<ID3D11PixelShader> ups;
				if (auto uc = std::filesystem::exists(uf) ? Compile(uf, "ps_5_0") : nullptr;
					uc && SUCCEEDED(g_dev->CreatePixelShader(uc->GetBufferPointer(), uc->GetBufferSize(), nullptr, &ups))) {
					std::lock_guard l(g_replMutex);
					g_underPS = ups;
					log::info("underwater shader ready");
				} else {
					log::warn("underwater shader not available (vanilla underwater look stays)");
				}
				const auto sf = ShaderDir() / "Splash.hlsl";
				if (std::filesystem::exists(sf) && Config::Get().shaderSplashes) {
					ComPtr<ID3D11VertexShader> svs;
					ComPtr<ID3D11PixelShader>  sps;
					auto                       vc = Compile(sf, "vs_5_0", "VSMain");
					auto                       pc = Compile(sf, "ps_5_0", "PSMain");
					if (vc && pc && SUCCEEDED(g_dev->CreateVertexShader(vc->GetBufferPointer(), vc->GetBufferSize(), nullptr, &svs)) &&
						SUCCEEDED(g_dev->CreatePixelShader(pc->GetBufferPointer(), pc->GetBufferSize(), nullptr, &sps))) {
						std::lock_guard l(g_replMutex);
						g_splashVS = svs;
						g_splashPS = sps;
						log::info("splash shaders ready");
					} else {
						log::warn("splash shaders not available (no shader splashes)");
					}
				}
			}
			auto       work = [&](std::uint64_t a_hash, bool a_vs) {
                if (g_replGeneration != gen) return;
                const auto f = dir / std::format("{}_{}.hlsl", a_vs ? "vs" : "ps", HashStr(a_hash));
                if (!std::filesystem::exists(f)) return;
                auto code = Compile(f, a_vs ? "vs_5_0" : "ps_5_0");
                if (!code) {
                    ++failed;
                    return;
                }
                std::lock_guard l(g_replMutex);
                if (g_replGeneration != gen) return;
                if (a_vs) {
                    ComPtr<ID3D11VertexShader> vs;
                    if (SUCCEEDED(g_dev->CreateVertexShader(code->GetBufferPointer(), code->GetBufferSize(), nullptr, &vs))) {
                        g_replVS[a_hash] = vs;
                        ++ok;
                    }
                } else {
                    ComPtr<ID3D11PixelShader> ps;
                    if (SUCCEEDED(g_dev->CreatePixelShader(code->GetBufferPointer(), code->GetBufferSize(), nullptr, &ps))) {
                        g_replPS[a_hash] = ps;
                        ++ok;
                    }
                }
			};
			for (auto h : vsList) work(h, true);
			for (auto h : psList) work(h, false);

			// Tessellation sets: Shaders/replace/tess_<VSHASH>.hlsl with VSMain/HSMain/DSMain.
			int tessOk = 0;
			for (auto h : vsList) {
				if (g_replGeneration != gen) break;
				const auto f = dir / std::format("tess_{}.hlsl", HashStr(h));
				if (!std::filesystem::exists(f)) continue;
				auto vsc = Compile(f, "vs_5_0", "VSMain");
				auto hsc = vsc ? Compile(f, "hs_5_0", "HSMain") : nullptr;
				auto dsc = hsc ? Compile(f, "ds_5_0", "DSMain") : nullptr;
				if (!dsc) {
					++failed;
					continue;
				}
				TessSet set;
				// Optional geometry-shader refinement; a failure here just disables it for this set.
				if (auto dsg = Compile(f, "ds_5_0", "DSMainGS")) {
					if (auto gsc = Compile(f, "gs_5_0", "GSMain")) {
						if (FAILED(g_dev->CreateDomainShader(dsg->GetBufferPointer(), dsg->GetBufferSize(), nullptr, &set.dsGS)) ||
							FAILED(g_dev->CreateGeometryShader(gsc->GetBufferPointer(), gsc->GetBufferSize(), nullptr, &set.gs))) {
							set.dsGS.Reset();
							set.gs.Reset();
						}
					}
				}
				if (FAILED(g_dev->CreateVertexShader(vsc->GetBufferPointer(), vsc->GetBufferSize(), nullptr, &set.vs)) ||
					FAILED(g_dev->CreateHullShader(hsc->GetBufferPointer(), hsc->GetBufferSize(), nullptr, &set.hs)) ||
					FAILED(g_dev->CreateDomainShader(dsc->GetBufferPointer(), dsc->GetBufferSize(), nullptr, &set.ds))) {
					++failed;
					continue;
				}
				std::lock_guard l(g_replMutex);
				if (g_replGeneration != gen) break;
				g_tess[h] = std::move(set);
				++tessOk;
			}
			log::info("replacement shaders ready: {} compiled, {} tessellation sets, {} failed (failed ones stay vanilla; see errors above); {} loaded precompiled",
				ok, tessOk, failed, g_preUsed.load());
		}).detach();
	}

	void ReplacementCounts(int& a_vs, int& a_ps, int& a_tess)
	{
		std::lock_guard l(g_replMutex);
		a_tess = static_cast<int>(g_tess.size());
		a_vs = static_cast<int>(g_replVS.size());
		a_ps = static_cast<int>(g_replPS.size());
	}

	std::shared_ptr<const WaterSim> Snapshot()
	{
		std::lock_guard l(g_snapMutex);
		return g_snapshot;
	}

	// ---- Shader splashes ---------------------------------------------------------------
	void AddSplash(float a_x, float a_y, float a_waterZ, int a_kind, float a_height)
	{
		const auto& cfg = Config::Get();
		if (!cfg.shaderSplashes || !std::isfinite(a_x) || !std::isfinite(a_waterZ) || a_height < 2.0f) return;
		std::lock_guard l(g_splashMutex);
		if (g_splashNew.size() >= 64) return;
		g_splashSeed = g_splashSeed * 1664525u + 1013904223u;
		g_splashNew.push_back({ a_x, a_y, a_waterZ, 0.0f, std::min(a_height, 3000.0f),
			static_cast<float>((g_splashSeed >> 8) & 0xFFFF) / 655.35f, static_cast<float>(a_kind), 1.0f });
		++g_splashSpawned;
		if (g_splashLogged++ < 12)
			log::info("shader splash: {} at {:.0f} {:.0f} (water z {:.0f}), column {:.0f} units", a_kind == 2 ? "mini nuke" : (a_kind == 1 ? "explosion" : "bullet"), a_x, a_y, a_waterZ, a_height);
	}

	void NoteWaterDraw(ID3D11DeviceContext* a_ctx)
	{
		if (g_splashes.empty() || g_splashFrame == g_frameNo || !g_splashVS || !g_splashPS) return;
		CaptureSceneCamera(a_ctx);
		ID3D11RenderTargetView* rtv = nullptr;
		ID3D11DepthStencilView* dsv = nullptr;
		a_ctx->OMGetRenderTargets(1, &rtv, &dsv);
		g_splashRTV.Attach(rtv);
		g_splashDSV.Attach(dsv);
		g_splashPending = rtv != nullptr;
	}

	void DrawSplashesIfPending(ID3D11DeviceContext* a_ctx)
	{
		if (!g_splashPending) return;
		g_splashPending = false;
		g_splashFrame = g_frameNo;
		if (g_splashes.empty() || !g_splashRTV || !g_splashCB || !g_splashBlend || !g_splashDepth || !g_splashRaster || !g_camCopy || g_camCopyFrame != g_frameNo) return;
		ID3D11VertexShader* svs = nullptr;
		ID3D11PixelShader*  sps = nullptr;
		{
			std::lock_guard l(g_replMutex);
			svs = g_splashVS.Get();
			sps = g_splashPS.Get();
		}
		if (!svs || !sps) return;
		const UINT b = static_cast<UINT>(Config::Get().cbSlot);

		// Save everything this draw touches.
		ID3D11InputLayout*       il = nullptr;
		D3D11_PRIMITIVE_TOPOLOGY topo{};
		ID3D11VertexShader*      vs = nullptr;
		ID3D11PixelShader*       ps = nullptr;
		ID3D11HullShader*        hs = nullptr;
		ID3D11DomainShader*      ds = nullptr;
		ID3D11GeometryShader*    gs = nullptr;
		ID3D11Buffer*            vsCB[3]{};
		ID3D11Buffer*            psCB11 = nullptr;
		ID3D11Buffer*            psCB13 = nullptr;
		ID3D11RasterizerState*   rs = nullptr;
		ID3D11BlendState*        bs = nullptr;
		float                    bf[4]{};
		UINT                     mask = 0;
		ID3D11DepthStencilState* dss = nullptr;
		UINT                     sref = 0;
		ID3D11RenderTargetView*  rtvs[D3D11_SIMULTANEOUS_RENDER_TARGET_COUNT]{};
		ID3D11DepthStencilView*  dsv = nullptr;
		a_ctx->IAGetInputLayout(&il);
		a_ctx->IAGetPrimitiveTopology(&topo);
		a_ctx->VSGetShader(&vs, nullptr, nullptr);
		a_ctx->PSGetShader(&ps, nullptr, nullptr);
		a_ctx->HSGetShader(&hs, nullptr, nullptr);
		a_ctx->DSGetShader(&ds, nullptr, nullptr);
		a_ctx->GSGetShader(&gs, nullptr, nullptr);
		a_ctx->VSGetConstantBuffers(b, 1, &vsCB[0]);
		a_ctx->VSGetConstantBuffers(12, 1, &vsCB[1]);
		a_ctx->VSGetConstantBuffers(kSplashCBSlot, 1, &vsCB[2]);
		a_ctx->PSGetConstantBuffers(b, 1, &psCB11);
		a_ctx->PSGetConstantBuffers(kSplashCBSlot, 1, &psCB13);
		a_ctx->RSGetState(&rs);
		a_ctx->OMGetBlendState(&bs, bf, &mask);
		a_ctx->OMGetDepthStencilState(&dss, &sref);
		a_ctx->OMGetRenderTargets(D3D11_SIMULTANEOUS_RENDER_TARGET_COUNT, rtvs, &dsv);

		// Draw.
		ID3D11Buffer*           cb = g_cb.Get();
		ID3D11Buffer*           cam = g_camCopy.Get();
		ID3D11Buffer*           scb = g_splashCB.Get();
		ID3D11RenderTargetView* myRtv = g_splashRTV.Get();
		a_ctx->IASetInputLayout(nullptr);
		a_ctx->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
		d3d::SetVSRaw(a_ctx, svs);
		d3d::SetPSRaw(a_ctx, sps);
		a_ctx->HSSetShader(nullptr, nullptr, 0);
		a_ctx->DSSetShader(nullptr, nullptr, 0);
		a_ctx->GSSetShader(nullptr, nullptr, 0);
		a_ctx->VSSetConstantBuffers(b, 1, &cb);
		a_ctx->VSSetConstantBuffers(12, 1, &cam);
		a_ctx->VSSetConstantBuffers(kSplashCBSlot, 1, &scb);
		a_ctx->PSSetConstantBuffers(b, 1, &cb);
		a_ctx->PSSetConstantBuffers(kSplashCBSlot, 1, &scb);
		a_ctx->RSSetState(g_splashRaster.Get());
		a_ctx->OMSetBlendState(g_splashBlend.Get(), nullptr, 0xFFFFFFFF);
		a_ctx->OMSetDepthStencilState(g_splashDepth.Get(), 0);
		a_ctx->OMSetRenderTargets(1, &myRtv, g_splashDSV.Get());
		d3d::DrawInstancedRaw(a_ctx, 6, static_cast<UINT>(g_splashes.size()) * kSplashPer);
		++g_splashDrawn;

		// Restore.
		a_ctx->OMSetRenderTargets(D3D11_SIMULTANEOUS_RENDER_TARGET_COUNT, rtvs, dsv);
		a_ctx->OMSetDepthStencilState(dss, sref);
		a_ctx->OMSetBlendState(bs, bf, mask);
		a_ctx->RSSetState(rs);
		a_ctx->PSSetConstantBuffers(kSplashCBSlot, 1, &psCB13);
		a_ctx->PSSetConstantBuffers(b, 1, &psCB11);
		a_ctx->VSSetConstantBuffers(kSplashCBSlot, 1, &vsCB[2]);
		a_ctx->VSSetConstantBuffers(12, 1, &vsCB[1]);
		a_ctx->VSSetConstantBuffers(b, 1, &vsCB[0]);
		a_ctx->GSSetShader(gs, nullptr, 0);
		a_ctx->DSSetShader(ds, nullptr, 0);
		a_ctx->HSSetShader(hs, nullptr, 0);
		d3d::SetPSRaw(a_ctx, ps);
		d3d::SetVSRaw(a_ctx, vs);
		a_ctx->IASetPrimitiveTopology(topo);
		a_ctx->IASetInputLayout(il);
		auto rel = [](auto*& p) { if (p) { p->Release(); p = nullptr; } };
		rel(il); rel(vs); rel(ps); rel(hs); rel(ds); rel(gs);
		for (auto*& p : vsCB) rel(p);
		rel(psCB11); rel(psCB13); rel(rs); rel(bs); rel(dss); rel(dsv);
		for (auto*& p : rtvs) rel(p);
		g_splashRTV.Reset();
		g_splashDSV.Reset();
	}
}
