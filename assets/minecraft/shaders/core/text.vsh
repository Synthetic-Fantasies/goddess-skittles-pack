#version 330
#extension GL_ARB_separate_shader_objects : require

#if !defined(IS_GUI) && !defined(IS_SEE_THROUGH)
#include <minecraft:fog.glsl>
#include <minecraft:sample_lightmap.glsl>
#endif

#include <minecraft:dynamictransforms.glsl>
#include <minecraft:projection.glsl>

layout(location = 0) in vec3 Position;
layout(location = 1) in vec4 Color;
layout(location = 2) in vec2 UV0;
#if !defined(IS_GUI) && !defined(IS_SEE_THROUGH)
layout(location = 3) in ivec2 UV2;
#endif

#if !defined(IS_GUI) && !defined(IS_SEE_THROUGH)
uniform sampler2D Sampler2;
layout(location = 0) out float sphericalVertexDistance;
layout(location = 1) out float cylindricalVertexDistance;
#endif

layout(location = 2) out vec4 vertexColor;
layout(location = 3) out vec2 texCoord0;

// The Star Compass's minimap (mcgen/minimap.py, plugins/starcompass MapText): where a corner of one of its glyphs
// goes on the screen, in GUI pixels. id says what the glyph is, its place along the title which pixel; a skin's
// colour says how far it turns and which map it frames.
vec3 minimapPlace(vec3 p, vec4 colour) {
    int id = int(floor(p.y / 8192.0));
    float below = p.y - float(id) * 8192.0;
    vec2 gui = vec2(2.0 / ProjMat[0][0], -2.0 / ProjMat[1][1]);
    float along = p.x - (floor(gui.x / 2.0) - 120.0);
    int k = id - 1;
    bool skin = id == 13;
    int code = skin ? int(round(colour.b * 255.0)) : k;
    int size = code % 3;
    int corner = (code % 6) / 3;
    float side = size == 0 ? 41.0 : (size == 1 ? 61.0 : 81.0);
    // the map, with room around it for its frame
    float room = 4.0 + side * 0.2000;
    vec2 at = corner == 0 ? vec2(gui.x - room - side, room) : vec2(room, room);
    if (skin) {
        // the frame: its corners around the map's middle, turned clockwise by the fraction its colour carries
        float turn = (round(colour.r * 255.0) * 256.0 + round(colour.g * 255.0)) / 65536.0 * 6.28318531;
        vec2 c = vec2(along > 1024.0 ? 1.0 : -1.0, below > 1024.0 ? 1.0 : -1.0) * side * 0.7000;
        vec2 turned = vec2(c.x * cos(turn) - c.y * sin(turn), c.x * sin(turn) + c.y * cos(turn));
        return vec3(at + vec2(side / 2.0) + turned, p.z);
    }
    if (k < 6) {
        // a pixel: its left corners fall on a multiple of the step, its right ones 8 past
        bool right = mod(along, 9.0) > 4.5;
        float slot = floor((right ? along - 8.0 : along) / 9.0 + 0.5);
        float row = floor(slot / side);
        float column = slot - row * side;
        bool bottom = below > 1024.0;
        return vec3(at + vec2(column + (right ? 1.0 : 0.0), row + (bottom ? 1.0 : 0.0)), p.z);
    }
    // the coordinates: the game's glyphs, kept as they are laid out, in a box centred under the map
    float top = 3.0 + 19.0 * floor((below - 3.0) / 19.0);
    float start = at.x + side / 2.0 - 120.0;
    return vec3(start + along, at.y + side * 1.2000 + 2.0 + below - top, p.z);
}

void main() {
    gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);

#if !defined(IS_GUI) && !defined(IS_SEE_THROUGH)
    sphericalVertexDistance = fog_spherical_distance(Position);
    cylindricalVertexDistance = fog_cylindrical_distance(Position);
    vertexColor = Color * sample_lightmap(Sampler2, UV2);
#else
    vertexColor = Color;
#endif
    texCoord0 = UV0;

    // In the GUI (its projection has no perspective), a glyph of the minimap: nothing else is ever so far down.
    if (ProjMat[2][3] == 0.0 && Position.y >= 8000.0) {
        gl_Position = ProjMat * ModelViewMat * vec4(minimapPlace(Position, Color), 1.0);
        // a skin: drawn smoothed, white, by text.fsh
        if (int(floor(Position.y / 8192.0)) == 13) vertexColor = vec4(1.0, 1.0, 1.0, -1.0);
    }
    // a settings pane's picture (mcgen/panes.py), known by the colour it is written in: left where it lies, drawn as a
    // skin is
    else if (ProjMat[2][3] == 0.0 && ivec3(round(Color.rgb * 255.0)) == ivec3(254, 1, 196)) vertexColor = vec4(1.0, 1.0, 1.0, -1.0);
    // the head of the chat window (mcgen/chatbuttons.py): the boxes that take the clicks are drawn nowhere, the pictures
    // on the window's top, from a line that only the open window has
    else if (ProjMat[2][3] == 0.0 && ivec3(round(Color.rgb * 255.0)) == ivec3(254, 1, 198)) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
    else if (ProjMat[2][3] == 0.0 && ivec3(round(Color.rgb * 255.0)) == ivec3(254, 1, 197)) {
        vertexColor = vec4(1.0, 1.0, 1.0, Color.a);
        float over = ceil(abs(2.0 / ProjMat[1][1]) - 0.01) - 40.0 - Position.y;
        float rest = mod(over + 0.5, 9.0) - 0.5;
        if (abs(rest - 7.0) < 0.1) over -= 196.0;
        else if (abs(rest) > 0.1) over = 0.0;               // a chat of another scale: its lines are not known here
        float line = floor(over / 9.0 + 0.5);
        if (line < 10.0 || line > 19.5) gl_Position = vec4(2.0, 2.0, 2.0, 1.0);
        else gl_Position = ProjMat * ModelViewMat * vec4(Position + vec3(0.0, line * 9.0, 0.0), 1.0);
    }
}
