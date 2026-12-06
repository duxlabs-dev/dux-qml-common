#version 450

// DEdgeFade: a view's picture, blurred more and more and dissolved in a band at each scrolled
// edge. With columns set, blurs both bands down their columns into one texture, top over bottom.

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float columns;
    float sigma;
    vec2 texels;
    vec2 strength;
    vec4 band;
} ubuf;

layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D soft;

const int PAIRS = 16;
const float REACH = 2.5;

// Gaussian, two texels per tap: the sampler's filter weighs each pair
vec4 blur(sampler2D image, vec2 uv, vec2 texel, float sigma) {
    if (sigma < 0.05)
        return texture(image, uv);
    float falloff = -0.5 / (sigma * sigma);
    vec4 sum = texture(image, uv);
    float total = 1.0;
    for (int i = 1; i <= PAIRS; i++) {
        float first = 2.0 * float(i) - 1.0;
        if (first > sigma * REACH)
            break;
        float a = exp(falloff * first * first);
        float b = exp(falloff * (first + 1.0) * (first + 1.0));
        vec2 offset = (first + b / (a + b)) * texel;
        sum += (a + b) * (texture(image, uv + offset) + texture(image, uv - offset));
        total += 2.0 * (a + b);
    }
    return sum / total;
}

float spread(float strength, float depth) {
    return min(strength * ubuf.sigma * depth * sqrt(depth), 2.0 * float(PAIRS) / REACH);
}

void main() {
    float rows = ubuf.band.w;
    float span = ubuf.texels.x - 2.0 * ubuf.band.x;
    if (ubuf.columns > 0.0) {
        float row = qt_TexCoord0.y * 2.0 * rows;
        bool bottom = row >= rows;
        float depth = bottom ? (row - rows) / rows : 1.0 - row / rows;
        vec2 texel = vec2(ubuf.band.x + qt_TexCoord0.x * span, bottom ? ubuf.band.z + row - rows : ubuf.band.y + row);
        fragColor = blur(source, texel / ubuf.texels, vec2(0.0, 1.0 / ubuf.texels.y), spread(bottom ? ubuf.strength.y : ubuf.strength.x, depth));
        return;
    }
    // Unscaled but off the pixel grid (an ancestor moved the view): one whole texel per pixel.
    // 0.39 keeps offsets of a half, third or quarter pixel clear of the rounding point
    vec2 texel = qt_TexCoord0 * ubuf.texels;
    if (all(lessThan(abs(fwidth(texel) - 1.0), vec2(0.01))))
        texel = floor(texel + 0.39) + 0.5;
    texel = clamp(texel, vec2(0.5), ubuf.texels - 0.5);
    float x = texel.x - ubuf.band.x;
    float top = texel.y - ubuf.band.y;
    float bottom = texel.y - ubuf.band.z;
    bool inTop = ubuf.strength.x > 0.0 && top > 0.0 && top < rows;
    bool inBottom = ubuf.strength.y > 0.0 && bottom > 0.0 && bottom < rows;
    if (x < 0.0 || x > span || !(inTop || inBottom)) {
        fragColor = texture(source, texel / ubuf.texels) * ubuf.qt_Opacity;
        return;
    }
    float row = inTop ? top : bottom;
    float depth = inTop ? 1.0 - row / rows : row / rows;
    float strength = inTop ? ubuf.strength.x : ubuf.strength.y;
    // The bands share a texture: a row must not sample into the other one
    vec2 uv = vec2(x / span, (clamp(row, 0.5, rows - 0.5) + (inTop ? 0.0 : rows)) / (2.0 * rows));
    vec4 color = blur(soft, uv, vec2(1.0 / span, 0.0), spread(strength, depth));
    fragColor = color * (1.0 - strength * smoothstep(0.0, 1.0, depth)) * ubuf.qt_Opacity;
}
