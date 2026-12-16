#version 450

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float widthPx;
    float heightPx;
} ubuf;

layout(binding = 1) uniform sampler2D source;

void main() {
    vec2 size = vec2(ubuf.widthPx, ubuf.heightPx);
    vec2 fromCenter = (qt_TexCoord0 - 0.5) * size;
    float coverage = clamp(min(size.x, size.y) * 0.5 - length(fromCenter) + 0.5, 0.0, 1.0);
    fragColor = texture(source, qt_TexCoord0) * coverage * ubuf.qt_Opacity;
}
