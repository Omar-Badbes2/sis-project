#include "student.hpp"
#include <charconv>
#include <cwchar>
#include <locale>
#include <regex>
#include <stdexcept>

namespace sis {
namespace {
bool valid_text(const std::string& value) {
    // Decode UTF-8 before classifying characters. The field limit is still in bytes.
    using Utf8 = std::codecvt<char32_t, char, std::mbstate_t>;
    const auto& codec = std::use_facet<Utf8>(std::locale::classic());
    std::mbstate_t state{};
    std::u32string decoded(value.size(), U'\0');
    const char* next;
    char32_t* end;
    const auto result = codec.in(state, value.data(), value.data() + value.size(), next,
                                 decoded.data(), decoded.data() + decoded.size(), end);
    if (result != Utf8::ok || next != value.data() + value.size()) return false;

    bool nonblank = false;
    for (auto p = decoded.data(); p != end; ++p) {
        const char32_t c = *p;
        // Some C++17 libraries decode UTF-16 surrogates even though UTF-8 forbids them.
        if ((c >= 0xd800 && c <= 0xdfff) || c > 0x10ffff) return false;
        if (c < 0x20 || (c >= 0x7f && c <= 0x9f)) return false;
        // Unicode whitespace excluding the control characters rejected above.
        if (c == U' ' || c == 0xa0 || c == 0x1680 || (c >= 0x2000 && c <= 0x200a) ||
            c == 0x2028 || c == 0x2029 || c == 0x202f || c == 0x205f || c == 0x3000)
            continue;
        nonblank = true;
    }
    return nonblank;
}
}
int parse_id(const std::string& value) {
    int id = 0;
    const auto result = std::from_chars(value.data(), value.data() + value.size(), id);
    if (result.ec != std::errc{} || result.ptr != value.data() + value.size() || id <= 0)
        throw std::invalid_argument("ID must be a positive integer (1–2147483647).");
    return id;
}
bool Update::empty() const { return !name && !surname && !department && !email; }
void validate_text(const std::string& value, const std::string& field, std::size_t max_length) {
    if (value.empty() || value.size() > max_length || !valid_text(value))
        throw std::invalid_argument(field + " must contain 1–" + std::to_string(max_length) +
                                    " bytes of nonblank UTF-8 text without control characters.");
}
void validate_email(const std::string& value) {
    static const std::regex pattern(R"(^[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+(?:\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*@[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?(?:\.[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?)+$)");
    if (value.size() > 254 || !std::regex_match(value, pattern))
        throw std::invalid_argument("Email must be a valid address, e.g. ali@school.edu.");
}
void validate(const Student& s) {
    if (s.id <= 0) throw std::invalid_argument("ID must be positive.");
    validate_text(s.name, "Name", 100);
    validate_text(s.surname, "Surname", 100);
    validate_text(s.department, "Department", 100);
    validate_email(s.email);
}
void validate(const Update& u) {
    if (u.id <= 0) throw std::invalid_argument("ID must be positive.");
    if (u.empty()) throw std::invalid_argument("Supply at least one field to update.");
    if (u.name) validate_text(*u.name, "Name", 100);
    if (u.surname) validate_text(*u.surname, "Surname", 100);
    if (u.department) validate_text(*u.department, "Department", 100);
    if (u.email) validate_email(*u.email);
}
}
