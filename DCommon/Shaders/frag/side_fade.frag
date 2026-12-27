#version 450

// DSideFade: a view's layer, faded out toward its left and right edge and cut to rounded corners.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float fadeLength;
    float leftFade;
    float rightFade;
    float radius;
    vec2 extent;
} ubuf;

layout(binding = 1) uniform sampler2D source;

float edge(float distance, float strength) {
    return 1.0 - strength * (1.0 - clamp(distance / ubuf.fadeLength, 0.0, 1.0));
}

float cornerCoverage(vec2 at) {
    if (ubuf.radius <= 0.0)
        return 1.0;
    vec2 halfSize = ubuf.extent * 0.5;
    float radius = min(ubuf.radius, min(halfSize.x, halfSize.y));
    vec2 corner = abs(at - halfSize) - halfSize + radius;
    float distance = length(max(corner, 0.0)) + min(max(corner.x, corner.y), 0.0) - radius;
    return clamp(0.5 - distance / fwidth(at.y), 0.0, 1.0);
}

void main() {
    vec2 at = qt_TexCoord0 * ubuf.extent;
    float fade = min(edge(at.x, ubuf.leftFade), edge(ubuf.extent.x - at.x, ubuf.rightFade));
    fragColor = texture(source, qt_TexCoord0) * smoothstep(0.0, 1.0, fade) * cornerCoverage(at) * ubuf.qt_Opacity;
}
