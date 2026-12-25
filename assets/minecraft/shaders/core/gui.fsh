#version 330
#extension GL_ARB_separate_shader_objects : require

layout(std140) uniform DynamicTransforms {
    mat4 ModelViewMat;
    mat4 TextureMat;
    vec4 ColorModulator;
    vec3 ModelOffset;
};

layout(location = 0) in vec4 vertexColor;
layout(location = 1) in vec2 at;
layout(location = 2) in vec4 corner;
layout(location = 3) in vec2 screen;

layout(location = 0) out vec4 fragColor;

const vec3 TOP = vec3(0.1137, 0.0588, 0.2275), BOTTOM = vec3(0.0510, 0.0235, 0.1255), EDGE_TOP = vec3(0.3451, 0.7451, 1.0000), EDGE_BOTTOM = vec3(1.0000, 0.1843, 0.6588), LINE = vec3(0.7804, 0.4902, 1.0000);
const float WIDE = 328.0;              // the window at the game's own setting

bool is(vec3 a, vec3 b) { return all(lessThan(abs(a - b), vec3(0.002))); }

// How much of a pixel lies inside a shape, by its distance (inside below 0), in the game's pixels.
float ink(float d) { return clamp(0.5 - d / max(fwidth(at.y), 0.0001), 0.0, 1.0); }
void lay(inout vec4 c, vec3 over, float a) { c = vec4(mix(c.rgb, over, a), max(c.a, a)); }

// The border down the left: x from the window's edge, y from its top.
void border(inout vec4 c, float x, float y, vec3 edge) {
    float mark = abs(mod(y + 4.5, 9.0) - 4.5), fifth = abs(mod(y + 22.5, 45.0) - 22.5);
    lay(c, edge, ink(x - 1.0));
    lay(c, edge, 0.9 * ink(max(mark - 0.4, x - 2.4)));
    lay(c, vec3(1.0, 0.70, 0.88), ink(max(fifth - 0.5, x - 3.6)));
}

// The window at a pixel, for a game whose text lies on grounds this opaque.
vec4 window(float opaque, float wide) {
    float down = clamp((at.y - (screen.y - 220.0)) / 180.0, 0.0, 1.0), across = at.x / wide;
    vec3 edge = mix(EDGE_TOP, EDGE_BOTTOM, down);
    float glow = 1.0 - smoothstep(2.0, 16.0, at.x);
    float a = min(1.0, opaque * 1.56) * (1.0 - 0.5 * smoothstep(0.5, 1.0, across));
    float seen = min(1.0, opaque * 1.9), top = at.y - (screen.y - 220.0), foot = screen.y - 40.0 - at.y;
    vec3 ground = mix(mix(TOP, BOTTOM, down), edge, 0.22 * glow);
    vec4 drawn = vec4(ground, 0.0);
    lay(drawn, LINE, ink(foot - 1.0) * (1.0 - smoothstep(0.3, 1.0, across)));
    lay(drawn, LINE, ink(wide - at.x - 1.0) * (1.0 - smoothstep(20.0, 85.0, top)));
    lay(drawn, LINE, ink(top - 1.0));
    if (at.x < 5.0) {
        border(drawn, at.x, top, edge);
    }
    return vec4(mix(ground, drawn.rgb, drawn.a), mix(a, seen, drawn.a));
}

// How much of it the shut window's lines draw: all at the foot, nothing from its top up, nor at its right side.
float shut(float wide) {
    return (1.0 - smoothstep(0.35, 1.0, (screen.y - 40.0 - at.y) / 90.0)) * (1.0 - smoothstep(0.5, 1.0, at.x / wide));
}

void main() {
    vec4 color = vertexColor;
    if (color.a == 0.0) {
        discard;
    }
    bool black = is(color.rgb, vec3(0.0));
    if (corner.x < 0.9999 && corner.y < 0.00001 && at.y < screen.y - 39.5) {
        float wide = at.x / max(corner.x, 0.00001);
        if (black && wide > 30.0) {
            color = window(color.a, wide);
            color.a *= shut(wide);
            if (color.a == 0.0) {
                discard;
            }
        } else if (is(color.rgb, vec3(208.0 / 255.0)) && wide < 3.0) {
            discard;
        }
    } else if (black && corner.z > 0.9999 && at.y < screen.y - 40.0) {
        if (at.x > WIDE) {
            discard;
        }
        color = window(color.a, WIDE);
        color.a = 1.0 - (1.0 - color.a) / max(1.0 - color.a * shut(WIDE), 0.001);
    } else if (black && corner.z > 0.9999) {
        vec2 half_ = vec2(screen.x * 0.5 - 2.0, 6.0);
        vec2 off = abs(at - vec2(screen.x * 0.5, screen.y - 8.0)) - (half_ - 3.0);
        float far = length(max(off, 0.0)) + min(max(off.x, off.y), 0.0) - 3.0;
        if (far > 0.0) {
            discard;
        }
        color = far > -1.0 ? vec4(mix(EDGE_TOP, EDGE_BOTTOM, at.x / screen.x), min(1.0, color.a * 1.8)) : vec4(BOTTOM, min(1.0, color.a * 1.64));
    } else if (is(color.rgb, vec3(51.0, 51.0, 170.0) / 255.0)) {
        color.rgb = EDGE_BOTTOM;
    }
    fragColor = color * ColorModulator;
}
