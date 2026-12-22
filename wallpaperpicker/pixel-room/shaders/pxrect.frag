#version 440
// By chiezu, from chiezus-rice (github.com/chiezuru/chiezus-rice, quickshell/overview/pixelui/pxrect.frag at
// 43dba45), shared freely by its README ("all the sounds, pixel art and shaders").
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity;
    float pxz_lineW; float pxz_across; float pxz_at4;
    vec4 pxz_radii; vec4 pxz_at; vec4 pxz_line; vec4 pxz_c0; vec4 pxz_c1; vec4 pxz_c2; vec4 pxz_c3; vec4 pxz_c4;
    vec2 pxz_px;
};
// inside a rectangle whose corners are cut in steps?
bool inside(vec2 p) {
    vec2 s = pxz_px;
    if (p.x < 0.0 || p.y < 0.0 || p.x > s.x || p.y > s.y) return false;
    bool l = p.x < s.x * 0.5, t = p.y < s.y * 0.5;
    float r = min(t ? (l ? pxz_radii.x : pxz_radii.y) : (l ? pxz_radii.z : pxz_radii.w), min(s.x, s.y) * 0.5);
    float u = r < 4.0 ? 1.0 : r < 10.0 ? 2.0 : r < 17.0 ? 3.0 : 4.0;
    float n = floor(r / u + 0.5);
    vec2 d = vec2(l ? p.x : s.x - p.x, t ? p.y : s.y - p.y);
    vec2 c = floor(d / u) + 0.5;
    if (n < 1.0 || c.x > n || c.y > n) return true;
    return length(vec2(n) - c) <= n + 0.05;
}
// QML colours arrive premultiplied
void main() {
    vec2 p = qt_TexCoord0 * pxz_px;
    if (!inside(p)) { fragColor = vec4(0.0); return; }
    float t = pxz_across > 0.5 ? qt_TexCoord0.x : qt_TexCoord0.y;
    vec4 c = pxz_c0;
    c = mix(c, pxz_c1, pxz_at.y > pxz_at.x ? clamp((t - pxz_at.x) / (pxz_at.y - pxz_at.x), 0.0, 1.0) : 0.0);
    c = mix(c, pxz_c2, pxz_at.z > pxz_at.y ? clamp((t - pxz_at.y) / (pxz_at.z - pxz_at.y), 0.0, 1.0) : 0.0);
    c = mix(c, pxz_c3, pxz_at.w > pxz_at.z ? clamp((t - pxz_at.z) / (pxz_at.w - pxz_at.z), 0.0, 1.0) : 0.0);
    c = mix(c, pxz_c4, pxz_at4 > pxz_at.w ? clamp((t - pxz_at.w) / (pxz_at4 - pxz_at.w), 0.0, 1.0) : 0.0);
    // border: whatever would fall outside when pushed lineW towards its corner (keeps the steps joined up)
    vec2 o = p + pxz_lineW * vec2(p.x < pxz_px.x * 0.5 ? -1.0 : 1.0, p.y < pxz_px.y * 0.5 ? -1.0 : 1.0);
    if (pxz_lineW > 0.0 && !inside(o)) c = pxz_line + c * (1.0 - pxz_line.a);
    fragColor = c * qt_Opacity;
}
