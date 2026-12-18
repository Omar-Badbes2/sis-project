#include "logger.hpp"
#include <chrono>
#include <cstdlib>
#include <ctime>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <sstream>

namespace sis {
void log(const std::string& level, const std::string& message) noexcept {
    try {
        const auto now = std::chrono::system_clock::to_time_t(std::chrono::system_clock::now());
        std::tm utc{};
        gmtime_r(&now, &utc);
        std::ostringstream line;
        line << std::put_time(&utc, "%Y-%m-%dT%H:%M:%SZ") << " [" << level << "] " << message << '\n';
        std::cerr << line.str();
        const auto* path = std::getenv("SIS_LOG_FILE");
        std::ofstream file(path && *path ? path : "/tmp/sis.log", std::ios::app);
        if (file) file << line.str();
    } catch (...) {
        // A logging failure must not conceal the application's original result.
    }
}
}
