cmake_minimum_required(VERSION 3.20)
project(NoaChessNative VERSION 6.7.10 LANGUAGES CXX)

option(NOA_DOTPROD "Compile ARM64 with ARMv8.2-A DotProd instructions" OFF)
option(NOA_BUILD_TESTS "Build native correctness tests" OFF)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
find_package(Threads REQUIRED)

set(NOA_CORE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/src/NoaChess.Core")
set(NOA_ENGINE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/src/NoaChess.Engine")
set(NOA_UCI_DIR "${CMAKE_CURRENT_SOURCE_DIR}/src/NoaChess.UCI")
set(NOA_NATIVE_SOURCES
    "${NOA_CORE_DIR}/Board/position.cpp"
    "${NOA_ENGINE_DIR}/Evaluation/Classical/eval.cpp"
    "${NOA_ENGINE_DIR}/Search/search.cpp"
    "${NOA_UCI_DIR}/uci.cpp"
)

add_executable(noachess "${NOA_UCI_DIR}/main.cpp" ${NOA_NATIVE_SOURCES})
target_include_directories(noachess PRIVATE "${NOA_CORE_DIR}")
target_compile_options(noachess PRIVATE -O3 -DNDEBUG -fno-rtti -ffunction-sections -fdata-sections -Wall -Wextra -Wpedantic -Wno-misleading-indentation)
target_link_options(noachess PRIVATE -Wl,--gc-sections)
target_link_libraries(noachess PRIVATE Threads::Threads)

if(ANDROID AND ANDROID_ABI STREQUAL "arm64-v8a")
    if(NOA_DOTPROD)
        target_compile_options(noachess PRIVATE -march=armv8.2-a+dotprod -mtune=cortex-a76)
    else()
        target_compile_options(noachess PRIVATE -march=armv8-a+simd -mtune=cortex-a76)
    endif()
endif()

if(NOA_BUILD_TESTS)
    enable_testing()
    add_executable(noachess_tests "${CMAKE_CURRENT_SOURCE_DIR}/tests/NoaChess.Core.Tests/native_tests.cpp" ${NOA_CORE_DIR}/Board/position.cpp ${NOA_ENGINE_DIR}/Evaluation/Classical/eval.cpp ${NOA_ENGINE_DIR}/Search/search.cpp)
    target_include_directories(noachess_tests PRIVATE "${NOA_CORE_DIR}")
    target_compile_options(noachess_tests PRIVATE -O2 -UNDEBUG -Wall -Wextra -Wpedantic -Wno-misleading-indentation)
    add_test(NAME noachess_native_tests COMMAND noachess_tests)
endif()
