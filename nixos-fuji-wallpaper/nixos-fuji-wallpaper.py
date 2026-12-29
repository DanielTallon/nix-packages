"""A snowy dusk at Mount Fuji, with the NixOS snowflake for a moon.

The snowflake hangs over the summit and is mirrored in the lake, next to a
torii standing in the water. A samurai with the snowflake stitched into the cape
looks on from the shore, between old pines and stone lanterns. The look borrows from woodblock prints: flat layers, soft color fades, paper grain.
Everything is drawn from scratch here; no picture is used as a source.

Snowflake geometry: NixOS/nixos-artwork, logo/nix-snowflake-colours.svg (CC BY 4.0).

Same arguments, same picture: every random choice comes from --seed.

Usage: nixos-fuji-wallpaper [out] [options]
  out           default nixos-fuji-<WxH>.png
  --size WxH    default 1920x1080; 16:10 or wider
  --seed N      which hills, pines and snowfall you get (default 3776, Fuji's
                height in meters)

In the code, lengths are in "design units": the picture is 1440 units high.
"""
import argparse
import math

import cairo
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

ap = argparse.ArgumentParser(
    prog="nixos-fuji-wallpaper",
    description="A samurai at snowy Mount Fuji, with the NixOS snowflake for a moon and on the cape.")
ap.add_argument("out", nargs="?", help="default nixos-fuji-<WxH>.png")
ap.add_argument("--size", default="1920x1080", metavar="WxH", help="default 1920x1080; 16:10 or wider")
ap.add_argument("--seed", type=int, default=3776, help="which hills, pines and snowfall you get (default 3776)")
args = ap.parse_args()

try:
    PW, PH = map(int, args.size.lower().split("x"))
except ValueError:
    ap.error("--size must look like 1920x1080")
if PH < 360 or PW / PH < 1.59:
    ap.error("--size must be 16:10 or wider, and at least 360 pixels high")
if args.seed < 0:
    ap.error("--seed must be 0 or more")
OUT = args.out or f"nixos-fuji-{PW}x{PH}.png"

U = PH / 1440                 # pixels per design unit
W, H = PW / U, 1440.0
CX = W / 2
SHORE = 985.0                 # where the lake meets the far shore
PEAK, FOOT = 545.0, 1000.0    # Fuji's summit and foot
FLAKE_Y, FLAKE_R = 292.0, 168.0
SQUASH = 2.12                 # the lake shows the sky this much compressed
TORII_X, TORII_Y = CX + min(600.0, W * 0.225), 1205.0

START = (309.54892, -710.38827)
DELTAS = [(122.19683, 211.67512), (-56.15706, 0.5268), (-32.6236, -56.8692),
          (-32.85645, 56.5653), (-27.90237, -0.011), (-14.29086, -24.6896),
          (46.81047, -80.4901), (-33.22946, -57.8257)]
LAMBDA = np.cumsum([START] + DELTAS, axis=0)
LAMBDA = (LAMBDA - np.array([407.3, -715.8])) / 250.0 * FLAKE_R

# Every part gets its own generator, so changing one leaves the others alone.
STREAMS = {n: s for n, s in zip(
    ("sky", "fuji", "hills", "lake", "left", "right", "snow", "paper"),
    np.random.SeedSequence(args.seed).spawn(8))}


def rng_for(name):
    return np.random.default_rng(STREAMS[name])


# ---- helpers ----------------------------------------------------------------
def hexc(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)


def smooth(a, b, x):
    x = np.clip((np.asarray(x, np.float32) - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def ramp(x, stops):
    """Color along x: stops is [(position, "#hex"), ...]."""
    p = [s[0] for s in stops]
    c = np.array([hexc(s[1]) for s in stops])
    return np.stack([np.interp(x, p, c[:, k]) for k in range(3)], -1).astype(np.float32)


def mix(img, col, a):
    img += (col - img) * a[..., None]


def noise1(rng, x, step, octaves=4, gain=0.5):
    """Smooth noise along x, about -1..1; the same curve at every picture size."""
    out, amp, tot = 0, 1.0, 0
    for _ in range(octaves):
        lat = rng.uniform(-1, 1, 4096)
        p = np.asarray(x, float) / step + 2048
        i = np.floor(p).astype(int)
        f = p - i
        f = f * f * (3 - 2 * f)
        out = out + amp * (lat[i % 4096] * (1 - f) + lat[(i + 1) % 4096] * f)
        tot += amp
        amp *= gain
        step /= 2
    return out / tot


def noise2(rng, x, y, sx, sy, octaves=3, gain=0.5):
    out, amp, tot = 0, 1.0, 0
    for _ in range(octaves):
        lat = rng.uniform(-1, 1, (256, 256)).astype(np.float32)
        out = out + amp * map_coordinates(lat, [y / sy + 7.3, x / sx + 128.5], order=1, mode="grid-wrap")
        tot += amp
        amp *= gain
        sx, sy = sx / 2, sy / 2
    return out / tot


def canvas():
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, PW, PH)
    c = cairo.Context(s)
    c.scale(U, U)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    return s, c


def to_rgba(s):
    """Premultiplied RGBA floats 0..1."""
    s.flush()
    a = np.ndarray((PH, PW, 4), np.uint8, s.get_data(), strides=(s.get_stride(), 4, 1))
    return a[..., [2, 1, 0, 3]].astype(np.float32) / 255


def over(img, layer, k=1.0):
    img *= 1 - layer[..., 3:] * k
    img += layer[..., :3] * k


def src(c, h, a=1.0):
    c.set_source_rgba(*map(float, hexc(h)), a)


def vgrad(c, y0, y1, *stops):
    g = cairo.LinearGradient(0, y0, 0, y1)
    for p, h in stops:
        g.add_color_stop_rgb(p, *map(float, hexc(h)))
    c.set_source(g)


XS = ((np.arange(PW) + 0.5) / U).astype(np.float32)
YS = ((np.arange(PH) + 0.5) / U).astype(np.float32)
X, Y = np.meshgrid(XS, YS)


def glow(img, x, y, r, col, a):
    """Add a round, soft light."""
    x0, x1 = int(max(0, (x - 3 * r) * U)), int(min(PW, (x + 3 * r) * U + 1))
    y0, y1 = int(max(0, (y - 3 * r) * U)), int(min(PH, (y + 3 * r) * U + 1))
    if x1 <= x0 or y1 <= y0:
        return
    d = ((X[y0:y1, x0:x1] - x) ** 2 + (Y[y0:y1, x0:x1] - y) ** 2) / (r * r)
    k = np.maximum(np.exp(-1.6 * d) - math.exp(-14.4), 0) * a
    box = img[y0:y1, x0:x1]
    box += (1 - np.clip(box, 0, 1)) * hexc(col) * k[..., None]


# ---- sky --------------------------------------------------------------------
def sky():
    rng = rng_for("sky")
    img = ramp(Y + 26 * noise2(rng, X, Y, 900, 240), [
        (0, "#0a1033"), (250, "#142056"), (500, "#2f3b85"), (680, "#6a5aa6"),
        (820, "#b87bb0"), (920, "#f0a5a0"), (985, "#ffcfa4")])
    n = int(W * 0.16)
    sx, sy = rng.uniform(0, W, n), 620 * rng.uniform(0, 1, n) ** 1.4
    for x, y, m in zip(sx, sy, rng.uniform(0, 1, n) ** 4):
        if math.hypot(x - CX, y - FLAKE_Y) > 255:
            glow(img, x, y, 1.7 + 2.0 * m, "#e2ecff", (0.35 + 0.65 * m) * (1 - y / 760))

    # long flat clouds, lit from below
    s, c = canvas()
    for _ in range(int(W / 125)):
        y = rng.uniform(560, 890)
        x, w = rng.uniform(-100, W + 100), rng.uniform(170, 520)
        if abs(x - CX) < 330 and y < 640:
            continue
        for k in range(rng.integers(2, 5)):
            ww, hh = w * rng.uniform(0.35, 1), rng.uniform(7, 15)
            xx, yy = x + rng.uniform(-0.4, 0.4) * w, y + k * 11
            g = cairo.LinearGradient(xx - ww / 2, 0, xx + ww / 2, 0)
            col = hexc("#8d74b8") * (1 - (y - 560) / 330) + hexc("#ffc0a8") * ((y - 560) / 330)
            for p, a in ((0, 0), (0.25, 0.5), (0.7, 0.42), (1, 0)):
                g.add_color_stop_rgba(p, *map(float, col), a)
            c.set_source(g)
            c.save()
            c.translate(xx, yy)
            c.scale(ww / 2, hh / 2)
            c.arc(0, 0, 1, 0, 2 * math.pi)
            c.restore()
            c.fill()
    over(img, to_rgba(s))
    return img


def flake(img):
    glow(img, CX, FLAKE_Y, 330, "#5f8fe8", 0.42)
    glow(img, CX, FLAKE_Y, 190, "#9fd0ff", 0.42)
    s, c = canvas()
    c.translate(CX, FLAKE_Y)
    lo, hi = LAMBDA.min(0), LAMBDA.max(0)
    for k in (1, 3, 5, 0, 2, 4):
        c.save()
        c.rotate(math.radians(60 * k))
        g = cairo.LinearGradient(lo[0], lo[1], hi[0], hi[1])
        for p, h in zip((0, 1), ("#6d9ff0", "#93bdf8") if k % 2 else ("#cfeaff", "#f7fcff")):
            g.add_color_stop_rgb(p, *map(float, hexc(h)))
        for i, (x, y) in enumerate(LAMBDA):
            (c.line_to if i else c.move_to)(x, y)
        c.close_path()
        c.set_source(g)
        c.fill()
        c.restore()
    layer = to_rgba(s)
    halo = gaussian_filter(layer[..., :3], (16 * U, 16 * U, 0))
    img += halo * 0.55 * (1 - np.clip(img, 0, 1))
    over(img, layer)


# ---- Fuji -------------------------------------------------------------------
def fuji(img):
    rng = rng_for("fuji")
    span = FOOT - PEAK
    crater, left, right = 66.0, 560.0, 515.0
    d = XS - CX
    run = np.where(d < 0, left, right)
    h = np.exp(-np.maximum(np.abs(d) - crater, 0) / run)
    top = FOOT - span * h
    top += np.where(np.abs(d) < crater + 12, 7 * noise1(rng, XS, 34) + 7 * np.cos(d / crater * 1.35) ** 2, 0)
    top += 2.6 * noise1(rng, XS, 46) * smooth(crater, crater + 60, np.abs(d))
    cover = np.clip((Y - top) * U + 0.5, 0, 1)

    # ridges run down from the crater: t is the same all along one of them
    hy = np.clip((FOOT - Y) / span, 0.02, 1)
    half = crater + np.where(X < CX, left, right) * -np.log(hy)
    t = np.arcsin(np.clip((X - CX) / half, -1, 1))
    down = 1 - hy
    t2 = t + 0.05 * noise2(rng, X, Y, 210, 120)
    seed = rng.integers(1 << 31)

    def ridges(a):
        r = np.random.default_rng(seed)
        big = noise2(r, a * 100, down * 100, 17, 160, 2)
        fine = noise2(r, a * 100, down * 100, 5.2, 60, 3)
        return big + 0.55 * fine * (0.4 + down)

    # they would crowd into moire at the outline, so they fade out there
    calm = smooth(1.45, 0.95, np.abs(t))
    slope = (ridges(t2 + 0.012) - ridges(t2 - 0.012)) * 2.6 * calm
    light = 0.60 + 0.30 * np.sin(t) + 0.5 * slope
    # a few soft steps rather than a smooth shade, like printed blocks
    q = light * 5
    light = np.clip((np.floor(q) + smooth(0.3, 0.7, q - np.floor(q))) / 5, 0, 1)

    snow = ramp(light, [(0, "#5a6fb4"), (0.35, "#8b9fdb"), (0.65, "#cfd6f6"), (0.85, "#ffe6e2"), (1, "#fff6ee")])
    rock = ramp(light, [(0, "#1c2358"), (0.5, "#343d7f"), (1, "#5a5a9c")])
    line = 0.47 + calm * (0.17 * noise2(rng, t2 * 100, Y * 0, 9, 1, 2) + 0.10 * ridges(t2)
                          + 0.20 * noise2(rng, t2 * 100, down * 100, 2.6, 26, 3))
    edge = 0.012
    s = smooth(-edge, edge, line - down)
    streak = smooth(0.18, 0.34, noise2(rng, t2 * 100, down * 100, 2.2, 34, 3)) * smooth(0.95, 0.45, down) * calm
    s = np.maximum(s, 0.75 * streak)
    col = rock + (snow - rock) * s[..., None]
    haze = smooth(0.52, 1.0, down)
    col += (hexc("#a884bb") - col) * (0.86 * haze)[..., None]
    mix(img, col, cover)


# ---- hills and mist ---------------------------------------------------------
def hills(img):
    rng = rng_for("hills")
    layers = [  # base height, swell, color at the top and bottom, tree size
        (905, 46, "#7e70b0", "#c79cbe", 0), (938, 38, "#565a9d", "#a388b6", 5),
        (966, 24, "#343f7c", "#6c69a3", 11), (984, 13, "#1c275a", "#2c3870", 20)]
    for i, (base, amp, ctop, cbot, tree) in enumerate(layers):
        away = np.clip(np.abs(XS - CX) / (W / 2), 0, 1)
        top = base - amp * (0.75 + noise1(rng, XS, 330)) * (0.35 + 1.35 * away ** 1.3)
        if tree:
            step = tree * 0.62
            n = int(W / step) + 4
            tx = (np.arange(n) - 2) * step + rng.uniform(-0.4, 0.4, n) * step
            th = tree * rng.uniform(0.5, 1.6, n) * (1 + 0.5 * noise1(rng, tx, 120))
            spikes = np.zeros(PW)
            for x, hh in zip(tx, th):
                a, b = np.searchsorted(XS, (x - tree, x + tree))
                spikes[a:b] = np.maximum(spikes[a:b], hh - np.abs(XS[a:b] - x) * 2.7)
            top = top - np.maximum(spikes, 0)
        cover = np.clip((Y - top) * U + 0.5, 0, 1)
        k = smooth(0, 75 - 10 * i, Y - (base - amp))[..., None]
        mix(img, hexc(ctop) * (1 - k) + hexc(cbot) * k, cover)
        if i == 2:                            # snow dusted over the near wood
            dust = smooth(0.05, 0.5, noise2(rng, X, Y, 60, 9, 3)) * smooth(2, 9, Y - top) * smooth(48, 12, Y - top)
            mix(img, hexc("#a9b6ea"), 0.42 * dust * cover)
        mist = np.exp(-((Y - base - 6) / 15) ** 2) * np.clip(0.45 + 0.75 * noise2(rng, X, Y, 420, 60), 0, 1)
        mix(img, hexc("#efc3c4"), mist * (0.62 - 0.13 * i))
    # warm windows on the far shore
    for side in (-1, 1):
        x = CX + side * rng.uniform(215, 260)
        for _ in range(7):
            x += side * rng.uniform(16, 62)
            y = rng.uniform(970, 979)
            glow(img, x, y, 8, "#ff9a3c", 0.5)
            glow(img, x, y, 2.6, "#ffe2a0", 1.0)


# ---- lake -------------------------------------------------------------------
def ripple(rng):
    near = np.clip((Y - SHORE) / (H - SHORE), 0, 1)
    wave = noise2(rng, X, Y, 150, 9, 3) * (0.25 + near)
    return near, wave


def lake(img, near, wave, rng):
    y0 = int(SHORE * U)
    dy = (Y - SHORE)[y0:]
    w = wave[y0:]
    sy = (SHORE - dy * SQUASH + 26 * w * near[y0:]) * U - 0.5
    sx = (X[y0:] + 15 * w) * U - 0.5
    source = img.copy()
    water = np.stack([map_coordinates(source[..., k], [np.clip(sy, 0, y0 - 1), sx], order=1, mode="nearest")
                      for k in range(3)], -1)
    tint = ramp(near[y0:], [(0, "#8f7cb0"), (0.35, "#2b3978"), (1, "#0c1640")])
    k = (0.18 + 0.34 * near[y0:])[..., None]
    water = water * (1 - k) * 0.94 + tint * k
    streaks = noise2(rng, X[y0:], Y[y0:], 230, 6, 3)
    water += (hexc("#dfe6ff") - water) * (0.24 * smooth(0.30, 0.55, streaks) * (1 - 0.6 * near[y0:]))[..., None]
    water *= 1 - 0.20 * smooth(0.28, 0.6, -streaks)[..., None]
    img[y0:] = water
    line = np.exp(-((Y - SHORE) / 2.6) ** 2)
    mix(img, hexc("#ffdcc4"), 0.55 * line)


def mirrored(layer, base, near, wave, k):
    """The layer upside down below y = base, broken up by the ripples."""
    y0 = int(base * U)
    dy = (Y - base)[y0:]
    w = wave[y0:]
    grow = smooth(0, 60, dy)
    sy = (base - dy + 12 * w * grow) * U - 0.5
    sx = (X[y0:] + 26 * w * (0.25 + grow)) * U - 0.5
    out = np.zeros_like(layer)
    for i in range(4):
        out[y0:, :, i] = map_coordinates(layer[..., i], [sy, sx], order=1, mode="constant")
    out *= k
    out[..., :3] = out[..., :3] * 0.72 + out[..., 3:] * hexc("#101a48") * 0.2
    return out


# ---- things in front --------------------------------------------------------
def snow_strip(c, pts, thick):
    """Snow lying along a line of points, rounded on top."""
    c.move_to(*pts[0])
    for p in pts[1:]:
        c.line_to(*p)
    n = len(pts)
    for i in range(n - 1, -1, -1):
        e = math.sqrt(max(0.0, 1 - abs(2 * i / (n - 1) - 1) ** 6))
        c.line_to(pts[i][0], pts[i][1] - thick * e * (1 + 0.10 * math.sin(i * 0.61) + 0.10 * math.sin(i * 0.23 + 1)))
    c.close_path()
    y = min(p[1] for p in pts)
    vgrad(c, y - thick, y + thick * 1.2, (0, "#ffffff"), (0.55, "#dfe6fc"), (1, "#8fa3dc"))
    c.fill()


def torii(c, x, y):
    red = ((0, "#ff6a48"), (0.45, "#d93a26"), (1, "#7d1526"))

    def post(px, lean, w, top, bot):
        g = cairo.LinearGradient(px - w, 0, px + w, 0)
        for p, h in red:
            g.add_color_stop_rgb(p, *map(float, hexc(h)))
        c.set_source(g)
        c.move_to(px - w * 0.5 - lean, bot)
        c.line_to(px - w * 0.44, top)
        c.line_to(px + w * 0.44, top)
        c.line_to(px + w * 0.5 - lean, bot)
        c.close_path()
        c.fill()

    def beam(half, yy, h, sag, over_=0.0, stops=red):
        def edge(u, off):
            return x + u * (half + over_ * off), yy + off * h - sag * abs(u) ** 2.4
        us = np.linspace(-1, 1, 61)
        c.new_path()
        for u in us:
            c.line_to(*edge(u, 0))
        for u in us[::-1]:
            c.line_to(*edge(u, 1))
        c.close_path()
        vgrad(c, yy - sag, yy + h, *stops)
        c.fill()
        return [edge(u, 0) for u in us]

    for sgn in (-1, 1):
        post(x + sgn * 122, -sgn * 13, 33, y - 372, y)
    beam(188, y - 288, 27, 0)
    vgrad(c, y - 372, y - 288, (0, "#e04a30"), (1, "#8c1a28"))
    c.rectangle(x - 13, y - 372, 26, 86)
    c.fill()
    beam(212, y - 386, 24, 15, -9)
    top = beam(238, y - 412, 27, 24, -13, ((0, "#2b3470"), (1, "#0e1438")))
    snow_strip(c, top, 21)
    for sgn in (-1, 1):
        a, b = sorted((sgn * 187, sgn * 141))
        snow_strip(c, [(x + u, y - 287) for u in np.linspace(a, b, 12)], 11)
        bx = x + sgn * 135
        vgrad(c, y - 38, y, (0, "#1b2352"), (1, "#0a1032"))
        c.rectangle(bx - 20, y - 38, 40, 38)
        c.fill()
        snow_strip(c, [(bx + u, y - 37) for u in np.linspace(-20, 20, 9)], 8)
    snow_strip(c, [(x + u, y - 287) for u in np.linspace(-103, 103, 30)], 10)


def lantern(c, x, y, k):
    """A stone lantern (yukimi style: wide roof); returns the light's place."""
    c.save()
    c.translate(x, y)
    c.scale(k, k)

    def slab(w0, w1, y0, y1, a="#5b6aa8", b="#1c2654"):
        vgrad(c, y0, y1, (0, a), (1, b))
        c.move_to(-w0, y0)
        c.line_to(w0, y0)
        c.line_to(w1, y1)
        c.line_to(-w1, y1)
        c.close_path()
        c.fill()
    slab(22, 30, -14, 4)
    slab(10, 13, -72, -14)
    slab(29, 17, -88, -72)
    slab(20, 20, -124, -88, "#46548f", "#2a3568")
    vgrad(c, -119, -92, (0, "#ffd88a"), (0.6, "#fff3c4"), (1, "#ff9c3e"))
    c.rectangle(-13, -119, 26, 27)
    c.fill()
    src(c, "#1c2654")
    c.rectangle(-1.5, -119, 3, 27)
    c.fill()
    vgrad(c, -152, -122, (0, "#5b6aa8"), (1, "#141c46"))
    c.move_to(-46, -120)
    c.curve_to(-30, -130, -14, -140, -8, -152)
    c.line_to(8, -152)
    c.curve_to(14, -140, 30, -130, 46, -120)
    c.close_path()
    c.fill()
    c.move_to(-48, -122)
    c.curve_to(-40, -146, -16, -160, 0, -166)
    c.curve_to(16, -160, 40, -146, 48, -122)
    c.curve_to(26, -134, 14, -140, 0, -141)
    c.curve_to(-14, -140, -26, -134, -48, -122)
    vgrad(c, -166, -122, (0, "#ffffff"), (1, "#9fb2e6"))
    c.fill()
    c.restore()
    return x, y - 105 * k, k


def flake_path(c, k):
    c.save()
    c.rotate(math.radians(60 * k))
    for i, (x, y) in enumerate(LAMBDA):
        (c.line_to if i else c.move_to)(x, y)
    c.close_path()
    c.restore()


def stitched_flake(c, x, y, r):
    """The snowflake as embroidery: rows of thread, and a stitched edge."""
    c.save()
    c.translate(x, y)
    c.scale(r / FLAKE_R, r / FLAKE_R)
    for k in (1, 3, 5, 0, 2, 4):
        base, lit, dim = ("#5b92ea", "#8dbbff", "#3a68bd") if k % 2 else ("#cfe6ff", "#ffffff", "#93b5e6")
        flake_path(c, k)
        src(c, base)
        c.fill_preserve()
        c.save()
        c.clip()
        c.rotate(math.radians(60 * k + 28))   # each arm's thread runs its own way
        c.set_line_width(3.4)
        for i, v in enumerate(np.arange(-220, 221, 8.0)):
            src(c, lit if i % 2 else dim, 0.75)
            c.set_dash([30, 5], (i % 3) * 12)
            c.move_to(-220, v)
            c.line_to(220, v)
            c.stroke()
        c.restore()
        c.set_dash([9, 5])
        flake_path(c, k)
        src(c, lit)
        c.set_line_width(5)
        c.stroke()
        c.set_dash([])
    c.restore()


def samurai(c, x, y, k):
    """Seen from behind, looking over the lake: horned helmet, spear, and a
    long cape with the snowflake stitched into it. (x, y) is between the feet."""
    c.save()
    c.translate(x, y)
    c.scale(k, k)

    def shape(*p):
        """Closed outline: (x, y) is a corner, six numbers are a curve."""
        c.move_to(*p[0])
        for q in p[1:]:
            (c.curve_to if len(q) == 6 else c.line_to)(*q)
        c.close_path()

    # shadow on the snow
    c.save()
    c.translate(-22, 2)
    c.scale(150, 15)
    g = cairo.RadialGradient(0, 0, 0, 0, 0, 1)
    g.add_color_stop_rgba(0, *map(float, hexc("#1c2a66")), 0.75)
    g.add_color_stop_rgba(1, *map(float, hexc("#1c2a66")), 0)
    c.set_source(g)
    c.arc(0, 0, 1, 0, 2 * math.pi)
    c.fill()
    c.restore()

    # spear
    vgrad(c, -480, 6, (0, "#6a4a5c"), (1, "#2a1c3c"))
    c.rectangle(121, -470, 7, 474)
    c.fill()
    shape((124.5, -546), (133, -505), (129, -474), (120, -474), (116, -505))
    vgrad(c, -546, -474, (0, "#ffffff"), (1, "#8ea6dc"))
    c.fill()
    src(c, "#53699f")
    c.set_line_width(1.6)
    c.move_to(124.5, -540)
    c.line_to(124.5, -476)
    c.stroke()
    shape((116, -474), (133, -474), (138, -440, 134, -424, 137, -412), (124, -420), (111, -412), (115, -424, 111, -440, 116, -474))
    vgrad(c, -474, -412, (0, "#e8b04a"), (1, "#9c5f2a"))
    c.fill()

    # legs: wide trousers tied at the knee, shin guards, sandals
    for sg in (-1, 1):
        shape((sg * 6, -120), (sg * 66, -120), (sg * 70, -60), (sg * 50, -44), (sg * 18, -44))
        vgrad(c, -90, -44, (0, "#0d1434"), (1, "#263468"))
        c.fill()
        shape((sg * 20, -48), (sg * 49, -48), (sg * 45, -6), (sg * 22, -6))
        vgrad(c, -48, -6, (0, "#46568f"), (1, "#161f49"))
        c.fill()
        src(c, "#e0a546")
        c.rectangle(min(sg * 20, sg * 49), -48, 29, 4)
        c.fill()
        shape((sg * 17, -7), (sg * 50, -7), (sg * 58, 3), (sg * 14, 3))
        src(c, "#0b1130")
        c.fill()

    # sword sheath, showing past the cape
    c.save()
    c.translate(-84, -138)
    c.rotate(math.radians(155))
    vgrad(c, -7, 7, (0, "#0c1233"), (1, "#5164a6"))
    c.rectangle(0, -6.5, 128, 13)
    c.fill()
    src(c, "#e0a546")
    c.rectangle(120, -7, 9, 14)
    c.rectangle(74, -7, 5, 14)
    c.fill()
    c.restore()

    # arm and glove on the spear
    shape((70, -262), (96, -250, 118, -232, 134, -222), (130, -196), (104, -204, 84, -214, 62, -222))
    vgrad(c, -262, -196, (0, "#4a5b99"), (1, "#141c46"))
    c.fill()
    for i in range(3):
        src(c, "#e0a546", 0.85)
        c.set_line_width(2)
        c.move_to(88 + i * 11, -249 + i * 7)
        c.line_to(82 + i * 11, -216 + i * 5)
        c.stroke()
    c.save()
    c.translate(126, -211)
    c.scale(13, 15)
    c.arc(0, 0, 1, 0, 2 * math.pi)
    c.restore()
    src(c, "#1a2454")
    c.fill()

    # cape, its left side lifted by the wind; the lining shows at the hem
    def cape():
        shape((-58, -312), (-84, -304, -96, -280, -102, -238), (-110, -180, -128, -120, -176, -62),
              (-150, -58, -134, -40, -112, -46), (-92, -52, -74, -26, -50, -30), (-26, -34, -8, -18, 16, -24),
              (40, -30, 58, -18, 82, -28), (94, -34, 100, -40, 104, -48), (102, -120, 100, -190, 92, -248),
              (88, -284, 78, -304, 58, -312))
    c.save()
    c.translate(-5, 9)
    cape()
    src(c, "#7a1f3a")
    c.fill()
    c.restore()
    cape()
    g = cairo.LinearGradient(-130, 0, 110, 0)
    for p, h in ((0, "#141c4c"), (0.35, "#1b2660"), (0.7, "#18215a"), (1, "#0c1238")):
        g.add_color_stop_rgb(p, *map(float, hexc(h)))
    c.set_source(g)
    c.fill()
    c.save()
    cape()
    c.clip()
    # folds fan out from the shoulders, dark next to light
    for x0, x1, x2, w in ((-66, -92, -150, 15), (-40, -62, -96, 12), (52, 60, 52, 12), (72, 80, 86, 11), (6, 2, -14, 9)):
        for off, h, a in ((0, "#080d2c", 0.62), (w * 0.85, "#3c4f9e", 0.50)):
            shape((x0 + off * 0.3, -300), (x1 + off * 0.5, -210, x1 + off, -130, x2 + off, -10),
                  (x2 + off + w, -10), (x1 + off + w, -130, x1 + off * 0.7 + 3, -210, x0 + off * 0.3 + 2, -300))
            src(c, h, a)
            c.fill()
    cape()
    src(c, "#e0a546")                          # gold border
    c.set_line_width(9)
    c.stroke()
    cape()
    src(c, "#121a48")
    c.set_line_width(3.4)
    c.stroke()
    c.restore()
    stitched_flake(c, -3, -176, 58)

    # shoulder guards: laced plates
    for sg in (-1, 1):
        for i in range(4):
            a, b = 50 + i * 5, 94 + i * 5
            yy = -312 + i * 13
            shape((sg * a, yy), (sg * b, yy + 11), (sg * (b + 4), yy + 24), (sg * (a + 2), yy + 14))
            vgrad(c, yy, yy + 24, (0, "#5a6cb0"), (1, "#18214f"))
            c.fill()
            src(c, "#e0a546", 0.9)
            c.set_line_width(1.8)
            c.move_to(sg * (a + 2), yy + 13)
            c.line_to(sg * (b + 3), yy + 23)
            c.stroke()
    # snow on the shoulders
    for sg in (-1, 1):
        snow_strip(c, [(sg * u, -312 + (u - 46) * 0.25) for u in (np.linspace(46, 97, 16)[::sg])], 9)

    # crest: two long horns, seen past the helmet
    for sg in (-1, 1):
        shape((sg * 8, -384), (sg * 50, -392, sg * 74, -424, sg * 68, -470),
              (sg * 58, -432, sg * 38, -412, sg * 6, -406))
        vgrad(c, -470, -384, (0, "#fff0b8"), (0.5, "#f0b44c"), (1, "#a8642c"))
        c.fill()
    # neck guard, widest at the bottom
    for i in range(4, -1, -1):
        w, yy = 38 + i * 7, -358 + i * 11
        shape((-w, yy), (w, yy), (w + 9, yy + 15), (w * 0.5, yy + 20, -w * 0.5, yy + 20, -w - 9, yy + 15))
        vgrad(c, yy, yy + 19, (0, "#5a6cb0"), (1, "#141b45"))
        c.fill()
        c.move_to(-w - 8, yy + 14)
        c.curve_to(-w * 0.5, yy + 19, w * 0.5, yy + 19, w + 8, yy + 14)
        src(c, "#e0a546", 0.9)
        c.set_line_width(1.8)
        c.stroke()
    # bowl with ribs, and snow on top
    shape((-42, -352), (-46, -396, -24, -416, 0, -416), (24, -416, 46, -396, 42, -352), (20, -346, -20, -346, -42, -352))
    g = cairo.LinearGradient(-44, 0, 44, 0)
    for p, h in ((0, "#6c80c6"), (0.4, "#34417f"), (1, "#10173e")):
        g.add_color_stop_rgb(p, *map(float, hexc(h)))
    c.set_source(g)
    c.fill()
    src(c, "#0b1130", 0.8)
    c.set_line_width(1.8)
    for u in (-0.66, -0.33, 0, 0.33, 0.66):
        c.move_to(0, -415)
        c.curve_to(u * 44, -406, u * 46, -376, u * 43, -350)
        c.stroke()
    shape((-31, -398), (-24, -420, -8, -426, 1, -426), (14, -426, 26, -416, 31, -398),
          (22, -404, 15, -394, 7, -401), (-2, -407, -12, -394, -31, -398))
    vgrad(c, -426, -396, (0, "#ffffff"), (1, "#aebfee"))
    c.fill()
    c.restore()


def footprints(c, x, y, k):
    """A trail that comes up from the bottom of the picture."""
    for i in range(9):
        t = i / 8
        px, py = x - 26 - 150 * t ** 1.3 + (13 if i % 2 else -13), y + 16 + (H - y) * t
        for dy, h in ((2.5, "#e6ecff"), (0, "#5268b2")):
            c.save()
            c.translate(px, py + dy)
            c.rotate(0.28)
            c.scale((7 + 3 * t) * k, (4.5 + 3 * t) * k)
            c.arc(0, 0, 1, 0, 2 * math.pi)
            c.restore()
            src(c, h, 0.9)
            c.fill()


def needles(c, rng, x, y, w, h):
    """One cloud of pine needles with snow on it."""
    n = int(26 + w * 0.95)
    for shade, off in (("#0a1434", 6), ("#14264f", 0), ("#24427a", -5)):
        src(c, shade)
        c.set_line_width(1.9)
        for _ in range(n):
            u = rng.uniform(-1, 1)
            px = x + u * w * 0.94
            py = y + off - h * (1 - u * u) ** 0.5 * rng.uniform(-0.12, 0.72)
            aim = -math.pi / 2 + u * 0.75
            for a in np.linspace(-1.15, 1.15, 9):
                ln = rng.uniform(14, 24)
                c.move_to(px, py)
                c.line_to(px + ln * math.cos(aim + a), py + ln * math.sin(aim + a))
        c.stroke()
    # snow: patches along the top, each a soft lump with a shaded underside
    m = max(2, int(w / 42))
    for i in range(m):
        u0 = -0.86 + 1.72 * (i + rng.uniform(0.05, 0.25)) / m
        u1 = -0.86 + 1.72 * (i + rng.uniform(0.80, 1.12)) / m
        us = np.linspace(u0, min(u1, 0.9), 22)
        e = np.sqrt(np.clip(1 - np.abs(np.linspace(-1, 1, 22)) ** 2.6, 0, 1))
        px = x + us * w
        base = y - h * 0.72 * np.sqrt(1 - us ** 2) - 7
        up = e * h * (0.34 + 0.12 * noise1(rng, px, 16, 2)) * rng.uniform(0.75, 1.1) + e * 4
        dip = e * h * (0.17 + 0.12 * noise1(rng, px, 9, 2))
        for low in (True, False):
            for p in zip(px, base - up):
                c.line_to(*p)
            for p in zip(px[::-1], (base + dip * (1.0 if low else 0.25))[::-1]):
                c.line_to(*p)
            c.close_path()
            if low:
                src(c, "#8297d6")
            else:
                vgrad(c, float(np.min(base - up)), float(np.max(base + dip)), (0, "#ffffff"), (0.55, "#e9eefd"), (1, "#b4c3ee"))
            c.fill()


def pine(c, rng, x, y, height, lean, reach):
    """An old, bent pine. reach is how far its limbs go to either side (left, right)."""
    v = np.linspace(0, 1, 60)
    bend = 0.09 * height * np.sin(v * 5.2 + rng.uniform(-0.3, 0.3)) * v ** 0.7
    tx, ty = x + lean * v ** 1.2 + bend * math.copysign(1, lean), y - height * v
    tw = height * 0.062 * (1 - v) ** 0.8 + 5

    def limb(pts, ws):
        pts = np.array(pts)
        d = np.gradient(pts, axis=0)
        nrm = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.hypot(*d.T), 1e-6)[:, None]
        a, b = pts + nrm * np.array(ws)[:, None] / 2, pts - nrm * np.array(ws)[:, None] / 2
        for p in list(a) + list(b[::-1]):
            c.line_to(*p)
        c.close_path()
        c.fill()

    clouds = []
    src(c, "#111738")
    levels = np.linspace(0.36, 0.92, 6) + rng.uniform(-0.035, 0.035, 6)
    for i, lv in enumerate(levels):
        j = int(lv * 59)
        sides = (0, 1) if i % 2 else (1, 0)
        for s in sides:
            ln = reach[s] * (1.08 - lv * 0.80) * rng.uniform(0.62, 1.12)
            if ln < 28:
                continue
            sg = 1 if s else -1
            u = np.linspace(0, 1, 16)
            drop = rng.uniform(-0.05, 0.13)
            bx = tx[j] + sg * ln * u
            by = ty[j] - 0.10 * ln * np.sin(u * 3.0) + drop * ln * u
            limb(np.stack([bx, by], 1), tw[j] * 0.52 * (1 - u) + 3)
            for e, z in ((0.58, 0.40), (0.98, 0.44)):
                k = int(e * 15)
                clouds.append((bx[k], by[k] - 4, max(34, ln * z * rng.uniform(0.85, 1.1)), max(20, ln * 0.15 + 12)))
    limb(np.stack([tx, ty], 1), tw)
    # light on the trunk, and snow caught on its windward side
    src(c, "#3c4a86", 0.8)
    c.set_line_width(2)
    for _ in range(int(height / 7)):
        j = rng.integers(0, 50)
        o = rng.uniform(-0.38, 0.38) * tw[j]
        c.move_to(tx[j] + o, ty[j])
        c.line_to(tx[j + 2] + o * 0.95, ty[j + 2])
    c.stroke()
    clouds.append((tx[-1], ty[-1], max(46, reach[0] * 0.3), 34))
    for cl in sorted(clouds, key=lambda q: q[1]):
        needles(c, rng, *cl)


def bank(c, xs, ys):
    """Snowy ground: xs, ys is its upper edge, down to the bottom."""
    top = float(np.min(ys))
    c.move_to(xs[0], H + 5)
    for p in zip(xs, ys):
        c.line_to(*p)
    c.line_to(xs[-1], H + 5)
    c.close_path()
    vgrad(c, top, H, (0, "#eef2ff"), (0.3, "#b8c6f0"), (0.7, "#6379bf"), (1, "#2c3c7c"))
    c.fill()


def stones(c, rng, xs, ys):
    for x, y in zip(xs, ys):
        r = rng.uniform(13, 38)
        n = 9
        a = np.linspace(math.pi, 2 * math.pi, n)
        px = x + r * 1.45 * np.cos(a)
        py = y + 5 + r * 0.8 * np.sin(a) * rng.uniform(0.85, 1.1, n)
        for p in zip(px, py):
            c.line_to(*p)
        c.close_path()
        vgrad(c, y - r, y + 5, (0, "#3a4888"), (1, "#0d1539"))
        c.fill()
        snow_strip(c, list(zip(px[1:-1], py[1:-1] + 3)), r * 0.30)


def banks(img, near, wave):
    """Both shores in front. Returns the lanterns' lights."""
    lights = []
    s, c = canvas()
    # left: the big pine and two lanterns
    rng = rng_for("left")
    end = CX - min(430.0, W * 0.15)
    xs = np.linspace(-10, end, 160)
    v = xs / end
    ys = 1215 + 150 * np.clip(v, 0, 1) ** 2.4 + 16 * noise1(rng, xs, 190, 2)
    edge = np.clip((v - 0.70) / 0.30, 0, 1)
    ys = ys + (H + 6 - ys) * edge ** 1.6
    at = lambda q: float(np.interp(q, xs, ys))
    px = max(150.0, end * 0.30)
    pine(c, rng, px - end * 0.36, at(max(px - end * 0.36, 0)) + 14, 470, -40, (180, 210))
    pine(c, rng, px, at(px) + 20, 760, 120, (330, 400))
    bank(c, xs, ys)
    q = np.array([0.86, 0.92, 0.965]) * end
    stones(c, rng, q, [at(k) + 8 for k in q])
    lights.append(lantern(c, end * 0.645, at(end * 0.645) + 12, 0.86))
    lights.append(lantern(c, end * 0.79, at(end * 0.79) + 18, 1.12))
    sx, sy, sk = end * 0.435, at(end * 0.435) + 118, 0.88
    footprints(c, sx, sy, sk)
    samurai(c, sx, sy, sk)
    left = to_rgba(s)
    # right: a lower bank, with a smaller pine leaning over the water
    s, c = canvas()
    rng = rng_for("right")
    start = max(TORII_X + 250, W - 640)
    xs = np.linspace(start, W + 10, 120)
    v = (xs - start) / (W - start)
    ys = H + 6 - 160 * np.sin(np.clip(v / 0.9, 0, 1) * math.pi / 2) ** 0.8 + 11 * noise1(rng, xs, 150, 2) * smooth(0, 0.3, v)
    at = lambda q: float(np.interp(q, xs, ys))
    px = start + (W - start) * 0.80
    pine(c, rng, px, at(px) + 16, 560, -90, (270, 210))
    bank(c, xs, ys)
    q = start + (W - start) * np.array([0.06, 0.17, 0.50])
    stones(c, rng, q, [at(k) + 6 for k in q])
    right = to_rgba(s)
    for layer in (left, right):
        over(img, layer)
    return lights


# ---- snowfall and paper -----------------------------------------------------
def snowfall(img):
    rng = rng_for("snow")
    for per, r0, r1, a0, a1 in ((0.30, 1.1, 2.0, 0.35, 0.75), (0.11, 2.0, 3.6, 0.5, 0.9), (0.014, 5.5, 11, 0.22, 0.45)):
        n = int(W * per)
        for x, y, r, a in zip(rng.uniform(0, W, n), rng.uniform(0, H, n), rng.uniform(r0, r1, n), rng.uniform(a0, a1, n)):
            if math.hypot(x - CX, y - FLAKE_Y) < 235 and r > 3:
                continue                      # nothing big in front of the snowflake
            glow(img, x, y, r * 1.25, "#f4f7ff", a)


def paper(img):
    rng = rng_for("paper")
    g = 0.6 * noise2(rng, X, Y, 9, 1.7, 2) + 0.6 * noise2(rng, X, Y, 2.2, 2.2, 2)
    img *= 1 + 0.040 * g[..., None]
    d = np.hypot((X - CX) / (W * 0.62), (Y - 640) / 1000)
    img *= 1 - 0.34 * smooth(0.55, 1.25, d)[..., None]


def main():
    img = sky()
    flake(img)
    fuji(img)
    hills(img)
    rng = rng_for("lake")
    near, wave = ripple(rng)
    lake(img, near, wave, rng)
    s, c = canvas()
    torii(c, TORII_X, TORII_Y)
    layer = to_rgba(s)
    over(img, mirrored(layer, TORII_Y, near, wave, 0.72))
    over(img, layer)
    for x, y, k in banks(img, near, wave):
        glow(img, x, y, 120 * k, "#ff8a30", 0.42)
        glow(img, x, y, 34 * k, "#ffc060", 0.55)
    snowfall(img)
    paper(img)
    img = np.where(img > 0.85, 1 - 0.15 * np.exp(-(img - 0.85) / 0.15), img)
    dither = rng_for("paper").uniform(-0.5, 0.5, img.shape)
    Image.fromarray(np.clip(img * 255 + dither + 0.5, 0, 255).astype(np.uint8)).save(OUT, "PNG")
    print(OUT)


main()
