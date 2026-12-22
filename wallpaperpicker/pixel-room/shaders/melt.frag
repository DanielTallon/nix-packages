#version 440
// By chiezu, from chiezus-rice (github.com/chiezuru/chiezus-rice, quickshell/cutelock/melt.frag at
// 43dba45), shared freely by its README ("all the sounds, pixel art and shaders").
// The lock's melt: the desktop screenshot slides down in pixel columns, each starting a little later than its
// neighbours (slow waves plus jitter), with a candy-pink edge on top of every falling column.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float t;          // 0 → 1
    float cols;       // how many columns
    float rim;        // height of the pink edge (0..1 of the screen)
    vec4 rimCol;
};
layout(binding = 1) uniform sampler2D shot;

float h(float n) { return fract(sin(n * 91.345) * 47453.21); }
float wave(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(h(i), h(i + 1.0), f); }

void main() {
    float c = floor(qt_TexCoord0.x * cols);
    float d = 0.26 * wave(c * 0.12) + 0.09 * h(c + 7.0);     // when this column starts (at most 0.35)
    float p = clamp((t - d) / 0.65, 0.0, 1.0);
    float off = p * p * 1.03;                                // falls faster and faster
    float y = qt_TexCoord0.y - off;
    if (y < 0.0) { fragColor = vec4(0.0); return; }
    vec4 col = texture(shot, vec2(qt_TexCoord0.x, y));
    if (p > 0.0 && y < rim) col = vec4(rimCol.rgb, 1.0);
    fragColor = col * qt_Opacity;
}
