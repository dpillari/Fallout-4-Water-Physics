# WaterPhysics: interactive water for Fallout 4 (F4SE plugin, prototype)

Physics-driven ripples and wakes on Fallout 4 water, in the style of Evan Wallace's
WebGL Water. A heightfield simulation follows the player, moving bodies displace water
by volume, and the game's own water shaders are replaced with versions that read the
simulation, so the ripples bend reflections, refraction and specular highlights.

![wake test](docs/wake_test.png)
*The core sim (tested): a body moving left to right leaves a V-shaped wake.*

Target: **Fallout 4 Next-Gen / Anniversary** (shaders generated from that version's
`Fallout4 - Shaders.ba2`).

## Getting the mod without building anything

GitHub builds it for you:

1. Create a free GitHub account and a new empty repository.
2. Upload the contents of this folder, including the hidden `.github` folder. On the
   repo page: **Add file → Upload files**, then drag the folder contents in.
3. Open the **Actions** tab. The *Build WaterPhysics* workflow runs automatically.
   When it's green, open the run and download **WaterPhysics-mod** at the bottom.
4. Install that zip with your mod manager. It contains `Data/F4SE/Plugins/...`.
   Builds of `main` are also published under **Releases → latest** as `WaterPhysics.zip`.

Requires F4SE and Address Library for F4SE Plugins.

If a step fails, the log shows why. The first build will probably need fixes (see Status).

## In game

There's nothing to set up. The water shaders are already identified and pre-filled in
`WaterPhysics.ini`, and the replacements compile in the background during the first
few seconds (water looks vanilla until they're ready).

- **F11** turns the effect on/off for comparison.
- **Ctrl+F10**: stand exactly at a water line and press it. This sets the water height
  used for your wake, until the engine water-height lookup is wired up (RE-TODO below).

Logs: `Data/F4SE/Plugins/WaterPhysics/WaterPhysics.log`. If shaders fail to compile in
game, the errors are listed there and those variants stay vanilla.

### Debug tools (replace RenderDoc)

| Key | Action |
|---|---|
| F6 | Shader hunter on/off (title bar shows status; use windowed/borderless) |
| F5 | Hunt pixel ↔ vertex shaders |
| F7 / F8 | Previous / next shader used last frame (Shift = ×10); its draws are hidden |
| F9 | Mark the selected shader as water (saved to the INI) |
| F10 | Capture a frame: full draw log + shader dumps (water draws include constant buffer contents) |
| F12 | Reload the INI and recompile shaders |

## How it works

| Piece | What it does |
|---|---|
| `src/core` | Water heightfield sim (Evan Wallace's scheme plus damping, an edge sponge, smoothing and restoring force), volume displacement, buoyancy maths |
| `src/plugin/D3DHooks` | Hooks D3D11 through a throwaway device's vtables (no engine addresses), hashes shaders, logging/hunting, finds water draws by hash |
| `src/plugin/WaterTypes` | Reads the game's water type at the player (water they're in, their cell's water, or the worldspace sea), classifies it once (indoors, sea level, harmful, murky, surface speed, wave energy, depth; INI overrides win) and blends the swell and roughness toward that class's preset, scaled and turned by the weather's wind |
| `src/plugin/WaterRender` | Runs the sim at 60 Hz, uploads a 256×256 height texture (`t64`) and constant buffer (`b13`), swaps in the replacement water shaders per draw |
| `Shaders/replace/*.hlsl` | **Generated** from the game's own water shaders, see below |
| `tools/` | Python tools that generated them; rerun for another game version |

### The generated water shaders

`tools/ba2.py` extracts `Shaders011.fxp`, and `tools/gen_water.py` finds the water shader
group, disassembles each shader, translates it instruction-for-instruction into HLSL,
and inserts the physics at two points:

- **Vertex shaders (16 unique, all covered):** after the object position is loaded, the
  vertex is lifted by the sim height at its world position. World position =
  camera-relative world (`cb2[0..2]` × position) + camera position (`cb12[35]`).
  The vanilla water mesh is coarse, so this mostly matters for dense placeable-water meshes.
- **Pixel shaders (30 of 38 unique covered):** right after the final water normal is
  normalised (the blend of the three scrolling normal maps plus the vanilla displacement
  texture), the normal is perturbed by the sim gradient. Fresnel, reflection, refraction
  distortion and specular all use it afterwards.
  The 8 uncovered shaders either have no normal maps (depth/mask passes) or use a
  different lighting path; they stay vanilla.

`docs/water_shaders/` has the original disassembly of every water shader and a CSV
mapping each one to its hash and hook point.

## Status

| Part | State |
|---|---|
| Core sim, displacement, buoyancy maths | Built and tested here (`tests/`) |
| Shader extraction, disassembly, HLSL generation | Done. Output reviewed by hand against the disassembly; compiled by the workflow with Microsoft's fxc |
| D3D hooks, logging, rendering | Written, compiled only by the workflow (no Windows compiler in my environment) |
| Player wake | Works once built (uses the player position, `RE-VERIFY` below) |
| NPC wakes, real water height, Havok buoyancy | `RE-TODO` stubs in `src/plugin/GameGlue.cpp` |

Engine-specific items in `src/plugin/GameGlue.cpp`:
- `RE-VERIFY`: `PlayerCharacter::data.location` (player position).
- `RE-TODO`: a main-thread update hook (needed for NPC wakes and buoyancy), the per-position
  water height, and Havok impulses (the forces are already computed by `ComputeBuoyancy`).

## Tuning (`WaterPhysics.ini`)

- `NormalStrength`: how visible ripples are in lighting/reflections (default 3).
- `Damping`: lower values make ripples die faster.
- `DisplacementScale`: wake strength.
- `HeightScale`: vertex lift amount (and the input to normals).
- `[WaterTypes]`: the waves are picked per kind of water (Calm, Pond, Swamp, River, Lake, Ocean)
  from the game's water type at the player, scaled by the weather's wind strength and travelling
  in its direction. Each new water type and the class it got is written to the log; correct any
  with `Overrides=Plugin:FormID=Class`. `AutoDetect=0` uses the fixed `[Swell]` values instead.
- Foam (`[Look]` `FoamStrength`, `FoamScale`, `FoamLifetime`, `FoamTurbulence`, `FoamImpacts`,
  `ShoreFoam`; amount per kind of water in `[WaterTypes]`): foam left behind breaking swell
  crests, lingering foam from wakes, craters, landings and explosion rings (simulated, dies away
  unevenly over `FoamLifetime`), river streaks, and a moving strip where water meets shores and
  objects. The amount of foam erodes a foam texture (`Foam.bin`, made by
  `tools/make_foam_texture.py`), so foam goes from solid white to lace to veins to specks as it
  dies. Lingering foam, uneven decay, the fresh/old texture mix and the contact strip follow the
  approach of emilje/godot-water-shader (MIT).
- `SurfaceMoveLimit` (`[WaterTypes]`, default 0): waves are lighting only by default. Moving the
  surface makes the game's overlapping water meshes disagree (box outlines, flat holes).
  `WaveGroups` and `CrestWarp` make the swell come in sets with bent crests.
- `PhysicalSunAndFresnel` (`[Look]`): physically based reflections (about 2% looking straight down,
  a mirror at grazing angles) and a microfacet sun highlight whose softness follows the waves.
  Tune with `ReflectionStrength`, `SunHighlight` and `SurfaceRoughness`; 0 = the game's own.

## Building locally (optional)

```
git clone --recurse-submodules https://github.com/libxse/commonlibf4 lib/commonlibf4
xmake build
```
Core tests on any OS: `cmake -S tests -B build-tests && cmake --build build-tests`.

### Objects in water
Loose physics objects (junk, weapons, armor, chems, books, ammo, barrels and other movable
clutter) within `ObjectMaxDistance` make ring waves when they fall into water: heavier and
faster objects make bigger rings (`[Splashes] ObjectSplashes`). Objects floating in the water
send out soft ripples now and then and leave a wake when they drift (`FloatingRipples`).
Weight comes from the item's own weight where it has one, otherwise from its size.

