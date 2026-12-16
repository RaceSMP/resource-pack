#version 330
#extension GL_ARB_separate_shader_objects : require
#include <minecraft:globals.glsl>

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
layout(location = 4) flat in ivec2 animationOrigin;
layout(location = 5) in vec2 animationUV;

vec4 samplePackedAnimation() {
    ivec4 metadata = ivec4(round(texelFetch(Sampler0, animationOrigin + ivec2(1, 0), 0) * 255.0));
    int FRAME_COUNT = metadata.r;
    int FRAME_SIZE = metadata.g;
    float FRAMES_PER_SECOND = float(metadata.b);
    int elapsedFrames = int(floor(GameTime * 1200.0 * FRAMES_PER_SECOND));
    int frame = elapsedFrames % FRAME_COUNT;
    ivec2 pixel = clamp(ivec2(floor(animationUV * float(FRAME_SIZE))), ivec2(0), ivec2(FRAME_SIZE - 1));
    int index = frame * FRAME_SIZE * FRAME_SIZE + pixel.y * FRAME_SIZE + pixel.x;
    int texel = index / 4;
    vec4 indices = texelFetch(Sampler0, animationOrigin + ivec2(texel % 192, 3 + texel / 192), 0);
    int paletteIndex = int(round(indices[index % 4] * 255.0));
    return texelFetch(Sampler0, animationOrigin + ivec2(paletteIndex % 192, 1 + paletteIndex / 192), 0);
}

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


void main() {
    #ifdef IS_GRAYSCALE
    vec4 texColor = texture(Sampler0, texCoord0).rrrr;
    #else
    vec4 texColor = texture(Sampler0, texCoord0);
    #endif

    vec4 color = texColor * vertexColor * ColorModulator;

    if (animationOrigin.x >= 0) {
        color = samplePackedAnimation() * vertexColor * ColorModulator;
    }
    if (color.a < 0.1) {
        discard;
    }

    #ifdef OIT_ALPHA_ONLY
    executeAlphaOnlyPhase(gl_FragCoord.z, color.a);
    #else
    fragColor = calculateFinalColor(color);
    #endif
}