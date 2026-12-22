#version 440
// Pixel Room, over the wallpaper: the edges of the screen sink into the
// room's plum in big ordered-dither pixels, deepest at the corners, with
// a few still sparkles of candy pink and butter caught in the dark. Grows
// in from the corners as the theme switches on (boot 0..1).
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float itemWidth;
    float itemHeight;
    float boot;
    float cellPx;
    vec4 plum;
    vec4 pink;
    vec4 butter;
};

// Ordered dither thresholds (a 4x4 Bayer matrix), 0..1, built from the 2x2
// one so no array is needed.
float bayer2(vec2 a) {
    a = floor(a);
    return fract(dot(a, vec2(0.5, a.y * 0.75)));
}

float bayer(vec2 c) {
    return bayer2(0.5 * c) * 0.25 + bayer2(c) + 1.0 / 32.0;
}

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(41.31, 289.17))) * 15731.743);
}

void main() {
    vec2 size = vec2(itemWidth, itemHeight);
    vec2 cell = floor(qt_TexCoord0 * size / cellPx);
    vec2 uv = (cell + 0.5) * cellPx / size;
    // Distance in from the nearest edges, as a fraction of the short side.
    vec2 e = min(uv, 1.0 - uv) * size / min(size.x, size.y);
    float edge = min(e.x, e.y);
    // Near a corner: close to both edges at once.
    vec2 c2 = max(vec2(0.24) - e, 0.0) / 0.24;
    float corner = sqrt(c2.x * c2.y);
    float depth = clamp(1.0 - edge / 0.1, 0.0, 1.0) * 0.5 + corner * 0.45;
    depth *= smoothstep(0.0, 1.0, boot * 1.4 - (1.0 - corner) * 0.4);
    depth = clamp(depth, 0.0, 0.85);
    float on = step(bayer(cell), depth);
    vec4 col = plum * on * 0.9;
    // Sparkles: one in a few hundred cells, only where it's dark.
    float h = hash(cell);
    if (on > 0.5 && depth > 0.35 && h > 0.9965)
        col = (h > 0.9985 ? butter : pink) * boot;
    fragColor = col * qt_Opacity;
}
