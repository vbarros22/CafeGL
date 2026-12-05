#!/usr/bin/env bash
# Build CafeGL for Wii U: CafeGLSL (Meson) -> gx2gl + examples (CMake) -> dist/wiiu
#
#   scripts/build-wiiu.sh            # incremental build
#   CLEAN=1 scripts/build-wiiu.sh    # wipe build dirs first
#   EXAMPLES=OFF scripts/build-wiiu.sh
#
# Needs: devkitPro (devkitPPC + wut), meson >= 1.4, ninja, cmake, python3 with
# mako/pyyaml/packaging, bison, flex, pkg-config. The Dockerfile has all of it.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CAFEGLSL="${ROOT}/external/CafeGLSL"
GX2GL="${ROOT}/external/gx2gl"
BUILD="${ROOT}/build/wiiu"
DIST="${DIST:-${ROOT}/dist/wiiu}"
JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"
EXAMPLES="${EXAMPLES:-ON}"

export DEVKITPRO="${DEVKITPRO:-/opt/devkitpro}"
export DEVKITPPC="${DEVKITPPC:-${DEVKITPRO}/devkitPPC}"
export PATH="${DEVKITPPC}/bin:${DEVKITPRO}/portlibs/wiiu/bin:${DEVKITPRO}/portlibs/ppc/bin:${PATH}"

say() { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

[ -d "${DEVKITPRO}" ] || die "devkitPro not found at ${DEVKITPRO} (set DEVKITPRO, or use the Dockerfile)"
for tool in meson ninja cmake; do
    command -v "$tool" >/dev/null || die "'$tool' is not on PATH"
done
[ -f "${GX2GL}/CMakeLists.txt" ] && [ -f "${CAFEGLSL}/meson.build" ] \
    || die "submodules missing - run: git submodule update --init --recursive"

if [ "${CLEAN:-0}" = 1 ]; then
    say "Cleaning"
    rm -rf "${BUILD}" "${CAFEGLSL}/build-cafe" "${DIST}"
fi

# --------------------------------------------------------------- 1. CafeGLSL
# gx2gl's CMake expects the archive at <CafeGLSL>/build-cafe/cafecompiler/libcafeglsl.a
say "Building CafeGLSL (PowerPC static library)"
(
    cd "${CAFEGLSL}"
    find cafecompiler -type f -name '*.sh' -exec sed -i 's/\r$//' {} +
    if [ ! -f build-cafe/build.ninja ]; then
        ./cafecompiler/meson-cross.sh wiiu ppccross-cafegl build-cafe \
            -Dtools= \
            -Dgallium-drivers=r600 \
            -Dvulkan-drivers= \
            -Dglx=disabled \
            -Degl=disabled \
            -Dplatforms= \
            -Dllvm=disabled \
            -Db_sanitize=none \
            -Db_lundef=false \
            -Db_staticpic=false \
            -Db_lto=false \
            --buildtype=release
    fi
    ninja -C build-cafe -j "${JOBS}" cafecompiler/libcafeglsl.a
)

# ------------------------------------------------------ 2. gx2gl + examples
say "Building gx2gl + examples"
cmake -S "${ROOT}" -B "${BUILD}" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="${DEVKITPRO}/cmake/WiiU.cmake" \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${DIST}" \
    -DCAFEGL_BUILD_EXAMPLES="${EXAMPLES}"
cmake --build "${BUILD}" -j "${JOBS}"

# ------------------------------------------------------------------ 3. dist
say "Installing to ${DIST}"
cmake --install "${BUILD}"

mkdir -p "${DIST}/licenses"
cp "${ROOT}/LICENSE"              "${DIST}/licenses/CafeGL.txt"
cp "${GX2GL}/LICENSE"             "${DIST}/licenses/gx2gl.txt"
cp "${CAFEGLSL}/licenses/MIT"     "${DIST}/licenses/CafeGLSL-MIT.txt"
cp "${CAFEGLSL}/docs/license.rst" "${DIST}/licenses/Mesa-license.rst"
cp "${ROOT}/CREDITS.md"           "${DIST}/"

say "Done"
find "${DIST}" -maxdepth 2 \( -name '*.a' -o -name '*.rpx' \) -printf '  %p (%s bytes)\n'
