#pragma once
#include "student.hpp"
#include <pqxx/pqxx>
#include <stdexcept>
#include <vector>

namespace sis {
class NotFound : public std::runtime_error {
public:
    using std::runtime_error::runtime_error;
};
class Database {
    pqxx::connection connection_;
public:
    Database();
    void init();
    void add(const Student& student);
    std::vector<Student> list();
    void update(const Update& update);
    void remove(int id);
};
}
