#version 440
// Briar: thorned vines up the sides of the screen; whole, a garden long
// overgrown, and a door standing ajar at the end of its path.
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
// One vine running along `t`, `s` away from the edge it follows: x, the stem
// with its thorns and leaves; y, its small flowers.
vec2 vine(float t, float s, float seed, float swell, float px) {
    float c = swell * (0.5 + 0.32 * sin(t * 7.0 + seed) + 0.18 * sin(t * 17.0 + seed * 2.3));
    float dc = swell * (2.24 * cos(t * 7.0 + seed) + 3.06 * cos(t * 17.0 + seed * 2.3));
    float d = (s - c) / sqrt(1.0 + dc * dc);
    float m = smoothstep(px, -px, abs(d) - 0.0034);
    float id = floor(t / 0.046);
    float u = (fract(t / 0.046) - 0.5) * 0.046;
    float dd = d * (hash(id + seed) > 0.5 ? 1.0 : -1.0);
    if (dd > 0.0 && dd < 0.016)
        m = max(m, smoothstep(px, -px, abs(u - dd * 0.4) - 0.0048 * (1.0 - dd / 0.016)));
    id = floor(t / 0.11);
    u = (fract(t / 0.11) - 0.5) * 0.11;
    dd = d * (hash(id * 1.7 + seed) > 0.5 ? 1.0 : -1.0);
    vec2 q = mat2(0.8, -0.6, 0.6, 0.8) * vec2(u, dd - 0.019);
    float leaf = 0.0085 * (1.0 - pow(abs(q.y) / 0.02, 2.0));
    if (abs(q.y) < 0.02) m = max(m, smoothstep(px, -px, abs(q.x) - leaf) * (abs(q.x) < 0.0009 ? 0.6 : 1.0));
    id = floor(t / 0.31 + seed);
    u = (fract(t / 0.31 + seed) - 0.5) * 0.31;
    float r = length(vec2(u, d));
    float a = atan(d, u) + id;
    float bloom = smoothstep(px, -px, r - 0.017 * (0.62 + 0.38 * abs(cos(a * 2.5)))) * (0.55 + 0.45 * smoothstep(0.003, 0.006, r));
    return vec2(m, bloom);
}
void main() {
    vec2 uv = qt_TexCoord0;
    float asp = ubuf.itemWidth / max(1.0, ubuf.itemHeight);
    float px = 1.0 / max(1.0, ubuf.itemHeight);
    vec2 p = vec2((uv.x - 0.5) * asp, 1.0 - uv.y - ubuf.foot);
    vec3 night = ubuf.nightColor.rgb;
    vec3 col = night;
    float al = smoothstep(0.55, 1.3, length((uv - 0.5) * vec2(1.6, 1.5))) * 0.72 * ubuf.boot;
    vec3 add = vec3(0.0);

    if (ubuf.cover > 0.001) {
        vec2 door = vec2(0.0, 0.12);
        float dr = length((p - door - vec2(0.0, 0.08)) * vec2(1.0, 0.8));
        float lit = 0.45 + 0.55 * ubuf.light;
        vec3 bg = mix(ubuf.mistColor.rgb * 0.62, night, smoothstep(0.05, 0.75, dr));
        bg += ubuf.lightColor.rgb * exp(-dr * 11.0) * 0.32 * lit;
        // The path, and the light lying along it.
        float ground = smoothstep(px, -px, p.y - door.y);
        float along = door.y - p.y;
        float path = smoothstep(0.02, -0.02, abs(p.x - 0.05 * sin(along * 16.0) * along * 4.0) - 0.045 - along * 1.1);
        vec3 earth = mix(night * 0.55, ubuf.mistColor.rgb * 0.5, path * (0.45 + 0.4 * noise(vec2(p.x * 40.0, p.y * 110.0))));
        earth += ubuf.lightColor.rgb * lit * 0.3 * smoothstep(0.05, -0.02, abs(p.x - 0.02) - 0.02 - along * 0.6) * exp(-along * 13.0);
        bg = mix(bg, earth, ground);
        // The door: a stone arch, one leaf open on the light.
        vec2 q = p - door;
        float w = 0.05;
        float arch = q.y > 0.11 ? length(vec2(q.x, q.y - 0.11)) - w : abs(q.x) - w;
        float up = step(0.0, q.y);
        bg = mix(bg, ubuf.mistColor.rgb * 0.42, smoothstep(px, -px, arch - 0.013) * up);
        vec3 leaf = night * (0.75 + 0.2 * step(0.12, fract(q.x * 70.0)));
        vec3 beyond = mix(ubuf.lightColor.rgb, vec3(1.0, 0.95, 0.85), 0.5) * (0.6 + 0.4 * lit);
        bg = mix(bg, mix(leaf, beyond, smoothstep(-px, px, q.x + 0.006 + 0.05 * q.y)), smoothstep(px, -px, arch) * up);
        // Arches of bramble, one behind another.
        for (int l = 0; l < 5; l++) {
            float fl = float(l);
            vec2 e = (p - vec2(0.03 * sin(fl * 2.4), 0.2)) / vec2(0.2 + 0.15 * fl, 0.27 + 0.13 * fl);
            float a = atan(e.y, e.x);
            vec2 ring = vec2(cos(a), sin(a));
            float rag = 0.34 * (fbm(ring * 3.0 + fl * 7.0) - 0.45) + 0.09 * abs(fract(a * (9.0 + 2.0 * fl)) - 0.5) + 0.004 * sin(ubuf.time * 0.6 + fl + a * 5.0);
            float d = length(e) - 1.0 - rag;
            vec3 c = mix(ubuf.mistColor.rgb * 0.52, night * 0.42, fl / 4.0);
            // Stems showing in the thicket.
            float stems = smoothstep(0.045, 0.0, abs(noise(ring * 5.0 + vec2(d * 5.0, fl * 3.0)) - 0.5));
            c *= 1.0 + 0.35 * stems;
            c += ubuf.lightColor.rgb * 0.09 * lit * smoothstep(0.09, 0.0, d) * (1.0 - fl * 0.2);
            bg = mix(bg, c, smoothstep(-0.008, 0.008, d) * smoothstep(-0.02, 0.05, p.y - 0.115 + 0.028 * fl));
        }
        col = mix(col, bg, ubuf.cover);
        al = mix(al, 1.0, ubuf.cover);
    }

    // The vines, back to front, thickest at the foot.
    float s = asp * 0.5 - abs(p.x);
    float side = sign(p.x);
    float sway = 0.0022 * sin(ubuf.time * 0.5 + p.y * 5.0);
    for (int l = 0; l < 3; l++) {
        float fl = float(l);
        float seed = fl * 2.7 + side * 1.3 + 4.0;
        float swell = (0.05 + 0.022 * fl) * mix(1.0, 1.7, ubuf.cover) * (0.75 + 1.1 * pow(1.0 - clamp(p.y, 0.0, 1.0), 2.0));
        vec2 v = vine(p.y, s + sway, seed, swell, px) * step(p.y, ubuf.boot * 1.1);
        // Along the foot of the screen, thinning out towards the middle.
        float reach = smoothstep(0.62, 0.2, s / (asp * 0.5)) * ubuf.boot;
        vec2 f = vine(s, p.y + 0.004 + sway, seed + 9.0, (0.07 + 0.03 * fl) * reach + 0.001, px) * step(0.06, reach);
        v = max(v, f);
        vec3 c = mix(ubuf.mistColor.rgb * 0.55, night * 0.5, fl * 0.5);
        c += ubuf.mistColor.rgb * 0.12;
        over(col, al, c, v.x * 0.96);
        over(col, al, mix(ubuf.accentColor.rgb, ubuf.lightColor.rgb, 0.35 + 0.3 * fl), v.y * 0.95);
    }

    // Petals coming down, and small lights among the leaves.
    for (int i = 0; i < 12; i++) {
        float n = float(i);
        float fall = fract(hash(n) - ubuf.time * (0.012 + 0.01 * hash(n + 2.0)));
        vec2 at = vec2((hash(n + 5.0) - 0.5) * asp + 0.05 * sin(ubuf.time * 0.5 + n), fall);
        float turn = ubuf.time * 0.6 + n * 2.0;
        vec2 q = mat2(cos(turn), -sin(turn), sin(turn), cos(turn)) * (p - at);
        over(col, al, mix(ubuf.accentColor.rgb, ubuf.lightColor.rgb, 0.5), smoothstep(px, -px, length(q * vec2(1.0, 1.9)) - 0.0062) * 0.75 * ubuf.cover * ubuf.boot);
        vec2 g = vec2((hash(n + 11.0) - 0.5) * asp + 0.03 * sin(ubuf.time * 0.3 + n * 4.0), 0.06 + 0.42 * hash(n + 17.0) + 0.02 * sin(ubuf.time * 0.4 + n));
        float d = length(p - g);
        add += vec3(1.0, 0.93, 0.72) * (smoothstep(0.0024, 0.0008, d) + 0.14 * exp(-d * 150.0)) * (0.5 + 0.5 * sin(ubuf.time * 0.9 + n * 1.9)) * ubuf.cover * ubuf.boot;
    }
    fragColor = finish(col, al, add);
}
