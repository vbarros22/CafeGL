cmake_minimum_required(VERSION 3.13)
project(CafeGL VERSION 0.1.0 LANGUAGES C CXX)

# CafeGL: OpenGL 3.3 Core (gx2gl) + runtime GLSL compiler (CafeGLSL) for Wii U.
#
# Configure with the devkitPro Wii U toolchain:
#   cmake -S . -B build -G Ninja -DCMAKE_TOOLCHAIN_FILE="$DEVKITPRO/cmake/WiiU.cmake"
#
# CafeGLSL is built with Meson, not CMake, so its static archive must exist
# before this configure step. scripts/build-wiiu.sh does both in order.

if(NOT DEFINED CMAKE_TOOLCHAIN_FILE)
    message(FATAL_ERROR
        "Configure with -DCMAKE_TOOLCHAIN_FILE=$DEVKITPRO/cmake/WiiU.cmake "
        "(or just run scripts/build-wiiu.sh)")
endif()

option(CAFEGL_BUILD_EXAMPLES "Build the example .rpx programs" ON)
option(CAFEGL_STATIC_COMPILER
    "Link CafeGLSL into the library. OFF loads glslcompiler.rpl from the SD card at runtime." ON)

set(CAFEGL_GX2GL_DIR    "${CMAKE_CURRENT_SOURCE_DIR}/external/gx2gl")
set(CAFEGL_CAFEGLSL_DIR "${CMAKE_CURRENT_SOURCE_DIR}/external/CafeGLSL" CACHE PATH
    "CafeGLSL checkout that holds build-cafe/cafecompiler/libcafeglsl.a")

if(NOT EXISTS "${CAFEGL_GX2GL_DIR}/CMakeLists.txt")
    message(FATAL_ERROR
        "external/gx2gl is empty. Run: git submodule update --init --recursive")
endif()

if(CAFEGL_STATIC_COMPILER)
    set(_cafeglsl_lib "${CAFEGL_CAFEGLSL_DIR}/build-cafe/cafecompiler/libcafeglsl.a")
    if(NOT EXISTS "${_cafeglsl_lib}")
        message(FATAL_ERROR
            "CafeGLSL is not built yet (missing ${_cafeglsl_lib}).\n"
            "Run scripts/build-wiiu.sh, or build it by hand with "
            "external/CafeGLSL/cafecompiler/compile_for_cafe.sh")
    endif()
    # gx2gl already knows how to link CafeGLSL statically; just point it there.
    set(GX2GL_CAFEGLSL_ROOT "${CAFEGL_CAFEGLSL_DIR}" CACHE PATH "" FORCE)
else()
    set(GX2GL_CAFEGLSL_ROOT "" CACHE PATH "" FORCE)
endif()

add_subdirectory("${CAFEGL_GX2GL_DIR}" gx2gl)

# One target for consumers inside this tree: CafeGL::GL
add_library(CafeGL::GL ALIAS gl33_gx2_core)

if(CAFEGL_BUILD_EXAMPLES)
    add_subdirectory(examples/triangle)
endif()

# ---------------------------------------------------------------- install
include(GNUInstallDirs)

install(TARGETS gl33_gx2_core
        ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR})
install(DIRECTORY "${CAFEGL_GX2GL_DIR}/include/"
        DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})

if(CAFEGL_STATIC_COMPILER)
    install(FILES "${_cafeglsl_lib}" DESTINATION ${CMAKE_INSTALL_LIBDIR})
    install(FILES
            "${CAFEGL_CAFEGLSL_DIR}/cafecompiler/CafeGLSLCompiler.h"
            "${CAFEGL_CAFEGLSL_DIR}/cafecompiler/cafe_gx2.h"
            "${CAFEGL_CAFEGLSL_DIR}/cafecompiler/gfd.h"
            DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/cafeglsl)
endif()

include(CMakePackageConfigHelpers)
configure_package_config_file(
    "${CMAKE_CURRENT_SOURCE_DIR}/cmake/CafeGLConfig.cmake.in"
    "${CMAKE_CURRENT_BINARY_DIR}/CafeGLConfig.cmake"
    INSTALL_DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/CafeGL)
write_basic_package_version_file(
    "${CMAKE_CURRENT_BINARY_DIR}/CafeGLConfigVersion.cmake"
    COMPATIBILITY SameMinorVersion)
install(FILES
        "${CMAKE_CURRENT_BINARY_DIR}/CafeGLConfig.cmake"
        "${CMAKE_CURRENT_BINARY_DIR}/CafeGLConfigVersion.cmake"
        DESTINATION ${CMAKE_INSTALL_LIBDIR}/cmake/CafeGL)
