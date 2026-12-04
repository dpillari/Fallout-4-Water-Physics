-- WaterPhysics F4SE plugin. Builds against libxse/commonlibf4 (cloned into lib/commonlibf4
-- by the GitHub workflow, or by you: git clone --recurse-submodules
-- https://github.com/libxse/commonlibf4 lib/commonlibf4).
set_xmakever("3.0.0")

includes("lib/commonlibf4")

set_project("WaterPhysics")
set_version("0.1.0")
set_license("MIT")

set_languages("c++23")
set_warnings("allextra")
set_policy("package.requires_lock", true)

add_rules("mode.debug", "mode.releasedbg")

-- Inline function hooks for D3D11 draw calls (vtable entries get reset by other software each frame).
add_requires("minhook")

target("WaterPhysics")
    -- Rule from CommonLibF4: generates the F4SE version export / plugin info.
    add_rules("commonlibf4.plugin", {
        name = "WaterPhysics",
        author = "WaterPhysics",
        description = "Physics-driven interactive water"
    })

    add_files("src/core/*.cpp", "src/plugin/*.cpp")
    add_headerfiles("src/core/*.h", "src/plugin/*.h")
    add_includedirs("src")
    add_defines("NOMINMAX", "WIN32_LEAN_AND_MEAN")
    add_packages("minhook")
    add_syslinks("d3d11", "dxgi", "d3dcompiler", "dxguid", "user32")
