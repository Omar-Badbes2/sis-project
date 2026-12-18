#include "cli.hpp"
#include "student.hpp"
#include <functional>
#include <iostream>
#include <stdexcept>
#include <vector>

using namespace sis;
namespace {
void check(bool condition) { if (!condition) throw std::runtime_error("assertion failed"); }
void rejects(const std::function<void()>& f) {
    try { f(); } catch (const std::invalid_argument&) { return; }
    throw std::runtime_error("expected invalid_argument");
}
}
int main() {
    const std::vector<std::pair<std::string, std::function<void()>>> tests = {
        {"positive ID", [] { check(parse_id("1001") == 1001); }},
        {"maximum database ID", [] { check(parse_id("2147483647") == 2147483647); }},
        {"strict decimal IDs", [] {
            for (const auto* input : {"", "+1", " 1", "1 ", "1.0", "0x10"})
                rejects([input] { parse_id(input); });
        }},
        {"zero ID", [] { rejects([] { parse_id("0"); }); }},
        {"negative ID", [] { rejects([] { parse_id("-1"); }); }},
        {"non-numeric ID", [] { rejects([] { parse_id("12x"); }); }},
        {"overflow ID", [] { rejects([] { parse_id("2147483648"); }); }},
        {"email acceptance", [] { validate_email("ali.yilmaz+test@school.edu"); }},
        {"email rejection", [] { rejects([] { validate_email("no-at-sign"); }); }},
        {"email dot rejection", [] { rejects([] { validate_email("bad..mail@school.edu"); }); }},
        {"email byte limit", [] {
            const std::string label(63, 'a');
            const std::string address = std::string(64, 'b') + "@" + label + "." + label + "." + std::string(61, 'c');
            check(address.size() == 254);
            validate_email(address);
            rejects([&address] { validate_email(address + "d"); });
        }},
        {"blank name", [] { rejects([] { validate_text("   ", "Name", 100); }); }},
        {"control characters", [] { rejects([] { validate_text("A\tB", "Name", 100); }); }},
        {"long name", [] { rejects([] { validate_text(std::string(101, 'a'), "Name", 100); }); }},
        {"multilingual text and UTF-8 byte limit", [] {
            validate_text(u8"İpek 李 عمر", "Name", 100);
            validate_text(std::string(98, 'a') + u8"ö", "Name", 100);
            rejects([] { validate_text(std::string(99, 'a') + u8"ö", "Name", 100); });
        }},
        {"invalid and incomplete UTF-8", [] {
            for (const auto* value : {"\xff", "A\xe2\x80", "\xc0\x80", "\xed\xa0\x80", "\xf4\x90\x80\x80"})
                rejects([value] { parse_cli({"update","--id","1","--name",value}); });
        }},
        {"Unicode control characters", [] { rejects([] { validate_text("A\xc2\x85", "Name", 100); }); }},
        {"Unicode blank text", [] { rejects([] { validate_text(u8" \u00a0\u3000", "Name", 100); }); }},
        {"valid add", [] {
            auto command = parse_cli({"add","--id","1001","--name","Ali","--surname","Yilmaz","--dept","CSE","--email","ali@school.edu"});
            const auto s = std::get<Student>(command);
            check(s.id == 1001 && s.department == "CSE" && s.email == "ali@school.edu");
        }},
        {"missing field", [] { rejects([] { parse_cli({"add","--id","1"}); }); }},
        {"partial update", [] {
            const auto u = std::get<Update>(parse_cli({"update","--id","1","--dept","Computer Science"}));
            check(u.department == "Computer Science" && !u.email && !u.name);
        }},
        {"empty update", [] { rejects([] { parse_cli({"update","--id","1"}); }); }},
        {"all editable fields in arbitrary order", [] {
            const auto u = std::get<Update>(parse_cli({"update","--email","new@school.edu","--id","2",
                "--dept","Applied Science","--surname","Aydin","--name","Deniz"}));
            check(u.id == 2 && u.email == "new@school.edu" && u.department == "Applied Science" &&
                  u.surname == "Aydin" && u.name == "Deniz");
        }},
        {"duplicate option", [] { rejects([] { parse_cli({"delete","--id","1","--id","2"}); }); }},
        {"unknown option", [] { rejects([] { parse_cli({"delete","--other","1"}); }); }},
        {"missing option value", [] { rejects([] { parse_cli({"delete","--id"}); }); }},
        {"option in value position", [] { rejects([] { parse_cli({"update","--id","--dept","EE"}); }); }},
        {"init accepts no flags", [] {
            check(std::holds_alternative<Init>(parse_cli({"init"})));
            rejects([] { parse_cli({"init","--id","1"}); });
        }},
        {"list", [] { check(std::holds_alternative<List>(parse_cli({"list"}))); }},
        {"extra list argument", [] { rejects([] { parse_cli({"list","--id","1"}); }); }},
        {"delete", [] { check(std::get<Delete>(parse_cli({"delete","--id","1"})).id == 1); }},
        {"help", [] { check(std::holds_alternative<Help>(parse_cli({"--help"}))); }},
        {"help aliases and unknown commands", [] {
            check(command_name(parse_cli({})) == "help");
            check(command_name(parse_cli({"-h"})) == "help");
            check(command_name(parse_cli({"help"})) == "help");
            rejects([] { parse_cli({"insert"}); });
        }},
        {"SQL punctuation remains literal data", [] {
            const auto s = std::get<Update>(parse_cli({"update","--id","1","--surname","O'Connor;--"}));
            check(s.surname == "O'Connor;--");
        }}
    };
    int failed = 0;
    for (const auto& [name, test] : tests) {
        try { test(); std::cout << "PASS " << name << '\n'; }
        catch (const std::exception& e) { ++failed; std::cerr << "FAIL " << name << ": " << e.what() << '\n'; }
    }
    std::cout << tests.size() - static_cast<std::size_t>(failed) << "/" << tests.size() << " tests passed\n";
    return failed ? 1 : 0;
}
