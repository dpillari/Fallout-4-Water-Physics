cmake_minimum_required(VERSION 3.21)
project(WaterPhysicsCoreTests CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
add_executable(core_tests
	core_tests.cpp
	../src/core/WaterSim.cpp
	../src/core/Buoyancy.cpp)
if(MSVC)
	target_compile_options(core_tests PRIVATE /W4)
else()
	target_compile_options(core_tests PRIVATE -Wall -Wextra -O2)
endif()
