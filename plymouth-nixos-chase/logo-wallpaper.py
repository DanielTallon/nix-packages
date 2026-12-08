"""Renders a desktop wallpaper of the splash's logo, in a base16 colour scheme.

The scheme recolours the logo as logo-scheme.py describes, and colours a
glitch's blocks base08 and base0C. The scheme "nixos" is the logo's own
colours on black, as in the splash.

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


def load(name, file):
    """A sibling script as a module (their file names have dashes)."""
    spec = importlib.util.spec_from_file_location(name, HERE / file)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


scheme = load("logo_scheme", "logo-scheme.py")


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
        s = scheme.read_scheme(find_scheme(a.scheme))
        bg, neon = s["base00"], scheme.neon(s)
        svg = scheme.recolour(svg, s)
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
    svg = re.sub(r"(<svg\b[^>]*>)", rf'\1<rect x="{x0}" y="{y0}" width="{cw}" height="{ch}" fill="{scheme.hexc(bg)}"/>', svg, count=1)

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

        logo_glitch = load("logo_glitch", "logo-glitch.py")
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
