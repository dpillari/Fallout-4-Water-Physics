#include "D3DHooks.h"

#include "Config.h"
#include "GameGlue.h"
#include "Log.h"
#include "WaterRender.h"
#include "WaterTypes.h"

#include <Windows.h>
#include <d3d11shader.h>
#include <d3dcompiler.h>
#include <dxgi1_2.h>
#include <wrl/client.h>
#include <MinHook.h>

#include <algorithm>
#include <array>
#include <atomic>
#include <cctype>
#include <cstring>
#include <chrono>
#include <condition_variable>
#include <format>
#include <fstream>
#include <mutex>
#include <string>
#include <string_view>
#include <thread>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#pragma comment(lib, "d3d11.lib")
#pragma comment(lib, "dxgi.lib")
#pragma comment(lib, "d3dcompiler.lib")
#pragma comment(lib, "dxguid.lib")

using Microsoft::WRL::ComPtr;

namespace wp::d3d
{
	namespace
	{
		// ------------------------------------------------------------------
		// vtable indices (from d3d11.h / dxgi1_2.h declaration order)
		// ------------------------------------------------------------------
		constexpr int kDev_CreateInputLayout = 11;
		constexpr int kDev_CreateVertexShader = 12;
		constexpr int kDev_CreatePixelShader = 15;

		constexpr int kCtx_PSSetShader = 9;
		constexpr int kCtx_VSSetShader = 11;
		constexpr int kCtx_DrawIndexed = 12;
		constexpr int kCtx_Draw = 13;
		constexpr int kCtx_DrawIndexedInstanced = 20;
		constexpr int kCtx_DrawInstanced = 21;

		constexpr int kSC_Present = 8;
		constexpr int kSC1_Present1 = 22;

		// Private-data GUID used to tag shader / input layout objects with our hash.
		constexpr GUID kHashGuid = { 0x6b1f6c2a, 0x3d1e, 0x4c8a, { 0x9a, 0x51, 0x2e, 0x77, 0x10, 0x4b, 0x8e, 0x01 } };

		// ------------------------------------------------------------------
		// originals
		// ------------------------------------------------------------------
		using CreateInputLayout_t = HRESULT(STDMETHODCALLTYPE*)(ID3D11Device*, const D3D11_INPUT_ELEMENT_DESC*, UINT, const void*, SIZE_T, ID3D11InputLayout**);
		using CreateVS_t = HRESULT(STDMETHODCALLTYPE*)(ID3D11Device*, const void*, SIZE_T, ID3D11ClassLinkage*, ID3D11VertexShader**);
		using CreatePS_t = HRESULT(STDMETHODCALLTYPE*)(ID3D11Device*, const void*, SIZE_T, ID3D11ClassLinkage*, ID3D11PixelShader**);
		using VSSet_t = void(STDMETHODCALLTYPE*)(ID3D11DeviceContext*, ID3D11VertexShader*, ID3D11ClassInstance* const*, UINT);
		using PSSet_t = void(STDMETHODCALLTYPE*)(ID3D11DeviceContext*, ID3D11PixelShader*, ID3D11ClassInstance* const*, UINT);
		using DrawIndexed_t = void(STDMETHODCALLTYPE*)(ID3D11DeviceContext*, UINT, UINT, INT);
		using Draw_t = void(STDMETHODCALLTYPE*)(ID3D11DeviceContext*, UINT, UINT);
		using DrawIndexedInstanced_t = void(STDMETHODCALLTYPE*)(ID3D11DeviceContext*, UINT, UINT, UINT, INT, UINT);
		using DrawInstanced_t = void(STDMETHODCALLTYPE*)(ID3D11DeviceContext*, UINT, UINT, UINT, UINT);
		using Present_t = HRESULT(STDMETHODCALLTYPE*)(IDXGISwapChain*, UINT, UINT);
		using Present1_t = HRESULT(STDMETHODCALLTYPE*)(IDXGISwapChain1*, UINT, UINT, const DXGI_PRESENT_PARAMETERS*);

		CreateInputLayout_t    o_CreateInputLayout{};
		CreateVS_t             o_CreateVS{};
		CreatePS_t             o_CreatePS{};
		VSSet_t                o_VSSetShader{};
		PSSet_t                o_PSSetShader{};
		DrawIndexed_t          o_DrawIndexed{};
		Draw_t                 o_Draw{};
		DrawIndexedInstanced_t o_DrawIndexedInstanced{};
		DrawInstanced_t        o_DrawInstanced{};
		Present_t              o_Present{};
		Present1_t             o_Present1{};

		// ------------------------------------------------------------------
		// state
		// ------------------------------------------------------------------
		ID3D11Device*        g_device{};
		std::atomic<ID3D11Device*> g_waterDevice{ nullptr };  // device that created the water shaders
		std::atomic<ID3D11Device*> g_anyDevice{ nullptr };    // first device seen creating shaders
		std::atomic<std::uint64_t> g_lastSimFrame{ ~0ull };
		HWND                 g_hwnd{};

		struct ShaderRecord
		{
			char                      type{ 'P' };
			std::vector<std::uint8_t> bytecode;
			bool                      dumped{ false };
		};
		std::mutex                                        g_shaderMutex;
		std::unordered_map<std::uint64_t, ShaderRecord>   g_shaders;
		std::unordered_map<std::uint64_t, std::string>    g_layouts;  // layout hash -> description

		struct CtxState
		{
			std::uint64_t       vs{ 0 }, ps{ 0 };
			ID3D11VertexShader* vsPtr{};
			ID3D11PixelShader*  psPtr{};
		};
		// The immediate context can be used from several game threads (serialized by the
		// game), so its state must not be thread-local. Other contexts: per thread.
		CtxState                                                     g_immState;
		thread_local std::unordered_map<ID3D11DeviceContext*, CtxState> t_ctxState;
		ID3D11DeviceContext* g_immediate{};
		CtxState&            State(ID3D11DeviceContext* a_ctx) { return a_ctx == g_immediate ? g_immState : t_ctxState[a_ctx]; }

		// capture
		enum class Capture { Idle, Requested, Active };
		std::atomic<Capture>             g_capture{ Capture::Idle };
		std::string                      g_capBuf;
		int                              g_capDraws{ 0 };
		std::unordered_set<std::uint64_t> g_capShaders;
		std::unordered_map<std::uint64_t, int> g_capDrawCount;

		// hunter
		struct Hunter
		{
			bool                       active{ false };
			char                       type{ 'P' };
			std::vector<std::uint64_t> thisFrame, lastFrame;  // first-seen order
			std::unordered_set<std::uint64_t> thisFrameSet;
			std::uint64_t              selected{ 0 };
			int                        hiddenDraws{ 0 }, hiddenDrawsLast{ 0 };
		} g_hunt;

		std::atomic<bool> g_injectOn{ true };

		// diagnostics (heartbeat every 5 s in the log)
		std::atomic<std::uint64_t> g_frames{ 0 }, g_waterDraws{ 0 }, g_injectedDraws{ 0 }, g_draws{ 0 };
		std::atomic<std::uint64_t> g_shadersCreated{ 0 }, g_shaderSets{ 0 }, g_waterBinds{ 0 };
		std::chrono::steady_clock::time_point g_lastBeat{};

		// ------------------------------------------------------------------
		// helpers
		// ------------------------------------------------------------------
		std::uint64_t Fnv1a(const void* a_data, std::size_t a_size)
		{
			auto          p = static_cast<const std::uint8_t*>(a_data);
			std::uint64_t h = 0xcbf29ce484222325ull;
			for (std::size_t i = 0; i < a_size; ++i) {
				h ^= p[i];
				h *= 0x100000001b3ull;
			}
			return h;
		}

		template <class F>
		void HookVtbl(void* a_obj, int a_index, F a_hook, F& a_orig)
		{
			auto  vtbl = *reinterpret_cast<void***>(a_obj);
			DWORD old{};
			VirtualProtect(&vtbl[a_index], sizeof(void*), PAGE_EXECUTE_READWRITE, &old);
			a_orig = reinterpret_cast<F>(vtbl[a_index]);
			vtbl[a_index] = reinterpret_cast<void*>(a_hook);
			VirtualProtect(&vtbl[a_index], sizeof(void*), old, &old);
		}

		std::uint64_t GetTag(ID3D11DeviceChild* a_obj)
		{
			if (!a_obj) return 0;
			std::uint64_t h = 0;
			UINT          sz = sizeof(h);
			return SUCCEEDED(a_obj->GetPrivateData(kHashGuid, &sz, &h)) ? h : 0;
		}

		std::filesystem::path Dir(const char* a_sub)
		{
			auto p = log::BaseDir() / a_sub;
			std::filesystem::create_directories(p);
			return p;
		}

		// ------------------------------------------------------------------
		// shader dumping: .cso bytecode, .asm disassembly, .txt reflection
		// ------------------------------------------------------------------
		void DumpShader(std::uint64_t a_hash, ShaderRecord& a_rec)
		{
			if (a_rec.dumped) return;
			a_rec.dumped = true;
			const auto base = Dir("shaders") / std::format("{}s_{}", static_cast<char>(tolower(a_rec.type)), HashStr(a_hash));

			std::ofstream(base.string() + ".cso", std::ios::binary)
				.write(reinterpret_cast<const char*>(a_rec.bytecode.data()), a_rec.bytecode.size());

			ComPtr<ID3DBlob> disasm;
			if (SUCCEEDED(D3DDisassemble(a_rec.bytecode.data(), a_rec.bytecode.size(), 0, nullptr, &disasm))) {
				std::ofstream(base.string() + ".asm").write(static_cast<const char*>(disasm->GetBufferPointer()), disasm->GetBufferSize() - 1);
			}

			ComPtr<ID3D11ShaderReflection> refl;
			if (FAILED(D3DReflect(a_rec.bytecode.data(), a_rec.bytecode.size(), IID_PPV_ARGS(&refl)))) return;
			D3D11_SHADER_DESC sd{};
			refl->GetDesc(&sd);
			std::ofstream out(base.string() + ".txt");
			out << std::format("{} shader {}  instructions={}\n\nINPUTS\n", a_rec.type == 'V' ? "Vertex" : "Pixel", HashStr(a_hash), sd.InstructionCount);
			for (UINT i = 0; i < sd.InputParameters; ++i) {
				D3D11_SIGNATURE_PARAMETER_DESC p{};
				refl->GetInputParameterDesc(i, &p);
				out << std::format("  v{} {}{} mask={:X} type={}\n", p.Register, p.SemanticName, p.SemanticIndex, p.Mask, static_cast<int>(p.ComponentType));
			}
			out << "\nOUTPUTS\n";
			for (UINT i = 0; i < sd.OutputParameters; ++i) {
				D3D11_SIGNATURE_PARAMETER_DESC p{};
				refl->GetOutputParameterDesc(i, &p);
				out << std::format("  o{} {}{} mask={:X}\n", p.Register, p.SemanticName, p.SemanticIndex, p.Mask);
			}
			out << "\nCONSTANT BUFFERS\n";
			for (UINT i = 0; i < sd.ConstantBuffers; ++i) {
				auto                     cb = refl->GetConstantBufferByIndex(i);
				D3D11_SHADER_BUFFER_DESC bd{};
				cb->GetDesc(&bd);
				out << std::format("  {} size={}\n", bd.Name ? bd.Name : "?", bd.Size);
				for (UINT v = 0; v < bd.Variables; ++v) {
					D3D11_SHADER_VARIABLE_DESC vd{};
					cb->GetVariableByIndex(v)->GetDesc(&vd);
					out << std::format("    +{:4} {} ({} bytes)\n", vd.StartOffset, vd.Name ? vd.Name : "?", vd.Size);
				}
			}
			out << "\nBOUND RESOURCES\n";
			for (UINT i = 0; i < sd.BoundResources; ++i) {
				D3D11_SHADER_INPUT_BIND_DESC b{};
				refl->GetResourceBindingDesc(i, &b);
				const char* kind = b.Type == D3D_SIT_CBUFFER ? "b" : b.Type == D3D_SIT_SAMPLER ? "s" : b.Type == D3D_SIT_TEXTURE ? "t" : "u";
				out << std::format("  {}{} x{} {}\n", kind, b.BindPoint, b.BindCount, b.Name ? b.Name : "?");
			}
		}

		// ------------------------------------------------------------------
		// frame capture
		// ------------------------------------------------------------------
		std::string DescribeSRV(ID3D11ShaderResourceView* a_srv)
		{
			D3D11_SHADER_RESOURCE_VIEW_DESC d{};
			a_srv->GetDesc(&d);
			ComPtr<ID3D11Resource> res;
			a_srv->GetResource(&res);
			ComPtr<ID3D11Texture2D> tex;
			if (res && SUCCEEDED(res.As(&tex))) {
				D3D11_TEXTURE2D_DESC td{};
				tex->GetDesc(&td);
				return std::format("{}x{} fmt={} mips={}{}", td.Width, td.Height, static_cast<int>(td.Format), td.MipLevels,
					td.ArraySize > 1 ? std::format(" array={}", td.ArraySize) : "");
			}
			return std::format("dim={} fmt={}", static_cast<int>(d.ViewDimension), static_cast<int>(d.Format));
		}

		void DumpCB(ID3D11DeviceContext* a_ctx, ID3D11Buffer* a_buf, const char* a_label)
		{
			D3D11_BUFFER_DESC bd{};
			a_buf->GetDesc(&bd);
			D3D11_BUFFER_DESC sd{};
			sd.ByteWidth = bd.ByteWidth;
			sd.Usage = D3D11_USAGE_STAGING;
			sd.CPUAccessFlags = D3D11_CPU_ACCESS_READ;
			ComPtr<ID3D11Buffer> staging;
			if (FAILED(g_device->CreateBuffer(&sd, nullptr, &staging))) return;
			a_ctx->CopyResource(staging.Get(), a_buf);
			D3D11_MAPPED_SUBRESOURCE m{};
			if (FAILED(a_ctx->Map(staging.Get(), 0, D3D11_MAP_READ, 0, &m))) return;
			const auto f = static_cast<const float*>(m.pData);
			const UINT rows = std::min<UINT>(bd.ByteWidth / 16, 64);
			for (UINT r = 0; r < rows; ++r) {
				g_capBuf += std::format("      {}[{:2}] {:12.4f} {:12.4f} {:12.4f} {:12.4f}\n", a_label, r, f[r * 4], f[r * 4 + 1], f[r * 4 + 2], f[r * 4 + 3]);
			}
			a_ctx->Unmap(staging.Get(), 0);
		}

		void LogDraw(ID3D11DeviceContext* a_ctx, const char* a_kind, const std::string& a_args, const CtxState& a_st, bool a_water, bool a_hidden)
		{
			if (g_capDraws++ >= Config::Get().maxDrawsPerCapture) return;
			g_capShaders.insert(a_st.vs);
			g_capShaders.insert(a_st.ps);
			g_capDrawCount[a_st.ps]++;

			D3D11_PRIMITIVE_TOPOLOGY topo{};
			a_ctx->IAGetPrimitiveTopology(&topo);
			ComPtr<ID3D11InputLayout> il;
			a_ctx->IAGetInputLayout(&il);

			g_capBuf += std::format("#{:05} {}({}) topo={} VS={} PS={} IL={}{}{}\n", g_capDraws, a_kind, a_args, static_cast<int>(topo),
				HashStr(a_st.vs), HashStr(a_st.ps), HashStr(GetTag(il.Get())), a_water ? "  <<WATER>>" : "", a_hidden ? "  [hidden by hunter]" : "");

			auto stage = [&](const char* a_name, auto a_getSRV, auto a_getCB) {
				std::array<ID3D11ShaderResourceView*, 16> srvs{};
				a_getSRV(0, 16, srvs.data());
				for (UINT i = 0; i < srvs.size(); ++i) {
					if (!srvs[i]) continue;
					g_capBuf += std::format("    {} t{}: {}\n", a_name, i, DescribeSRV(srvs[i]));
					srvs[i]->Release();
				}
				std::array<ID3D11Buffer*, 14> cbs{};
				a_getCB(0, 14, cbs.data());
				for (UINT i = 0; i < cbs.size(); ++i) {
					if (!cbs[i]) continue;
					D3D11_BUFFER_DESC bd{};
					cbs[i]->GetDesc(&bd);
					g_capBuf += std::format("    {} b{}: {} bytes\n", a_name, i, bd.ByteWidth);
					// Full-screen passes (no input layout, plain Draw): small CBs are dumped too, so
					// post-processing such as the underwater fog/blur can be identified by its values.
					const bool fullscreen = !il && std::string_view(a_kind) == "Draw" && bd.ByteWidth <= 2048;
					if ((a_water && Config::Get().dumpConstantBuffersForWater) || fullscreen) {
						DumpCB(a_ctx, cbs[i], std::format("{}b{}", a_name, i).c_str());
					}
					cbs[i]->Release();
				}
			};
			stage("VS",
				[&](UINT s, UINT n, ID3D11ShaderResourceView** o) { a_ctx->VSGetShaderResources(s, n, o); },
				[&](UINT s, UINT n, ID3D11Buffer** o) { a_ctx->VSGetConstantBuffers(s, n, o); });
			stage("PS",
				[&](UINT s, UINT n, ID3D11ShaderResourceView** o) { a_ctx->PSGetShaderResources(s, n, o); },
				[&](UINT s, UINT n, ID3D11Buffer** o) { a_ctx->PSGetConstantBuffers(s, n, o); });

			std::array<ID3D11RenderTargetView*, 8> rtv{};
			ID3D11DepthStencilView*                dsv{};
			a_ctx->OMGetRenderTargets(8, rtv.data(), &dsv);
			for (UINT i = 0; i < rtv.size(); ++i) {
				if (!rtv[i]) continue;
				ComPtr<ID3D11Resource> res;
				rtv[i]->GetResource(&res);
				ComPtr<ID3D11Texture2D> tex;
				if (res && SUCCEEDED(res.As(&tex))) {
					D3D11_TEXTURE2D_DESC td{};
					tex->GetDesc(&td);
					g_capBuf += std::format("    RT{}: {}x{} fmt={}\n", i, td.Width, td.Height, static_cast<int>(td.Format));
				}
				rtv[i]->Release();
			}
			if (dsv) {
				g_capBuf += "    depth bound\n";
				dsv->Release();
			}
		}

		void FinishCapture()
		{
			std::string summary = std::format("=== WaterPhysics frame capture: {} draws, {} unique shaders ===\n", g_capDraws, g_capShaders.size());
			summary += std::format("Water shaders from INI: VS {} / PS {}\n", Config::Get().waterVS.size(), Config::Get().waterPS.size());
			game::AppendDebugInfo(summary);
			summary += "\nPixel shaders by draw count:\n";
			std::vector<std::pair<std::uint64_t, int>> counts(g_capDrawCount.begin(), g_capDrawCount.end());
			std::sort(counts.begin(), counts.end(), [](auto& a, auto& b) { return a.second > b.second; });
			for (auto& [h, n] : counts) summary += std::format("  PS {}  {} draws\n", HashStr(h), n);
			summary += "\n";

			const auto t = std::chrono::system_clock::now();
			const auto path = Dir("captures") / std::format("frame_{:%Y%m%d_%H%M%S}.log", std::chrono::floor<std::chrono::seconds>(t));
			std::ofstream(path) << summary << g_capBuf;

			int dumped = 0;
			{
				std::lock_guard l(g_shaderMutex);
				for (auto h : g_capShaders) {
					if (auto it = g_shaders.find(h); it != g_shaders.end() && !it->second.dumped) {
						DumpShader(h, it->second);
						++dumped;
					}
				}
			}
			log::info("capture written: {} ({} draws, {} shaders dumped)", path.string(), g_capDraws, dumped);
			g_capBuf.clear();
			g_capBuf.shrink_to_fit();
			g_capShaders.clear();
			g_capDrawCount.clear();
			g_capDraws = 0;
			MessageBeep(MB_OK);
		}

		// ------------------------------------------------------------------
		// window title status (separate thread: SetWindowText from the render
		// thread can deadlock if the window thread is waiting on rendering)
		// ------------------------------------------------------------------
		std::mutex              g_titleMutex;
		std::string             g_titleWanted;
		std::condition_variable g_titleCv;

		void SetStatus(std::string a_text)
		{
			{
				std::lock_guard l(g_titleMutex);
				if (g_titleWanted == a_text) return;
				g_titleWanted = std::move(a_text);
			}
			g_titleCv.notify_one();
		}

		void TitleThread()
		{
			std::string shown;
			for (;;) {
				std::unique_lock l(g_titleMutex);
				g_titleCv.wait(l, [&] { return g_titleWanted != shown; });
				shown = g_titleWanted;
				l.unlock();
				if (g_hwnd) SetWindowTextA(g_hwnd, shown.empty() ? "Fallout4" : ("Fallout4 | " + shown).c_str());
			}
		}

		void UpdateStatus()
		{
			if (!g_hunt.active) {
				SetStatus(g_injectOn ? "" : "WaterPhysics: injection OFF");
				return;
			}
			const auto& list = g_hunt.lastFrame;
			const auto  it = std::find(list.begin(), list.end(), g_hunt.selected);
			const auto  idx = it == list.end() ? 0 : static_cast<int>(it - list.begin()) + 1;
			const auto& waterSet = g_hunt.type == 'V' ? Config::Get().waterVS : Config::Get().waterPS;
			SetStatus(std::format("HUNT {}S {}/{}  {}  hiding {} draws{}", g_hunt.type, idx, list.size(),
				HashStr(g_hunt.selected), g_hunt.hiddenDrawsLast, waterSet.contains(g_hunt.selected) ? "  [WATER]" : ""));
		}

		// ------------------------------------------------------------------
		// hotkeys
		// ------------------------------------------------------------------
		bool Pressed(int a_vk)
		{
			static std::array<bool, 256> prev{};
			const bool                   down = (GetAsyncKeyState(a_vk) & 0x8000) != 0;
			const bool                   edge = down && !prev[a_vk];
			prev[a_vk] = down;
			return edge;
		}

		void StepSelection(int a_delta)
		{
			const auto& list = g_hunt.lastFrame;
			if (list.empty()) return;
			auto it = std::find(list.begin(), list.end(), g_hunt.selected);
			int  i = it == list.end() ? -1 : static_cast<int>(it - list.begin());
			i = std::clamp(i + a_delta, 0, static_cast<int>(list.size()) - 1);
			g_hunt.selected = list[i];
			log::info("hunter: selected {}S {} ({}/{})", g_hunt.type, HashStr(g_hunt.selected), i + 1, list.size());
		}

		void HandleHotkeys()
		{
			const bool focused = g_hwnd && GetForegroundWindow() == g_hwnd;
			const bool shift = (GetAsyncKeyState(VK_SHIFT) & 0x8000) != 0;
			const bool ctrl = (GetAsyncKeyState(VK_CONTROL) & 0x8000) != 0;
			// Always poll so edge state stays correct, act only when focused.
			const bool f5 = Pressed(VK_F5), f6 = Pressed(VK_F6), f7 = Pressed(VK_F7), f8 = Pressed(VK_F8);
			const bool f9 = Pressed(VK_F9), f10 = Pressed(VK_F10), f11 = Pressed(VK_F11), f12 = Pressed(VK_F12);
			if (!focused) return;

			if (f6) {
				g_hunt.active = !g_hunt.active;
				g_hunt.selected = 0;
				log::info("hunter {}", g_hunt.active ? "ON" : "OFF");
			}
			if (f5 && g_hunt.active) {
				g_hunt.type = g_hunt.type == 'P' ? 'V' : 'P';
				g_hunt.selected = 0;
				g_hunt.lastFrame.clear();
			}
			if (g_hunt.active && f7) StepSelection(shift ? -10 : -1);
			if (g_hunt.active && f8) StepSelection(shift ? 10 : 1);
			if (g_hunt.active && f9 && g_hunt.selected) {
				Config::Get().AppendWaterShader(g_hunt.type, g_hunt.selected);
				render::ReloadShaders();
				log::info("marked {}S {} as WATER", g_hunt.type, HashStr(g_hunt.selected));
				MessageBeep(MB_ICONASTERISK);
			}
			if (f10 && shift) {
				render::RequestUnderwaterSnapshot();
			} else if (f10 && ctrl) {
				game::CalibrateWaterZ();
			} else if (f10 && g_capture == Capture::Idle) {
				g_capture = Capture::Requested;
				log::info("capture requested");
			}
			if (f11) {
				g_injectOn = !g_injectOn;
				log::info("injection {}", g_injectOn ? "ON" : "OFF");
			}
			if (f12) {
				Config::Get().Load();
				render::ReloadShaders();
				log::info("config + shaders reloaded");
			}
		}

		// ------------------------------------------------------------------
		// per-draw logic shared by all Draw* hooks
		// ------------------------------------------------------------------
		struct DrawScope
		{
			ID3D11DeviceContext* ctx{};
			bool                 skip{ false };
			bool                 injected{ false };
			bool                 underwater{ false };
			render::Restore      restore;
		};

		void BeginDraw(DrawScope& a_s, const char* a_kind, const std::string_view a_argsFmt)
		{
			auto&      st = State(a_s.ctx);
			const auto huntHash = g_hunt.type == 'V' ? st.vs : st.ps;

			if (g_hunt.active && huntHash) {
				if (g_hunt.thisFrameSet.insert(huntHash).second) g_hunt.thisFrame.push_back(huntHash);
				if (huntHash == g_hunt.selected) {
					a_s.skip = true;
					++g_hunt.hiddenDraws;
				}
			}

			const auto& cfg = Config::Get();

			// Underwater: hide the game's fog quad and replace its blur/fog pass with ours.
			if (!a_s.skip && cfg.underwaterEnabled && g_injectOn && cfg.injectEnabled && st.ps) {
				if (cfg.underwaterHidePS.contains(st.ps)) {
					if (render::UnderwaterReady()) {
						const auto f = g_frames.load();
						if (g_lastSimFrame.exchange(f) != f) render::Frame(a_s.ctx);  // start this frame first
						render::CaptureSceneCamera(a_s.ctx);  // drawn every underwater frame: freshest camera
						a_s.skip = true;
					}
				} else if (st.ps == cfg.underwaterBlendPS) {
					const auto f = g_frames.load();
					if (g_lastSimFrame.exchange(f) != f) render::Frame(a_s.ctx);  // even with no water surface on screen
					a_s.underwater = render::BindUnderwater(a_s.ctx, st.psPtr, a_s.restore);
				}
			}

			const bool  water = cfg.waterPS.contains(st.ps) || cfg.waterVS.contains(st.vs);
			++g_draws;
			if (water) ++g_waterDraws;

			if (g_capture == Capture::Active) LogDraw(a_s.ctx, a_kind, std::string(a_argsFmt), st, water, a_s.skip);

			if (water) {
				static bool loggedFirstWater = false;
				if (!loggedFirstWater) {
					loggedFirstWater = true;
					log::info("first water draw seen (VS {} PS {})", HashStr(st.vs), HashStr(st.ps));
				}
				// Per-frame sim step + upload, on the thread that draws the water.
				const auto f = g_frames.load();
				if (g_lastSimFrame.exchange(f) != f) render::Frame(a_s.ctx);
			}

			// Splashes go in right after the water: at the first other draw that follows it.
			if (!water && g_injectOn) render::DrawSplashesIfPending(a_s.ctx);

			if (!a_s.skip && water && g_injectOn && cfg.injectEnabled) {
				a_s.injected = render::BindForWaterDraw(a_s.ctx, st.vs, st.ps, st.vsPtr, st.psPtr, a_s.restore);
				if (a_s.injected) ++g_injectedDraws;
			}
		}

		void EndDraw(DrawScope& a_s)
		{
			if (a_s.injected) {
				render::AfterWaterDraw(a_s.ctx, a_s.restore);
				render::NoteWaterDraw(a_s.ctx);
			}
			if (a_s.underwater) render::AfterUnderwater(a_s.ctx, a_s.restore);
		}

		// ------------------------------------------------------------------
		// hooks
		// ------------------------------------------------------------------
		void RecordShader(ID3D11Device* a_dev, char a_type, ID3D11DeviceChild* a_obj, const void* a_code, SIZE_T a_len)
		{
			const auto h = Fnv1a(a_code, a_len);
			if (a_dev) {
				ID3D11Device* none = nullptr;
				if (g_anyDevice.compare_exchange_strong(none, a_dev)) a_dev->AddRef();
				const auto& cfg = Config::Get();
				if ((a_type == 'V' ? cfg.waterVS : cfg.waterPS).contains(h)) {
					none = nullptr;
					if (g_waterDevice.compare_exchange_strong(none, a_dev)) a_dev->AddRef();
				}
			}
			a_obj->SetPrivateData(kHashGuid, sizeof(h), &h);
			++g_shadersCreated;
			std::lock_guard l(g_shaderMutex);
			auto [it, added] = g_shaders.try_emplace(h);
			if (added) {
				it->second.type = a_type;
				it->second.bytecode.assign(static_cast<const std::uint8_t*>(a_code), static_cast<const std::uint8_t*>(a_code) + a_len);
				if (Config::Get().dumpAllShadersOnCreate) DumpShader(h, it->second);
			}
		}

		struct CtxHook
		{
			int         index;
			void*       hook;
			void**      orig;   // our o_* pointer (what the hook calls next)
			void*       truth;  // the d3d11 function we first replaced (loop breaker)
			const char* name;
		};
		std::vector<CtxHook> g_ctxHooks;
		void**               g_ctxVtbl{};

		HRESULT STDMETHODCALLTYPE hk_CreateVS(ID3D11Device* a_dev, const void* a_code, SIZE_T a_len, ID3D11ClassLinkage* a_link, ID3D11VertexShader** a_out)
		{
			const HRESULT hr = o_CreateVS(a_dev, a_code, a_len, a_link, a_out);
			if (SUCCEEDED(hr) && a_out && *a_out) RecordShader(a_dev, 'V', *a_out, a_code, a_len);
			return hr;
		}

		HRESULT STDMETHODCALLTYPE hk_CreatePS(ID3D11Device* a_dev, const void* a_code, SIZE_T a_len, ID3D11ClassLinkage* a_link, ID3D11PixelShader** a_out)
		{
			const HRESULT hr = o_CreatePS(a_dev, a_code, a_len, a_link, a_out);
			if (SUCCEEDED(hr) && a_out && *a_out) RecordShader(a_dev, 'P', *a_out, a_code, a_len);
			return hr;
		}

		HRESULT STDMETHODCALLTYPE hk_CreateInputLayout(ID3D11Device* a_dev, const D3D11_INPUT_ELEMENT_DESC* a_desc, UINT a_num, const void* a_code, SIZE_T a_len, ID3D11InputLayout** a_out)
		{
			const HRESULT hr = o_CreateInputLayout(a_dev, a_desc, a_num, a_code, a_len, a_out);
			if (SUCCEEDED(hr) && a_out && *a_out) {
				std::string desc;
				for (UINT i = 0; i < a_num; ++i) {
					desc += std::format("{}{} fmt={} slot={} off={}; ", a_desc[i].SemanticName, a_desc[i].SemanticIndex,
						static_cast<int>(a_desc[i].Format), a_desc[i].InputSlot, a_desc[i].AlignedByteOffset);
				}
				const auto h = Fnv1a(desc.data(), desc.size());
				(*a_out)->SetPrivateData(kHashGuid, sizeof(h), &h);
				std::lock_guard l(g_shaderMutex);
				if (g_layouts.try_emplace(h, desc).second) {
					std::ofstream(Dir("shaders") / "input_layouts.txt", std::ios::app) << HashStr(h) << ": " << desc << "\n";
				}
			}
			return hr;
		}

		void STDMETHODCALLTYPE hk_VSSetShader(ID3D11DeviceContext* a_ctx, ID3D11VertexShader* a_vs, ID3D11ClassInstance* const* a_ci, UINT a_n)
		{
			auto& st = State(a_ctx);
			st.vsPtr = a_vs;
			st.vs = GetTag(a_vs);
			o_VSSetShader(a_ctx, a_vs, a_ci, a_n);
		}

		void STDMETHODCALLTYPE hk_PSSetShader(ID3D11DeviceContext* a_ctx, ID3D11PixelShader* a_ps, ID3D11ClassInstance* const* a_ci, UINT a_n)
		{
			auto& st = State(a_ctx);
			++g_shaderSets;
			st.psPtr = a_ps;
			st.ps = GetTag(a_ps);
			if (st.ps && Config::Get().waterPS.contains(st.ps)) ++g_waterBinds;
			o_PSSetShader(a_ctx, a_ps, a_ci, a_n);
		}

		void STDMETHODCALLTYPE hk_DrawIndexed(ID3D11DeviceContext* a_ctx, UINT a_count, UINT a_start, INT a_base)
		{
			DrawScope s{ a_ctx };
			BeginDraw(s, "DrawIndexed", g_capture == Capture::Active ? std::format("{},{},{}", a_count, a_start, a_base) : "");
			if (!s.skip) o_DrawIndexed(a_ctx, a_count, a_start, a_base);
			EndDraw(s);
		}

		void STDMETHODCALLTYPE hk_Draw(ID3D11DeviceContext* a_ctx, UINT a_count, UINT a_start)
		{
			DrawScope s{ a_ctx };
			BeginDraw(s, "Draw", g_capture == Capture::Active ? std::format("{},{}", a_count, a_start) : "");
			if (!s.skip) o_Draw(a_ctx, a_count, a_start);
			EndDraw(s);
		}

		void STDMETHODCALLTYPE hk_DrawIndexedInstanced(ID3D11DeviceContext* a_ctx, UINT a_count, UINT a_inst, UINT a_start, INT a_base, UINT a_startInst)
		{
			DrawScope s{ a_ctx };
			BeginDraw(s, "DrawIndexedInstanced", g_capture == Capture::Active ? std::format("{}x{},{},{}", a_count, a_inst, a_start, a_base) : "");
			if (!s.skip) o_DrawIndexedInstanced(a_ctx, a_count, a_inst, a_start, a_base, a_startInst);
			EndDraw(s);
		}

		void STDMETHODCALLTYPE hk_DrawInstanced(ID3D11DeviceContext* a_ctx, UINT a_count, UINT a_inst, UINT a_start, UINT a_startInst)
		{
			DrawScope s{ a_ctx };
			BeginDraw(s, "DrawInstanced", g_capture == Capture::Active ? std::format("{}x{},{}", a_count, a_inst, a_start) : "");
			if (!s.skip) o_DrawInstanced(a_ctx, a_count, a_inst, a_start, a_startInst);
			EndDraw(s);
		}

		// ---- context hooks that survive other mods (Community Shaders, ReShade, ENB,
		// upscalers) overwriting the same vtable entries after us.
		std::string ModuleOf(void* a_addr)
		{
			HMODULE mod{};
			char    path[MAX_PATH]{};
			if (GetModuleHandleExA(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
					static_cast<LPCSTR>(a_addr), &mod) && GetModuleFileNameA(mod, path, MAX_PATH)) {
				return std::filesystem::path(path).filename().string();
			}
			return "unknown";
		}

		template <class F>
		void AddCtxHook(int a_index, F a_hook, F& a_orig, const char* a_name)
		{
			void* target = g_ctxVtbl[a_index];
			const auto c = MH_CreateHook(target, reinterpret_cast<void*>(a_hook), reinterpret_cast<void**>(&a_orig));
			const auto e = c == MH_OK ? MH_EnableHook(target) : c;
			log::info("hooking {} in {}: {}", a_name, ModuleOf(target), e == MH_OK ? "ok" : MH_StatusToString(e));
			g_ctxHooks.push_back({ a_index, reinterpret_cast<void*>(a_hook), reinterpret_cast<void**>(&a_orig), target, a_name });
		}

		void EnsureContextHooks() {}  // inline hooks survive vtable resets; nothing to do

		void InstallContextHooks(ID3D11DeviceContext* a_ctx)
		{
			static bool done = false;
			if (done || !a_ctx) return;
			done = true;
			g_ctxVtbl = *reinterpret_cast<void***>(a_ctx);
			// Inline hooks on the d3d11 functions themselves: other software resets the
			// context vtable every frame, which removed vtable hooks.
			AddCtxHook(kCtx_VSSetShader, &hk_VSSetShader, o_VSSetShader, "VSSetShader");
			AddCtxHook(kCtx_PSSetShader, &hk_PSSetShader, o_PSSetShader, "PSSetShader");
			AddCtxHook(kCtx_DrawIndexed, &hk_DrawIndexed, o_DrawIndexed, "DrawIndexed");
			AddCtxHook(kCtx_Draw, &hk_Draw, o_Draw, "Draw");
			AddCtxHook(kCtx_DrawIndexedInstanced, &hk_DrawIndexedInstanced, o_DrawIndexedInstanced, "DrawIndexedInstanced");
			AddCtxHook(kCtx_DrawInstanced, &hk_DrawInstanced, o_DrawInstanced, "DrawInstanced");
			log::info("context hooks installed (vtable {:p})", static_cast<void*>(g_ctxVtbl));
		}

		void Heartbeat()
		{
			const auto now = std::chrono::steady_clock::now();
			if (now - g_lastBeat < std::chrono::seconds(5)) return;
			const bool first = g_lastBeat.time_since_epoch().count() == 0;
			g_lastBeat = now;

			const auto& cfg = Config::Get();
			std::size_t recorded = 0, waterVSKnown = 0, waterPSKnown = 0;
			{
				std::lock_guard l(g_shaderMutex);
				recorded = g_shaders.size();
				for (auto h : cfg.waterVS) waterVSKnown += g_shaders.contains(h);
				for (auto h : cfg.waterPS) waterPSKnown += g_shaders.contains(h);
			}
			int readyVS = 0, readyPS = 0, readyTess = 0;
			render::ReplacementCounts(readyVS, readyPS, readyTess);
			Vec3 p{};
			const bool havePlayer = game::GetPlayerPosition(p);

			std::string planes;
			for (float h : render::DetectedWaterHeights()) planes += std::format("{}{:.0f}", planes.empty() ? "" : ",", h);
			log::info("water planes on screen (world z): [{}] | player water height used: {:.0f} | NPCs in water: {}", planes,
				havePlayer ? game::GetWaterHeight(p, cfg.waterZ) : 0.0f, game::ActorsInWater());
			log::info("{}", render::UnderwaterStatus());
			log::info("{}", watertype::Status());
			log::info("status: frames={} draws={} shader-binds={} | shaders seen={} (unique {}) | water shaders created by game: VS {}/{} PS {}/{} | "
					  "water binds={} water draws={} injected={} tessellated={} | replacements ready VS {} PS {} tess {} | inject={} | player {}",
				g_frames.load(), g_draws.exchange(0), g_shaderSets.exchange(0), g_shadersCreated.load(), recorded, waterVSKnown, cfg.waterVS.size(),
				waterPSKnown, cfg.waterPS.size(), g_waterBinds.exchange(0), g_waterDraws.exchange(0), g_injectedDraws.exchange(0), render::TakeTessDrawCount(), readyVS, readyPS, readyTess,
				g_injectOn.load(), havePlayer ? std::format("{:.0f} {:.0f} {:.0f}", p.x, p.y, p.z) : std::string("n/a"));

			if (first && recorded == 0) {
				log::warn("No shaders were seen being created. The plugin probably loaded after the game "
						  "created its shaders, so water can't be identified. Please send this log.");
			}
		}

		void OnFrame(IDXGISwapChain* a_sc)
		{
			if (!g_device) {
				// Prefer the device that created the water shaders. Swap chain GetDevice can
				// fail when something (frame generation / upscalers) wraps the swap chain.
				ID3D11Device* dev = g_waterDevice.load();
				static bool loggedWait = false;
				if (!dev) {
					ID3D11Device* scDev = nullptr;
					const HRESULT hr = a_sc->GetDevice(IID_PPV_ARGS(&scDev));
					if (SUCCEEDED(hr) && scDev) {
						dev = scDev;  // keeps the reference GetDevice added
					} else if (!loggedWait) {
						loggedWait = true;
						log::warn("swap chain GetDevice failed ({:08X}); waiting for the game to create its water shaders",
							static_cast<unsigned>(hr));
					}
				} else {
					dev->AddRef();
				}
				if (dev) {
					g_device = dev;
					g_device->GetImmediateContext(&g_immediate);
					InstallContextHooks(g_immediate);
					DXGI_SWAP_CHAIN_DESC d{};
					if (FAILED(a_sc->GetDesc(&d))) d = {};
					g_hwnd = d.OutputWindow;
					if (!g_hwnd) g_hwnd = FindWindowA("Fallout4", nullptr);
					if (!g_hwnd) g_hwnd = GetForegroundWindow();
					log::info("device acquired: {:p} ({}), immediate context {:p}, window {:p}",
						static_cast<void*>(g_device), g_waterDevice.load() == g_device ? "from water shader creation" : "from swap chain",
						static_cast<void*>(g_immediate), static_cast<void*>(g_hwnd));
					std::thread(TitleThread).detach();
					render::Init(g_device, g_immediate);
				}
			}

			// Frame boundary: close an active capture, arm a requested one.
			if (g_capture == Capture::Active) {
				FinishCapture();
				g_capture = Capture::Idle;
			} else if (g_capture == Capture::Requested) {
				g_capture = Capture::Active;
			}

			// Roll hunter lists.
			if (g_hunt.active) {
				g_hunt.lastFrame.swap(g_hunt.thisFrame);
				g_hunt.thisFrame.clear();
				g_hunt.thisFrameSet.clear();
				g_hunt.hiddenDrawsLast = g_hunt.hiddenDraws;
				g_hunt.hiddenDraws = 0;
				if (!g_hunt.selected && !g_hunt.lastFrame.empty()) g_hunt.selected = g_hunt.lastFrame.front();
			}

			EnsureContextHooks();
			game::QueueMainThreadUpdate();
			++g_frames;
			Heartbeat();
			HandleHotkeys();
			UpdateStatus();
		}

		HRESULT STDMETHODCALLTYPE hk_Present(IDXGISwapChain* a_sc, UINT a_sync, UINT a_flags)
		{
			if (!(a_flags & DXGI_PRESENT_TEST)) OnFrame(a_sc);
			return o_Present(a_sc, a_sync, a_flags);
		}

		HRESULT STDMETHODCALLTYPE hk_Present1(IDXGISwapChain1* a_sc, UINT a_sync, UINT a_flags, const DXGI_PRESENT_PARAMETERS* a_p)
		{
			if (!(a_flags & DXGI_PRESENT_TEST)) OnFrame(a_sc);
			return o_Present1(a_sc, a_sync, a_flags, a_p);
		}
	}

	bool Install()
	{
		if (const auto st = MH_Initialize(); st != MH_OK && st != MH_ERROR_ALREADY_INITIALIZED) {
			log::error("MinHook init failed: {}", MH_StatusToString(st));
		}
		WNDCLASSEXA wc{ sizeof(wc) };
		wc.lpfnWndProc = DefWindowProcA;
		wc.hInstance = GetModuleHandleA(nullptr);
		wc.lpszClassName = "WaterPhysicsDummy";
		RegisterClassExA(&wc);
		HWND hwnd = CreateWindowExA(0, wc.lpszClassName, "", WS_OVERLAPPEDWINDOW, 0, 0, 64, 64, nullptr, nullptr, wc.hInstance, nullptr);

		DXGI_SWAP_CHAIN_DESC sd{};
		sd.BufferCount = 1;
		sd.BufferDesc.Width = 64;
		sd.BufferDesc.Height = 64;
		sd.BufferDesc.Format = DXGI_FORMAT_R8G8B8A8_UNORM;
		sd.BufferUsage = DXGI_USAGE_RENDER_TARGET_OUTPUT;
		sd.OutputWindow = hwnd;
		sd.SampleDesc.Count = 1;
		sd.Windowed = TRUE;
		sd.SwapEffect = DXGI_SWAP_EFFECT_DISCARD;

		ComPtr<IDXGISwapChain>      sc;
		ComPtr<ID3D11Device>        dev;
		ComPtr<ID3D11DeviceContext> ctx;
		HRESULT                     hr = E_FAIL;
		for (auto type : { D3D_DRIVER_TYPE_HARDWARE, D3D_DRIVER_TYPE_WARP }) {
			hr = D3D11CreateDeviceAndSwapChain(nullptr, type, nullptr, 0, nullptr, 0, D3D11_SDK_VERSION, &sd, &sc, &dev, nullptr, &ctx);
			if (SUCCEEDED(hr)) break;
		}
		if (FAILED(hr)) {
			log::error("dummy device creation failed: {:08X}", static_cast<unsigned>(hr));
			DestroyWindow(hwnd);
			return false;
		}

		HookVtbl(dev.Get(), kDev_CreateVertexShader, &hk_CreateVS, o_CreateVS);
		HookVtbl(dev.Get(), kDev_CreatePixelShader, &hk_CreatePS, o_CreatePS);
		HookVtbl(dev.Get(), kDev_CreateInputLayout, &hk_CreateInputLayout, o_CreateInputLayout);
		// Context hooks are NOT installed on the dummy: d3d11 picks a different context
		// implementation depending on how a device is created, so the game's immediate
		// context can have a different vtable. They're installed on the game's real
		// context at the first Present (InstallContextHooks).
		HookVtbl(sc.Get(), kSC_Present, &hk_Present, o_Present);
		ComPtr<IDXGISwapChain1> sc1;
		if (SUCCEEDED(sc.As(&sc1))) HookVtbl(sc1.Get(), kSC1_Present1, &hk_Present1, o_Present1);

		log::info("D3D11 hooks installed (device/context/swapchain vtables)");
		sc.Reset();
		ctx.Reset();
		dev.Reset();
		DestroyWindow(hwnd);
		return true;
	}

	ID3D11Device*        Device() { return g_device; }
	ID3D11DeviceContext* Immediate() { return g_immediate; }

	void SetVSRaw(ID3D11DeviceContext* a_ctx, ID3D11VertexShader* a_vs) { o_VSSetShader(a_ctx, a_vs, nullptr, 0); }
	void SetPSRaw(ID3D11DeviceContext* a_ctx, ID3D11PixelShader* a_ps) { o_PSSetShader(a_ctx, a_ps, nullptr, 0); }
	void DrawInstancedRaw(ID3D11DeviceContext* a_ctx, UINT a_count, UINT a_inst) { if (o_DrawInstanced) o_DrawInstanced(a_ctx, a_count, a_inst, 0, 0); }

	bool GetBytecode(std::uint64_t a_hash, const void** a_data, std::size_t* a_size)
	{
		std::lock_guard l(g_shaderMutex);
		auto            it = g_shaders.find(a_hash);
		if (it == g_shaders.end()) return false;
		*a_data = it->second.bytecode.data();
		*a_size = it->second.bytecode.size();
		return true;
	}
}
