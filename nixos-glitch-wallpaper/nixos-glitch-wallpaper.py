"""Cyberpunk glitch wallpapers of the NixOS snowflake: stills, a looping video,
and a small logo for fastfetch.

The snowflake is the official one (the lambda from NixOS/nixos-artwork's
logo/nix-snowflake-colours.svg, CC BY 4.0), drawn in neon on a dark blue
background with a retro grid floor, scanlines and glitch tears. The two sets
of arms differ in brightness as well as hue (bright cyan; dark purple with a
bright pink rim), so they stay apart for red-green color blindness.

The video follows plymouth-nixos-chase-glitch, the boot splash in this repo:
a light runs clockwise round the six lambdas (one lap every 2 s, trail 2,
unlit arms dimmed to 0.3), one loop is two laps (4 s at 30 fps), with a glitch
burst 62% of the way in and a single flicker at 25%. The grid floor scrolls
toward you. The loop is seamless, and the file repeats it --loops times.

Same arguments, same picture: every random choice comes from --seed.

Usage: nixos-glitch-wallpaper [out] [options]
  out             default nixos-glitch-<WxH>.png (.mp4 with --video,
                  nixos-glitch-logo-<N>.png with --logo)
  --size WxH      default 1920x1080
  --video         an H.264 MP4 of the animation instead of a still
  --loops N       how many 4 s loops the video holds (default 3)
  --crf N         video quality, lower is better (default 18)
  --logo          the snowflake alone on transparent, square (for fastfetch)
  --logo-size N   its size in pixels (default 512)
  --no-text       no "NIXOS" title, tagline or corner text; the snowflake is centered
  --seed N        which glitch you get (default 2077)
  --svg           write the SVG instead of rendering it (stills and --logo)
Needs rsvg-convert on PATH, and ffmpeg for --video.
"""
import argparse
import math
import os
import random
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

# ---- palette (dark blue + neon) ---------------------------------------------
BG_CORE = "#1b1f45"   # center glow of the background
BG_EDGE = "#07081a"   # vignette edge
CYAN = "#29f0ff"      # bright arms: high luminance
CYAN_HI = "#d8fdff"
MAGENTA = "#b21fd6"   # dim arms: much darker, carried by a bright rim
MAGENTA_RIM = "#ff6af0"
SPLIT_RED = "#ff2a6d"
SPLIT_CYAN = "#05d9e8"
GRID = "#29f0ff"
FONT = "JetBrains Mono"  # the package points fontconfig at nixpkgs' jetbrains-mono

# ---- animation, matching the splash -----------------------------------------
FPS = 30
STEPS = 10            # frames per lambda: 6 * 10 = 60 frames = 2 s per lap
LAPS = 2              # one loop = two laps (the splash's glitch = 2)
TRAIL, DIM = 2, 0.3   # the splash's trail and dim
BURST = [1.0, 0.45, 0.85, 0.3, 0.12]  # burst strengths, step by step
BURST_AT, FLICKER_AT, FLICKER = 0.62, 0.25, 0.5
HOLD = 3              # frames per burst step (the splash's 12.5 fps feel at 30 fps)

# ---- official lambda, relative path from nix-snowflake-colours.svg ----------
START = (309.54892, -710.38827)
DELTAS = [(122.19683, 211.67512), (-56.15706, 0.5268), (-32.6236, -56.8692),
          (-32.85645, 56.5653), (-27.90237, -0.011), (-14.29086, -24.6896),
          (46.81047, -80.4901), (-33.22946, -57.8257)]
CENTER = (407.3, -715.8)
RADIUS = 250.0  # about half the logo's extent in source units


def lambda_points():
    x, y = START
    pts = [(x, y)]
    for dx, dy in DELTAS:
        x, y = x + dx, y + dy
        pts.append((x, y))
    # normalize: center on origin, unit radius
    return [((px - CENTER[0]) / RADIUS, (py - CENTER[1]) / RADIUS) for px, py in pts]


def arm_path(scale, angle_deg):
    a = math.radians(angle_deg)
    ca, sa = math.cos(a), math.sin(a)
    out = []
    for x, y in lambda_points():
        rx, ry = x * ca - y * sa, x * sa + y * ca
        out.append(f"{rx * scale:.2f},{ry * scale:.2f}")
    return "M" + " L".join(out) + " Z"


def flake_defs(r, ops=None, split=1.0):
    """Defs for a snowflake of radius r centered on (0,0).

    ops: opacity of each arm, arm k being the one rotated 60*k degrees
    (clockwise on screen). split: how far apart the red/cyan copies sit.
    """
    ops = ops or [1.0] * 6

    def arms(ks):
        return "".join(f'<path d="{arm_path(r, 60 * k)}" opacity="{ops[k]:.3f}"/>' for k in ks)

    a_arms, b_arms = arms((0, 2, 4)), arms((1, 3, 5))
    blur = r * 0.022
    rim = max(1.0, r * 0.007)
    sx, sy = r * 0.016 * split, r * 0.004 * split
    return f"""
  <linearGradient id="gA" x1="0" y1="0" x2="1" y2="1">
    <stop offset="0" stop-color="{CYAN_HI}"/><stop offset="0.45" stop-color="{CYAN}"/>
    <stop offset="1" stop-color="#0fa8c8"/>
  </linearGradient>
  <linearGradient id="gB" x1="1" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="{MAGENTA}"/><stop offset="1" stop-color="#5a0c80"/>
  </linearGradient>
  <filter id="glow" x="-50%" y="-50%" width="200%" height="200%">
    <feGaussianBlur in="SourceGraphic" stdDeviation="{blur:.2f}" result="b1"/>
    <feGaussianBlur in="SourceGraphic" stdDeviation="{blur * 3.5:.2f}" result="b2"/>
    <feMerge><feMergeNode in="b2"/><feMergeNode in="b1"/><feMergeNode in="SourceGraphic"/></feMerge>
  </filter>
  <g id="silhouette">{a_arms}{b_arms}</g>
  <g id="flake">
    <g fill="url(#gB)" stroke="{MAGENTA_RIM}" stroke-width="{rim:.2f}" stroke-linejoin="round">{b_arms}</g>
    <g fill="url(#gA)" stroke="{BG_EDGE}" stroke-width="{rim * 2.2:.2f}" stroke-linejoin="round" paint-order="stroke">{a_arms}</g>
  </g>
  <g id="flakefx">
    <use href="#silhouette" fill="{SPLIT_RED}" opacity="0.5" transform="translate({-sx:.2f},{sy:.2f})"/>
    <use href="#silhouette" fill="{SPLIT_CYAN}" opacity="0.4" transform="translate({sx:.2f},{-sy:.2f})"/>
    <use href="#flake" filter="url(#glow)"/>
  </g>"""


def glitch_flake(r, rng, n_slices=6, strength=1.0, blocks=14):
    """The flake with horizontal slices torn out and shifted sideways."""
    if n_slices == 0:
        body = ['<use href="#flakefx"/>']
        defs = []
    else:
        bands = []
        # one tear per evenly spaced strip, jittered inside it
        strip = 1.8 * r / n_slices
        for i in range(n_slices):
            y = -0.9 * r + strip * (i + rng.uniform(0.1, 0.7))
            h = rng.uniform(0.015, 0.06) * r
            dx = rng.choice([-1, 1]) * rng.uniform(0.04, 0.16) * r * strength
            bands.append((y, h, dx))
        ext = r * 1.6
        defs = ['<mask id="tear" maskUnits="userSpaceOnUse" '
                f'x="{-ext:.1f}" y="{-ext:.1f}" width="{2 * ext:.1f}" height="{2 * ext:.1f}">'
                f'<rect x="{-ext:.1f}" y="{-ext:.1f}" width="{2 * ext:.1f}" height="{2 * ext:.1f}" fill="#fff"/>']
        for y, h, _ in bands:
            defs.append(f'<rect x="{-ext:.1f}" y="{y:.1f}" width="{2 * ext:.1f}" height="{h:.1f}" fill="#000"/>')
        defs.append("</mask>")
        body = ['<g mask="url(#tear)"><use href="#flakefx"/></g>']
        for i, (y, h, dx) in enumerate(bands):
            defs.append(f'<clipPath id="band{i}"><rect x="{-ext:.1f}" y="{y:.1f}" '
                        f'width="{2 * ext:.1f}" height="{h:.1f}"/></clipPath>')
            tint = rng.choice([SPLIT_RED, SPLIT_CYAN, None])
            body.append(f'<g clip-path="url(#band{i})"><use href="#flakefx" transform="translate({dx:.1f},0)"/>')
            if tint:
                tw = rng.uniform(0.9, 1.25) * r
                body.append(f'<rect x="{-tw + dx:.1f}" y="{y:.1f}" width="{2 * tw:.1f}" height="{h:.1f}" '
                            f'fill="{tint}" opacity="0.10"/>')
            body.append("</g>")
    # stray pixel blocks near the logo
    for _ in range(blocks):
        bx = rng.uniform(-1.25, 1.25) * r
        by = rng.uniform(-1.1, 1.1) * r
        if math.hypot(bx, by) < r * 0.75:
            continue
        bw = rng.uniform(0.02, 0.12) * r
        bh = rng.uniform(0.008, 0.03) * r
        col = rng.choice([CYAN, MAGENTA_RIM, SPLIT_RED, CYAN_HI])
        body.append(f'<rect x="{bx:.1f}" y="{by:.1f}" width="{bw:.1f}" height="{bh:.1f}" '
                    f'fill="{col}" opacity="{rng.uniform(0.35, 0.85):.2f}"/>')
    return "".join(defs), "".join(body)


def scanlines(w, h, gap, opacity):
    return (f'<pattern id="scan" width="{gap}" height="{gap}" patternUnits="userSpaceOnUse">'
            f'<rect width="{gap}" height="1" fill="#000" opacity="{opacity}"/></pattern>',
            f'<rect width="{w}" height="{h}" fill="url(#scan)"/>')


def grid_floor(w, h, horizon, phase=0.0):
    """Retro perspective grid fading toward the horizon.

    phase (0 to 1) moves the cross lines one step toward the viewer;
    phase 1 looks the same as phase 0, so a loop can scroll seamlessly.
    """
    lines = []
    cx = w / 2
    depth = h - horizon
    for i in range(0, 17):
        t = ((i + phase) / 15) ** 2.2
        if t > 1.02:
            continue
        y = horizon + depth * t
        lines.append(f'<line x1="0" y1="{y:.1f}" x2="{w}" y2="{y:.1f}"/>')
    span = w * 1.8
    for i in range(-22, 23):
        xb = cx + span * i / 22
        lines.append(f'<line x1="{cx + (xb - cx) * 0.02:.1f}" y1="{horizon}" x2="{xb:.1f}" y2="{h}"/>')
    return (f'<linearGradient id="gridfade" x1="0" y1="{horizon}" x2="0" y2="{h}" gradientUnits="userSpaceOnUse">'
            f'<stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#fff" stop-opacity="1"/>'
            f'</linearGradient><mask id="gridmask"><rect x="0" y="{horizon}" width="{w}" height="{depth}" fill="url(#gridfade)"/></mask>',
            f'<g mask="url(#gridmask)" stroke="{GRID}" stroke-width="1.2" opacity="0.22">{"".join(lines)}</g>'
            f'<line x1="0" y1="{horizon}" x2="{w}" y2="{horizon}" stroke="{MAGENTA_RIM}" stroke-width="2" opacity="0.35"/>')


def streaks(w, h, rng, n, bright=1.0):
    out = []
    for _ in range(n):
        y = rng.uniform(0, h)
        x = rng.uniform(-0.1, 0.9) * w
        sw = rng.uniform(0.05, 0.35) * w
        sh = rng.choice([1, 1, 2, 3])
        col = rng.choice([CYAN, MAGENTA_RIM, SPLIT_RED])
        out.append(f'<rect x="{x:.0f}" y="{y:.0f}" width="{sw:.0f}" height="{sh}" fill="{col}" '
                   f'opacity="{min(1.0, rng.uniform(0.05, 0.22) * bright):.2f}"/>')
    return "".join(out)


def glitch_text(x, y, size, text, anchor="middle", weight=800, spacing=0.35, fill="#e9fbff", split=1.0):
    common = (f'font-family="{FONT}" font-weight="{weight}" font-size="{size:.1f}" '
              f'letter-spacing="{size * spacing:.1f}" text-anchor="{anchor}"')
    off = size * 0.04 * split
    return (f'<text x="{x - off:.1f}" y="{y:.1f}" {common} fill="{SPLIT_RED}" opacity="0.7">{text}</text>'
            f'<text x="{x + off:.1f}" y="{y:.1f}" {common} fill="{SPLIT_CYAN}" opacity="0.7">{text}</text>'
            f'<text x="{x:.1f}" y="{y:.1f}" {common} fill="{fill}">{text}</text>')


def hud_corners(w, h, m, L):
    s = f'stroke="{CYAN}" stroke-width="2" fill="none" opacity="0.5"'
    return (f'<path d="M{m},{m + L} V{m} H{m + L}" {s}/>'
            f'<path d="M{w - m - L},{m} H{w - m} V{m + L}" {s}/>'
            f'<path d="M{m},{h - m - L} V{h - m} H{m + L}" {s}/>'
            f'<path d="M{w - m - L},{h - m} H{w - m} V{h - m - L}" {s}/>')


def frame_count():
    return 6 * STEPS * LAPS


def frame_state(f):
    """Arm opacities and glitch strength for animation frame f."""
    head = (f / STEPS) % 6  # 0 to 6: which lambda the light is on
    ops = []
    for k in range(6):
        behind = (head - k) % 6
        glow = max(0.0, 1 - behind / TRAIL)
        ops.append(DIM + (1 - DIM) * glow)
    n = frame_count()
    k = 0.0
    start = round(BURST_AT * n)
    step = (f - start) // HOLD
    if 0 <= f - start and step < len(BURST):
        k = BURST[step]
    if round(FLICKER_AT * n) <= f < round(FLICKER_AT * n) + HOLD:
        k = FLICKER
    return ops, k


def wallpaper(w, h, seed=2077, frame=None, text=True):
    """The wallpaper as SVG; frame=None is the still, else one animation frame."""
    rng = random.Random(seed)
    r = h * 0.27
    cx, cy = w / 2, (h * 0.43 if text else h * 0.47)
    horizon = h * 0.74
    title = h * 0.062
    sub = h * 0.018
    ty = cy + r * 1.33

    if frame is None:
        ops, k, phase = None, 0.0, 0.0
        gdefs, gbody = glitch_flake(r, rng)
        base_streaks = streaks(w, h, rng, 40)
        split, extra, tdx = 1.0, "", 0.0
    else:
        ops, k = frame_state(frame)
        base_streaks = streaks(w, h, random.Random(seed + 2), 40)
        phase = (frame * LAPS / frame_count()) % 1.0  # one grid step per lap
        if k == 0:
            # calm frames: the same stray blocks every frame, no tears
            gdefs, gbody = glitch_flake(r, random.Random(seed + 1), n_slices=0)
        else:
            brng = random.Random(seed * 1000 + frame // HOLD)
            gdefs, gbody = glitch_flake(r, brng, n_slices=round(3 + 7 * k), strength=0.6 + 0.8 * k,
                                        blocks=round(14 + 20 * k))
        split = 1.0 + 3.0 * k
        trng = random.Random(seed * 7 + frame // HOLD)
        tdx = trng.uniform(-1, 1) * title * 0.6 * k
        extra = streaks(w, h, trng, round(25 * k), bright=2.5) if k else ""

    sdefs, sbody = scanlines(w, h, 4, 0.28 + 0.15 * k)
    fdefs, fbody = grid_floor(w, h, horizon, phase)
    words = ""
    if text:
        words = f"""{glitch_text(cx + tdx, ty, title, "NIXOS", split=1.0 + 4.0 * k)}
<text x="{cx}" y="{ty + sub * 2.4:.1f}" font-family="{FONT}" font-weight="500" font-size="{sub:.1f}"
  letter-spacing="{sub * 0.45:.1f}" text-anchor="middle" fill="{CYAN}" opacity="0.8">DECLARATIVE // REPRODUCIBLE // RELIABLE</text>
<text x="{h * 0.05:.1f}" y="{h - h * 0.05:.1f}" font-family="{FONT}" font-size="{sub * 0.8:.1f}" fill="{MAGENTA_RIM}" opacity="0.55">SYS://NIX-STORE // SIGNAL 0x6E6978</text>
<text x="{w - h * 0.05:.1f}" y="{h * 0.05 + sub:.1f}" font-family="{FONT}" font-size="{sub * 0.8:.1f}" fill="{CYAN}" opacity="0.5" text-anchor="end">λ ONLINE</text>"""
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">
<defs>
  <radialGradient id="bg" cx="0.5" cy="0.43" r="0.75" gradientTransform="translate(0.5 0.43) scale({h / w:.4f} 1) translate(-0.5 -0.43)">
    <stop offset="0" stop-color="{BG_CORE}"/><stop offset="1" stop-color="{BG_EDGE}"/>
  </radialGradient>
  <radialGradient id="halo"><stop offset="0" stop-color="{CYAN}" stop-opacity="0.18"/>
    <stop offset="0.5" stop-color="{MAGENTA}" stop-opacity="0.07"/><stop offset="1" stop-color="{MAGENTA}" stop-opacity="0"/></radialGradient>
  {flake_defs(r, ops, split)}{gdefs}{sdefs}{fdefs}
</defs>
<rect width="{w}" height="{h}" fill="{BG_EDGE}"/>
<rect width="{w}" height="{h}" fill="url(#bg)"/>
{fbody}
<circle cx="{cx}" cy="{cy}" r="{r * 1.9:.1f}" fill="url(#halo)"/>
{base_streaks}{extra}
<g transform="translate({cx},{cy})">{gbody}</g>
{words}
{hud_corners(w, h, h * 0.035, h * 0.06)}
{sbody}
</svg>"""


def logo(size=512, seed=2077):
    """The snowflake alone, on transparent, for fastfetch and the like."""
    rng = random.Random(seed)
    r = size * 0.36
    gdefs, gbody = glitch_flake(r, rng, n_slices=4)
    sdefs, sbody = scanlines(size, size, 4, 0.18)
    return f"""<svg xmlns="http://www.w3.org/2000/svg" width="{size}" height="{size}" viewBox="0 0 {size} {size}">
<defs>{flake_defs(r)}{gdefs}{sdefs}
  <mask id="only"><g transform="translate({size / 2},{size / 2})">{gbody}</g></mask>
</defs>
<g transform="translate({size / 2},{size / 2})">{gbody}</g>
<g mask="url(#only)">{sbody}</g>
</svg>"""


def rsvg(svg_file, png_file):
    subprocess.run(["rsvg-convert", str(svg_file), "-o", str(png_file)], check=True)


def write_still(svg, out, as_svg):
    if as_svg:
        out.write_text(svg)
        return
    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "in.svg"
        src.write_text(svg)
        rsvg(src, out)


def write_video(w, h, seed, text, loops, crf, out):
    n = frame_count()
    jobs = int(os.environ.get("NIX_BUILD_CORES") or 0) or os.cpu_count() or 1
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)

        def one(f):
            svg = tmp / f"frame-{f + 1:04d}.svg"
            svg.write_text(wallpaper(w, h, seed, frame=f, text=text))
            rsvg(svg, svg.with_suffix(".png"))
            svg.unlink()

        with ThreadPoolExecutor(max_workers=jobs) as pool:
            list(pool.map(one, range(n)))
        subprocess.run(
            ["ffmpeg", "-loglevel", "error", "-y", "-stream_loop", str(loops - 1),
             "-framerate", str(FPS), "-i", str(tmp / "frame-%04d.png"),
             "-c:v", "libx264", "-preset", "slow", "-crf", str(crf), "-pix_fmt", "yuv420p",
             "-tune", "animation", "-movflags", "+faststart", "-an", str(out)],
            check=True)


def size_arg(s):
    try:
        w, h = (int(v) for v in s.lower().split("x"))
    except ValueError:
        raise argparse.ArgumentTypeError(f"expected WxH, like 1920x1080, not {s!r}")
    if w < 64 or h < 64:
        raise argparse.ArgumentTypeError("too small")
    return w, h


def main():
    p = argparse.ArgumentParser(
        prog="nixos-glitch-wallpaper",
        description="Cyberpunk glitch wallpapers of the NixOS snowflake: stills, a looping video, a fastfetch logo.")
    p.add_argument("out", type=Path, nargs="?")
    p.add_argument("--size", type=size_arg, default=(1920, 1080), help="WxH (default 1920x1080)")
    p.add_argument("--video", action="store_true", help="an H.264 MP4 of the animation")
    p.add_argument("--loops", type=int, default=3, help="4 s loops in the video (default 3)")
    p.add_argument("--crf", type=int, default=18, help="video quality, lower is better (default 18)")
    p.add_argument("--logo", action="store_true", help="the snowflake alone on transparent, square")
    p.add_argument("--logo-size", type=int, default=512, help="logo size in pixels (default 512)")
    p.add_argument("--no-text", action="store_true", help="no title, tagline or corner text")
    p.add_argument("--seed", type=int, default=2077, help="which glitch you get (default 2077)")
    p.add_argument("--svg", action="store_true", help="write the SVG instead of rendering it")
    a = p.parse_args()

    if a.video and (a.logo or a.svg):
        p.error("--video can't be combined with --logo or --svg")
    if a.loops < 1:
        p.error("--loops must be at least 1")
    w, h = a.size
    if a.video and (w % 2 or h % 2):
        p.error(f"--video needs an even width and height (H.264 4:2:0), not {w}x{h}")
    ext = ".svg" if a.svg else (".mp4" if a.video else ".png")
    if a.logo:
        out = a.out or Path(f"nixos-glitch-logo-{a.logo_size}{ext}")
        write_still(logo(a.logo_size, a.seed), out, a.svg)
    elif a.video:
        out = a.out or Path(f"nixos-glitch-{w}x{h}{ext}")
        write_video(w, h, a.seed, not a.no_text, a.loops, a.crf, out)
    else:
        out = a.out or Path(f"nixos-glitch-{w}x{h}{ext}")
        write_still(wallpaper(w, h, a.seed, text=not a.no_text), out, a.svg)
    print(out)


if __name__ == "__main__":
    sys.exit(main())
