// CafeGL example: a colored triangle on the TV, mirrored to the GamePad.
// The GLSL below is compiled on the console at runtime by CafeGLSL.

#include <gl/gl.h>
#include <gx2gl/present.h>

#include <coreinit/debug.h>
#include <padscore/kpad.h>
#include <vpad/input.h>
#include <whb/gfx.h>
#include <whb/proc.h>

static const char *kVertexSrc = R"(#version 330 core
layout(location = 0) in vec2 aPos;
layout(location = 1) in vec3 aColor;
out vec3 vColor;
void main() {
    vColor = aColor;
    gl_Position = vec4(aPos, 0.0, 1.0);
}
)";

static const char *kFragmentSrc = R"(#version 330 core
in vec3 vColor;
out vec4 FragColor;
void main() {
    FragColor = vec4(vColor, 1.0);
}
)";

// Read the GamePad and Wii Remotes every frame, even if the app ignores them.
// Aroma plugins (screenshots, the plugin menu, any button combo) hook
// VPADRead/WPADRead to see the buttons: an app that never reads input
// makes them all look broken.
static void poll_input() {
    VPADStatus vpad;
    VPADReadError vpad_error;
    VPADRead(VPAD_CHAN_0, &vpad, 1, &vpad_error);

    KPADStatus kpad;
    KPADError kpad_error;
    for (int chan = 0; chan < 4; ++chan) {
        KPADReadEx((KPADChan)chan, &kpad, 1, &kpad_error);
    }
}

static GLuint compile(GLenum type, const char *src) {
    GLuint shader = glCreateShader(type);
    glShaderSource(shader, 1, &src, nullptr);
    glCompileShader(shader);

    GLint ok = GL_FALSE;
    glGetShaderiv(shader, GL_COMPILE_STATUS, &ok);
    if (!ok) {
        char log[1024] = {0};
        glGetShaderInfoLog(shader, sizeof(log), nullptr, log);
        OSReport("[cafegl] shader compile failed: %s\n", log);
    }
    return shader;
}

static GLuint link(GLuint vs, GLuint fs) {
    GLuint program = glCreateProgram();
    glAttachShader(program, vs);
    glAttachShader(program, fs);
    glLinkProgram(program);

    GLint ok = GL_FALSE;
    glGetProgramiv(program, GL_LINK_STATUS, &ok);
    if (!ok) {
        char log[1024] = {0};
        glGetProgramInfoLog(program, sizeof(log), nullptr, log);
        OSReport("[cafegl] program link failed: %s\n", log);
    }
    glDeleteShader(vs);
    glDeleteShader(fs);
    return program;
}

int main(int, char **) {
    WHBProcInit();
    KPADInit();

    GX2GL_Context ctx = GX2GL_CreateContext();
    if (!ctx) {
        OSReport("[cafegl] GX2GL_CreateContext failed\n");
        WHBProcShutdown();
        return -1;
    }
    GX2GL_SetSwapInterval(1);
    GX2GL_SetAutomaticDRCEnabled(1);  // show the TV image on the GamePad too

    GLuint program = link(compile(GL_VERTEX_SHADER, kVertexSrc),
                          compile(GL_FRAGMENT_SHADER, kFragmentSrc));

    //  x      y     r     g     b
    static const float kVertices[] = {
         0.0f,  0.6f, 1.0f, 0.2f, 0.2f,
        -0.6f, -0.5f, 0.2f, 1.0f, 0.2f,
         0.6f, -0.5f, 0.2f, 0.4f, 1.0f,
    };

    GLuint vao = 0, vbo = 0;
    glGenVertexArrays(1, &vao);
    glBindVertexArray(vao);
    glGenBuffers(1, &vbo);
    glBindBuffer(GL_ARRAY_BUFFER, vbo);
    glBufferData(GL_ARRAY_BUFFER, sizeof(kVertices), kVertices, GL_STATIC_DRAW);
    glVertexAttribPointer(0, 2, GL_FLOAT, GL_FALSE, 5 * sizeof(float), (void *)0);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(1, 3, GL_FLOAT, GL_FALSE, 5 * sizeof(float),
                          (void *)(2 * sizeof(float)));
    glEnableVertexAttribArray(1);

    // WHBProcIsRunning() returns false once the app is closed from the
    // HOME Menu. By then the GPU buffers are gone; gx2gl knows this and
    // skips the GPU work in the cleanup below.
    while (WHBProcIsRunning()) {
        poll_input();
        GX2GL_BeginFrame();  // no-op if a frame is already open

        // The TV buffer follows the console's video setting (720p, 1080p...),
        // so ask for its size instead of assuming one.
        GX2ColorBuffer *tv = WHBGfxGetTVColourBuffer();
        if (tv && tv->surface.width > 0 && tv->surface.height > 0) {
            glViewport(0, 0, (GLsizei)tv->surface.width, (GLsizei)tv->surface.height);
        }
        glClearColor(0.08f, 0.08f, 0.12f, 1.0f);
        glClear(GL_COLOR_BUFFER_BIT);

        glUseProgram(program);
        glBindVertexArray(vao);
        glDrawArrays(GL_TRIANGLES, 0, 3);

        GX2GL_Present();  // flips and opens the next frame
    }

    glDeleteBuffers(1, &vbo);
    glDeleteVertexArrays(1, &vao);
    glDeleteProgram(program);
    GX2GL_MakeCurrent(nullptr);
    GX2GL_DeleteContext(ctx);

    KPADShutdown();
    WHBProcShutdown();
    return 0;
}
