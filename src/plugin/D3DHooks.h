// D3DHooks.h — D3D11 hook layer + in-game logging / shader hunting (replaces RenderDoc).
//
// How it hooks without any reverse-engineered addresses:
//   At plugin load we create a throwaway D3D11 device + swap chain on a hidden
//   window. Their vtables live in d3d11.dll / dxgi.dll and are shared with the
//   game's device, so patching them catches the game's calls too. Then:
//     device:  CreateVertexShader / CreatePixelShader / CreateInputLayout
//              -> hash every shader, keep its bytecode, tag it with the hash
//     context: VSSetShader / PSSetShader -> know which shaders each draw uses
//              Draw* -> frame logging, shader hunting, water injection
//     swap chain: Present / Present1 -> hotkeys, sim tick, frame boundaries
//
// Hotkeys (game window must be focused; use windowed/borderless to see the title bar):
//   F6        shader hunter on/off
//   F5        hunt pixel shaders <-> vertex shaders
//   F7 / F8   previous / next shader used last frame (hold Shift: jump 10)
//             the selected shader's draws are skipped, so whatever vanishes is drawn by it
//   F9        mark the selected shader as WATER (saved to WaterPhysics.ini)
//   F10       capture the next frame to captures/frame_*.log and dump its shaders
//   Ctrl+F10  set WaterZ to the player's current position (stand at the water line)
//   F11       water injection on/off (A/B compare)
//   F12       reload WaterPhysics.ini and recompile replacement shaders
#pragma once

#include <d3d11.h>

#include <cstdint>
#include <cstddef>

namespace wp::d3d
{
	bool Install();

	ID3D11Device*        Device();     // game's device, valid after the first Present
	ID3D11DeviceContext* Immediate();  // game's immediate context

	// Call the original (unhooked) setters, for binding replacement shaders.
	void SetVSRaw(ID3D11DeviceContext* a_ctx, ID3D11VertexShader* a_vs);
	void SetPSRaw(ID3D11DeviceContext* a_ctx, ID3D11PixelShader* a_ps);
	void DrawInstancedRaw(ID3D11DeviceContext* a_ctx, UINT a_count, UINT a_inst);

	// Bytecode of a shader seen by CreateVertexShader / CreatePixelShader.
	bool GetBytecode(std::uint64_t a_hash, const void** a_data, std::size_t* a_size);
}
