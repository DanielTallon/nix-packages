#version 440
// Moonwake: pines and low mist at the foot of the screen; whole, a ridge
// under a cold clear sky, with something watching from the trees.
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
float pine(vec2 q, float h, float px) {
    float t = q.y / h;
    if (t < 0.0 || t > 1.0) return 0.0;
    float d = 1.0 - t;
    float tier = fract(d * 9.0 + 0.12 * sin(q.x * 90.0 / h * 0.2));
    float w = h * 0.23 * (d * 0.62 + 0.42 * tier * (0.25 + 0.75 * d)) * smoothstep(0.0, 0.03, d);
    w = t < 0.07 ? h * 0.018 : w;
    return smoothstep(px, -px, abs(q.x) - w);
}
void main() {
    vec2 uv = qt_TexCoord0;
    float asp = ubuf.itemWidth / max(1.0, ubuf.itemHeight);
    float px = 1.0 / max(1.0, ubuf.itemHeight);
    vec2 p = vec2((uv.x - 0.5) * asp, 1.0 - uv.y - ubuf.foot);
    vec3 night = ubuf.nightColor.rgb;
    vec3 col = night;
    float al = smoothstep(0.55, 1.3, length((uv - 0.5) * vec2(1.6, 1.5))) * 0.68 * ubuf.boot;
    vec3 add = vec3(0.0);

    if (ubuf.cover > 0.001) {
        vec2 mq = p - vec2(0.0, 0.8);
        float r = length(mq);
        vec3 bg = mix(ubuf.mistColor.rgb * 0.72, night * 0.75, smoothstep(0.22, 1.0, p.y));
        vec2 g = p * 58.0;
        float h = hash2(floor(g));
        float star = step(0.94, h) * smoothstep(0.11, 0.02, length(fract(g) - 0.5)) * (0.5 + 0.5 * sin(ubuf.time * 0.9 + h * 300.0));
        bg += vec3(0.8, 0.88, 1.0) * star * smoothstep(0.4, 0.75, p.y) * 0.8;
        // Cloud drifting across the moonlight.
        float cl = smoothstep(0.42, 0.85, fbm(vec2(p.x * 1.5 - ubuf.time * 0.014, p.y * 4.5)));
        float glow = exp(-r * 4.6) * (0.2 + 0.5 * ubuf.light);
        bg = mix(bg, ubuf.mistColor.rgb * (0.4 + glow), cl * 0.5);
        bg += ubuf.lightColor.rgb * glow * 0.5;
        // Hills, far to near.
        for (int l = 0; l < 3; l++) {
            float fl = float(l);
            float y = 0.42 - 0.09 * fl + 0.15 * (fbm(vec2(p.x * (1.2 + 0.5 * fl) + fl * 9.0, fl)) - 0.5) + 0.05 * sin(p.x * 2.0 + fl * 2.1);
            float trees = 0.012 * abs(fract(p.x * (62.0 - 14.0 * fl)) - 0.5) * (1.0 + hash(floor(p.x * (62.0 - 14.0 * fl)) + fl));
            vec3 c = mix(ubuf.mistColor.rgb * 0.58, night * 0.62, 0.2 + 0.36 * fl);
            c += ubuf.mistColor.rgb * 0.22 * smoothstep(0.12, 0.0, p.y - y + 0.15) * (1.0 - 0.25 * fl);
            bg = mix(bg, c, smoothstep(px, -px, p.y - y - trees));
        }
        col = mix(col, bg, ubuf.cover);
        al = mix(al, 1.0, ubuf.cover);
    }

    // Pines, back to front, tallest at the sides.
    for (int l = 0; l < 2; l++) {
        float fl = float(l);
        // Mist lies between the rows.
        float fog = fbm(vec2(p.x * 2.0 + ubuf.time * 0.03 * (1.0 + fl), p.y * 7.0 + fl * 5.0));
        over(col, al, ubuf.mistColor.rgb * 0.9, smoothstep(0.24, 0.0, p.y) * fog * mix(0.5, 0.62, ubuf.cover) * ubuf.boot);
        for (int i = 0; i < 26; i++) {
            float n = float(i) + fl * 41.0;
            float x = ((float(i) + hash(n)) / 26.0 - 0.5) * asp * 1.04;
            float side = clamp(abs(x) / (asp * 0.5), 0.0, 1.0);
            float h = (0.24 + 0.24 * hash(n + 4.0)) * mix(smoothstep(0.5, 1.0, side), 0.2 + 0.8 * side * side, ubuf.cover) * (0.86 + 0.24 * fl) * ubuf.boot;
            if (h < 0.03 || abs(p.x - x) > h * 0.3) continue;
            float sway = 0.004 * sin(ubuf.time * 0.7 + n) * p.y / h;
            vec3 c = mix(ubuf.mistColor.rgb * 0.34, night * 0.42, fl);
            c += ubuf.lightColor.rgb * 0.05 * smoothstep(0.0, 0.03, (p.x - x) * -sign(x));
            over(col, al, c, pine(p - vec2(x + sway, -0.01), h, px) * 0.97);
        }
    }
    // Eyes among the trees, now and then.
    for (int i = 0; i < 3; i++) {
        float n = float(i);
        vec2 at = vec2((i == 1 ? 0.41 : i == 0 ? -0.36 : 0.27) * asp, 0.075 + 0.022 * n);
        float open = smoothstep(0.1, 0.3, sin(ubuf.time * 0.33 + n * 2.2)) * smoothstep(0.02, 0.05, abs(fract(ubuf.time * 0.17 + n * 0.4) - 0.5));
        vec2 q = vec2(abs(p.x - at.x) - 0.0085, (p.y - at.y) * 1.7);
        float d = length(q);
        add += ubuf.lightColor.rgb * vec3(1.0, 0.86, 0.5) * (smoothstep(0.0036, 0.0018, d) + 0.12 * exp(-d * 170.0)) * open * ubuf.cover * ubuf.boot;
    }
    fragColor = finish(col, al, add);
}
