// Config.h — settings from Data/F4SE/Plugins/WaterPhysics/WaterPhysics.ini
#pragma once

#include "../core/Buoyancy.h"
#include "../core/WaterSim.h"

#include <cstdint>
#include <array>
#include <set>
#include <string>
#include <vector>

namespace wp
{
	// Kinds of water, picked from the game's water type at the player (WaterTypes.cpp).
	enum class WaterClass
	{
		Calm,   // indoor pools, still water
		Pond,
		Swamp,
		River,
		Lake,
		Ocean,
		Count
	};

	// The waves for one kind of water (before the wind scales them).
	struct WaterLook
	{
		float height{ 18.0f };     // swell amplitude (units)
		float shortest{ 150.0f };  // shortest wavelength (units)
		float longest{ 1400.0f };  // longest wavelength (units)
		float speed{ 1.0f };
		float sharpness{ 2.5f };   // crest sharpness (1 = sine)
		float roughness{ 0.06f };  // surface roughness (sun highlight / Fresnel)
		float angle{ 0.6f };       // direction the waves travel (radians)
		float foam{ 0.0f };        // white water: 0 none .. 1 very foamy
		float streak{ 0.0f };      // foam streaks along the current (rivers): 0..1
	};

	struct WaterTypeOverride
	{
		std::string   file;   // plugin the water type comes from
		std::uint32_t local;  // form ID inside that plugin
		WaterClass    cls;
	};

	struct Config
	{
		// [Simulation]
		SimSettings sim;
		float       stepsPerSecond{ 60.0f };
		float       waterZ{ 0.0f };          // flat plane height used until engine water height is hooked
		float       playerRadius{ 30.0f };

		// [CoarseWaves] wakes and waves that move the geometry
		bool        coarseEnabled{ true };
		SimSettings coarse = [] {
			SimSettings c;
			c.gridSize = 256;
			c.cellSize = 24.0f;
			c.stiffness = 0.045f;
			c.damping = 0.998f;
			c.displacementScale = 3.2f;
			c.displacementSoftness = 1.2f;
			c.smoothing = 0.04f;
			c.spongeWidth = 10;
			c.maxHeight = 120.0f;
			return c;
		}();

		float       splashStrength{ 0.05f };  // impulse per unit of vertical speed when crossing the surface

		// [Tessellation]
		bool        tessEnabled{ true };
		float       tessSpacing{ 24.0f };    // target units per segment near the camera
		float       tessNear{ 2500.0f };     // full detail within this distance
		float       tessFar{ 9000.0f };      // no subdivision beyond this distance
		float       tessMaxFactor{ 64.0f };
		std::string tessTopology{ "triangle_cw" };  // flip to triangle_ccw if tessellated water vanishes
		int         gsSubdiv{ 4 };           // geometry-shader split of each tessellated triangle (1 = off, max 4)
		float       fineGeometryScale{ 0.15f };  // how much the fine ripple layer moves the geometry
		float       refractionStrength{ 0.03f };  // extra refraction distortion from the waves (screen fraction per unit slope)

		// [Swell] ambient wind waves everywhere (peaks and valleys)
		float swellHeight{ 18.0f };          // units (~26 cm); 0 = off
		float swellMinWavelength{ 150.0f };  // units (~2 m)
		float swellMaxWavelength{ 1400.0f }; // units (~20 m)
		float windAngle{ 35.0f };            // degrees
		float swellSpeed{ 1.0f };
		float swellSharpness{ 2.5f };        // 1 = sine, higher = sharper crests, wider troughs
		float swellSpread{ 60.0f };          // degrees of direction spread

		// [WaterTypes] waves picked per kind of water, scaled and turned by the weather's wind
		bool  waterTypeAuto{ true };
		float waterTypeWindEffect{ 1.0f };   // 0 = ignore the weather's wind strength
		float surfaceMoveLimit{ 0.0f };      // how far waves may move the water surface itself (units); 0 = lighting only (no seams/holes)
		bool  followWind{ true };            // waves travel with the weather's wind direction
		float windDirectionOffset{ 0.0f };   // degrees added to the game's wind direction
		std::array<WaterLook, 6> waterClassLooks{ {
			{ 2.0f, 60.0f, 250.0f, 0.5f, 1.2f, 0.03f, 0.6f, 0.0f, 0.0f },     // Calm
			{ 4.0f, 80.0f, 450.0f, 0.6f, 1.4f, 0.04f, 0.6f, 0.0f, 0.0f },     // Pond
			{ 1.5f, 60.0f, 300.0f, 0.4f, 1.1f, 0.05f, 0.6f, 0.0f, 0.0f },     // Swamp
			{ 7.0f, 80.0f, 550.0f, 1.3f, 1.6f, 0.06f, 0.6f, 0.45f, 1.0f },    // River
			{ 12.0f, 120.0f, 1000.0f, 0.8f, 1.8f, 0.05f, 0.6f, 0.12f, 0.0f }, // Lake
			{ 80.0f, 300.0f, 4500.0f, 0.9f, 2.3f, 0.09f, 0.6f, 0.9f, 0.0f },  // Ocean
		} };
		std::vector<WaterTypeOverride> waterTypeOverrides;

		// [Look] sun glitter and light through the waves
		float glitterStrength{ 4.0f };
		float glitterSharpness{ 2500.0f };
		bool  physicalSun{ true };          // physical Fresnel + sun highlight (replaces the game's and the glitter)
		float reflectionStrength{ 1.0f };   // 1 = physically correct reflections
		float sunHighlight{ 0.5f };         // brightness of the sun's reflection
		float surfaceRoughness{ 0.06f };    // 0.02 glassy calm water ... 0.15 choppy
		float foamStrength{ 0.6f };         // multiplies every kind of water's foam
		float foamScale{ 300.0f };          // world size of one tile of the foam texture (units)
		float foamLifetime{ 3.0f };         // seconds for lingering foam to halve
		float foamTurbulence{ 1.0f };       // foam from churning water (wakes, craters, landings)
		float foamImpacts{ 1.0f };          // foam dropped by explosions and bodies landing
		float shoreFoam{ 1.0f };            // strip of foam where water meets shores, rocks, legs (0 = off)
		float shoreFoamWidth{ 10.0f };      // water depth the shore strip reaches (units)
		float waveGroups{ 0.6f };           // swell comes in sets: some areas calmer, some bigger (0 = uniform)
		float waveGroupSize{ 3000.0f };     // size of those areas (units)
		float wakeMoveLimit{ 48.0f };       // how far wakes, landing rings and explosion waves move the surface (units; 0 = lighting only)
		float crestWarp{ 90.0f };           // bends wave crests so they are not ruler-straight (units, 0 = off)
		float foamAmount{ 0.15f };          // foam when [WaterTypes] AutoDetect=0
		float subsurfaceStrength{ 1.2f };
		float subsurfaceColor[3]{ 0.22f, 0.42f, 0.22f };

		// [Splashes] bullets and explosions hitting water
		bool  splashesEnabled{ true };
		float bulletSplash{ 1.0f };
		float explosionSplash{ 1.0f };
		float explosionWaveHeight{ 70.0f };   // ring height for a grenade-sized blast (units)
		float explosionWaveSpeed{ 260.0f };   // units per second
		float explosionWavelength{ 300.0f };  // distance between crests (units)
		float explosionWaveFade{ 4.0f };      // seconds for the rings to fade to ~1/3

		// [Caustics] light patterns on the bottom of shallow water
		float causticStrength{ 0.8f };
		float causticScale{ 30.0f };        // size of the light cells (units)
		float causticFadeDepth{ 250.0f };   // deeper water shows fainter caustics
		float causticMaxDistance{ 4000.0f };

		// [Underwater] replaces the game's underwater blur + brown fog
		bool                    underwaterEnabled{ true };
		std::uint64_t           underwaterBlendPS{ 0x52CBC283F577F6AAull };   // vanilla underwater blur/fog pass
		std::set<std::uint64_t>          underwaterHidePS{ 0x92FB3EECFE91E4B8ull };  // game's underwater fog quad
		float                   underwaterClarity{ 650.0f };   // units until distant things mostly fade
		float                   underwaterBrightness{ 0.30f };
		float                   underwaterColor[3]{ 0.10f, 0.14f, 0.08f };
		float                   underwaterGameFogBlend{ 0.25f };
		float                   underwaterCaustics{ 1.0f };
		float                   underwaterGodRays{ 1.0f };
		float                   underwaterDistortion{ 1.0f };
		bool                    underwaterBubbles{ false };
		float                   cameraBubbles{ 1.0f };   // bubbles streaming up the lens under water (0 = off)
		float                   entryWaves{ 1.0f };      // ring waves when bodies land in water (0 = off)
		float                   objectSplashes{ 1.0f };  // loose objects falling into water: rings by weight and speed (0 = off)
		float                   floatingRipples{ 1.0f }; // ripples around objects floating in water (0 = off)
		float                   objectMaxDistance{ 2500.0f };
		bool                    shaderSplashes{ true };   // GPU-drawn splashes for bullets and explosions
		float                   splashMist{ 1.0f };       // mist cloud after big splashes (0 = none)
		float                   splashBrightness{ 1.0f };
		float                   bulletSplashHeight{ 40.0f };
		float                   grenadeSplashHeight{ 450.0f };
		float                   nukeSplashHeight{ 1000.0f };
		float                   headHeight{ 115.0f };
		int                     underwaterDebug{ 0 };
		int                     underwaterCameraSource{ 0 };
		float                   underwaterDepthDarkness{ 850.0f };

		// [Look] depth colour
		float depthColorStrength{ 0.6f };
		float depthScale{ 150.0f };  // units of water for ~63% of the way to the deep tint
		float shallowTint[3]{ 0.96f, 0.98f, 0.86f };
		float deepTint[3]{ 0.30f, 0.38f, 0.28f };

		// [Actors] NPCs and creatures pushing the water
		bool  actorsEnabled{ true };
		float actorMaxDistance{ 4000.0f };   // only actors this close to the player
		float actorMinRadius{ 15.0f };
		float actorMaxRadius{ 150.0f };
		float bodyReferenceRadius{ 45.0f };  // bodies wider than this displace less per unit volume

		// [Rendering]
		bool  injectEnabled{ true };
		int   srvSlot{ 64 };                 // texture slot (t#) the heightfield is bound to
		int   cbSlot{ 11 };                  // constant buffer slot (b#), <= 13; b11 is free in vanilla and Community Shaders water
		float heightScale{ 1.0f };
		float normalStrength{ 3.0f };
		std::set<std::uint64_t> waterVS;     // shader hashes that draw water (found with the hunter)
		std::set<std::uint64_t> waterPS;

		// [Logging]
		bool dumpAllShadersOnCreate{ false };
		bool dumpConstantBuffersForWater{ true };
		int  maxDrawsPerCapture{ 20000 };

		// [Buoyancy]
		BuoyancySettings buoyancy;
		bool             buoyancyEnabled{ false };  // needs GameGlue Havok code filled in

		static Config& Get()
		{
			static Config c;
			return c;
		}

		void Load();
		void AppendWaterShader(char a_type, std::uint64_t a_hash);  // writes back to the INI
	};

	std::string HashStr(std::uint64_t a_hash);
	std::uint64_t ParseHash(const std::string& a_str);
}
