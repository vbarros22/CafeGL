# syntax=docker/dockerfile:1
#
# Builds the whole CafeGL SDK for Wii U and exports it.
#
#   git submodule update --init --recursive
#   docker build -o dist .
#
# Result: dist/wiiu/{lib,include,lib/cmake/CafeGL,examples,licenses}

ARG DEVKITPPC_IMAGE=devkitpro/devkitppc:latest

FROM ${DEVKITPPC_IMAGE} AS build

ENV DEVKITPRO=/opt/devkitpro \
    DEVKITPPC=/opt/devkitpro/devkitPPC \
    PATH=/opt/meson-venv/bin:/opt/devkitpro/devkitPPC/bin:/opt/devkitpro/portlibs/wiiu/bin:/opt/devkitpro/portlibs/ppc/bin:${PATH}

RUN rm -f /etc/apt/sources.list.d/devkitpro.list \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        bison build-essential ca-certificates cmake flex git \
        ninja-build pkg-config python3-venv \
    && python3 -m venv /opt/meson-venv \
    && /opt/meson-venv/bin/pip install --no-cache-dir 'meson>=1.4' mako packaging pyyaml \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
COPY . .

RUN test -f external/gx2gl/CMakeLists.txt && test -f external/CafeGLSL/meson.build \
    || (echo "Submodules are empty. Run: git submodule update --init --recursive" >&2; exit 1)

RUN DIST=/out/wiiu ./scripts/build-wiiu.sh

FROM scratch
COPY --from=build /out /
