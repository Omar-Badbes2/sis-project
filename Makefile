CXX ?= g++
CPPFLAGS += -Iinclude
CXXFLAGS ?= -O2
CXXFLAGS += -std=c++17 -Wall -Wextra -Wpedantic
PQXX_FLAGS = $(shell pkg-config --cflags --libs libpqxx)
CORE = src/student.cpp src/cli.cpp
APP = $(CORE) src/database.cpp src/logger.cpp src/main.cpp
HEADERS = $(wildcard include/*.hpp)

.PHONY: all unit native test scripts-check check integration package clean
all: build/sis
build:
	mkdir -p build
build/sis: $(APP) $(HEADERS) | build
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $(APP) $(PQXX_FLAGS) -o $@
build/unit_tests: tests/unit.cpp $(CORE) $(HEADERS) | build
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $(CORE) tests/unit.cpp -o $@
unit: build/unit_tests
	./build/unit_tests
native: build/sis
	./tests/native.sh
test: unit
scripts-check:
	./tests/layout.sh
	shellcheck scripts/*.sh
	shellcheck -x scripts/*.sh sis tests/*.sh
	./tests/config.sh
	./tests/script_args.sh
check: unit native scripts-check
integration:
	./tests/integration.sh
package:
	python3 tools/package.py
clean:
	rm -rf build
