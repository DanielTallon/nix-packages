#version 440
// Vesper: velvet curtains either side of the screen; whole, a tall window
// over a city in the rain at night.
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
void main() {
    vec2 uv = qt_TexCoord0;
    float asp = ubuf.itemWidth / max(1.0, ubuf.itemHeight);
    float px = 1.0 / max(1.0, ubuf.itemHeight);
    vec2 p = vec2((uv.x - 0.5) * asp, 1.0 - uv.y);
    vec3 night = ubuf.nightColor.rgb;
    vec3 col = night * 0.6;
    float al = smoothstep(0.6, 1.3, length((uv - 0.5) * vec2(1.6, 1.6))) * 0.7 * ubuf.boot;
    vec3 add = vec3(0.0);

    if (ubuf.cover > 0.001) {
        // The sky, lit from under by the city.
        float cloud = fbm(vec2(p.x * 1.7 + ubuf.time * 0.01, p.y * 3.4));
        vec3 bg = mix(ubuf.mistColor.rgb * 0.85, night * 0.7, smoothstep(0.1, 1.0, p.y + 0.3 * (cloud - 0.5)));
        // Three rows of rooftops, a few windows still lit.
        for (int l = 0; l < 3; l++) {
            float fl = float(l);
            float w = 0.13 - 0.02 * fl;
            float id = floor((p.x + fl * 0.37) / w);
            float x = fract((p.x + fl * 0.37) / w);
            float h = 0.5 - 0.11 * fl + 0.17 * hash(id + fl * 57.0);
            float spire = step(0.72, hash(id * 3.0 + fl)) * max(0.0, 0.09 * (1.0 - abs(x - 0.5) * 9.0));
            float roof = hash(id + 7.0) > 0.5 ? 0.028 * (1.0 - abs(x - 0.5) * 2.0) : 0.0;
            float m = smoothstep(px, -px, p.y - h - spire - roof);
            vec3 c = mix(ubuf.mistColor.rgb * 0.5, night * 0.38, 0.25 + 0.36 * fl);
            vec2 g = vec2(x * 7.0, p.y * 52.0);
            float win = step(0.86, hash2(floor(g) + vec2(id * 13.0, fl * 71.0))) * step(0.28, fract(g.x)) * step(fract(g.x), 0.72)
                * step(0.25, fract(g.y)) * step(fract(g.y), 0.8) * step(p.y, h - 0.02);
            // Dark in the middle, where the time and the password stand.
            c += ubuf.lightColor.rgb * win * (0.28 + 0.16 * fl) * smoothstep(0.2, 0.42, abs(p.x));
            bg = mix(bg, c, m);
        }
        // Rain on the way down.
        for (int l = 0; l < 2; l++) {
            float g = 46.0 + 34.0 * float(l);
            vec2 q = vec2(p.x + p.y * 0.05, p.y);
            float id = floor(q.x * g);
            float y = fract(q.y * (1.6 + 0.4 * hash(id)) + ubuf.time * (1.1 + 0.5 * hash(id + 3.0)) + hash(id + 9.0));
            bg += vec3(0.62, 0.66, 0.78) * smoothstep(0.1, 0.0, abs(fract(q.x * g) - 0.5)) * smoothstep(0.86, 1.0, y) * step(0.45, hash(id + 5.0)) * 0.13;
        }
        // The window's bars, and candlelight on the glass.
        float bars = smoothstep(px, -px, min(abs(abs(p.x) - 0.31) - 0.007, abs(p.y - 0.74) - 0.006));
        bg = mix(bg, night * 0.34, bars);
        bg += ubuf.lightColor.rgb * ubuf.light * 0.12 * exp(-dot(p - vec2(0.0, 0.3), p - vec2(0.0, 0.3)) * 7.0);
        // The sill.
        float sill = smoothstep(px, -px, p.y - 0.13);
        vec3 wood = mix(night * 0.55, ubuf.mistColor.rgb * 0.42, 0.35 * fbm(vec2(p.x * 3.0, p.y * 60.0)));
        wood += ubuf.lightColor.rgb * (0.05 + 0.1 * ubuf.light) * smoothstep(0.02, 0.0, abs(p.y - 0.128)) * exp(-p.x * p.x * 2.0);
        bg = mix(bg, wood, sill);
        col = mix(col, bg, ubuf.cover);
        al = mix(al, 1.0, ubuf.cover);
    }

    // Curtains, gathered at a tie two fifths up.
    float s = asp * 0.5 - abs(p.x);
    float full = mix(0.075, 0.33, ubuf.cover);
    float tie = 0.4;
    float gather = p.y > tie ? mix(0.42, 1.0, pow((p.y - tie) / (1.0 - tie), 1.5)) : mix(0.42, 0.66, pow((tie - p.y) / tie, 0.7));
    float wide = full * gather * ubuf.boot;
    if (s < wide + 0.01) {
        float across = s / max(wide, 0.001);
        float fold = 0.5 + 0.5 * sin(across * 21.0 + 1.3 * noise(vec2(across * 3.0, p.y * 2.0)) + 0.05 * sin(ubuf.time * 0.5));
        vec3 cloth = mix(ubuf.accentColor.rgb * 0.14, ubuf.accentColor.rgb * 0.5, fold * fold) * (0.5 + 0.5 * smoothstep(0.0, 0.8, across));
        cloth *= 0.72 + 0.28 * smoothstep(0.0, 0.05, abs(p.y - tie));
        cloth = mix(cloth, ubuf.lightColor.rgb * 0.62, smoothstep(0.009, 0.006, abs(p.y - tie)) * 0.85);
        cloth += ubuf.lightColor.rgb * ubuf.light * 0.07 * ubuf.cover * fold * across;
        over(col, al, cloth, smoothstep(px, -px, s - wide) * mix(0.95, 1.0, ubuf.cover));
    }
    fragColor = finish(col, al, add);
}
