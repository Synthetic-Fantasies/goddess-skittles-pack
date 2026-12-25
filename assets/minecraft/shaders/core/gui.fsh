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

const vec3 TOP = vec3(0.1137, 0.0588, 0.2275), BOTTOM = vec3(0.0510, 0.0235, 0.1255), EDGE_TOP = vec3(0.3451, 0.7451, 1.0000), EDGE_BOTTOM = vec3(1.0000, 0.1843, 0.6588);

bool is(vec3 a, vec3 b) { return all(lessThan(abs(a - b), vec3(0.002))); }

void main() {
    vec4 color = vertexColor;
    if (color.a == 0.0) {
        discard;
    }
    bool black = is(color.rgb, vec3(0.0));
    float down = clamp((at.y - (screen.y - 220.0)) / 180.0, 0.0, 1.0);
    vec3 edge = mix(EDGE_TOP, EDGE_BOTTOM, down);
    if (corner.x < 0.9999 && corner.y < 0.00001 && at.y < screen.y - 39.5) {
        float wide = at.x / max(corner.x, 0.00001);
        if (black && wide > 30.0) {
            float fade = smoothstep(0.5, 1.0, corner.x);
            float glow = 1.0 - smoothstep(2.0, 16.0, at.x);
            float a = min(1.0, color.a * 1.56) * (1.0 - 0.5 * fade);
            color = at.x < 2.0 ? vec4(edge, min(1.0, color.a * 1.9)) : vec4(mix(mix(TOP, BOTTOM, down), edge, 0.22 * glow), a);
        } else if (is(color.rgb, vec3(208.0 / 255.0)) && wide < 3.0) {
            discard;
        }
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
