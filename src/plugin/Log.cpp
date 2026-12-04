#include "Log.h"

#include <Windows.h>
#include <ShlObj.h>

#include <spdlog/spdlog.h>

namespace wp::log
{
	std::filesystem::path LogDir()
	{
		PWSTR docs = nullptr;
		std::filesystem::path out;
		if (SUCCEEDED(SHGetKnownFolderPath(FOLDERID_Documents, KF_FLAG_DEFAULT, nullptr, &docs)) && docs) {
			out = std::filesystem::path(docs) / "My Games" / "Fallout4" / "F4SE";
		}
		if (docs) CoTaskMemFree(docs);
		return out.empty() ? BaseDir() : out;
	}

	void Forward(const char* a_level, const std::string& a_msg)
	{
		auto logger = spdlog::default_logger();
		if (!logger) return;
		const std::string_view lv(a_level);
		if (lv == "ERROR") logger->error("{}", a_msg);
		else if (lv == "warn") logger->warn("{}", a_msg);
		else logger->info("{}", a_msg);
		logger->flush();
	}
}
