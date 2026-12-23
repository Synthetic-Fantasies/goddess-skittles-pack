#version 330
#extension GL_ARB_separate_shader_objects : require

#if !defined(IS_GUI) && !defined(IS_SEE_THROUGH)
#include <minecraft:fog.glsl>
#endif

#include <minecraft:dynamictransforms.glsl>
#include <minecraft:oit.glsl>

uniform sampler2D Sampler0;

#if !defined(IS_GUI) && !defined(IS_SEE_THROUGH)
layout(location = 0) in float sphericalVertexDistance;
layout(location = 1) in float cylindricalVertexDistance;
#endif

layout(location = 2) in vec4 vertexColor;
layout(location = 3) in vec2 texCoord0;

#ifndef OIT_ALPHA_ONLY
layout(location = 0) out vec4 fragColor;
#endif

vec4 calculateFinalColor(vec4 color) {
    #ifdef OIT_ACCUMULATE
    color = sampleColorForAccumulation(color);
    #endif

    #if !defined(IS_SEE_THROUGH) && !defined(IS_GUI)

    #ifdef OIT_ACCUMULATE
    vec4 fogColor = vec4(FogColor.rgb * color.a, FogColor.a);
    #else
    vec4 fogColor = FogColor;
    #endif

    color = apply_fog(color, sphericalVertexDistance, cylindricalVertexDistance, FogEnvironmentalStart, FogEnvironmentalEnd, FogRenderDistanceStart, FogRenderDistanceEnd, fogColor);
    #endif

    return color;
}

// A texel of the glyph's page, premultiplied, and four of them blended where uv falls between them.
vec4 minimapTexel(ivec2 t, ivec2 size) {
    vec4 c = texelFetch(Sampler0, clamp(t, ivec2(0), size - 1), 0);
    return vec4(c.rgb * c.a, c.a);
}

vec4 minimapBlend(vec2 uv, ivec2 size) {
    vec2 t = uv * vec2(size) - 0.5;
    ivec2 i = ivec2(floor(t));
    vec2 f = t - floor(t);
    vec4 top = mix(minimapTexel(i, size), minimapTexel(i + ivec2(1, 0), size), f.x);
    vec4 bottom = mix(minimapTexel(i + ivec2(0, 1), size), minimapTexel(i + ivec2(1, 1), size), f.x);
    return mix(top, bottom, f.y);
}

vec4 minimapSmooth(vec2 uv, vec2 dx, vec2 dy) {
    ivec2 size = textureSize(Sampler0, 0);
    vec4 sum = vec4(0.0);
    for (int a = 0; a < 4; a++) {
        for (int b = 0; b < 4; b++) {
            sum += minimapBlend(uv + dx * ((float(a) + 0.5) / 4.0 - 0.5) + dy * ((float(b) + 0.5) / 4.0 - 0.5), size);
        }
    }
    sum /= 16.0;
    return sum.a > 0.0 ? vec4(sum.rgb / sum.a, sum.a) : vec4(0.0);
}

void main() {
    // taken before any branch: a derivative is only sure where every pixel around runs the same code
    vec2 dx = dFdx(texCoord0);
    vec2 dy = dFdy(texCoord0);
    vec4 color;
    if (vertexColor.a < -0.5) {
        color = minimapSmooth(texCoord0, dx, dy) * ColorModulator;
        if (color.a < 0.01) {
            discard;
        }
    } else {
        #ifdef IS_GRAYSCALE
        vec4 texColor = texture(Sampler0, texCoord0).rrrr;
        #else
        vec4 texColor = texture(Sampler0, texCoord0);
        #endif

        color = texColor * vertexColor * ColorModulator;

        if (color.a < 0.1) {
            discard;
        }
    }

    #ifdef OIT_ALPHA_ONLY
    executeAlphaOnlyPhase(gl_FragCoord.z, color.a);
    #else
    fragColor = calculateFinalColor(color);
    #endif
}
