// WaterRender.h — runs the sim each frame, uploads the heightfield, and binds it
// (plus optional replacement shaders) around the game's water draw calls.
#pragma once

#include "../core/WaterSim.h"

#include <d3d11.h>

#include <cstdint>
#include <cstddef>
#include <memory>
#include <string>
#include <vector>

namespace wp::render
{
	struct Restore
	{
		ID3D11ShaderResourceView* vsSRV[4]{};  // our slots (fine, coarse, foam field, foam texture)
		ID3D11ShaderResourceView* psSRV[4]{};
		ID3D11SamplerState*       psSamp{};
		ID3D11Buffer*             vsCB{};
		ID3D11Buffer*             psCB{};
		ID3D11Buffer*             sunCB{};
		ID3D11Buffer*             cb12{};
		bool                      underwater{ false };
		ID3D11VertexShader*       origVS{};
		ID3D11PixelShader*        origPS{};
		bool                      swappedVS{ false };
		bool                      swappedPS{ false };

		// tessellated draws
		bool                      tess{ false };
		D3D11_PRIMITIVE_TOPOLOGY  topology{};
		ID3D11HullShader*         hs{};
		ID3D11DomainShader*       ds{};
		ID3D11Buffer*             hsCB[14]{};
		ID3D11Buffer*             dsCB[14]{};
		ID3D11ShaderResourceView* dsSRV[4]{};
		ID3D11GeometryShader*     gs{};
		ID3D11Buffer*             gsCB[14]{};
		ID3D11ShaderResourceView* gsSRV[4]{};
	};

	void Init(ID3D11Device* a_device, ID3D11DeviceContext* a_ctx);
	void Frame(ID3D11DeviceContext* a_ctx);  // from Present: sim steps + texture upload

	bool BindForWaterDraw(ID3D11DeviceContext* a_ctx, std::uint64_t a_vs, std::uint64_t a_ps,
		ID3D11VertexShader* a_vsPtr, ID3D11PixelShader* a_psPtr, Restore& a_r);
	void AfterWaterDraw(ID3D11DeviceContext* a_ctx, Restore& a_r);

	// Underwater: replaces the game's underwater blur/fog pass while the camera is under water.
	void        CaptureSceneCamera(ID3D11DeviceContext* a_ctx);  // from a scene draw (water / fog quad)
	bool        UnderwaterReady();  // shader compiled and the player's head is under a detected surface
	void        RequestUnderwaterSnapshot();
	bool        BindUnderwater(ID3D11DeviceContext* a_ctx, ID3D11PixelShader* a_psPtr, Restore& a_r);
	void        AfterUnderwater(ID3D11DeviceContext* a_ctx, Restore& a_r);
	std::string UnderwaterStatus();

	// Shader splashes. AddSplash: any thread. kind 0 bullet, 1 grenade, 2 mini nuke.
	void AddSplash(float a_x, float a_y, float a_waterZ, int a_kind, float a_height);
	void NoteWaterDraw(ID3D11DeviceContext* a_ctx);          // after an injected water draw
	void DrawSplashesIfPending(ID3D11DeviceContext* a_ctx);  // before any other draw

	void ReloadShaders();
	void ReplacementCounts(int& a_vs, int& a_ps, int& a_tess);  // compiled & ready
	std::uint64_t TakeTessDrawCount();  // tessellated water draws since last call

	// Water surface height detected from the water draws on screen, nearest to a_pos.
	bool               WaterHeightNear(const Vec3& a_pos, float& a_out);
	std::vector<float> DetectedWaterHeights();

	// Thread-safe copy of the latest sim state, for gameplay (buoyancy) queries.
	std::shared_ptr<const WaterSim> Snapshot();
}
