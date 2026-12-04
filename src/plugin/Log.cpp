#include "Log.h"

#include <Windows.h>
#include <ShlObj.h>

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
}
