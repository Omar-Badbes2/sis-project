#include "cli.hpp"
#include "database.hpp"
#include "logger.hpp"
#include <iostream>

int main(int argc, char** argv) {
    using namespace sis;
    std::string operation = "parse";
    try {
        const std::vector<std::string> args(argv + 1, argv + argc);
        const auto command = parse_cli(args);
        operation = command_name(command);
        if (std::holds_alternative<Help>(command)) {
            std::cout << usage();
            return 0;
        }
        Database db;
        if (std::holds_alternative<Init>(command)) {
            db.init();
            std::cout << "Database initialized.\n";
        } else if (const auto* student = std::get_if<Student>(&command)) {
            db.add(*student);
            std::cout << "Student added: " << student->id << '\n';
        } else if (const auto* update = std::get_if<Update>(&command)) {
            db.update(*update);
            std::cout << "Student updated: " << update->id << '\n';
        } else if (const auto* student = std::get_if<Delete>(&command)) {
            db.remove(student->id);
            std::cout << "Student deleted: " << student->id << '\n';
        } else {
            const auto students = db.list();
            std::cout << "ID\tNAME\tSURNAME\tDEPARTMENT\tEMAIL\n";
            for (const auto& s : students)
                std::cout << s.id << '\t' << s.name << '\t' << s.surname << '\t'
                          << s.department << '\t' << s.email << '\n';
        }
        log("INFO", operation + " succeeded");
        return 0;
    } catch (const std::invalid_argument& e) {
        std::cerr << "Input error: " << e.what() << "\nUse sis --help for usage.\n";
        log("WARN", operation + " rejected invalid input");
        return 2;
    } catch (const NotFound& e) {
        std::cerr << "Error: " << e.what() << '\n';
        log("WARN", operation + " rejected: student not found; rolled back");
        return 3;
    } catch (const pqxx::unique_violation&) {
        std::cerr << "Error: student ID or email already exists.\n";
        log("WARN", operation + " rejected: duplicate value; rolled back");
        return 3;
    } catch (const pqxx::broken_connection&) {
        std::cerr << "Database connection failed. Check ./scripts/status.sh and .env.\n";
        log("ERROR", operation + ": connection failed");
        return 4;
    } catch (const pqxx::sql_error& e) {
        std::cerr << "Database operation failed (SQLSTATE " << e.sqlstate() << ").\n";
        log("ERROR", operation + ": SQL error " + e.sqlstate() + "; transaction rolled back");
        return 4;
    } catch (const std::exception&) {
        std::cerr << "Application error. Check the database configuration and logs.\n";
        log("ERROR", operation + ": unexpected failure");
        return 5;
    }
}
