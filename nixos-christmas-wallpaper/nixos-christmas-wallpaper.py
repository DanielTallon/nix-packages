"""Christmas live wallpaper with the NixOS snowflake.

Snow falls and piles up on the snowflake. When there is enough of it, the
snowflake trembles, spins once and throws the snow off, and the loop starts
over. Around it: a decorated tree, blinking lights, a cabin and the moon.

The loop is seamless: everything that moves repeats after exactly T seconds.
The pile is a height field on the snowflake's upper edges. For the drop it
becomes thousands of grains that slide, collide with the spinning snowflake
and fall to the ground.

Snowflake geometry: NixOS/nixos-artwork, logo/nix-snowflake-colours.svg (CC BY 4.0).

Same arguments, same picture: every random choice comes from --seed.

Usage: nixos-christmas-wallpaper [out] [options]
  out           default nixos-christmas-<WxH>.mp4 (.png with --still)
  --size WxH    default 1920x1080; 16:10 or wider
  --still [S]   a PNG of the moment S seconds in (default 22, just before the
                drop) instead of the video
  --fps N       frames per second (default 30)
  --crf N       video quality, lower is better (default 18)
  --seed N      which snowfall, forest and tree you get (default 2512)
  --jobs N      how many frames to draw at once (default: up to 12)
Needs ffmpeg on PATH for the video.

In the code, lengths are in "design units": the picture is 1440 units high.
"""
import argparse
import math
import multiprocessing as mp
import os
import subprocess
import sys

import cairo
import numpy as np
from numba import njit
from PIL import Image
from scipy.ndimage import (binary_closing, distance_transform_edt, gaussian_filter,
                           gaussian_filter1d, map_coordinates)

ap = argparse.ArgumentParser(
    prog="nixos-christmas-wallpaper",
    description="A Christmas live wallpaper: snow piles up on the NixOS snowflake until it spins and drops it.")
ap.add_argument("out", nargs="?", help="default nixos-christmas-<WxH>.mp4 (.png with --still)")
ap.add_argument("--size", default="1920x1080", metavar="WxH", help="default 1920x1080; 16:10 or wider")
ap.add_argument("--still", type=float, nargs="?", const=22.0, metavar="S",
                help="a PNG of the moment S seconds in (default 22) instead of the video")
ap.add_argument("--fps", type=int, default=30, help="frames per second (default 30)")
ap.add_argument("--crf", type=int, default=18, help="video quality, lower is better (default 18)")
ap.add_argument("--seed", type=int, default=2512, help="which snowfall, forest and tree you get (default 2512)")
ap.add_argument("--jobs", type=int, default=min(12, os.cpu_count() or 1),
                help="how many frames to draw at once (default: up to 12)")
args = ap.parse_args()

try:
    PW, PH = map(int, args.size.lower().split("x"))
except ValueError:
    ap.error("--size must look like 1920x1080")
if PH < 360 or PW / PH < 1.59:
    ap.error("--size must be 16:10 or wider, and at least 360 pixels high")
if args.still is None and (PW % 2 or PH % 2):
    ap.error("a video needs an even width and height")
if args.fps < 10 or args.jobs < 1:
    ap.error("--fps must be at least 10 and --jobs at least 1")
OUT = args.out or f"nixos-christmas-{PW}x{PH}.{'mp4' if args.still is None else 'png'}"

U = PH / 1440                 # pixels per design unit
W, H = PW / U, 1440.0
FPS = args.fps

# ---- timeline (seconds) -----------------------------------------------------
T = 32.0                      # one loop
SNOW_END = 22.8               # the pile stops growing
SPIN = 24.2                   # the spin starts (tremble just before it)
SPIN_LEN = 4.4
NF = int(T * FPS)

# ---- layout -----------------------------------------------------------------
CX, CY = W / 2, 640.0         # snowflake center
R = 345.0                     # snowflake scale (half width is about 1.15 * R)
SIDE = min(1030.0, W / 2 - 370)
TREE_X, TREE_Y, TREE_H, TREE_W = CX + SIDE, 1265.0, 960.0, 345.0
CABIN_X, CABIN_Y = CX - SIDE - 20, 1150.0
GROUND = 1225.0               # where the dropped snow lands

START = (309.54892, -710.38827)
DELTAS = [(122.19683, 211.67512), (-56.15706, 0.5268), (-32.6236, -56.8692),
          (-32.85645, 56.5653), (-27.90237, -0.011), (-14.29086, -24.6896),
          (46.81047, -80.4901), (-33.22946, -57.8257)]
LAMBDA = np.cumsum([START] + DELTAS, axis=0)
LAMBDA = (LAMBDA - np.array([407.3, -715.8])) / 250.0 * R

# Christmas colors that differ in brightness as well as hue, for red-green color
# blindness: warm white and gold are brightest, green is light, red is deep.
BULBS = np.array([(1.00, 0.72, 0.26), (0.92, 0.05, 0.08), (1.00, 0.84, 0.60),
                  (0.22, 0.90, 0.42), (0.92, 0.05, 0.08)])


def smooth(a, b, x):
    x = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return x * x * (3 - 2 * x)


def angle(t):
    """Snowflake rotation in radians at time t (0 <= t < T)."""
    deg = 0.0
    if t > SPIN - 1.5 and t < SPIN + 0.3:   # tremble under the weight
        k = smooth(SPIN - 1.5, SPIN - 0.2, t) * (1 - smooth(SPIN, SPIN + 0.3, t))
        deg += 0.9 * k * math.sin(2 * math.pi * 9 * t)
    s = t - SPIN
    if s > 0:
        # lean back, then once round, overshooting and settling
        deg += -7 * math.sin(math.pi * min(s / 0.9, 1)) ** 2
        x = min(max(s - 0.45, 0) / (SPIN_LEN - 0.45), 1)
        deg += 360 * (x ** 2.4 / (x ** 2.4 + (1 - x) ** 2.4))
        e = s - SPIN_LEN + 0.25
        if e > 0:
            deg += 5 * math.sin(2 * math.pi * 1.1 * e) * math.exp(-2.6 * e) * float(1 - smooth(2.2, 3.0, e))
    return math.radians(deg)


# ---- cairo helpers ----------------------------------------------------------
def canvas(w=PW, h=PH, scale=U):
    s = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
    c = cairo.Context(s)
    c.scale(scale, scale)
    return s, c


def to_rgba(s):
    """Premultiplied RGBA floats 0..1."""
    a = np.ndarray((s.get_height(), s.get_width(), 4), np.uint8, s.get_data(), strides=(s.get_height() and s.get_stride(), 4, 1))
    return a[..., [2, 1, 0, 3]].astype(np.float32) / 255


def over(img, layer):
    img *= 1 - layer[..., 3:]
    img += layer[..., :3]


def hexc(h):
    return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))


def arm(c, k):
    c.save()
    c.rotate(math.radians(60 * k))
    for i, (x, y) in enumerate(LAMBDA):
        (c.line_to if i else c.move_to)(x, y)
    c.close_path()
    c.restore()


def draw_flake(c):
    lo, hi = LAMBDA.min(0), LAMBDA.max(0)
    for k in (1, 3, 5, 0, 2, 4):
        dark = k % 2
        cols = ("#6e0a18", "#a81225", "#cf2233") if dark else ("#2f9d5c", "#4cc47c", "#86e8a6")
        g = cairo.LinearGradient(lo[0], lo[1], hi[0], hi[1])
        for p, h in zip((0, 0.45, 1), cols):
            g.add_color_stop_rgb(p, *hexc(h))
        arm(c, k)
        c.save()
        c.rotate(math.radians(60 * k))
        c.set_source(g)
        c.fill_preserve()
        c.restore()
        c.set_line_join(cairo.LINE_JOIN_ROUND)
        c.set_source_rgba(*hexc("#f0b445" if dark else "#fff0bd"), 0.95)
        c.save()
        c.clip_preserve()
        c.set_line_width(6)
        c.stroke()
        c.restore()
        c.new_path()


# ---- snow on the snowflake --------------------------------------------------
G = 1100                      # the snowflake's own grid, 1 cell = 1 unit
HALF = G // 2


def build_pile(rng):
    s = cairo.ImageSurface(cairo.FORMAT_A8, G, G)
    c = cairo.Context(s)
    c.translate(HALF, HALF)
    for k in range(6):
        arm(c, k)
        c.fill()
    raw = np.ndarray((G, G), np.uint8, s.get_data(), strides=(s.get_stride(), 1)) > 127
    sdf = (distance_transform_edt(~raw) - distance_transform_edt(raw)).astype(np.float32)
    yy, xx = np.mgrid[-10:11, -10:11]
    solid = binary_closing(raw, xx * xx + yy * yy <= 90)   # snow bridges the thin gaps

    # upper edges, joined into runs of neighboring columns
    runs, live = [], []
    for x in range(G):
        col = solid[:, x]
        tops = np.flatnonzero(col[1:] & ~col[:-1]) + 1
        nxt = []
        for y in tops:
            r = next((r for r in live if abs(r["y"][-1] - y) <= 4), None)
            if r is None:
                r = {"x0": x, "y": []}
                runs.append(r)
            else:
                live.remove(r)
            r["y"].append(int(y))
            nxt.append(r)
        live = nxt

    steps = int(SNOW_END * 20)
    pts, birth, hist = [], [], []
    angs = np.radians(np.linspace(-42, 42, 15))
    wts = np.cos(angs * 1.7) ** 2
    dist = np.arange(6, 700, 5)
    for r in runs:
        n = len(r["y"])
        if n < 14:
            continue
        x0, base = r["x0"], np.array(r["y"], float)
        xs = np.arange(n) + x0
        # how much sky each point sees
        expo = np.zeros(n)
        for a, w in zip(angs, wts):
            px = np.clip(xs[:, None] + np.sin(a) * dist, 0, G - 1).astype(int)
            py = np.clip(base[:, None] - 3 - np.cos(a) * dist, 0, G - 1).astype(int)
            expo += w * ~solid[py, px].any(1)
        expo = gaussian_filter1d(expo / wts.sum(), 6)
        # room above, and walls at either end
        room = np.array([(np.flatnonzero(solid[:y - 2, x])[-1:].tolist() or [-999])[0] for x, y in zip(xs, base.astype(int))])
        room = np.clip(base - room - 6, 0, 400)
        wall = [bool(solid[int(base[e]) - 12, np.clip(xs[e] + d, 0, G - 1)]) for e, d in ((0, -4), (-1, 4))]
        lump = 1 + 0.25 * gaussian_filter1d(rng.standard_normal(n), 14, mode="reflect") * 6
        h = np.zeros(n)
        hs = np.zeros((steps + 1, n), np.float32)
        for i in range(steps):
            h += 3.7 / 20 * expo * lump
            for _ in range(40):
                surf = np.concatenate([[base[0] - h[0] if wall[0] else base[0]], base - h,
                                       [base[-1] - h[-1] if wall[1] else base[-1]]])
                d = np.diff(surf)                       # > 0: lower to the right
                f = np.sign(d) * np.maximum(np.abs(d) - 0.85, 0) * 0.24 + d * 0.012
                left = np.concatenate([[0], h])
                right = np.concatenate([h, [0]])
                f = np.where(f > 0, np.minimum(f, left * 0.45), -np.minimum(-f, right * 0.45))
                f[0], f[-1] = (0 if wall[0] else min(f[0], 0)), (0 if wall[1] else max(f[-1], 0))
                h += f[:-1] - f[1:]
            h = np.clip(h, 0, room)
            hs[i + 1] = h
        hs = gaussian_filter1d(hs, 2.0, axis=1, mode="nearest")
        hist.append((x0, base, hs))
        # fill the final pile with grains; each appears when the pile reaches it
        sp = 2.3
        top = hs[-1].max()
        if top < 2:
            continue
        gx, gh = np.meshgrid(np.arange(0, n - 1, sp), np.arange(0.5, top, sp))
        gx = (gx + rng.uniform(-0.8, 0.8, gx.shape)).clip(0, n - 1.01).ravel()
        gh = (gh + rng.uniform(-0.8, 0.8, gh.shape)).clip(0.1).ravel()
        ix = gx.astype(int)
        ok = gh < hs[-1][ix]
        gx, gh, ix = gx[ok], gh[ok], ix[ok]
        by = base[ix] + (base[np.minimum(ix + 1, n - 1)] - base[ix]) * (gx - ix)
        reach = (np.maximum.accumulate(hs, 0)[:, ix] < gh).sum(0) / 20
        pts.append(np.stack([gx + x0 - HALF, by - gh - HALF], 1))
        birth.append(reach)
    return sdf, solid, np.concatenate(pts).astype(np.float64), np.concatenate(birth), hist


@njit
def bil(g, x, y):
    n = g.shape[0]
    if x < 1 or y < 1 or x > n - 3 or y > n - 3:
        return 99.0
    i, j = int(y), int(x)
    fy, fx = y - i, x - j
    return ((g[i, j] * (1 - fx) + g[i, j + 1] * fx) * (1 - fy)
            + (g[i + 1, j] * (1 - fx) + g[i + 1, j + 1] * fx) * fy)


@njit
def drop(p0, rel, sdf, th, nsub, dt, land, drag, half, g):
    """Fly the grains. th: angle at every substep. Returns positions per frame
    relative to the snowflake's center and each grain's landing time."""
    n = len(p0)
    nf = (len(th) - 1) // nsub
    out = np.zeros((nf, n, 2), np.float32)
    pos, vel = np.zeros((n, 2)), np.zeros((n, 2))
    state = np.zeros(n, np.int8)
    tland = np.full(n, 1e9)
    cell, gn = 5.0, 500
    dens = np.zeros((gn, gn), np.float32)
    k = 0
    for f in range(nf):
        for _ in range(nsub):
            a = th[k + 1]
            w = (th[k + 1] - th[k]) / dt
            ca, sa = math.cos(a), math.sin(a)
            dens[:] = 0
            for i in range(n):
                if state[i] == 1:
                    u, v = int(pos[i, 0] / cell + gn / 2), int(pos[i, 1] / cell + gn / 2)
                    if 1 < u < gn - 2 and 1 < v < gn - 2:
                        dens[v, u] += 1
            for i in range(n):
                if state[i] == 2:
                    continue
                if state[i] == 0:
                    x, y = p0[i, 0] * ca - p0[i, 1] * sa, p0[i, 0] * sa + p0[i, 1] * ca
                    pos[i, 0], pos[i, 1] = x, y
                    if k * dt >= rel[i]:
                        state[i] = 1
                        vel[i, 0], vel[i, 1] = -w * y * 0.8, w * x * 0.8
                    continue
                vx, vy = vel[i, 0], vel[i, 1]
                vy += g * dt
                # crowded grains push each other apart
                u, v = int(pos[i, 0] / cell + gn / 2), int(pos[i, 1] / cell + gn / 2)
                if 1 < u < gn - 2 and 1 < v < gn - 2 and dens[v, u] > 5:
                    vx -= 260 * dt * min(12, max(-12, dens[v, u + 1] - dens[v, u - 1]))
                    vy -= 260 * dt * min(12, max(-12, dens[v + 1, u] - dens[v - 1, u]))
                q = 1 - drag[i] * dt
                vx *= q
                vy *= q
                x, y = pos[i, 0] + vx * dt, pos[i, 1] + vy * dt
                lx, ly = x * ca + y * sa + half, -x * sa + y * ca + half
                d = bil(sdf, lx, ly)
                if d < 2.0:
                    nx = bil(sdf, lx + 1.5, ly) - bil(sdf, lx - 1.5, ly)
                    ny = bil(sdf, lx, ly + 1.5) - bil(sdf, lx, ly - 1.5)
                    m = math.sqrt(nx * nx + ny * ny) + 1e-6
                    wx, wy = (nx * ca - ny * sa) / m, (nx * sa + ny * ca) / m
                    x += wx * (2.0 - d)
                    y += wy * (2.0 - d)
                    sx, sy = -w * y, w * x
                    rx, ry = vx - sx, vy - sy
                    vn = rx * wx + ry * wy
                    if vn < 0:
                        rx -= 1.12 * vn * wx
                        ry -= 1.12 * vn * wy
                    fr = 1 - 1.5 * dt
                    vx, vy = rx * fr + sx, ry * fr + sy
                if y > land[i]:
                    y = land[i]
                    state[i] = 2
                    tland[i] = k * dt
                pos[i, 0], pos[i, 1] = x, y
                vel[i, 0], vel[i, 1] = vx, vy
            k += 1
        for i in range(n):
            out[f, i, 0], out[f, i, 1] = pos[i, 0], pos[i, 1]
    return out, tland


# ---- splats -----------------------------------------------------------------
@njit
def dots(img, x, y, r, a, cr, cg, cb):
    """Soft round dots, painted over the image."""
    h, w, _ = img.shape
    for i in range(len(x)):
        if a[i] <= 0.003:
            continue
        rr = r[i] * 1.5 + 1
        for py in range(max(0, int(y[i] - rr)), min(h, int(y[i] + rr) + 2)):
            for px in range(max(0, int(x[i] - rr)), min(w, int(x[i] + rr) + 2)):
                q = 1 - math.sqrt((px - x[i]) ** 2 + (py - y[i]) ** 2) / rr
                if q <= 0:
                    continue
                k = a[i] * min(1.0, q * q * (3 - 2 * q) * 1.35)
                img[py, px, 0] += (cr - img[py, px, 0]) * k
                img[py, px, 1] += (cg - img[py, px, 1]) * k
                img[py, px, 2] += (cb - img[py, px, 2]) * k


@njit
def lamps(img, base, x, y, r, w, col):
    """Glow of each lamp: a halo in the air, plus light on what is behind it."""
    h, wd, _ = img.shape
    for i in range(len(x)):
        rr = r[i] * 12
        for py in range(max(0, int(y[i] - rr)), min(h, int(y[i] + rr) + 1)):
            for px in range(max(0, int(x[i] - rr)), min(wd, int(x[i] + rr) + 1)):
                d2 = ((px - x[i]) ** 2 + (py - y[i]) ** 2) / (r[i] * r[i])
                q = 1 - d2 / 144
                if q <= 0:
                    continue
                air = w[i] * q * q * (0.30 / (1 + d2 * 0.55) + 0.022)
                lit = w[i] * q * q * 1.9 / (1 + d2 * 0.10)
                for c in range(3):
                    img[py, px, c] += col[i, c] * (air + lit * base[py, px, c])


@njit
def density(buf, x, y, a, s):
    h, w = buf.shape
    rr = 2.6 * s
    for i in range(len(x)):
        if a[i] <= 0:
            continue
        for py in range(max(0, int(y[i] - rr)), min(h, int(y[i] + rr) + 2)):
            for px in range(max(0, int(x[i] - rr)), min(w, int(x[i] + rr) + 2)):
                buf[py, px] += a[i] * math.exp(-((px - x[i]) ** 2 + (py - y[i]) ** 2) / (2 * s * s))


# ---- the still scene --------------------------------------------------------
def pine(c, rng, x, y, h, col, snow, light=0.0):
    """A small snowy pine for the background."""
    w = h * 0.27
    c.set_source_rgb(*[v * 0.7 for v in col])
    c.rectangle(x - h * 0.02, y - h * 0.08, h * 0.04, h * 0.1)
    c.fill()
    n = 7
    for i in reversed(range(n)):
        top, bot = y - h * (1 - i / (n + 1.2)), y - h * (0.93 - (i + 1) / (n + 0.4)) * 0.97
        hw = w * (0.18 + 0.82 * (i + 1) / n)
        for pas in (0, 1):
            c.move_to(x, top)
            m = 7
            for j in range(m + 1):
                u = 1 - 2 * j / m
                jy = bot - abs(u) * h * 0.015 + (h * 0.022 if j % 2 else 0)
                if pas:
                    jy = top + (jy - top) * (0.62 if j % 2 else 0.42)
                    c.line_to(x + u * hw * (0.55 + 0.05 * rng.random()), jy)
                else:
                    c.line_to(x + u * hw * (0.95 + 0.08 * rng.random()), jy)
            c.close_path()
            if pas:
                c.set_source_rgba(*snow, 0.75)
            else:
                f = 0.75 + 0.45 * i / n + light
                c.set_source_rgb(*[min(1, v * f) for v in col])
            c.fill()


def ridge(rng, amp, rough):
    xs = np.linspace(0, W, 400)
    y = np.zeros(400)
    for o in range(1, 6):
        y += np.sin(xs / W * math.pi * 2 * o * rough + rng.uniform(0, 7)) / o ** 1.2
    return xs, y * amp


def ground_fill(c, xs, ys, top, bottom, depth):
    c.move_to(-10, H + 10)
    for x, y in zip(xs, ys):
        c.line_to(x, y)
    c.line_to(W + 10, ys[-1])
    c.line_to(W + 10, H + 10)
    c.close_path()
    g = cairo.LinearGradient(0, ys.min(), 0, ys.min() + depth)
    g.add_color_stop_rgb(0, *hexc(top))
    g.add_color_stop_rgb(1, *hexc(bottom))
    c.set_source(g)
    c.fill()


def cabin(c):
    x, y = CABIN_X, CABIN_Y
    c.save()
    c.translate(x, y)
    # chimney
    c.set_source_rgb(*hexc("#2c2338"))
    c.rectangle(62, -248, 40, 90)
    c.fill()
    c.set_source_rgb(*hexc("#c9d8f7"))
    c.rectangle(57, -258, 50, 14)
    c.fill()
    # log walls
    c.set_source_rgb(*hexc("#2a1d2b"))
    c.rectangle(-150, -115, 300, 125)
    c.fill()
    for i in range(8):
        c.set_source_rgb(*hexc("#4a3138" if i % 2 else "#402a33"))
        c.rectangle(-150, -115 + i * 15.6, 300, 12.5)
        c.fill()
    # gable
    c.move_to(-150, -112)
    c.line_to(0, -215)
    c.line_to(150, -112)
    c.close_path()
    c.set_source_rgb(*hexc("#38252f"))
    c.fill()
    # windows and door
    def window(wx, wy, ww, wh):
        c.set_source_rgb(*hexc("#1f141d"))
        c.rectangle(wx - 5, wy - 5, ww + 10, wh + 10)
        c.fill()
        g = cairo.LinearGradient(0, wy, 0, wy + wh)
        g.add_color_stop_rgb(0, *hexc("#ffc863"))
        g.add_color_stop_rgb(1, *hexc("#ff9a3c"))
        c.set_source(g)
        c.rectangle(wx, wy, ww, wh)
        c.fill()
        c.set_source_rgb(*hexc("#1f141d"))
        c.rectangle(wx + ww / 2 - 2, wy, 4, wh)
        c.rectangle(wx, wy + wh / 2 - 2, ww, 4)
        c.fill()
        c.set_source_rgb(*hexc("#dbe6ff"))
        c.rectangle(wx - 8, wy + wh + 3, ww + 16, 6)
        c.fill()
    window(-118, -85, 58, 48)
    window(60, -85, 58, 48)
    window(-17, -172, 34, 34)
    c.set_source_rgb(*hexc("#1f141d"))
    c.rectangle(-30, -90, 60, 100)
    c.fill()
    c.set_source_rgb(*hexc("#6b3a35"))
    c.rectangle(-25, -85, 50, 95)
    c.fill()
    # wreath
    c.set_line_width(7)
    c.set_source_rgb(*hexc("#2f8a55"))
    c.arc(0, -52, 13, 0, 7)
    c.stroke()
    c.set_source_rgb(*hexc("#ff4a4a"))
    c.arc(0, -39, 4.5, 0, 7)
    c.fill()
    # roof with thick snow
    c.set_line_join(cairo.LINE_JOIN_ROUND)
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    c.set_line_width(16)
    c.set_source_rgb(*hexc("#241824"))
    c.move_to(-182, -92)
    c.line_to(0, -218)
    c.line_to(182, -92)
    c.stroke()
    for w, col, dy in ((26, "#8ea6d6", -14), (18, "#d5e2ff", -18)):
        c.set_line_width(w)
        c.set_source_rgb(*hexc(col))
        c.move_to(-184, -92 + dy)
        c.line_to(0, -218 + dy)
        c.line_to(184, -92 + dy)
        c.stroke()
    c.restore()


def tree_radius(v):
    return TREE_W * (0.03 + 0.97 * v ** 0.92)


def tree_point(v, phi, out=1.0):
    """A point on the tree's surface: v = 0 top .. 1 bottom, phi = 0 facing us."""
    r = tree_radius(v) * out
    y0 = TREE_Y - 95 - TREE_H * 0.9 * (1 - v)
    return TREE_X + r * math.sin(phi), y0 + r * 0.20 + r * 0.17 * math.cos(phi)


def draw_tree(c, rng):
    # trunk
    g = cairo.LinearGradient(TREE_X - 30, 0, TREE_X + 30, 0)
    g.add_color_stop_rgb(0, *hexc("#3a2529"))
    g.add_color_stop_rgb(1, *hexc("#1c1219"))
    c.set_source(g)
    c.rectangle(TREE_X - 26, TREE_Y - 130, 52, 135)
    c.fill()
    c.set_line_cap(cairo.LINE_CAP_ROUND)
    rows = 46
    for row in reversed(range(rows)):
        v = (row + 0.6) / rows
        nb = int(12 + 30 * v)
        phis = np.linspace(-1.9, 1.9, nb) + rng.uniform(-0.09, 0.09, nb)
        for phi in sorted(phis, key=lambda p: math.cos(p)):
            out = rng.uniform(0.84, 1.07) * (1.05 if row % 5 == 0 else 0.93)
            x1, y1 = tree_point(v, phi, out)
            r = tree_radius(v)
            x0 = TREE_X + (x1 - TREE_X) * 0.25
            y0 = y1 - r * 0.24 - 8
            face = 0.5 + 0.5 * math.cos(phi)
            ln = 9 + 15 * v
            m = int(9 + 15 * v)
            tone = rng.uniform(0.8, 1.2)
            for j in range(m):
                q = (j + 0.5) / m
                bx, by = x0 + (x1 - x0) * q, y0 + (y1 - y0) * (q ** 1.4)
                d = math.atan2((y1 - y0) * (0.5 + q), x1 - x0)
                lum = (0.25 + 0.75 * q) * (0.35 + 0.65 * face) * tone
                for side in (-1, 1):
                    a = d + side * rng.uniform(0.45, 0.95)
                    k = ln * (1.15 - 0.5 * q) * rng.uniform(0.75, 1.15)
                    c.set_line_width(rng.uniform(1.6, 2.8))
                    c.set_source_rgb(0.035 + 0.075 * lum, 0.11 + 0.30 * lum, 0.12 + 0.19 * lum)
                    c.move_to(bx, by)
                    c.line_to(bx + k * math.cos(a), by + k * math.sin(a) + 2)
                    c.stroke()
            if rng.random() < 0.24 and row > 1:         # snow resting on the branch
                for j in range(int(4 + 6 * v)):
                    q = rng.uniform(0.6, 1.0)
                    bx, by = x0 + (x1 - x0) * q, y0 + (y1 - y0) * (q ** 1.4) - 3
                    b = 0.45 + 0.5 * face
                    c.set_source_rgba(0.80 * b, 0.88 * b, 1.0 * b, 0.85)
                    c.arc(bx + rng.uniform(-6, 6), by + rng.uniform(-2, 2), rng.uniform(2, 3 + 3 * v), 0, 7)
                    c.fill()


def ornaments(c, rng):
    cols = ["#c81e2e", "#f2c14e", "#f3f0e6", "#c81e2e", "#f7d98a"]
    placed = []
    for _ in range(4000):
        if len(placed) >= 46:
            break
        v, phi = rng.uniform(0.12, 0.99) ** 0.7, rng.uniform(-1.25, 1.25)
        x, y = tree_point(v, phi, 0.95)
        if any((x - a) ** 2 + (y - b) ** 2 < 62 ** 2 for a, b in placed):
            continue
        placed.append((x, y))
        r = 8 + 7 * v
        col = hexc(cols[len(placed) % len(cols)])
        g = cairo.RadialGradient(x - r * 0.35, y - r * 0.4, r * 0.1, x, y, r)
        g.add_color_stop_rgb(0, *[min(1, 0.55 + 0.6 * k) for k in col])
        g.add_color_stop_rgb(0.35, *col)
        g.add_color_stop_rgb(1, *[k * 0.28 for k in col])
        c.set_source_rgb(0.75, 0.7, 0.55)
        c.rectangle(x - 2.5, y - r - 4, 5, 6)
        c.fill()
        c.arc(x, y, r, 0, 7)
        c.set_source(g)
        c.fill()


def gift(c, x, y, w, h, col, rib):
    col, rib = hexc(col), hexc(rib)
    g = cairo.LinearGradient(x, 0, x + w, 0)
    g.add_color_stop_rgb(0, *col)
    g.add_color_stop_rgb(1, *[k * 0.55 for k in col])
    c.set_source(g)
    c.rectangle(x, y - h, w, h)
    c.fill()
    c.set_source_rgb(*[min(1, k * 1.15) for k in col])
    c.rectangle(x - 4, y - h - 4, w + 8, h * 0.2)
    c.fill()
    c.set_source_rgb(*rib)
    c.rectangle(x + w * 0.43, y - h - 4, w * 0.14, h + 4)
    c.fill()
    c.set_line_width(6)
    for s in (-1, 1):
        c.save()
        c.translate(x + w / 2, y - h - 5)
        c.rotate(s * 0.75)
        c.scale(9, 16)
        c.arc(0, -1, 1, 0, 7)
        c.restore()
        c.stroke()
    c.set_source_rgba(0.88, 0.94, 1, 0.95)          # snow on the lid
    c.move_to(x - 5, y - h - 2)
    c.curve_to(x + w * 0.2, y - h - 13, x + w * 0.3, y - h - 9, x + w * 0.38, y - h - 2)
    c.close_path()
    c.fill()


def star(c, x, y, r):
    c.save()
    c.translate(x, y)
    for i in range(10):
        a0, a1 = -math.pi / 2 + i * math.pi / 5, -math.pi / 2 + (i + 1) * math.pi / 5
        r0, r1 = (r, r * 0.42) if i % 2 == 0 else (r * 0.42, r)
        c.move_to(0, 0)
        c.line_to(r0 * math.cos(a0), r0 * math.sin(a0))
        c.line_to(r1 * math.cos(a1), r1 * math.sin(a1))
        c.close_path()
        c.set_source_rgb(*hexc("#fff0b0" if i % 2 else "#f5b83d"))
        c.fill()
    c.restore()


def bulb(c, x, y, r, tilt, col):
    """An unlit bulb with its cap; the glow is added per frame."""
    c.save()
    c.translate(x, y)
    c.rotate(tilt)
    c.set_source_rgb(0.10, 0.16, 0.17)
    c.rectangle(-r * 0.45, -r * 1.75, r * 0.9, r * 0.9)
    c.fill()
    c.move_to(0, r * 1.7)
    c.curve_to(-r * 0.9, r * 0.7, -r * 1.15, -r * 0.1, -r * 0.5, -r * 0.95)
    c.line_to(r * 0.5, -r * 0.95)
    c.curve_to(r * 1.15, -r * 0.1, r * 0.9, r * 0.7, 0, r * 1.7)
    c.set_source_rgb(*[0.08 + 0.42 * k for k in col])
    c.fill()
    c.restore()


def build_scene(rng):
    """Everything that never moves, and the list of lamps."""
    yy, xx = np.mgrid[0:PH, 0:PW].astype(np.float32) / U
    v = np.clip(yy / 1080, 0, 1)[..., None]
    img = np.array(hexc("#060a20")) * (1 - v) + np.array(hexc("#25356f")) * v ** 1.5
    img = img.astype(np.float32)
    # moonlight and the snowflake's own warm light in the air
    mx, my = CX - SIDE + 130, 330
    d = np.hypot(xx - mx, yy - my)
    img += (np.exp(-d / 210) * 0.30)[..., None] * np.array([0.62, 0.74, 1.0], np.float32)
    d = np.hypot((xx - CX) / 1.15, yy - CY)
    img += (np.exp(-(d / 520) ** 2) * 0.15)[..., None] * np.array([1.0, 0.62, 0.32], np.float32)

    s, c = canvas()
    n = int(420 * W / 3440)
    for x, y, b in zip(rng.uniform(0, W, n), rng.uniform(0, 950, n) ** 1.0, rng.random(n) ** 3):
        c.set_source_rgba(0.85, 0.92, 1, 0.2 + 0.7 * b)
        c.arc(x, y, 0.7 + 1.3 * b, 0, 7)
        c.fill()
    # moon
    g = cairo.RadialGradient(mx - 22, my - 22, 5, mx, my, 74)
    g.add_color_stop_rgb(0, *hexc("#ffffff"))
    g.add_color_stop_rgb(1, *hexc("#c3d2f5"))
    c.arc(mx, my, 72, 0, 7)
    c.set_source(g)
    c.fill()
    for ox, oy, r in ((-24, 12, 15), (20, -22, 11), (26, 24, 18), (-8, -34, 8), (0, 44, 9)):
        c.set_source_rgba(0.55, 0.63, 0.82, 0.30)
        c.arc(mx + ox, my + oy, r, 0, 7)
        c.fill()
    # far hills and forest
    xs, y = ridge(rng, 46, 1.6)
    ground_fill(c, xs, 985 + y, "#5069a8", "#2b3d78", 230)
    ys = 1065 + ridge(rng, 16, 1.2)[1]
    for x in np.sort(rng.uniform(-30, W + 30, int(W / 23))):
        pine(c, rng, x, np.interp(x, xs, ys) + rng.uniform(0, 18), rng.uniform(70, 150),
             hexc("#1b2a58"), hexc("#5f7cc0"))
    ground_fill(c, xs, ys + 8, "#5a75b8", "#4a63a5", 160)
    near = [x for x in rng.uniform(-40, W + 40, int(W / 62)) if abs(x - CX) > 470]
    for x in sorted(near):
        pine(c, rng, x, np.interp(x, xs, ys) + rng.uniform(40, 62), rng.uniform(170, 310),
             hexc("#142350"), hexc("#8ba6e2"))
    ys2 = 1135 + ridge(rng, 10, 1.0)[1]
    ground_fill(c, xs, ys2, "#7f9ad6", "#5871b2", 330)
    cabin(c)
    # foreground drift in front of the cabin's feet
    ys3 = 1168 + ridge(rng, 9, 1.3)[1]
    ground_fill(c, xs, ys3, "#93ace2", "#4c64a6", 300)
    # shadow under the tree
    c.save()
    c.translate(TREE_X, TREE_Y + 2)
    c.scale(390, 52)
    g = cairo.RadialGradient(0, 0, 0, 0, 0, 1)
    g.add_color_stop_rgba(0, 0.05, 0.08, 0.22, 0.75)
    g.add_color_stop_rgba(1, 0.05, 0.08, 0.22, 0)
    c.set_source(g)
    c.arc(0, 0, 1, 0, 7)
    c.fill()
    c.restore()
    draw_tree(c, rng)
    ornaments(c, rng)
    over(img, to_rgba(s))

    # warm light from the cabin and cold light under the snowflake, on the snow
    warm = np.array([1.0, 0.36, -0.35], np.float32)
    snowy = smooth(1165, 1185, yy)
    for ox in (-89, 89):
        d = np.hypot((xx - CABIN_X - ox) / 1.5, (yy - CABIN_Y - 45) / 0.55)
        img += (np.exp(-(d / 95) ** 2) * 0.30 * snowy)[..., None] * warm
    d = np.hypot((xx - CX) / 1.0, (yy - GROUND - 10) / 0.17)
    img += (np.exp(-(d / 430) ** 2) * 0.20 * snowy)[..., None] * np.array([1.0, 0.72, 0.42], np.float32)
    # keep the bottom calm and dark enough for a dock or a bar
    img *= (1 - 0.35 * smooth(1240, 1440, yy))[..., None]

    # lamps: along the tree in a spiral, and on strings across the top
    lx, ly, lr, lc, lk = [], [], [], [], []
    s, c = canvas()
    for (ox, w, h, col, rib) in ((-255, 100, 74, "#b3283a", "#ffe1a0"), (-140, 76, 104, "#2f9a63", "#fff3c9"),
                                 (120, 118, 80, "#a81f30", "#f2c14e"), (58, 66, 56, "#f0ece0", "#b3283a"),
                                 (-190, 62, 46, "#d9a53a", "#a3202f")):
        gift(c, TREE_X + ox, TREE_Y + (22 if h > 60 else 40), w, h, col, rib)
    turns = 8.5
    prev, run = None, 0.0
    c.set_source_rgba(0.02, 0.05, 0.07, 0.7)
    c.set_line_width(2)
    spots = []
    for q in np.linspace(0, 1, 9000):
        v = 0.05 + 0.94 * q ** 0.72
        phi = (2 * math.pi * turns * q ** 0.8) % (2 * math.pi) - math.pi
        if abs(phi) > 1.62:
            prev = None
            continue
        x, y = tree_point(v, phi, 0.97)
        if prev:
            run += math.hypot(x - prev[0], y - prev[1])
            c.move_to(*prev)
            c.line_to(x, y)
            c.stroke()
        if run > 40:
            run = 0
            spots.append((x, y))
        prev = (x, y)
    for i, (x, y) in enumerate(spots):
        k = i % 5
        bulb(c, x, y + 5, 6.2, rng.uniform(-0.5, 0.5), BULBS[k])
        lx.append(x); ly.append(y + 6); lr.append(6.6); lc.append(k); lk.append(i)
    star(c, TREE_X, TREE_Y - 95 - TREE_H * 0.9 - 18, 46)
    # strings across the top
    spans = max(4, round(W / 560))
    xsn = np.linspace(-60, W + 60, spans + 1)
    xsn[1:-1] += rng.uniform(-40, 40, spans - 1)
    i = 0
    for a, b in zip(xsn[:-1], xsn[1:]):
        dip = rng.uniform(95, 140)
        f = lambda q: (a + (b - a) * q, 18 + dip * (1 - (2 * q - 1) ** 2))
        c.set_source_rgb(0.04, 0.10, 0.10)
        c.set_line_width(4)
        c.move_to(*f(0))
        for q in np.linspace(0, 1, 60):
            c.line_to(*f(q))
        c.stroke()
        m = int((b - a) / 62)
        for j in range(m):
            q = (j + 0.5) / m
            x, y = f(q)
            k = i % 5
            tilt = (2 * q - 1) * 0.35 + rng.uniform(-0.12, 0.12)
            bulb(c, x, y + 20, 11, tilt, BULBS[k])
            lx.append(x - 0.1 * tilt * 20); ly.append(y + 21); lr.append(11.5); lc.append(k); lk.append(1000 + i)
            i += 1
    over(img, to_rgba(s))
    return img, [np.array(a) for a in (lx, ly, lr, lc, lk)]


# ---- set everything up (before the workers fork) ----------------------------
rng = np.random.default_rng(args.seed)
SCENE, (LX, LY, LR, LC, LK) = build_scene(rng)
TREE_LAMP = LK < 1000
SDF, SOLID, P0, BIRTH, PILES = build_pile(rng)

NSUB = 16
F0 = int((SPIN - 0.3) * FPS)                 # the grain simulation's first frame
DT = 1 / FPS / NSUB
_ts = F0 / FPS + np.arange((NF - F0) * NSUB + 1) * DT
_th = np.array([angle(min(t, T - 1e-6)) for t in _ts])
# snow lets go in clumps: at a tilt that varies smoothly over the pile, top first
_noise = gaussian_filter(rng.standard_normal((G, G)), 13)
_noise /= _noise.std()
_cl = _noise[(P0[:, 1] + HALF).astype(int), (P0[:, 0] + HALF).astype(int)]
_dep = map_coordinates(SDF, [P0[:, 1] + HALF, P0[:, 0] + HALF], order=1)
_lim = np.clip(24 + 11 * _cl - 0.20 * _dep + rng.normal(0, 1.5, len(P0)), 9, 62)
_deg = np.maximum.accumulate(np.degrees(_th))
REL = np.searchsorted(_deg, _lim) * DT
LAND = GROUND - CY + rng.triangular(-22, 5, 48, len(P0))
FLY, TLAND = drop(P0, REL, SDF, _th, NSUB, DT, LAND, 0.15 + 1.6 * rng.random(len(P0)) ** 4, HALF, 1050.0)
TLAND += F0 / FPS
LANDED = TLAND < T
# landed snow lingers a moment, but not on the tree and the gifts
LINGER = np.where(FLY[-1, :, 0] + CX > TREE_X - 390, 0.1, 0.7)
GRAIN_S = rng.uniform(0.85, 1.15, len(P0))

# the heap on the ground: grows as snow lands, evened out before the next drop
_h = np.histogram(FLY[-1, LANDED, 0] + CX, bins=int(W), range=(0, W))[0].astype(float)
HEAP = gaussian_filter1d(_h, 34) + 0.35 * gaussian_filter1d(_h, 90)
HEAP *= 34 / HEAP.max()
HEAP *= 1 - smooth(TREE_X - 520, TREE_X - 370, np.arange(len(HEAP)))   # not over the gifts
_tl = np.sort(TLAND[LANDED])

# powder kicked up by landing snow
_pick = rng.choice(np.flatnonzero(LANDED), min(260, LANDED.sum()), replace=False)
PUFF_T, PUFF_X = TLAND[_pick], FLY[-1, _pick, 0] + CX
PUFF_Y = FLY[-1, _pick, 1] + CY
PUFF_V = rng.normal(0, 70, len(_pick)) + (PUFF_X - CX) * 0.25
PUFF_U, PUFF_R = rng.uniform(20, 95, len(_pick)), rng.uniform(14, 40, len(_pick))
PUFF_L = rng.uniform(1.0, 2.3, len(_pick))


class Snow:
    """Falling flakes that repeat after T: whole numbers of falls, sways and
    screen widths of drift per loop."""

    def __init__(self, n, falls, size, alpha):
        n = int(n * W / 3440)
        self.span = H + 80
        self.n = rng.integers(falls[0], falls[1] + 1, n)
        self.y0, self.x0 = rng.uniform(0, self.span, n), rng.uniform(0, W + 80, n)
        self.r = rng.uniform(*size, n)
        self.a = alpha * rng.uniform(0.6, 1, n)
        self.k, self.ph = rng.integers(4, 11, n), rng.uniform(0, 2 * math.pi, n)
        self.sw = rng.uniform(8, 34, n)

    def at(self, t):
        q = t / T
        fall = self.y0 + self.n * self.span * q
        x = self.x0 + self.sw * np.sin(2 * math.pi * self.k * q + self.ph) + 22 * math.sin(2 * math.pi * q * 2)
        return x % (W + 80) - 40, fall % self.span - 40, np.floor(fall / self.span)


FAR = Snow(1100, (2, 3), (0.9, 1.7), 0.55)
MID = Snow(620, (3, 5), (1.9, 3.3), 0.90)
NEAR = Snow(60, (6, 8), (6, 13), 0.26)


def pile_top(t):
    """Snow surface as a solid mask in the snowflake's grid (for landing flakes)."""
    m = SOLID.copy()
    i = min(int(t * 20), int(SNOW_END * 20))
    if t < SPIN + 0.5:
        for x0, base, hs in PILES:
            for j in range(0, len(base)):
                m[int(base[j] - hs[i, j]):int(base[j]) + 1, x0 + j] = True
    return m


def land_flakes():
    """A mid-distance flake that meets the snowflake ends there, until its next fall."""
    vis = np.ones((NF, len(MID.r)), bool)
    lost = np.zeros(len(MID.r), bool)
    last = MID.at(0)[2]
    for f in range(2 * NF):                      # twice, so the loop's start is right too
        t = (f % NF) / FPS
        if f % 15 == 0:
            m = pile_top(t)
        x, y, turn = MID.at(t)
        lost &= turn == last
        last = turn
        a = -angle(t)
        dx, dy = x - CX, y - CY
        lx = (dx * math.cos(a) - dy * math.sin(a) + HALF).astype(int)
        ly = (dx * math.sin(a) + dy * math.cos(a) + HALF).astype(int)
        ok = (lx >= 0) & (ly >= 0) & (lx < G) & (ly < G)
        hit = np.zeros(len(lost), bool)
        hit[ok] = m[ly[ok], lx[ok]]
        # one in five drifts past in front instead, or the inside would look empty
        lost |= hit & (np.arange(len(lost)) % 5 != 0)
        vis[f % NF] = ~lost
    return vis


MID_VIS = land_flakes()

# the snowflake's glow, turned with it
_s, _c = canvas(int(1300 * U), int(1300 * U))
_c.translate(650, 650)
draw_flake(_c)
_a = to_rgba(_s)
GLOW = sum(np.stack([gaussian_filter(_a[..., k], s * U) for k in range(3)], -1) * w
           for s, w in ((9, 0.32), (34, 0.42), (90, 0.45)))
DITHER = (rng.random((PH, PW, 1)) + rng.random((PH, PW, 1)) - 1).astype(np.float32) * 0.9

SMOKE = [(rng.uniform(-1, 1), rng.uniform(0, 7)) for _ in range(26)]
TW = [(rng.uniform(0, W), rng.uniform(150, 800), int(rng.integers(5, 14)), rng.uniform(0, 7)) for _ in range(int(W / 60))]


def lamp_levels(t):
    """Tree: colors take turns, with a twinkle. Strings: a chase in threes."""
    q = t / T
    tree = 0.5 + 0.5 * np.sin(2 * math.pi * (16 * q - LC / 5))
    tree = 0.14 + 0.86 * smooth(0.22, 0.72, tree)
    tw = np.sin(2 * math.pi * ((23 + LK * 7 % 19) * q + LK * 0.381))
    tree = np.maximum(tree, 1.25 * smooth(0.93, 1.0, tw))
    chase = 0.5 + 0.5 * np.cos(2 * math.pi * (16 * q - LK % 3 / 3))
    chase = 0.12 + 0.88 * smooth(0.25, 0.75, chase)
    return np.where(TREE_LAMP, tree, chase)


def dot(img, x, y, r, a, col):
    dots(img, np.asarray(x) * U, np.asarray(y) * U, np.asarray(r) * U, np.asarray(a, float), *col)


def frame(f):
    t = f / FPS
    q = t / T
    img = SCENE.copy()

    # stars that twinkle, chimney smoke, far snow
    for x, y, k, ph in TW:
        b = max(0.0, math.sin(2 * math.pi * k * q + ph)) ** 3
        dot(img, [x], [y], [2.0], [0.8 * b], (0.9, 0.95, 1))
    n = len(SMOKE)
    for i, (sw, ph) in enumerate(SMOKE):
        a = (q * 4 + i / n) % 1                 # each puff rises 4 times a loop
        dot(img, [CABIN_X + 82 + 110 * a ** 1.5 + 14 * sw * a + 8 * math.sin(ph + 9 * a)],
            [CABIN_Y - 262 - 260 * a], [11 + 46 * a], [0.17 * min(1, a * 8) * (1 - a) ** 1.3], (0.72, 0.78, 0.95))
    x, y, _ = FAR.at(t)
    dot(img, x, y, FAR.r, FAR.a, (0.78, 0.86, 1.0))

    # lamps, the star on the tree and the cabin's windows
    lev = lamp_levels(t)
    lamps(img, SCENE, LX * U, LY * U, LR * U, lev, BULBS[LC])
    on = lev > 0.02
    for k in range(5):
        m = on & (LC == k)
        core = BULBS[k] * 0.55 + 0.45
        dot(img, LX[m], LY[m], LR[m] * 0.8, 0.95 * lev[m].clip(0, 1) ** 1.5, tuple(core))
    pulse = 0.85 + 0.15 * math.sin(2 * math.pi * 8 * q)
    fl = 0.9 + 0.06 * math.sin(2 * math.pi * 21 * q) + 0.04 * math.sin(2 * math.pi * 34 * q + 1)
    ex = np.array([TREE_X, CABIN_X - 89, CABIN_X + 89, CABIN_X])
    ey = np.array([TREE_Y - 113 - TREE_H * 0.9, CABIN_Y - 61, CABIN_Y - 61, CABIN_Y - 155])
    lamps(img, SCENE, ex * U, ey * U, np.array([27, 17, 17, 12.0]) * U, np.array([1.0 * pulse, 0.75 * fl, 0.75 * fl, 0.6 * fl]),
          np.array([[1, 0.80, 0.38]] + [[1, 0.62, 0.25]] * 3))

    # the snowflake: its glow, then itself (blurred along its turn while spinning)
    a0, a1 = angle(max(t - 0.25 / FPS, 0)), angle(min(t + 0.25 / FPS, T - 1e-6))
    sz = GLOW.shape[0]
    ox, oy = int(round(CX * U - sz / 2)), int(round(CY * U - sz / 2))
    am = (angle(t) + math.pi / 6) % (math.pi / 3 * 2) - math.pi / 6
    g = GLOW
    if abs(am) > 1e-3:
        ca, sa = math.cos(am), math.sin(am)
        m = (sz - 1) / 2
        g = np.empty_like(GLOW)
        yy, xx = np.mgrid[0:sz:4, 0:sz:4] - m
        for k in range(3):
            small = map_coordinates(GLOW[..., k], [-xx * sa + yy * ca + m, xx * ca + yy * sa + m], order=1)
            im = Image.fromarray(small.astype(np.float32)).resize((sz, sz), Image.BICUBIC)
            g[..., k] = np.asarray(im)
    y0, y1 = max(0, oy), min(PH, oy + sz)
    box = img[y0:y1, ox:ox + sz]
    box += g[y0 - oy:y1 - oy] * (1 - np.clip(box, 0, 1)) * (0.94 + 0.06 * math.sin(2 * math.pi * 4 * q))

    n = min(9, 1 + int(abs(a1 - a0) * R * U / 2.5))
    acc = 0
    for i in range(n):
        s, c = canvas(sz, sz)
        c.translate(CX - ox / U, CY - oy / U)
        c.rotate(a0 + (a1 - a0) * (i + 0.5) / n)
        draw_flake(c)
        acc = acc + to_rgba(s)
    over(box, (acc / n)[y0 - oy:y1 - oy])

    # the heap on the ground
    grown = np.searchsorted(_tl, t) / len(_tl) if t > SPIN else 1.0
    since = (t - _tl[-1]) % T if t > SPIN else t + T - _tl[-1]
    if t > SPIN and t < _tl[-1]:
        since = 0
    amt = grown * (1 - float(smooth(0.5, 20, since)))
    if amt > 0.002:
        gy0, gy1 = int((GROUND - 60) * U), int((GROUND + 60) * U)
        yy = (np.arange(gy0, gy1) / U)[:, None]
        hx = np.interp(np.arange(PW) / U, np.arange(len(HEAP)), HEAP) * amt
        top = GROUND + 12 - hx * 1.25
        inside = np.clip((yy - top) * 0.5 + 0.5, 0, 1)
        fade = 1 - smooth(GROUND + 5, GROUND + 50, yy)
        al = (inside * fade * np.clip(hx / 9, 0, 1))[..., None]
        lit = np.clip(1 - (yy - top) / 46, 0, 1)[..., None]
        col = np.array([0.56, 0.68, 0.93]) * (1 - lit) + np.array([0.90, 0.95, 1.0]) * lit
        reg = img[gy0:gy1]
        reg += (col - reg) * al

    # snow on the snowflake, or in flight
    x0, x1 = int(max(0, (CX - 760) * U)), int(min(PW, (CX + 760) * U))
    if t < F0 / FPS:
        a = angle(t)
        gx, gy = P0[:, 0] * math.cos(a) - P0[:, 1] * math.sin(a), P0[:, 0] * math.sin(a) + P0[:, 1] * math.cos(a)
        vis = np.clip((t - BIRTH) / 0.35, 0, 1)
    else:
        gx, gy = FLY[f - F0].T
        vis = np.clip(1 - (t - TLAND) / LINGER, 0, 1)
    if vis.max() > 0:
        buf = np.zeros((PH, x1 - x0), np.float32)
        density(buf, (gx + CX) * U - x0, (gy + CY) * U, vis * GRAIN_S, 1.75 * U)
        cov = 1 - np.exp(-0.95 * buf)
        cov = cov * cov * (3 - 2 * cov)
        soft = gaussian_filter(cov, 5 * U)
        sh = int(round(7 * U))
        up = np.zeros_like(soft)
        up[sh:] = soft[:-sh]                     # how much snow lies just above
        lit = np.clip(1.02 - 0.55 * up, 0, 1)[..., None]
        col = np.array([0.66, 0.77, 0.97], np.float32) * (1 - lit) + np.array([0.97, 0.99, 1.0], np.float32) * lit
        reg = img[:, x0:x1]
        reg += (col - reg) * np.clip(cov, 0, 1)[..., None]

    # powder, then the snow in front
    age = t - PUFF_T
    k = np.clip(age / PUFF_L, 0, 1)
    al = np.where((age > 0) & (age < PUFF_L), 0.13 * np.minimum(1, k * 8) * (1 - k) ** 1.5, 0)
    ease = 1 - (1 - k) ** 2
    dot(img, PUFF_X + PUFF_V * ease * PUFF_L, PUFF_Y - PUFF_U * ease, PUFF_R * (0.5 + 1.3 * ease), al, (0.88, 0.94, 1.0))
    x, y, _ = MID.at(t)
    dot(img, x, y, MID.r, MID.a * MID_VIS[f], (0.93, 0.97, 1.0))
    x, y, _ = NEAR.at(t)
    dot(img, x, y, NEAR.r, NEAR.a, (0.85, 0.92, 1.0))

    # soft shoulder instead of hard clipping
    img = np.where(img > 0.8, 1 - 0.2 * np.exp(-(img - 0.8) / 0.2), img)
    return np.clip(img * 255 + DITHER + 0.5, 0, 255).astype(np.uint8)


def frame_bytes(f):
    return frame(f).tobytes()


if args.still is not None:
    Image.fromarray(frame(int(args.still * FPS) % NF)).save(OUT, "PNG")
else:
    ff = subprocess.Popen(
        ["ffmpeg", "-loglevel", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{PW}x{PH}",
         "-r", str(FPS), "-i", "-", "-an", "-vf", "scale=out_color_matrix=bt709:out_range=tv",
         "-c:v", "libx264", "-preset", "slow", "-crf", str(args.crf), "-pix_fmt", "yuv420p",
         "-aq-mode", "3", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
         "-color_range", "tv", "-movflags", "+faststart", "-f", "mp4", OUT], stdin=subprocess.PIPE)
    with mp.get_context("fork").Pool(args.jobs) as pool:
        for i, b in enumerate(pool.imap(frame_bytes, range(NF), chunksize=2)):
            ff.stdin.write(b)
            if i % (2 * FPS) == 0:
                print(f"\rframe {i}/{NF}", end="", file=sys.stderr, flush=True)
    ff.stdin.close()
    print("\r" + " " * 24 + "\r", end="", file=sys.stderr)
    if ff.wait():
        sys.exit("ffmpeg failed")
print(OUT)
