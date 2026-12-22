#version 440
// By chiezu, from chiezus-rice (github.com/chiezuru/chiezus-rice, quickshell/wall/dissolve.frag at
// 43dba45), shared freely by its README ("all the sounds, pixel art and shaders").
// the old wallpaper breaks into pixel blocks, from the bottom left to the top right
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float progress; vec2 size; vec4 tint; };
layout(binding = 1) uniform sampler2D src;
void main() {
    vec2 n = ceil(size / 20.0), c = floor(qt_TexCoord0 * size / 20.0);
    float h = fract(sin(dot(c, vec2(12.9898, 78.233))) * 43758.5453);
    float v = (c.x / n.x + 1.0 - c.y / n.y) * 0.32 + h * 0.34;
    float p = progress * 1.06;
    vec4 col = texture(src, qt_TexCoord0);
    if (v < p - 0.05) col = vec4(0.0);
    else if (v < p) col = tint;
    fragColor = col * qt_Opacity;
}
