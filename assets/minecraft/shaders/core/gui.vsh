#version 330
#extension GL_ARB_separate_shader_objects : require

layout(std140) uniform DynamicTransforms {
    mat4 ModelViewMat;
    mat4 TextureMat;
    vec4 ColorModulator;
    vec3 ModelOffset;
};
layout(std140) uniform Projection {
    mat4 ProjMat;
};

layout(location = 0) in vec3 Position;
layout(location = 1) in vec4 Color;

layout(location = 0) out vec4 vertexColor;
layout(location = 1) out vec2 at;      // where on the screen, in the game's own pixels
layout(location = 2) out vec4 corner;  // off x 0; on the right or bottom edge; a corner of the typing box; unused
layout(location = 3) out vec2 screen;

bool same(float a, float b) { return abs(a - b) < 0.01; }

void main() {
    gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);
    vertexColor = Color;
    at = Position.xy;
    screen = ceil(abs(vec2(2.0 / ProjMat[0][0], 2.0 / ProjMat[1][1])) - 0.01);
    bool box = (same(at.x, 2.0) || same(at.x, screen.x - 2.0)) && (same(at.y, screen.y - 14.0) || same(at.y, screen.y - 2.0));
    box = box && all(lessThan(Color.rgb, vec3(0.002)));
    if (box) {                         // over the window too: its top corners to the window's top, its sides to the screen's
        at = vec2(at.x < screen.x * 0.5 ? 0.0 : screen.x, at.y < screen.y - 8.0 ? screen.y - 220.0 : at.y);
        gl_Position = ProjMat * ModelViewMat * vec4(at, Position.z, 1.0);
    }
    corner = vec4(same(at.x, 0.0) ? 0.0 : 1.0, at.x > screen.x - 0.01 || at.y > screen.y - 0.01 ? 1.0 : 0.0, box ? 1.0 : 0.0, 0.0);
}
