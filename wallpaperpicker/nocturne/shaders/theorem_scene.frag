#version 440
// Theorem: compass arcs and ruled lines in the corners of the screen;
// whole, a slate where a great construction slowly turns.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float itemWidth;
    float itemHeight;
    float time;
    float cover;    // 0: only what stands in front of the wallpaper; 1: the whole place
    float boot;
    float foot;     // room kept clear at the bottom, as part of the height
    float light;    // how brightly the place is lit, 0..1
    vec4 nightColor;
    vec4 mistColor;
    vec4 accentColor;
    vec4 lightColor;
} ubuf;

float hash(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x),
               mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) { v += a * noise(p); p = p * 2.03 + 7.7; a *= 0.5; }
    return v;
}
// Lays `c` (amount `k`) over what's there.
void over(inout vec3 col, inout float al, vec3 c, float k) {
    float n = k + al * (1.0 - k);
    col = mix(col, c, k / max(n, 0.001));
    al = n;
}
vec4 finish(vec3 col, float al, vec3 add) {
    vec3 o = col * al + add;
    al = clamp(al + max(add.r, max(add.g, add.b)), 0.0, 1.0);
    o += (hash2(gl_FragCoord.xy) - 0.5) / 255.0 * al;
    return vec4(clamp(o, vec3(0.0), vec3(al)), al) * ubuf.qt_Opacity;
}
const float TAU = 6.2831853;
float line(float d, float w, float px) { return smoothstep(w + px, w - px, abs(d)); }
float ruled(vec2 q, vec2 a, vec2 b, float px) {
    vec2 ab = b - a;
    float t = clamp(dot(q - a, ab) / dot(ab, ab), 0.0, 1.0);
    return smoothstep(px * 1.5, 0.0, length(q - a - ab * t));
}
// A construction of radius `R`: rings, degrees, and a figure of `n` sides
// ruled corner to corner, drawn as far as `k`.
float figure(vec2 q, float R, float turn, float n, float skip, float k, float px) {
    float d = length(q);
    if (d > R * 1.2) return 0.0;
    float a = atan(q.y, q.x) + turn;
    float drawn = step(fract(a / TAU + 0.5), k);
    float m = (line(d - R, px * 0.6, px) + 0.6 * line(d - R * 1.07, px * 0.4, px)) * drawn;
    float tick = step(abs(fract(a / TAU * 72.0) - 0.5), 0.07 * R / max(d, 0.01));
    m += 0.45 * tick * step(R * 1.07, d) * step(d, R * (mod(floor(a / TAU * 72.0), 6.0) < 0.5 ? 1.15 : 1.1)) * drawn;
    for (int i = 0; i < 12; i++) {
        if (float(i) >= n || float(i) > n * k) break;
        float u = TAU * float(i) / n - turn;
        float v = u + TAU * skip / n;
        m += 0.7 * ruled(q, vec2(cos(u), sin(u)) * R, vec2(cos(v), sin(v)) * R, px);
    }
    return min(m, 1.3);
}
void main() {
    vec2 uv = qt_TexCoord0;
    float asp = ubuf.itemWidth / max(1.0, ubuf.itemHeight);
    float px = 1.0 / max(1.0, ubuf.itemHeight);
    vec2 p = vec2((uv.x - 0.5) * asp, 0.5 - uv.y);
    vec3 night = ubuf.nightColor.rgb;
    float t = ubuf.time * 0.02;
    vec3 col = night;
    float al = smoothstep(0.55, 1.3, length((uv - 0.5) * vec2(1.6, 1.5))) * 0.74 * ubuf.boot;
    vec3 add = vec3(0.0);
    if (ubuf.cover > 0.001) {
        float smoke = fbm(p * 2.2 + vec2(ubuf.time * 0.012, 0.0));
        float pool = exp(-dot(p, p) * 3.0);
        vec3 bg = mix(night * 0.7, ubuf.mistColor.rgb, pool * (0.3 + 0.45 * smoke) + 0.09 * smoke);
        // Chalk dust wiped across the slate.
        bg += 0.022 * fbm(vec2(p.x * 3.0 + p.y * 5.0, p.y * 42.0 - p.x * 30.0));
        bg += ubuf.lightColor.rgb * ubuf.light * 0.1 * exp(-dot(p - vec2(0.0, 0.25), p - vec2(0.0, 0.25)) * 9.0);
        col = mix(col, bg, ubuf.cover);
        al = mix(al, 1.0, ubuf.cover);
        float big = figure(p, 0.62, t, 9.0, 4.0, ubuf.boot, px) * 0.17 + figure(p, 0.44, -t * 1.6, 7.0, 2.0, ubuf.boot, px) * 0.13;
        add += ubuf.accentColor.rgb * big * ubuf.cover;
    }
    // The corners.
    vec2 c1 = vec2(-asp * 0.5, -0.5 + ubuf.foot), c2 = vec2(asp * 0.5, -0.5 + ubuf.foot);
    float f = figure(p - c1, 0.3, 0.2 + t, 8.0, 3.0, ubuf.boot, px) + figure(p - c2, 0.38, 0.5 - t, 11.0, 4.0, ubuf.boot, px)
        + 0.6 * figure(p - c1 - vec2(0.3, 0.0), 0.12, 1.0 - t, 6.0, 2.0, ubuf.boot, px);
    // Dark behind the lines, so they read on a bright wallpaper.
    float back = max(smoothstep(0.42, 0.1, length(p - c1)), smoothstep(0.52, 0.12, length(p - c2)));
    over(col, al, night, back * 0.8 * ubuf.boot * (1.0 - ubuf.cover));
    add += ubuf.accentColor.rgb * f * mix(0.72, 0.5, ubuf.cover);
    // Motes of light where the lines were.
    vec2 g = vec2(p.x + 0.02 * sin(ubuf.time * 0.4 + p.y * 7.0), p.y + ubuf.time * 0.006) * 9.0;
    float h = hash2(floor(g));
    float d = length(fract(g) - 0.2 - 0.6 * vec2(hash2(floor(g) + 3.0), hash2(floor(g) + 8.0))) / 9.0;
    add += ubuf.lightColor.rgb * step(0.7, h) * (smoothstep(0.0022, 0.0006, d) + 0.12 * exp(-d * 210.0)) * (0.5 + 0.5 * sin(ubuf.time + h * 80.0)) * mix(back, 0.8, ubuf.cover) * ubuf.boot;
    fragColor = finish(col, al, add);
}
