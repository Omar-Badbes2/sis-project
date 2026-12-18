#pragma once
#include "student.hpp"
#include <string>
#include <variant>
#include <vector>

namespace sis {
struct Help {};
struct Init {};
struct List {};
struct Delete { int id; };
using Command = std::variant<Help, Init, List, Student, Update, Delete>;
Command parse_cli(const std::vector<std::string>& args);
std::string usage();
std::string command_name(const Command& command);
}
