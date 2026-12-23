#include "Config.h"
#include "Log.h"

#include <Windows.h>

#include <algorithm>
#include <cctype>
#include <format>
#include <sstream>

namespace wp
{
	namespace
	{
		std::string IniPath()
		{
			return std::filesystem::absolute(log::BaseDir() / "WaterPhysics.ini").string();
		}

		std::string ReadStr(const char* a_sec, const char* a_key, const char* a_def)
		{
			char buf[4096]{};
			GetPrivateProfileStringA(a_sec, a_key, a_def, buf, sizeof(buf), IniPath().c_str());
			std::string s = buf;
			if (const auto c = s.find(';'); c != std::string::npos) s.resize(c);  // inline comments
			while (!s.empty() && isspace(static_cast<unsigned char>(s.back()))) s.pop_back();
			return s;
		}
		float ReadF(const char* a_sec, const char* a_key, float a_def)
		{
			const auto s = ReadStr(a_sec, a_key, "");
			if (s.empty()) return a_def;
			try { return std::stof(s); } catch (...) { return a_def; }
		}
		int ReadI(const char* a_sec, const char* a_key, int a_def)
		{
			const auto s = ReadStr(a_sec, a_key, "");
			if (s.empty()) return a_def;
			try { return std::stoi(s); } catch (...) { return a_def; }
		}
		bool ReadB(const char* a_sec, const char* a_key, bool a_def) { return ReadI(a_sec, a_key, a_def ? 1 : 0) != 0; }

		std::set<std::uint64_t> ReadHashList(const char* a_sec, const char* a_key)
		{
			std::set<std::uint64_t> out;
			std::stringstream ss(ReadStr(a_sec, a_key, ""));
			std::string tok;
			while (std::getline(ss, tok, ',')) {
				if (const auto h = ParseHash(tok)) out.insert(h);
			}
			return out;
		}
	}

	std::string HashStr(std::uint64_t a_hash) { return std::format("{:016X}", a_hash); }

	std::uint64_t ParseHash(const std::string& a_str)
	{
		std::string s;
		for (char c : a_str)
			if (!isspace(static_cast<unsigned char>(c))) s += c;
		if (s.starts_with("0x") || s.starts_with("0X")) s = s.substr(2);
		if (s.empty()) return 0;
		try { return std::stoull(s, nullptr, 16); } catch (...) { return 0; }
	}

	void Config::Load()
	{
		if (!std::filesystem::exists(IniPath())) {
			log::warn("INI not found at {} - using defaults (no water shaders known!)", IniPath());
		} else {
			log::info("INI: {}", IniPath());
		}
		sim.gridSize = ReadI("Simulation", "GridSize", sim.gridSize);
		sim.cellSize = ReadF("Simulation", "CellSize", sim.cellSize);
		sim.damping = ReadF("Simulation", "Damping", sim.damping);
		sim.stiffness = ReadF("Simulation", "Stiffness", sim.stiffness);
		sim.smoothing = ReadF("Simulation", "Smoothing", sim.smoothing);
		sim.restore = ReadF("Simulation", "Restore", sim.restore);
		sim.displacementScale = ReadF("Simulation", "DisplacementScale", sim.displacementScale);
		sim.maxHeight = ReadF("Simulation", "MaxHeight", sim.maxHeight);
		stepsPerSecond = ReadF("Simulation", "StepsPerSecond", stepsPerSecond);
		waterZ = ReadF("Simulation", "WaterZ", waterZ);
		playerRadius = ReadF("Simulation", "PlayerRadius", playerRadius);

		coarseEnabled = ReadB("CoarseWaves", "Enabled", coarseEnabled);
		coarse.gridSize = ReadI("CoarseWaves", "GridSize", coarse.gridSize);
		coarse.cellSize = ReadF("CoarseWaves", "CellSize", coarse.cellSize);
		coarse.stiffness = ReadF("CoarseWaves", "Stiffness", coarse.stiffness);
		coarse.damping = ReadF("CoarseWaves", "Damping", coarse.damping);
		coarse.displacementScale = ReadF("CoarseWaves", "DisplacementScale", coarse.displacementScale);
		coarse.maxHeight = ReadF("CoarseWaves", "MaxHeight", coarse.maxHeight);
		coarse.smoothing = ReadF("CoarseWaves", "Smoothing", coarse.smoothing);
		coarse.displacementSoftness = ReadF("CoarseWaves", "Softness", coarse.displacementSoftness);
		sim.displacementSoftness = ReadF("Simulation", "Softness", 0.7f);
		splashStrength = ReadF("CoarseWaves", "SplashStrength", splashStrength);

		tessEnabled = ReadB("Tessellation", "Enabled", tessEnabled);
		tessSpacing = ReadF("Tessellation", "Spacing", tessSpacing);
		tessNear = ReadF("Tessellation", "Near", tessNear);
		tessFar = ReadF("Tessellation", "Far", tessFar);
		tessMaxFactor = ReadF("Tessellation", "MaxFactor", tessMaxFactor);
		tessTopology = ReadStr("Tessellation", "Topology", tessTopology.c_str());
		if (tessTopology != "triangle_cw" && tessTopology != "triangle_ccw") tessTopology = "triangle_cw";
		gsSubdiv = std::clamp(ReadI("Tessellation", "GeometrySubdivision", gsSubdiv), 1, 4);
		fineGeometryScale = ReadF("Rendering", "FineGeometryScale", fineGeometryScale);
		refractionStrength = ReadF("Rendering", "RefractionStrength", refractionStrength);

		swellHeight = ReadF("Swell", "Height", swellHeight);
		swellMinWavelength = ReadF("Swell", "ShortestWavelength", swellMinWavelength);
		swellMaxWavelength = ReadF("Swell", "LongestWavelength", swellMaxWavelength);
		windAngle = ReadF("Swell", "WindAngle", windAngle);
		swellSpeed = ReadF("Swell", "Speed", swellSpeed);
		swellSharpness = ReadF("Swell", "CrestSharpness", swellSharpness);
		swellSpread = ReadF("Swell", "DirectionSpread", swellSpread);

		waterTypeAuto = ReadB("WaterTypes", "AutoDetect", waterTypeAuto);
		waterTypeWindEffect = ReadF("WaterTypes", "WindEffect", waterTypeWindEffect);
		surfaceMoveLimit = ReadF("WaterTypes", "SurfaceMoveLimit", surfaceMoveLimit);
		followWind = ReadB("WaterTypes", "FollowWind", followWind);
		windDirectionOffset = ReadF("WaterTypes", "WindDirectionOffset", windDirectionOffset);
		{
			static const char* kNames[6]{ "Calm", "Pond", "Swamp", "River", "Lake", "Ocean" };
			for (int c = 0; c < 6; ++c) {
				std::stringstream ss(ReadStr("WaterTypes", kNames[c], ""));
				std::string       tok;
				float*            f[8]{ &waterClassLooks[c].height, &waterClassLooks[c].shortest, &waterClassLooks[c].longest,
                    &waterClassLooks[c].speed, &waterClassLooks[c].sharpness, &waterClassLooks[c].roughness,
                    &waterClassLooks[c].foam, &waterClassLooks[c].streak };
				for (int i = 0; i < 8 && std::getline(ss, tok, ','); ++i) {
					try { *f[i] = std::stof(tok); } catch (...) {}
				}
			}
			// Overrides=Fallout4.esm:0C8633=Lake, MyMod.esp:000801=Ocean
			waterTypeOverrides.clear();
			std::stringstream ss(ReadStr("WaterTypes", "Overrides", ""));
			std::string       tok;
			while (std::getline(ss, tok, ',')) {
				const auto c1 = tok.find(':'), eq = tok.find('=');
				if (c1 == std::string::npos || eq == std::string::npos || eq < c1) continue;
				auto trim = [](std::string a_s) {
					while (!a_s.empty() && isspace(static_cast<unsigned char>(a_s.front()))) a_s.erase(a_s.begin());
					while (!a_s.empty() && isspace(static_cast<unsigned char>(a_s.back()))) a_s.pop_back();
					return a_s;
				};
				WaterTypeOverride ov;
				ov.file = trim(tok.substr(0, c1));
				try { ov.local = static_cast<std::uint32_t>(std::stoul(trim(tok.substr(c1 + 1, eq - c1 - 1)), nullptr, 16)); } catch (...) { continue; }
				const auto cls = trim(tok.substr(eq + 1));
				int found = -1;
				for (int c = 0; c < 6; ++c)
					if (_stricmp(cls.c_str(), kNames[c]) == 0) found = c;
				if (found < 0) continue;
				ov.cls = static_cast<WaterClass>(found);
				waterTypeOverrides.push_back(ov);
			}
		}

		glitterStrength = ReadF("Look", "GlitterStrength", glitterStrength);
		glitterSharpness = ReadF("Look", "GlitterSharpness", glitterSharpness);
		physicalSun = ReadB("Look", "PhysicalSunAndFresnel", physicalSun);
		reflectionStrength = ReadF("Look", "ReflectionStrength", reflectionStrength);
		sunHighlight = ReadF("Look", "SunHighlight", sunHighlight);
		surfaceRoughness = ReadF("Look", "SurfaceRoughness", surfaceRoughness);
		foamStrength = ReadF("Look", "FoamStrength", foamStrength);
		foamScale = ReadF("Look", "FoamScale", foamScale);
		foamLifetime = ReadF("Look", "FoamLifetime", foamLifetime);
		foamTurbulence = ReadF("Look", "FoamTurbulence", foamTurbulence);
		foamImpacts = ReadF("Look", "FoamImpacts", foamImpacts);
		shoreFoam = ReadF("Look", "ShoreFoam", shoreFoam);
		shoreFoamWidth = ReadF("Look", "ShoreFoamWidth", shoreFoamWidth);
		waveGroups = ReadF("WaterTypes", "WaveGroups", waveGroups);
		waveGroupSize = ReadF("WaterTypes", "WaveGroupSize", waveGroupSize);
		crestWarp = ReadF("WaterTypes", "CrestWarp", crestWarp);
		wakeMoveLimit = ReadF("WaterTypes", "WakeMoveLimit", wakeMoveLimit);
		foamAmount = ReadF("Look", "FoamAmount", foamAmount);
		subsurfaceStrength = ReadF("Look", "SubsurfaceStrength", subsurfaceStrength);
		{
			std::stringstream ss(ReadStr("Look", "SubsurfaceColor", ""));
			std::string tok;
			for (int i = 0; i < 3 && std::getline(ss, tok, ','); ++i) {
				try { subsurfaceColor[i] = std::stof(tok); } catch (...) {}
			}
		}

		splashesEnabled = ReadB("Splashes", "Enabled", splashesEnabled);
		bulletSplash = ReadF("Splashes", "BulletStrength", bulletSplash);
		explosionSplash = ReadF("Splashes", "ExplosionStrength", explosionSplash);
		explosionWaveHeight = ReadF("Splashes", "ExplosionWaveHeight", explosionWaveHeight);
		explosionWaveSpeed = ReadF("Splashes", "ExplosionWaveSpeed", explosionWaveSpeed);
		explosionWavelength = ReadF("Splashes", "ExplosionWavelength", explosionWavelength);
		explosionWaveFade = ReadF("Splashes", "ExplosionWaveFade", explosionWaveFade);
		causticStrength = ReadB("Caustics", "Enabled", true) ? ReadF("Caustics", "Strength", causticStrength) : 0.0f;
		causticScale = ReadF("Caustics", "Scale", causticScale);
		causticFadeDepth = ReadF("Caustics", "FadeDepth", causticFadeDepth);
		causticMaxDistance = ReadF("Caustics", "MaxDistance", causticMaxDistance);
		depthColorStrength = ReadF("Look", "DepthColorStrength", depthColorStrength);
		depthScale = ReadF("Look", "DepthScale", depthScale);
		auto readRGB = [&](const char* a_key, float (&a_out)[3], const char* a_sec = "Look") {
			std::stringstream ss(ReadStr(a_sec, a_key, ""));
			std::string tok;
			for (int i = 0; i < 3 && std::getline(ss, tok, ','); ++i) {
				try { a_out[i] = std::stof(tok); } catch (...) {}
			}
		};
		readRGB("ShallowTint", shallowTint);
		readRGB("DeepTint", deepTint);

		underwaterEnabled = ReadB("Underwater", "Enabled", underwaterEnabled);
		if (const auto h = ParseHash(ReadStr("Underwater", "UnderwaterPassShader", ""))) underwaterBlendPS = h;
		if (ReadStr("Underwater", "HideShaders", "?") != "?") underwaterHidePS = ReadHashList("Underwater", "HideShaders");  // empty = hide nothing
		underwaterClarity = ReadF("Underwater", "Clarity", underwaterClarity);
		underwaterBrightness = ReadF("Underwater", "Brightness", underwaterBrightness);
		readRGB("Color", underwaterColor, "Underwater");
		underwaterGameFogBlend = ReadF("Underwater", "GameColorBlend", underwaterGameFogBlend);
		underwaterCaustics = ReadF("Underwater", "Caustics", underwaterCaustics);
		underwaterGodRays = ReadF("Underwater", "GodRays", underwaterGodRays);
		underwaterDistortion = ReadF("Underwater", "Distortion", underwaterDistortion);
		underwaterBubbles = ReadB("Underwater", "Bubbles", underwaterBubbles);
		cameraBubbles = ReadF("Underwater", "CameraBubbles", cameraBubbles);
		entryWaves = ReadF("Splashes", "EntryWaves", entryWaves);
		objectSplashes = ReadF("Splashes", "ObjectSplashes", objectSplashes);
		floatingRipples = ReadF("Splashes", "FloatingRipples", floatingRipples);
		objectMaxDistance = ReadF("Splashes", "ObjectMaxDistance", objectMaxDistance);
		shaderSplashes = ReadB("Splashes", "ShaderSplashes", shaderSplashes);
		splashMist = ReadF("Splashes", "SplashMist", splashMist);
		splashBrightness = ReadF("Splashes", "SplashBrightness", splashBrightness);
		bulletSplashHeight = ReadF("Splashes", "BulletSplashHeight", bulletSplashHeight);
		grenadeSplashHeight = ReadF("Splashes", "GrenadeSplashHeight", grenadeSplashHeight);
		nukeSplashHeight = ReadF("Splashes", "NukeSplashHeight", nukeSplashHeight);
		headHeight = ReadF("Underwater", "HeadHeight", headHeight);
		underwaterDebug = ReadI("Underwater", "Debug", underwaterDebug);
		underwaterCameraSource = ReadI("Underwater", "CameraSource", underwaterCameraSource);
		underwaterDepthDarkness = ReadF("Underwater", "DepthDarkness", underwaterDepthDarkness);

		actorsEnabled = ReadB("Actors", "Enabled", actorsEnabled);
		actorMaxDistance = ReadF("Actors", "MaxDistance", actorMaxDistance);
		actorMinRadius = ReadF("Actors", "MinRadius", actorMinRadius);
		actorMaxRadius = ReadF("Actors", "MaxRadius", actorMaxRadius);
		bodyReferenceRadius = ReadF("Actors", "BodyReferenceRadius", bodyReferenceRadius);

		injectEnabled = ReadB("Rendering", "Inject", injectEnabled);
		srvSlot = ReadI("Rendering", "HeightTextureSlot", srvSlot);
		cbSlot = ReadI("Rendering", "ConstantBufferSlot", cbSlot);
		heightScale = ReadF("Rendering", "HeightScale", heightScale);
		normalStrength = ReadF("Rendering", "NormalStrength", normalStrength);
		waterVS = ReadHashList("Rendering", "WaterVertexShaders");
		waterPS = ReadHashList("Rendering", "WaterPixelShaders");

		dumpAllShadersOnCreate = ReadB("Logging", "DumpAllShadersOnCreate", dumpAllShadersOnCreate);
		dumpConstantBuffersForWater = ReadB("Logging", "DumpConstantBuffersForWater", dumpConstantBuffersForWater);
		maxDrawsPerCapture = ReadI("Logging", "MaxDrawsPerCapture", maxDrawsPerCapture);

		buoyancyEnabled = ReadB("Buoyancy", "Enabled", buoyancyEnabled);
		buoyancy.density = ReadF("Buoyancy", "Density", buoyancy.density);
		buoyancy.linearDrag = ReadF("Buoyancy", "LinearDrag", buoyancy.linearDrag);
		buoyancy.maxForceFraction = ReadF("Buoyancy", "MaxForceFraction", buoyancy.maxForceFraction);

		if (cbSlot == 12 || cbSlot == 13) log::warn("ConstantBufferSlot {} is used by the game / Community Shaders; use 11", cbSlot);
		if (cbSlot > 13) {
			log::warn("ConstantBufferSlot {} is above 13; clamping", cbSlot);
			cbSlot = 13;
		}
		log::info("config: coarse waves {} ({}x{} cell {:.0f}), tessellation {} (spacing {:.0f}, {})", coarseEnabled ? "on" : "off",
			coarse.gridSize, coarse.gridSize, coarse.cellSize, tessEnabled ? "on" : "off", tessSpacing, tessTopology);
		log::info("config: grid {}x{} cell {:.1f}, water VS {} / PS {} hashes, inject={}",
			sim.gridSize, sim.gridSize, sim.cellSize, waterVS.size(), waterPS.size(), injectEnabled);
	}

	void Config::AppendWaterShader(char a_type, std::uint64_t a_hash)
	{
		auto&       set = a_type == 'V' ? waterVS : waterPS;
		const char* key = a_type == 'V' ? "WaterVertexShaders" : "WaterPixelShaders";
		set.insert(a_hash);
		std::string joined;
		for (auto h : set) joined += (joined.empty() ? "" : ",") + HashStr(h);
		WritePrivateProfileStringA("Rendering", key, joined.c_str(), IniPath().c_str());
	}
}
