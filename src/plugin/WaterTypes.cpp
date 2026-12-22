// WaterTypes.cpp — see WaterTypes.h.

// CommonLib must come before any Windows/D3D header.
#include <RE/Fallout.h>
#include <F4SE/F4SE.h>

#include "WaterTypes.h"

#include "Config.h"
#include "Log.h"

#include <Windows.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <format>
#include <mutex>
#include <unordered_map>

namespace wp::watertype
{
	namespace
	{
		struct Classified
		{
			WaterClass  cls{ WaterClass::Lake };
			std::string label;  // "Fallout4.esm 0C8633 'name'"
		};

		std::mutex  g_mutex;
		Look        g_current;
		bool        g_haveCurrent{ false };
		std::string g_status{ "water type: none yet" };

		std::unordered_map<std::uint32_t, Classified> g_cache;  // by runtime form ID
		std::uint32_t                                 g_lastForm{ 0 };
		WaterClass                                    g_lastClass{ WaterClass::Lake };
		bool                                          g_lastInterior{ false };

		const char* ClassName(WaterClass a_c)
		{
			switch (a_c) {
			case WaterClass::Calm: return "Calm";
			case WaterClass::Pond: return "Pond";
			case WaterClass::Swamp: return "Swamp";
			case WaterClass::River: return "River";
			case WaterClass::Lake: return "Lake";
			case WaterClass::Ocean: return "Ocean";
			default: return "?";
			}
		}

		// File the form comes from, and its ID inside that file (load-order independent).
		bool FormKey(const RE::TESForm* a_form, std::string& a_file, std::uint32_t& a_local)
		{
			if (!a_form) return false;
			const auto id = a_form->GetFormID();
			const auto* file = a_form->GetFile(0);
			a_file = file ? std::string(file->GetFilename()) : std::string();
			a_local = (id >> 24) == 0xFE ? (id & 0xFFF) : (id & 0xFFFFFF);
			return true;
		}

		Classified Classify(RE::TESWaterForm* a_w, RE::TESObjectCELL* a_cell)
		{
			Classified out;
			std::string   file;
			std::uint32_t local = 0;
			FormKey(a_w, file, local);
			const char* name = a_w->GetFullName();
			out.label = std::format("{} {:06X}{}{}{}", file.empty() ? "?" : file, local, name && *name ? " '" : "", name ? name : "", name && *name ? "'" : "");

			// 1. The player's INI overrides win.
			const auto& cfg = Config::Get();
			for (const auto& ov : cfg.waterTypeOverrides) {
				if (ov.local == local && _stricmp(ov.file.c_str(), file.c_str()) == 0) {
					out.cls = ov.cls;
					log::info("water type {} -> {} (INI override)", out.label, ClassName(out.cls));
					return out;
				}
			}

			// 2. Where it is.
			const auto& d = a_w->data;
			const float energy = std::fabs(d.amplitude[0]) + std::fabs(d.amplitude[1]) + std::fabs(d.amplitude[2]);
			const float scroll = std::max({ std::fabs(d.noiseWindSpeeds[0]), std::fabs(d.noiseWindSpeeds[1]), std::fabs(d.noiseWindSpeeds[2]) });
			const float vis = d.underwaterFogDistFar;
			const char* why = "";
			bool        sea = false;
			bool        worldWater = false;
			float       seaHeight = 0.0f, cellHeight = 0.0f;
			if (a_cell && a_cell->IsExterior() && a_cell->worldSpace) {
				// The worldspace's own water (its default, which is the game's default water when
				// the worldspace names none) at its sea level = the open sea, harbour and tidal rivers.
				auto* ws = a_cell->worldSpace;
				worldWater = ws->GetWaterType() == a_w;
				seaHeight = ws->defaultWaterHeight;
				cellHeight = a_cell->waterHeight;
				const bool seaLevel = std::fabs(cellHeight - seaHeight) < 64.0f || !std::isfinite(seaHeight);
				sea = worldWater && seaLevel;
			}

			if (a_cell && a_cell->IsInterior()) {
				out.cls = WaterClass::Calm, why = "indoors";
			} else if (sea) {
				out.cls = WaterClass::Ocean, why = "worldspace sea at sea level";
			} else if (vis > 0.0f && vis < 600.0f && energy < 1.2f) {
				out.cls = WaterClass::Swamp, why = "murky and still";
			} else if (scroll > 0.06f) {
				out.cls = WaterClass::River, why = "fast-moving surface";
			} else if (energy > 2.2f) {
				out.cls = WaterClass::Ocean, why = "big surface waves";
			} else if (energy < 0.6f || (d.maxDepth > 0.0f && d.maxDepth < 400.0f)) {
				out.cls = WaterClass::Pond, why = "small/shallow";
			} else {
				out.cls = WaterClass::Lake, why = "open water";
			}
			log::info("water type {} -> {} ({}; wave energy {:.2f}, surface speed {:.3f}, visibility {:.0f}, max depth {:.0f}, "
					  "worldspace water {}, water height {:.0f} / sea level {:.0f}). "
					  "Wrong? Add  {}:{:06X}=Pond  (or Calm/Swamp/River/Lake/Ocean) to [WaterTypes] Overrides=",
				out.label, ClassName(out.cls), why, energy, scroll, vis, d.maxDepth, worldWater ? "yes" : "no", cellHeight, seaHeight, file, local);
			return out;
		}

		RE::TESWaterForm* WaterAtPlayer(RE::PlayerCharacter* a_player, RE::TESObjectCELL*& a_cell)
		{
			a_cell = a_player->parentCell;
			if (a_player->loadedData && a_player->loadedData->currentWaterType) return a_player->loadedData->currentWaterType;
			if (!a_cell) return nullptr;
			if (a_cell->IsInterior() && !a_cell->HasWater()) return nullptr;
			return a_cell->GetWaterType();
		}

		bool ReadWater(RE::TESWaterForm** a_w, RE::TESObjectCELL** a_cell, float* a_wind, float* a_windDir)
		{
			__try {
				auto* player = RE::PlayerCharacter::GetSingleton();
				if (!player) return false;
				RE::TESObjectCELL* cell = nullptr;
				*a_w = WaterAtPlayer(player, cell);
				*a_cell = cell;
				auto* sky = RE::Sky::GetSingleton();
				*a_wind = sky && std::isfinite(sky->windSpeed) ? std::clamp(sky->windSpeed, 0.0f, 1.0f) : 0.3f;
				// The game keeps the wind direction as a fraction of a full turn (0..1).
				*a_windDir = sky && std::isfinite(sky->windAngle) ? sky->windAngle : -1.0f;
				return *a_w != nullptr;
			} __except (1) {
				return false;
			}
		}

		float Approach(float a_cur, float a_target, float a_k) { return a_cur + (a_target - a_cur) * a_k; }

		// Turn toward a target angle the short way round (radians).
		float ApproachAngle(float a_cur, float a_target, float a_k)
		{
			constexpr float kTwoPi = 6.2831853f;
			float d = std::fmod(a_target - a_cur, kTwoPi);
			if (d > 3.1415927f) d -= kTwoPi;
			if (d < -3.1415927f) d += kTwoPi;
			return a_cur + d * a_k;
		}

		float g_windDir{ -1.0f };
	}

	void Update(float a_dt)
	{
		const auto& cfg = Config::Get();
		if (!cfg.waterTypeAuto) return;
		static float s_wind = 0.3f;

		RE::TESWaterForm*  w = nullptr;
		RE::TESObjectCELL* cell = nullptr;
		float              wind = 0.3f;
		float              windDir = -1.0f;
		if (ReadWater(&w, &cell, &wind, &windDir)) {
			g_windDir = windDir;
			s_wind = wind;
			const auto id = w->GetFormID();
			const bool interior = cell && cell->IsInterior();
			// Same water type can be indoors and outdoors: cache per (form, interior).
			const std::uint32_t key = id ^ (interior ? 0x80000000u : 0u);
			auto it = g_cache.find(key);
			if (it == g_cache.end()) it = g_cache.emplace(key, Classify(w, cell)).first;
			g_lastForm = id;
			g_lastClass = it->second.cls;
			g_lastInterior = interior;
			std::lock_guard l(g_mutex);
			g_status = std::format("water: {} ({}), wind {:.2f} toward {:.0f} deg", ClassName(g_lastClass), it->second.label, wind,
				windDir >= 0.0f ? std::fmod(windDir * 360.0f + cfg.windDirectionOffset + 720.0f, 360.0f) : -1.0f);
		}

		// Target look: the class preset, scaled by the wind (calm day = smaller, storm = bigger).
		Look target = cfg.waterClassLooks[static_cast<std::size_t>(g_lastClass)];
		// Direction: the weather's wind (when known and wanted), else the [Swell] WindAngle.
		constexpr float kDeg = 0.017453293f;
		target.angle = (cfg.followWind && g_windDir >= 0.0f && g_windDir <= 1.0f)
		                   ? (g_windDir * 360.0f + cfg.windDirectionOffset) * kDeg
		                   : cfg.windAngle * kDeg;
		wind = s_wind;
		if (!g_lastInterior) {
			const float wMul = 1.0f + cfg.waterTypeWindEffect * (0.5f + 1.1f * wind - 1.0f);  // wind 0 -> 0.5x, 0.45 -> 1x, 1 -> 1.6x
			target.height *= std::max(wMul, 0.1f);
			target.speed *= std::clamp(1.0f + 0.4f * cfg.waterTypeWindEffect * (wind - 0.45f), 0.6f, 1.4f);
			target.roughness *= std::clamp(1.0f + 0.6f * cfg.waterTypeWindEffect * (wind - 0.45f), 0.7f, 1.5f);
		}

		std::lock_guard l(g_mutex);
		if (!g_haveCurrent) {
			g_current = target;
			g_haveCurrent = true;
			return;
		}
		// Smooth: about 3 seconds to settle when you move from a pond to the sea.
		const float k = 1.0f - std::exp(-std::max(a_dt, 0.0f) / 3.0f);
		g_current.height = Approach(g_current.height, target.height, k);
		g_current.shortest = Approach(g_current.shortest, target.shortest, k);
		g_current.longest = Approach(g_current.longest, target.longest, k);
		g_current.speed = Approach(g_current.speed, target.speed, k);
		g_current.sharpness = Approach(g_current.sharpness, target.sharpness, k);
		g_current.roughness = Approach(g_current.roughness, target.roughness, k);
		// Wind shifts turn the waves more slowly (~8 s) so they don't swing around.
		g_current.angle = ApproachAngle(g_current.angle, target.angle, 1.0f - std::exp(-std::max(a_dt, 0.0f) / 8.0f));
	}

	bool GetLook(Look& a_out)
	{
		if (!Config::Get().waterTypeAuto) return false;
		std::lock_guard l(g_mutex);
		if (!g_haveCurrent) return false;
		a_out = g_current;
		return true;
	}

	std::string Status()
	{
		std::lock_guard l(g_mutex);
		return g_status;
	}
}
