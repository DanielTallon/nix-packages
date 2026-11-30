"""Renders a desktop wallpaper of the splash's logo, in a base16 colour scheme.

The scheme recolours the logo:
  background     base00
  lambdas        base0D and base0C, alternating like the logo's two blues
  "NixOS" text   base05
  glitch blocks  base08 and base0C
Where a scheme's two lambda colours are closer than the logo's own pair
(about 1.8:1 contrast; Nord's are), the darker one is shaded toward the
background until they are not, never past halfway. The scheme "nixos" is the
logo's own colours on black, as in the splash.

Styles:
  clean   every lambda lit
  chase   one frame of the splash: the lit lambda and its trail, the rest dimmed
  glitch  clean, plus one glitch frame (logo-glitch.py's glitch(), with the
          scheme's colours for the blocks)

Rendered at the screen's own size (the logo is an SVG), so the scanlines are
never resampled. Same arguments, same image.

Usage: python3 logo-wallpaper.py <logo.svg> <scheme> [out.png] [options]
  scheme          "nixos", a base16 scheme file (YAML or JSON), or the name of
                  one in $NIXOS_CHASE_SCHEMES (nixpkgs' base16-schemes in the
                  package: nord, dracula, catppuccin-mocha, …)
  out.png         default nixos-chase-<scheme>-<style>-<WxH>.png
  --list          print the scheme names and exit
  --size WxH      default 1920x1080
  --style S       clean, chase or glitch (default clean)
  --strength K    glitch strength, 0 to 1 (default 1)
  --snowflake     the snowflake alone, without the "NixOS" text
  --logo-height F logo height as a share of the screen height (default 0.45)
  --seed N        glitch seed (default 7)
Needs resvg on PATH, and Pillow for --style glitch.
"""
import argparse
import importlib.util
import json
import random
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
TRAIL, DIM = 2, 0.3        # logo-chase.py's defaults in package.nix
LOGO_NEON = [(0, 170, 255), (255, 42, 109)]  # logo-glitch.py's NEON
MIN_CONTRAST = 1.8         # the logo's own blues: #4d6fb7 against #77b6e1


def parse_args():
    p = argparse.ArgumentParser(description="NixOS logo wallpaper in a base16 colour scheme")
    p.add_argument("logo", type=Path)
    p.add_argument("scheme", nargs="?")
    p.add_argument("out", type=Path, nargs="?")
    p.add_argument("--list", action="store_true", help="print the scheme names and exit")
    p.add_argument("--size", default="1920x1080")
    p.add_argument("--style", choices=["clean", "chase", "glitch"], default="clean")
    p.add_argument("--strength", type=float, default=1.0)
    p.add_argument("--snowflake", action="store_true")
    p.add_argument("--logo-height", type=float, default=0.45)
    p.add_argument("--seed", type=int, default=7)
    a = p.parse_args()
    if a.list:
        return a
    if a.scheme is None:
        p.error("give a scheme: nixos, a scheme name (--list) or a scheme file")
    try:
        a.w, a.h = (int(v) for v in a.size.lower().split("x"))
    except ValueError:
        p.error(f"--size must be WIDTHxHEIGHT, not {a.size!r}")
    if a.w < 1 or a.h < 1:
        p.error(f"--size must be positive, not {a.size!r}")
    if not 0 <= a.strength <= 1 or not 0.05 <= a.logo_height <= 1:
        p.error("--strength must be 0 to 1, --logo-height 0.05 to 1")
    return a


def schemes_dir():
    import os
    d = os.environ.get("NIXOS_CHASE_SCHEMES")
    return Path(d) if d else None


def find_scheme(arg):
    """A scheme file, by path or by name."""
    if Path(arg).is_file():
        return Path(arg)
    d = schemes_dir()
    if d and re.fullmatch(r"[A-Za-z0-9._-]+", arg) and (d / f"{arg}.yaml").is_file():
        return d / f"{arg}.yaml"
    sys.exit(f"no scheme {arg!r}: give nixos, a scheme name (see --list) or a scheme file")


def read_scheme(path):
    """base00…base0F as RGB tuples, from base16 YAML (flat, or under palette:)
    or JSON such as Stylix's colors."""
    text = Path(path).read_text()
    found = {}
    try:
        data = json.loads(text)
    except ValueError:
        data = None
    if isinstance(data, dict):
        data = data.get("palette", data)
        for k, v in data.items() if isinstance(data, dict) else []:
            m = re.fullmatch(r"#?([0-9A-Fa-f]{6})", str(v))
            if re.fullmatch(r"base0[0-9A-Fa-f]", k) and m:
                found["base0" + k[-1].upper()] = m.group(1)
    else:
        # YAML: a key only at the start of a line (indented under palette: or
        # not), its value quoted or bare, so comments are never read.
        for m in re.finditer(r'^[ \t]*["\']?(base0[0-9A-Fa-f])["\']?[ \t]*:[ \t]*(["\']?)#?([0-9A-Fa-f]{6})\2[ \t]*(?:#.*)?$',
                             text, re.M):
            found.setdefault("base0" + m.group(1)[-1].upper(), m.group(3))
    missing = [f"base0{d}" for d in "0123456789ABCDEF" if f"base0{d}" not in found]
    if missing:
        sys.exit(f"{path}: not a base16 scheme (missing {', '.join(missing)})")
    return {k: rgb(v) for k, v in found.items()}


def rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def hexc(c):
    return "#" + "".join(f"{round(v):02x}" for v in c)


def mix(c1, c2, t):
    """t of the way from c1 to c2."""
    return tuple(x + (y - x) * t for x, y in zip(c1, c2))


def luminance(c):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(v) for v in c)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(c1, c2):
    hi, lo = sorted((luminance(c1), luminance(c2)), reverse=True)
    return (hi + 0.05) / (lo + 0.05)


def recolour(svg, s):
    """The logo in scheme s. Its first gradient is the darker one."""
    bg = s["base00"]
    dark, light = sorted((s["base0D"], s["base0C"]), key=luminance)
    t = 0.0
    while contrast(mix(dark, bg, t), light) < MIN_CONTRAST and t < 0.5:
        t += 0.02
    dark = mix(dark, bg, t)

    grads = re.findall(r'<linearGradient\b[^>]*\bid="([^"]+)"', svg)
    if len(grads) != 2:
        sys.exit(f"expected 2 gradients in the logo, found {len(grads)}")
    for gid, base in zip(grads, (dark, light)):
        # The logo's stops run about 20% darker at 0% than at 100%: keep that shape.
        start = svg.index(f'id="{gid}"')
        end = svg.index("</linearGradient>", start)
        shades = iter([mix(base, bg, 0.22), mix(base, bg, 0.10), base])
        body = re.sub(r'stop-color="#[0-9a-fA-F]{6}"', lambda _: f'stop-color="{hexc(next(shades))}"', svg[start:end])
        svg = svg[:start] + body + svg[end:]
    return svg.replace('fill="white"', f'fill="{hexc(s["base05"])}"')


def chase_frame(svg):
    """logo-chase.py's look, with the light on the second lambda."""
    head, parts, last = 1.0, [], 0
    lambdas = list(re.finditer(r"<polygon\b", svg))
    if len(lambdas) != 6:
        sys.exit(f"expected 6 lambda <polygon>s in the logo, found {len(lambdas)}")
    for k, m in enumerate(lambdas):
        behind = (head - k) % 6
        glow = max(0.0, 1 - behind / TRAIL)
        parts += [svg[last:m.end()], f' opacity="{DIM + (1 - DIM) * glow:.3f}"']
        last = m.end()
    return "".join(parts + [svg[last:]])


def main():
    a = parse_args()
    if a.list:
        d = schemes_dir()
        print("nixos")
        for f in sorted(d.glob("*.yaml")) if d else []:
            print(f.stem)
        return
    if a.out is None:
        stem = "nixos" if a.scheme == "nixos" else find_scheme(a.scheme).stem
        a.out = Path(f"nixos-chase-{stem}-{a.style}{'-snowflake' if a.snowflake else ''}-{a.w}x{a.h}.png")
    svg = a.logo.read_text()
    if a.scheme == "nixos":
        bg, neon = (0, 0, 0), LOGO_NEON
    else:
        s = read_scheme(find_scheme(a.scheme))
        bg, neon = s["base00"], [s["base08"], s["base0C"]]
        svg = recolour(svg, s)
    if a.style == "chase":
        svg = chase_frame(svg)

    vx, vy, vw, vh = (float(v) for v in re.search(r'viewBox="([^"]+)"', svg).group(1).split())
    if a.snowflake:
        # Drop the "NixOS" text; the snowflake's own box, in the logo's units.
        svg = re.sub(r"<g\b[^>]*>.*?</g>", "", svg, flags=re.S)
        vx, vy, vw, vh = -1300.0, -1200.0, 2600.0, 2400.0
    # A canvas of the screen's shape, the logo centred at the asked height.
    per_px = vh / (a.h * a.logo_height)
    cw, ch = a.w * per_px, a.h * per_px
    x0, y0 = vx + vw / 2 - cw / 2, vy + vh / 2 - ch / 2
    # Explicit pixel size too: from the viewBox alone resvg can round a side up
    # a pixel (1920x1080 came out 1920x1081).
    svg = re.sub(r'viewBox="[^"]+"', f'viewBox="{x0} {y0} {cw} {ch}" width="{a.w}" height="{a.h}"', svg, count=1)
    svg = re.sub(r"(<svg\b[^>]*>)", rf'\1<rect x="{x0}" y="{y0}" width="{cw}" height="{ch}" fill="{hexc(bg)}"/>', svg, count=1)

    with tempfile.TemporaryDirectory() as tmp:
        src = Path(tmp) / "wallpaper.svg"
        src.write_text(svg)
        raw = Path(tmp) / "raw.png" if a.style == "glitch" else a.out
        subprocess.run(["resvg", "--width", str(a.w), "--height", str(a.h), str(src), str(raw)], check=True)
        if a.style != "glitch":
            return
        if a.strength == 0:  # glitch() always splits the channels by at least a pixel
            shutil.copyfile(raw, a.out)
            return

        spec = importlib.util.spec_from_file_location("logo_glitch", HERE / "logo-glitch.py")
        logo_glitch = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(logo_glitch)
        from PIL import Image

        logo_h = a.h * a.logo_height
        logo_w = logo_h * vw / vh
        logo_x, logo_y = round((a.w - logo_w) / 2), round((a.h - logo_h) / 2)
        img = Image.open(raw).convert("RGB")
        img = logo_glitch.glitch(img, a.strength, random.Random(a.seed), logo_x, round(logo_w),
                                 neon=neon, unit=logo_h / 400, rows=(logo_y, logo_y + round(logo_h)))
        img.save(a.out, optimize=True)


if __name__ == "__main__":
    main()
