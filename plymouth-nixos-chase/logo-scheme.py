"""The logo in a base16 colour scheme, for the splash and the wallpapers.

The scheme recolours the logo:
  background     base00
  lambdas        base0D and base0C, alternating like the logo's two blues
  "NixOS" text   base05
Where a scheme's two lambda colours are closer than the logo's own pair
(about 1.8:1 contrast; Nord's are), the one nearer the background (the darker
on a dark scheme, the lighter on a light one) is shaded toward it until they
are not, never past halfway.

The splash also takes its text and glitch colours from the scheme:
  password prompt and bullets  base05
  "Booting…" label             base04
  error message                base08
  other messages               base0A
  glitch blocks                base08 and base0C

logo-wallpaper.py imports this. For the splash build:

Usage: python3 logo-scheme.py <logo.svg> <scheme file> <out-dir>
  writes <out-dir>/logo.svg (the recoloured logo), <out-dir>/colours.sh
  (shell variables for the build: the background as hex and the script's
  colours as Plymouth's "r, g, b" floats) and <out-dir>/colours.json (the
  background and neon colours, for logo-glitch.py).
"""
import json
import re
import sys
from pathlib import Path

MIN_CONTRAST = 1.8   # the logo's own blues: #4d6fb7 against #77b6e1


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
    # Shade the accent nearer the background toward it: the darker one on a
    # dark scheme, the lighter one on a light scheme.
    dark_bg = luminance(bg) < (luminance(dark) + luminance(light)) / 2
    near, far = (dark, light) if dark_bg else (light, dark)
    t = 0.0
    while contrast(mix(near, bg, t), far) < MIN_CONTRAST and t < 0.5:
        t += 0.02
    near = mix(near, bg, t)
    # The logo's first gradient is its darker one.
    dark, light = (near, far) if dark_bg else (far, near)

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


def neon(s):
    return [s["base08"], s["base0C"]]


def plymouth(c):
    """Plymouth's script colour arguments: "r, g, b", 0 to 1."""
    return ", ".join(f"{v / 255:.3f}" for v in c)


def main():
    logo, scheme, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    s = read_scheme(scheme)
    out.mkdir(parents=True, exist_ok=True)
    (out / "logo.svg").write_text(recolour(logo.read_text(), s))
    (out / "colours.json").write_text(json.dumps({"background": s["base00"], "neon": neon(s)}))
    # Only hex digits, digits, commas and dots: safe to source.
    (out / "colours.sh").write_text("".join(f'{k}="{v}"\n' for k, v in {
        "background_hex": hexc(s["base00"])[1:],
        "background": plymouth(s["base00"]),
        "text": plymouth(s["base05"]),
        "label": plymouth(s["base04"]),
        "error": plymouth(s["base08"]),
        "message": plymouth(s["base0A"]),
    }.items()))


if __name__ == "__main__":
    main()
