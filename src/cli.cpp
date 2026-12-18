#include "cli.hpp"
#include <map>
#include <set>
#include <stdexcept>

namespace sis {
namespace {
using Options = std::map<std::string, std::string>;
Options options(const std::vector<std::string>& args, const std::set<std::string>& allowed) {
    Options values;
    for (std::size_t i = 1; i < args.size(); i += 2) {
        const auto& key = args[i];
        if (!allowed.count(key)) throw std::invalid_argument("Unknown option: " + key);
        if (i + 1 >= args.size() || args[i + 1].rfind("--", 0) == 0)
            throw std::invalid_argument("Missing value for " + key);
        if (!values.emplace(key, args[i + 1]).second)
            throw std::invalid_argument("Duplicate option: " + key);
    }
    return values;
}
const std::string& required(const Options& opts, const std::string& key) {
    const auto it = opts.find(key);
    if (it == opts.end()) throw std::invalid_argument("Required option: " + key);
    return it->second;
}
std::optional<std::string> optional(const Options& opts, const std::string& key) {
    const auto it = opts.find(key);
    return it == opts.end() ? std::nullopt : std::optional<std::string>(it->second);
}
}
std::string usage() {
    return "Student Information System\n"
           "Usage:\n"
           "  sis add --id ID --name NAME --surname SURNAME --dept DEPARTMENT --email EMAIL\n"
           "  sis list\n"
           "  sis update --id ID [--name NAME] [--surname SURNAME] [--dept DEPARTMENT] [--email EMAIL]\n"
           "  sis delete --id ID\n"
           "  sis init\n"
           "  sis --help\n";
}
Command parse_cli(const std::vector<std::string>& args) {
    if (args.empty() || (args.size() == 1 && (args[0] == "--help" || args[0] == "help" || args[0] == "-h")))
        return Help{};
    const auto& command = args.front();
    if (command == "list" || command == "init") {
        if (args.size() != 1) throw std::invalid_argument(command + " takes no options.");
        if (command == "list") return List{};
        return Init{};
    }
    if (command == "delete") {
        const auto opts = options(args, {"--id"});
        return Delete{parse_id(required(opts, "--id"))};
    }
    if (command != "add" && command != "update")
        throw std::invalid_argument("Unknown command: " + command);
    const auto opts = options(args, {"--id", "--name", "--surname", "--dept", "--email"});
    const int id = parse_id(required(opts, "--id"));
    if (command == "add") {
        Student student{id, required(opts, "--name"), required(opts, "--surname"),
                        required(opts, "--dept"), required(opts, "--email")};
        validate(student);
        return student;
    }
    Update update{id, optional(opts, "--name"), optional(opts, "--surname"),
                  optional(opts, "--dept"), optional(opts, "--email")};
    validate(update);
    return update;
}
std::string command_name(const Command& c) {
    if (std::holds_alternative<Student>(c)) return "add";
    if (std::holds_alternative<Update>(c)) return "update";
    if (std::holds_alternative<Delete>(c)) return "delete";
    if (std::holds_alternative<List>(c)) return "list";
    if (std::holds_alternative<Init>(c)) return "init";
    return "help";
}
}
