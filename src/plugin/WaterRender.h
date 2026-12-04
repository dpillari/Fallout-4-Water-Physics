// WaterRender.h — runs the sim each frame, uploads the heightfield, and binds it
// (plus optional replacement shaders) around the game's water draw calls.
#pragma once

#include "../core/WaterSim.h"

#include <d3d11.h>

#include <cstdint>
#include <cstddef>
#include <memory>
#include <vector>

namespace wp::render
{
	struct Restore
	{
		ID3D11ShaderResourceView* vsSRV{};
		ID3D11ShaderResourceView* psSRV{};
		ID3D11Buffer*             vsCB{};
		ID3D11Buffer*             psCB{};
		ID3D11VertexShader*       origVS{};
		ID3D11PixelShader*        origPS{};
		bool                      swappedVS{ false };
		bool                      swappedPS{ false };
	};

	void Init(ID3D11Device* a_device, ID3D11DeviceContext* a_ctx);
	void Frame(ID3D11DeviceContext* a_ctx);  // from Present: sim steps + texture upload

	bool BindForWaterDraw(ID3D11DeviceContext* a_ctx, std::uint64_t a_vs, std::uint64_t a_ps,
		ID3D11VertexShader* a_vsPtr, ID3D11PixelShader* a_psPtr, Restore& a_r);
	void AfterWaterDraw(ID3D11DeviceContext* a_ctx, Restore& a_r);

	void ReloadShaders();
	void ReplacementCounts(int& a_vs, int& a_ps);  // compiled & ready

	// Water surface height detected from the water draws on screen, nearest to a_pos.
	bool               WaterHeightNear(const Vec3& a_pos, float& a_out);
	std::vector<float> DetectedWaterHeights();

	// Thread-safe copy of the latest sim state, for gameplay (buoyancy) queries.
	std::shared_ptr<const WaterSim> Snapshot();
}
