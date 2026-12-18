#pragma once
#include <optional>
#include <string>

namespace sis {
struct Student {
    int id;
    std::string name, surname, department, email;
};
struct Update {
    int id;
    std::optional<std::string> name, surname, department, email;
    bool empty() const;
};
int parse_id(const std::string& value);
void validate_text(const std::string& value, const std::string& field, std::size_t max_length);
void validate_email(const std::string& value);
void validate(const Student& student);
void validate(const Update& update);
}
