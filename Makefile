CXX ?= g++
CPPFLAGS += -Iinclude
CXXFLAGS ?= -O2
CXXFLAGS += -std=c++17 -Wall -Wextra -Wpedantic
PQXX_FLAGS = $(shell pkg-config --cflags --libs libpqxx)
CORE = src/student.cpp src/cli.cpp
APP = $(CORE) src/database.cpp src/logger.cpp src/main.cpp
HEADERS = $(wildcard include/*.hpp)

.PHONY: all unit native test integration clean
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
integration:
	./tests/integration.sh
clean:
	rm -rf build
