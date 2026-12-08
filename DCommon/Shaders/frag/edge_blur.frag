#version 450

// DEdgeFade: a strip of a view's content, blurred and dissolved more and more toward its top.
// With columns set, blurs the strip down its columns for the pass that blurs along its rows.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float columns;
    float sigma;
    float strength;
    vec2 texels;
} ubuf;

layout(binding = 1) uniform sampler2D source;

const int PAIRS = 16;
const float REACH = 2.5;

// Gaussian, two texels per tap: the sampler's filter weighs each pair
vec4 blur(vec2 uv, vec2 texel, float sigma) {
    if (sigma < 0.05)
        return texture(source, uv);
    float falloff = -0.5 / (sigma * sigma);
    vec4 sum = texture(source, uv);
    float total = 1.0;
    for (int i = 1; i <= PAIRS; i++) {
        float first = 2.0 * float(i) - 1.0;
        if (first > sigma * REACH)
            break;
        float a = exp(falloff * first * first);
        float b = exp(falloff * (first + 1.0) * (first + 1.0));
        vec2 offset = (first + b / (a + b)) * texel;
        sum += (a + b) * (texture(source, uv + offset) + texture(source, uv - offset));
        total += 2.0 * (a + b);
    }
    return sum / total;
}

void main() {
    vec2 texel = qt_TexCoord0 * ubuf.texels;
    // Unscaled but off the pixel grid (an ancestor moved the view): one whole texel per pixel.
    // 0.39 keeps offsets of a half, third or quarter pixel clear of the rounding point
    if (ubuf.columns <= 0.0 && all(lessThan(abs(fwidth(texel) - 1.0), vec2(0.01))))
        texel = floor(texel + 0.39) + 0.5;
    texel = clamp(texel, vec2(0.5), ubuf.texels - 0.5);
    // 0 where the strip meets the view, 1 at its top
    float depth = 1.0 - texel.y / ubuf.texels.y;
    float sigma = min(ubuf.sigma * depth * depth, 2.0 * float(PAIRS) / REACH);
    vec2 uv = texel / ubuf.texels;
    if (ubuf.columns > 0.0) {
        fragColor = blur(uv, vec2(0.0, 1.0 / ubuf.texels.y), sigma);
        return;
    }
    // Gone by three quarters of the way up, so what floats over the strip stays readable
    fragColor = blur(uv, vec2(1.0 / ubuf.texels.x, 0.0), sigma) * (1.0 - ubuf.strength * smoothstep(0.0, 0.75, depth)) * ubuf.qt_Opacity;
}
