cmake_minimum_required(VERSION 3.24)

# ASIOTEST_BUILD_ALL configures four inner builds (MSVC and Clang, x86 and x64).
# Each inner build includes this file again with ASIOTEST_BUILD_ALL left OFF.
option(ASIOTEST_BUILD_ALL "Build x86 and x64 ASIOTest with both MSVC and Clang" OFF)

if(ASIOTEST_BUILD_ALL)
	project(ASIOTest LANGUAGES NONE)
	include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/MatrixBuild.cmake")
	return()
endif()

project(ASIOTest DESCRIPTION "Generic ASIO Test Suite" LANGUAGES CXX)

if(NOT WIN32)
	message(FATAL_ERROR "ASIOTest builds on Windows.")
endif()

if(NOT MSVC)
	message(FATAL_ERROR
		"ASIOTest builds with MSVC or clang-cl (the Visual Studio ClangCL toolset). "
		"Configure with the Visual Studio generator, or pass -T ClangCL for Clang.")
endif()

if(NOT CMAKE_SIZEOF_VOID_P EQUAL 4 AND NOT CMAKE_SIZEOF_VOID_P EQUAL 8)
	message(FATAL_ERROR "ASIOTest builds for x86 and x64 only.")
endif()

# /std:c++latest is the newest mode MSVC and this clang-cl share.
# Named /std:c++23 is ignored by clang-cl 22, and MSVC has no /std:c++26.
set(CMAKE_CXX_EXTENSIONS OFF)

include("${CMAKE_CURRENT_SOURCE_DIR}/cmake/Dependencies.cmake")
asiotest_apply_dependency_prefixes()

find_package(cxxopts CONFIG REQUIRED)
find_package(dechamps_cpputil CONFIG REQUIRED)
find_package(dechamps_cpplog CONFIG REQUIRED)
find_package(dechamps_ASIOUtil CONFIG REQUIRED)
find_package(sndfile CONFIG REQUIRED)

# clang-cl does not implement MSVC /analyze.
# /wd4458 and /wd4456 suppress shadowing warnings from lambdas that intentionally
# reuse the name of the variable they initialize.
set(_warning_options /WX /W4 /permissive- /Zc:__cplusplus /wd4458 /wd4456)
if(NOT (CMAKE_CXX_COMPILER_ID STREQUAL "Clang" AND CMAKE_CXX_SIMULATE_ID STREQUAL "MSVC"))
	list(APPEND _warning_options /analyze)
endif()
add_compile_options(${_warning_options} /std:c++latest)

message(STATUS "ASIOTest C++ standard: /std:c++latest")

add_library(ASIOTest SHARED test.cpp dll.def)
target_link_libraries(ASIOTest
	PRIVATE dechamps_ASIOUtil::asiosdk_ginclude
	PRIVATE dechamps_ASIOUtil::asiosdk_asio
	PRIVATE dechamps_ASIOUtil::asio
	PRIVATE dechamps_cpplog::log
	PRIVATE dechamps_cpputil::endian
	PRIVATE dechamps_cpputil::find
	PRIVATE dechamps_cpputil::string
	PRIVATE cxxopts::cxxopts
	PRIVATE SndFile::sndfile
)

target_include_directories(ASIOTest INTERFACE "$<INSTALL_INTERFACE:include>")

install(FILES test.h DESTINATION include/ASIOTest)
install(TARGETS ASIOTest EXPORT ASIOTest-config RUNTIME DESTINATION bin ARCHIVE DESTINATION lib)
install(EXPORT ASIOTest-config NAMESPACE ASIOTest:: DESTINATION lib/cmake/ASIOTest)
