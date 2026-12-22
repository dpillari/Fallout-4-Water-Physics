// Config.h — settings from Data/F4SE/Plugins/WaterPhysics/WaterPhysics.ini
#pragma once

#include "../core/Buoyancy.h"
#include "../core/WaterSim.h"

#include <cstdint>
#include <set>
#include <string>

namespace wp
{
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
		float       tessSpacing{ 32.0f };    // target units per segment near the camera
		float       tessNear{ 2000.0f };     // full detail within this distance
		float       tessFar{ 8000.0f };      // no subdivision beyond this distance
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

		// [Look] sun glitter and light through the waves
		float glitterStrength{ 4.0f };
		float glitterSharpness{ 2500.0f };
		float subsurfaceStrength{ 1.2f };
		float subsurfaceColor[3]{ 0.10f, 0.55f, 0.45f };

		// [Splashes] bullets and explosions hitting water
		bool  splashesEnabled{ true };
		float bulletSplash{ 1.0f };
		float explosionSplash{ 1.0f };
		float explosionWaveHeight{ 70.0f };   // ring height for a grenade-sized blast (units)
		float explosionWaveSpeed{ 260.0f };   // units per second
		float explosionWavelength{ 300.0f };  // distance between crests (units)
		float explosionWaveFade{ 4.0f };      // seconds for the rings to fade to ~1/3
		bool  splashEffects{ true };          // game splash NIFs (spray, drops, columns) via WaterPhysics.esl
		float splashEffectScale{ 1.0f };
		bool  entrySplashes{ true };          // jumping / falling into the water
		bool  wadingSplashes{ true };         // walking, running and swimming
		bool  actorSplashes{ true };          // NPCs and creatures too
		int   splashMaxEffects{ 24 };         // at most this many splash effects at once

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
		float                   underwaterBrightness{ 0.35f };
		float                   underwaterColor[3]{ 0.04f, 0.15f, 0.20f };
		float                   underwaterGameFogBlend{ 0.1f };
		float                   underwaterCaustics{ 1.0f };
		float                   underwaterGodRays{ 1.0f };
		float                   underwaterDistortion{ 1.0f };
		bool                    underwaterBubbles{ false };
		float                   headHeight{ 115.0f };
		int                     underwaterDebug{ 0 };
		int                     underwaterCameraSource{ 0 };
		float                   underwaterDepthDarkness{ 850.0f };

		// [Look] depth colour
		float depthColorStrength{ 0.8f };
		float depthScale{ 150.0f };  // units of water for ~63% of the way to the deep tint
		float shallowTint[3]{ 0.90f, 1.08f, 0.98f };
		float deepTint[3]{ 0.30f, 0.55f, 0.70f };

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
