// Log.h — tiny thread-safe file logger.
// Writes to Data/F4SE/Plugins/WaterPhysics/WaterPhysics.log (game folder is the CWD).
#pragma once

#include <chrono>
#include <cstdio>
#include <filesystem>
#include <format>
#include <fstream>
#include <mutex>
#include <string>

namespace wp::log
{
	inline std::filesystem::path BaseDir()
	{
		return std::filesystem::path("Data") / "F4SE" / "Plugins" / "WaterPhysics";
	}

	// Folder for the log: Documents/My Games/Fallout4/F4SE (next to F4SE's own logs).
	std::filesystem::path LogDir();

	// Also write into CommonLib's own log (My Games/Fallout4/F4SE/WaterPhysics.log).
	void Forward(const char* a_level, const std::string& a_msg);

	class Logger
	{
	public:
		static Logger& Get()
		{
			static Logger s;
			return s;
		}

		void Open()
		{
			std::lock_guard l(_m);
			std::error_code ec;
			std::filesystem::create_directories(LogDir(), ec);
			_f.open(LogDir() / "WaterPhysics_details.log", std::ios::out | std::ios::trunc);
		}

		void Write(const char* a_level, const std::string& a_msg)
		{
			std::lock_guard l(_m);  // also serializes writes into the shared game log
			Forward(a_level, a_msg);
			if (!_f.is_open()) return;
			const auto now = std::chrono::system_clock::now();
			_f << std::format("[{:%H:%M:%S}] [{}] {}\n",
				std::chrono::floor<std::chrono::milliseconds>(now), a_level, a_msg);
			_f.flush();
		}

	private:
		std::mutex    _m;
		std::ofstream _f;
	};

	template <class... A>
	void info(std::format_string<A...> a_fmt, A&&... a_args)
	{
		Logger::Get().Write("info", std::format(a_fmt, std::forward<A>(a_args)...));
	}
	template <class... A>
	void warn(std::format_string<A...> a_fmt, A&&... a_args)
	{
		Logger::Get().Write("warn", std::format(a_fmt, std::forward<A>(a_args)...));
	}
	template <class... A>
	void error(std::format_string<A...> a_fmt, A&&... a_args)
	{
		Logger::Get().Write("ERROR", std::format(a_fmt, std::forward<A>(a_args)...));
	}
}
