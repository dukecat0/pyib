cmake_minimum_required(VERSION 3.22)
project(pyib_re2_benchmark LANGUAGES C CXX)
find_package(Python3 3.12 REQUIRED COMPONENTS Interpreter)
find_program(RE2_BENCH_FILE_TOOL file REQUIRED)
set(CMAKE_C_STANDARD 11)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_INTERPROCEDURAL_OPTIMIZATION ON)
get_filename_component(DEFAULT_PYIB_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/../.." ABSOLUTE)
set(PYIB_ROOT "${DEFAULT_PYIB_ROOT}" CACHE PATH "pyib checkout")
set(RE2_BENCH_DEPS "${PYIB_ROOT}/tests/.bench/re2/deps" CACHE PATH "Pinned RE2/Abseil sources")
set(BUILD_SHARED_LIBS OFF CACHE BOOL "" FORCE)
set(BUILD_TESTING OFF CACHE BOOL "" FORCE)
set(ABSL_BUILD_TESTING OFF CACHE BOOL "" FORCE)
set(ABSL_ENABLE_INSTALL OFF CACHE BOOL "" FORCE)
set(RE2_BUILD_TESTING OFF CACHE BOOL "" FORCE)
set(RE2_INSTALL OFF CACHE BOOL "" FORCE)
add_subdirectory("${RE2_BENCH_DEPS}/abseil" deps/abseil EXCLUDE_FROM_ALL)
add_subdirectory("${RE2_BENCH_DEPS}/re2" deps/re2 EXCLUDE_FROM_ALL)
file(GLOB_RECURSE RUNTIME_SOURCES CONFIGURE_DEPENDS "${PYIB_ROOT}/runtime/*.c")
list(FILTER RUNTIME_SOURCES EXCLUDE REGEX "/regex\\.c$")
file(GLOB BIGINT_SOURCES CONFIGURE_DEPENDS "${PYIB_ROOT}/third_party/libtommath/*.c")
add_library(pyib_bench_runtime STATIC kernel.c ${RUNTIME_SOURCES} ${BIGINT_SOURCES})
target_include_directories(pyib_bench_runtime PRIVATE
  "${PYIB_ROOT}/runtime" "${PYIB_ROOT}/runtime/core" "${PYIB_ROOT}/runtime/numpy"
  "${PYIB_ROOT}/runtime/capi" "${PYIB_ROOT}/third_party/libtommath")
target_compile_options(pyib_bench_runtime PRIVATE
  -include "${PYIB_ROOT}/third_party/libtommath/pyib_ltm_config.h")
add_executable(regex_bench bench.cc)
set_property(TARGET regex_bench APPEND PROPERTY LINK_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/build_metadata.py")
add_custom_command(TARGET regex_bench POST_BUILD
  COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/build_metadata.py"
    --driver "$<TARGET_FILE:regex_bench>"
    --pyib-root "${PYIB_ROOT}"
    --deps "${RE2_BENCH_DEPS}"
    --benchmark-dir "${CMAKE_CURRENT_SOURCE_DIR}"
    --file-tool "${RE2_BENCH_FILE_TOOL}"
    --c-compiler "${CMAKE_C_COMPILER}" --c-id "${CMAKE_C_COMPILER_ID}" --c-version "${CMAKE_C_COMPILER_VERSION}"
    --cxx-compiler "${CMAKE_CXX_COMPILER}" --cxx-id "${CMAKE_CXX_COMPILER_ID}" --cxx-version "${CMAKE_CXX_COMPILER_VERSION}"
  VERBATIM)
target_link_libraries(regex_bench PRIVATE pyib_bench_runtime re2::re2 m)
if(APPLE)
  target_link_options(regex_bench PRIVATE -Wl,-dead_strip)
elseif(UNIX)
  target_link_libraries(regex_bench PRIVATE dl pthread)
endif()
