#include "database.hpp"
#include <cstdlib>
#include <stdexcept>

namespace sis {
namespace {
std::string env(const char* key, const char* fallback = nullptr) {
    const auto* value = std::getenv(key);
    if (value && *value) return value;
    if (fallback) return fallback;
    throw std::runtime_error(std::string("Missing environment variable: ") + key);
}
// Escape libpq conninfo values, not SQL. SQL values are passed as parameters separately.
std::string quote_conninfo(const std::string& value) {
    std::string quoted = "'";
    for (const char c : value) {
        if (c == '\\' || c == '\'') quoted += '\\';
        quoted += c;
    }
    return quoted + "'";
}
std::string connection_string() {
    return "host=" + quote_conninfo(env("DB_HOST", "localhost")) +
        " port=" + quote_conninfo(env("DB_PORT", "5432")) +
        " dbname=" + quote_conninfo(env("POSTGRES_DB")) +
        " user=" + quote_conninfo(env("POSTGRES_USER")) +
        " password=" + quote_conninfo(env("POSTGRES_PASSWORD")) +
        " connect_timeout=5 application_name=sis";
}
}
Database::Database() : connection_(connection_string()) {}
void Database::init() {
    pqxx::work tx(connection_);
    tx.exec(R"SQL(
        CREATE TABLE IF NOT EXISTS students (
            id INTEGER PRIMARY KEY CHECK (id > 0),
            name VARCHAR(100) NOT NULL CHECK (length(btrim(name)) > 0),
            surname VARCHAR(100) NOT NULL CHECK (length(btrim(surname)) > 0),
            department VARCHAR(100) NOT NULL CHECK (length(btrim(department)) > 0),
            email VARCHAR(254) NOT NULL UNIQUE CHECK (position('@' in email) > 1)
        )
    )SQL");
    tx.commit();
}
void Database::add(const Student& s) {
    validate(s);
    pqxx::work tx(connection_);
    tx.exec_params("INSERT INTO students (id,name,surname,department,email) VALUES ($1,$2,$3,$4,$5)",
                   s.id, s.name, s.surname, s.department, s.email);
    tx.commit();
}
std::vector<Student> Database::list() {
    pqxx::work tx(connection_);
    const auto rows = tx.exec("SELECT id,name,surname,department,email FROM students ORDER BY id");
    std::vector<Student> students;
    students.reserve(rows.size());
    for (const auto& r : rows) {
        students.push_back({r[0].as<int>(), r[1].as<std::string>(), r[2].as<std::string>(),
                            r[3].as<std::string>(), r[4].as<std::string>()});
    }
    tx.commit();
    return students;
}
void Database::update(const Update& u) {
    validate(u);
    pqxx::work tx(connection_);
    // Each optional field has a boolean guard, so an omitted value preserves the existing field.
    const auto result = tx.exec_params(R"SQL(
        UPDATE students SET
           name=CASE WHEN $2::boolean THEN $3::varchar ELSE name END,
           surname=CASE WHEN $4::boolean THEN $5::varchar ELSE surname END,
           department=CASE WHEN $6::boolean THEN $7::varchar ELSE department END,
           email=CASE WHEN $8::boolean THEN $9::varchar ELSE email END
        WHERE id=$1
    )SQL", u.id, u.name.has_value(), u.name.value_or(""),
            u.surname.has_value(), u.surname.value_or(""),
            u.department.has_value(), u.department.value_or(""),
            u.email.has_value(), u.email.value_or(""));
    if (result.affected_rows() != 1) {
        tx.abort();
        throw NotFound("Student ID not found.");
    }
    tx.commit();
}
void Database::remove(int id) {
    if (id <= 0) throw std::invalid_argument("ID must be positive.");
    pqxx::work tx(connection_);
    const auto result = tx.exec_params("DELETE FROM students WHERE id=$1", id);
    if (result.affected_rows() != 1) {
        tx.abort();
        throw NotFound("Student ID not found.");
    }
    tx.commit();
}
// On a SQL exception, an uncommitted pqxx::work automatically rolls back on destruction.
}
