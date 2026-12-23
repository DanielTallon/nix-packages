#version 440
// Gloam's grotto: fern fronds with curled tips, mist and drifting spores.
// `cover` 0 draws only what stands in front of the wallpaper (ferns in the
// bottom corners, dark edges); 1 draws the whole grotto, roots and all.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float itemWidth;
    float itemHeight;
    float time;
    float cover;
    float boot;
    float foot;     // room kept clear at the bottom, as part of the height
    float light;    // how brightly the lamps fill the grotto, 0..1
    vec4 nightColor;
    vec4 mistColor;
    vec4 fernColor;
    vec4 lampColor;
} ubuf;

const float TAU = 6.2831853;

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

// One frond, `q` measured up from its root, `len` tall, bending to `lean`.
float frond(vec2 q, float len, float lean, float px) {
    float t = q.y / len;
    float m = 0.0;
    if (t > 0.0 && t < 1.0) {
        float a = abs(q.x - lean * t * t * len);
        m = smoothstep(px, -px, a - len * 0.008 * (1.3 - t));
        float w = len * 0.2 * pow(sin(3.14159 * (0.06 + 0.9 * t)), 0.8) * (1.0 - 0.4 * t);
        if (a < w) {
            float f = abs(fract((t - a / len * 0.6) * 24.0) - 0.5);
            float half_ = 0.4 * (1.0 - 0.75 * a / w);
            float soft = px * 24.0 / len;
            m = max(m, smoothstep(half_ + soft, half_ - soft, f));
        }
    }
    // The curled tip.
    float s = lean < 0.0 ? -1.0 : 1.0;
    float R = len * 0.055;
    vec2 c = (q - vec2(lean * len + s * R * 0.8, len - R * 0.2)) * vec2(s, 1.0);
    float d = length(c);
    if (d < R * 1.3) {
        float turn = fract(atan(c.y, -c.x) / TAU + 1.0);
        float k = abs(fract(d / (R * 0.55) - turn) - 0.5) * R * 0.55;
        m = max(m, smoothstep(px, -px, k - R * 0.13) * smoothstep(R * 1.2, R * 1.1, d));
    }
    return m;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float asp = ubuf.itemWidth / max(1.0, ubuf.itemHeight);
    vec2 p = vec2((uv.x - 0.5) * asp, 1.0 - uv.y - ubuf.foot);
    float px = 1.0 / max(1.0, ubuf.itemHeight);
    float side = clamp(abs(uv.x - 0.5) * 2.0, 0.0, 1.0);
    vec3 night = ubuf.nightColor.rgb;

    // Over the wallpaper: the edges sink into the dark.
    float edge = smoothstep(0.55, 1.25, length((uv - 0.5) * vec2(1.7, 1.5)));
    vec3 col = night;
    float al = edge * 0.72 * ubuf.boot;

    if (ubuf.cover > 0.001) {
        float mist = fbm(vec2(p.x * 1.6 + ubuf.time * 0.012, p.y * 3.0 - ubuf.time * 0.008));
        float pool = exp(-dot(p - vec2(0.0, 0.58), p - vec2(0.0, 0.58)) * 3.2);
        vec3 bg = mix(night * 0.55, ubuf.mistColor.rgb, pool * (0.42 + 0.4 * mist) + 0.1 * mist);
        // Great roots coming down, the far ones paler.
        for (int l = 0; l < 2; l++) {
            float fl = float(l);
            float root = 0.0;
            for (int i = 0; i < 7; i++) {
                float n = float(i) + fl * 11.0;
                float x = (float(i) - 3.0) * asp * 0.17 + (hash(n) - 0.5) * 0.16;
                if (abs(x) < 0.3 - fl * 0.02) x += sign(x + 0.001) * 0.24;
                float bend = (noise(vec2(p.y * 2.2, n * 3.1)) - 0.5) * 0.12;
                float wide = 0.012 + 0.022 * hash(n + 4.0) + 0.05 * pow(abs(p.y - 0.45) * 1.8, 3.0);
                root = max(root, smoothstep(0.004, -0.004, abs(p.x - x - bend) - wide * (0.7 + 0.6 * fl)));
            }
            bg = mix(bg, mix(ubuf.mistColor.rgb * 0.5, night * 0.5, 0.35 + 0.55 * fl), root * (0.55 + 0.3 * fl));
        }
        bg += ubuf.lampColor.rgb * ubuf.light * 0.16 * exp(-dot(p - vec2(0.0, 0.6), p - vec2(0.0, 0.6)) * 9.0);
        col = mix(col, bg, ubuf.cover);
        al = mix(al, 1.0, ubuf.cover);
    }

    // Ferns, back to front: low in the middle, tall at the sides.
    for (int l = 0; l < 3; l++) {
        float fl = float(l);
        for (int i = 0; i < 12; i++) {
            float n = float(i) + fl * 23.0 + 2.0;
            float x = ((float(i) + hash(n)) / 12.0 - 0.5) * asp * 1.06;
            float out_ = clamp(abs(x) / (asp * 0.5), 0.0, 1.0);
            float grow = mix(smoothstep(0.62, 1.0, out_), 0.32 + 0.68 * out_ * out_, ubuf.cover);
            float len = (0.2 + 0.2 * hash(n + 9.0)) * grow * (1.12 - 0.2 * fl) * ubuf.boot;
            if (len < 0.025 || abs(p.x - x) > len || p.y > len * 1.12) continue;
            float lean = (hash(n + 5.0) - 0.5) * 0.7 - sign(x) * 0.22;
            lean += 0.02 * sin(ubuf.time * 0.6 + n);
            float m = frond(p - vec2(x, -0.012), len, lean, px);
            vec3 fc = mix(ubuf.fernColor.rgb * 0.62, night * 0.42, fl * 0.5);
            fc += ubuf.fernColor.rgb * 0.22 * smoothstep(0.3, 1.0, p.y / len) * (1.0 - fl * 0.35);
            float fa = m * mix(0.94, 1.0, ubuf.cover);
            col = mix(col, fc, fa / max(0.001, fa + al * (1.0 - fa)));
            al = fa + al * (1.0 - fa);
        }
    }

    // Spores, rising slowly.
    float glow = 0.0;
    for (int l = 0; l < 2; l++) {
        float g = 7.0 + 5.0 * float(l);
        vec2 q = vec2(p.x + 0.02 * sin(ubuf.time * 0.3 + p.y * 9.0), p.y - ubuf.time * (0.008 + 0.005 * float(l))) * g;
        vec2 id = floor(q);
        float h = hash2(id + float(l) * 31.0);
        vec2 o = vec2(hash2(id + 3.0), hash2(id + 8.0)) * 0.6 + 0.2;
        float d = length(fract(q) - o) / g;
        glow += step(0.72, h) * (smoothstep(0.0026, 0.0008, d) + 0.16 * exp(-d * 190.0)) * (0.6 + 0.4 * sin(ubuf.time + h * 90.0));
    }
    glow *= mix(smoothstep(0.55, 1.0, side) * smoothstep(0.65, 0.05, p.y), 0.85, ubuf.cover) * ubuf.boot;
    vec3 outc = col * al + ubuf.fernColor.rgb * glow * 1.5;
    al = clamp(al + glow, 0.0, 1.0);
    // A little grain, so the dark doesn't band.
    outc += (hash2(gl_FragCoord.xy) - 0.5) / 255.0 * al;
    fragColor = vec4(min(outc, vec3(al)), al) * ubuf.qt_Opacity;
}
