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

uniform sampler2D Sampler0;
layout(location = 4) flat out ivec2 animationOrigin;
layout(location = 5) out vec2 animationUV;

bool isPackedAnimation(ivec2 origin, ivec2 atlasSize) {
    if (any(lessThan(origin, ivec2(0))) || any(greaterThan(origin + ivec2(192), atlasSize))) return false;
    ivec4 magic = ivec4(round(texelFetch(Sampler0, origin, 0) * 255.0));
    if (any(notEqual(magic, ivec4(82, 65, 67, 69)))) return false;
    ivec4 timing = ivec4(round(texelFetch(Sampler0, origin + ivec2(1, 0), 0) * 255.0));
    ivec4 layoutData = ivec4(round(texelFetch(Sampler0, origin + ivec2(2, 0), 0) * 255.0));
    ivec4 footer = ivec4(round(texelFetch(Sampler0, origin + ivec2(191), 0) * 255.0));
    return timing.r > 0 && timing.g > 0 && timing.g <= 64 && timing.b > 0 && timing.a == 255
        && all(equal(layoutData, ivec4(192, 3, 1, 255)))
        && all(equal(footer, ivec4(82, 65, 67, 255)));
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
    animationOrigin = ivec2(-1);
    animationUV = vec2(0.0);
#ifndef IS_GRAYSCALE
    ivec2 atlasSize = textureSize(Sampler0, 0);
    ivec2 corner = ivec2(round(UV0 * vec2(atlasSize)));
    for (int y = 0; y < 2; ++y) {
        for (int x = 0; x < 2; ++x) {
            ivec2 candidate = corner - ivec2(x, y) * 192;
            if (isPackedAnimation(candidate, atlasSize)) {
                animationOrigin = candidate;
                animationUV = (UV0 * vec2(atlasSize) - vec2(candidate)) / 192.0;
            }
        }
    }
#endif
}