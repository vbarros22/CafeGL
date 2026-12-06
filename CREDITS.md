# Credits

CafeGL is glue around two projects. All the heavy lifting is theirs.

| Component | What it does | Upstream | Our fork | License |
|-----------|--------------|----------|----------|---------|
| **gx2gl** | OpenGL 3.3 Core implemented on top of GX2 | Josiah Walker | [vbarros22/gx2gl](https://github.com/vbarros22/gx2gl) | MIT |
| **CafeGLSL** | GLSL → GX2 (R600) shader compiler, built on Mesa | [Exzap/CafeGLSL](https://github.com/Exzap/CafeGLSL) (Exzap, Crementif and contributors) | [vbarros22/CafeGLSL](https://github.com/vbarros22/CafeGLSL) | MIT for the CafeGLSL glue; Mesa's mix of licenses for the rest (see `external/CafeGLSL/licenses/` and `docs/license.rst`) |
| **Mesa** | Compiler front end and R600 back end used by CafeGLSL | [mesa3d.org](https://www.mesa3d.org) | — | see Mesa's docs |
| **wut / devkitPro** | Wii U toolchain and runtime | [devkitPro](https://devkitpro.org), [wut](https://github.com/devkitPro/wut) | — | see upstream |

gx2gl tracks the `main` branch of our fork, which carries every fix found
porting Taisei and Yamagi Quake II. CafeGLSL tracks the `geometry-shaders`
branch of our fork, which adds geometry shader support on top of `main`.

When you ship a binary built with CafeGL, include the license notices of
gx2gl, CafeGLSL and Mesa alongside it. `scripts/build-wiiu.sh` copies them
into `dist/wiiu/licenses/` for you.
