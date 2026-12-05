#!/usr/bin/env bash
# Build CafeGLSL's offline compiler (glslcompiler) for the PC you are on,
# to precompile shaders into .gsh files at build time.
#
#   scripts/build-host-compiler.sh   ->  dist/host/bin/glslcompiler
#
# Needs: a native C/C++ compiler, meson >= 1.4, ninja, python3 with
# mako/pyyaml/packaging, bison, flex, pkg-config, zlib and expat headers.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CAFEGLSL="${ROOT}/external/CafeGLSL"
DIST="${DIST:-${ROOT}/dist/host}"
JOBS="${JOBS:-$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)}"

[ -f "${CAFEGLSL}/meson.build" ] \
    || { echo "submodules missing - run: git submodule update --init --recursive" >&2; exit 1; }

cd "${CAFEGLSL}"
if [ ! -f build-host/build.ninja ]; then
    meson setup build-host \
        -Dtools=glsl \
        -Dgallium-drivers=r600 \
        -Dvulkan-drivers= \
        -Dglx=disabled \
        -Degl=disabled \
        -Dplatforms= \
        -Dllvm=disabled \
        -Db_sanitize=none \
        -Db_lundef=false \
        --buildtype=release
fi
ninja -C build-host -j "${JOBS}" cafecompiler/glslcompiler cafecompiler/libcafeglsl.a

./cafecompiler/ci/package.sh host build-host "${DIST}"
echo "glslcompiler -> ${DIST}/bin/"
