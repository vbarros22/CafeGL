# CafeGL

**OpenGL 3.3 Core for Wii U, with GLSL shaders compiled on the console.**

CafeGL bundles two projects into one SDK you can build with a single command:

- **[gx2gl](https://github.com/vbarros22/gx2gl)**: the OpenGL 3.3 Core API, implemented on top of GX2.
- **[CafeGLSL](https://github.com/vbarros22/CafeGLSL)**: a Mesa-based GLSL compiler for GX2, linked into the library so `glCompileShader` works at runtime.

You link one library, write normal GL 3.3 code, and ship an `.rpx`. You don't need to drop a `glslcompiler.rpl` on the SD card or precompile shaders.

> Both components live here as git submodules pointing to our forks, so we can
> keep pulling upstream fixes. See [CREDITS.md](CREDITS.md) for who wrote what.

## Quick start

```sh
git clone --recursive https://github.com/vbarros22/CafeGL
cd CafeGL
```

### With Docker (recommended)

```sh
docker build -o dist .
```

### With a local devkitPro

You need devkitPPC + wut, plus `meson >= 1.4`, `ninja`, `cmake`, `bison`, `flex`, `pkg-config` and Python with `mako`, `pyyaml` and `packaging`.

```sh
./scripts/build-wiiu.sh
```

Either way you get:

```
dist/wiiu/
├── lib/libgl33_gx2_core.a      # gx2gl
├── lib/libcafeglsl.a           # CafeGLSL
├── lib/cmake/CafeGL/           # find_package(CafeGL)
├── include/{gl,GLES2,gx2gl,cafeglsl}/
├── examples/cafegl_triangle.rpx
└── licenses/
```

The first build compiles a good part of Mesa, so expect it to take a while. Later builds are incremental.

## Using it in your project

```cmake
find_package(CafeGL REQUIRED PATHS /path/to/dist/wiiu)
target_link_libraries(my_game PRIVATE CafeGL::GL)
wut_create_rpx(my_game)
```

```cpp
#include <gl/gl.h>
#include <gx2gl/present.h>
#include <whb/proc.h>

int main() {
    WHBProcInit();
    GX2GL_CreateContext();
    // ... regular OpenGL 3.3 setup ...
    while (WHBProcIsRunning()) {
        // ... draw ...
        GX2GL_Present();
    }
    WHBProcShutdown();
}
```

[`examples/triangle`](examples/triangle/main.cpp) is a complete program.

### Things every app should do

- **Read input every frame** (`VPADRead`, plus `KPADReadEx` if you support Wii Remotes), even if you ignore it. Aroma plugins such as screenshots, the plugin menu and other button combos detect buttons by hooking those calls. If an app never reads input, the plugins look broken.
- **Keep the standard loop**: `while (WHBProcIsRunning()) { ... GX2GL_Present(); }`. When the app is closed from the HOME Menu, gx2gl detects that the GPU buffers were released and skips GPU work during cleanup. Before this fix, the console froze on exit.

Note: GX2 uses a single uniform mode (registers or uniform blocks) for the vertex and pixel shader of each draw. gx2gl handles this for you, but see the [CafeGLSL README](external/CafeGLSL/README.md) if you mix in your own GX2 code.

## Precompiling shaders on PC (optional)

```sh
./scripts/build-host-compiler.sh
dist/host/bin/glslcompiler -vs shader.vert -ps shader.frag -o shaders.gsh
```

## Updating the components

```sh
git submodule update --remote external/gx2gl external/CafeGLSL
./scripts/build-wiiu.sh
git commit -am "Bump gx2gl and CafeGLSL"
```

To pull from the original authors into our forks first, add them as remotes inside each submodule (`git remote add upstream ...`) and merge there.

## Options

| CMake option | Default | Meaning |
|---|---|---|
| `CAFEGL_STATIC_COMPILER` | `ON` | Link CafeGLSL in. `OFF` makes gx2gl load `glslcompiler.rpl` from `wiiu/libs/` at runtime instead. |
| `CAFEGL_BUILD_EXAMPLES` | `ON` | Build the example `.rpx` files. |

Script variables: `CLEAN=1`, `EXAMPLES=OFF`, `JOBS=N`, `DIST=path`.

## License

The CafeGL glue (scripts, CMake, examples) is MIT. gx2gl, CafeGLSL and Mesa keep their own licenses. See [CREDITS.md](CREDITS.md).
