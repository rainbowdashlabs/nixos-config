"""Recolours an icon theme to the Cyberdeck palette.

Gradients become yellow to magenta or cyan to magenta: the first coloured stop picks the start
(cyan for teals and blues, yellow for everything else), the last stop is magenta, and the stops in
between are interpolated along their order. Colours outside gradients are mapped by hue band:
greens, yellows and oranges become yellow, teals and blues cyan, reds, purples and pinks magenta.
Every colour keeps its own brightness, so shading survives. Greys, white and black stay as they
are. Both hex (`#rgb`, `#rrggbb`) and `rgb(r, g, b)` colours are handled; `#` followed by hex
digits inside a reference such as `href="#abc"` or `url(#abc)` is left alone.
"""

import colorsys
import pathlib
import re
import sys

YELLOW = (0xFC, 0xEE, 0x0A)
CYAN = (0x00, 0xF0, 0xFF)
MAGENTA = (0xFF, 0x2A, 0x6D)
COLOUR = re.compile(
    r"(?<![&\w])(?<!href=\")(?<!url\()#(?P<hex>[0-9a-fA-F]{6}|[0-9a-fA-F]{3})\b"
    r"|rgb\(\s*(?P<r>\d+)\s*,\s*(?P<g>\d+)\s*,\s*(?P<b>\d+)\s*\)"
)
GRADIENT = re.compile(r"(<(linearGradient|radialGradient)\b[^>]*(?<!/)>.*?</\2>)", re.DOTALL)


def parse(match):
    """Returns the colour of a COLOUR match as RGB components in 0..1."""
    digits = match.group("hex")
    if digits is None:
        return tuple(min(int(match.group(k)), 255) / 255 for k in ("r", "g", "b"))
    if len(digits) == 3:
        digits = "".join(d * 2 for d in digits)
    return tuple(int(digits[i : i + 2], 16) / 255 for i in (0, 2, 4))


def is_grey(rgb):
    """Returns whether a colour is grey, white or black and therefore stays unchanged."""
    _, saturation, value = colorsys.rgb_to_hsv(*rgb)
    return saturation < 0.25 or value < 0.08


def band(rgb):
    """Returns the palette colour whose hue band contains the colour's hue."""
    hue = colorsys.rgb_to_hsv(*rgb)[0] * 360
    if 20 <= hue < 110:
        return YELLOW
    if 110 <= hue < 255:
        return CYAN
    return MAGENTA


def shade(palette, rgb):
    """Returns the palette colour as hex, darkened to the brightness of the original colour."""
    target = [c / 255 for c in palette]
    hue, saturation, value = colorsys.rgb_to_hsv(*target)
    original_value = colorsys.rgb_to_hsv(*rgb)[2]
    mixed = colorsys.hsv_to_rgb(hue, saturation, min(1.0, value * original_value))
    return "#" + "".join(f"{round(c * 255):02x}" for c in mixed)


def blend(start, end, t):
    """Returns the colour a fraction `t` of the way from `start` to `end` along the shorter way
    round the hue circle, so the ramp stays saturated instead of passing through grey."""
    h1, s1, v1 = colorsys.rgb_to_hsv(*(c / 255 for c in start))
    h2, s2, v2 = colorsys.rgb_to_hsv(*(c / 255 for c in end))
    turn = ((h2 - h1 + 0.5) % 1.0) - 0.5
    rgb = colorsys.hsv_to_rgb((h1 + turn * t) % 1.0, s1 + (s2 - s1) * t, v1 + (v2 - v1) * t)
    return tuple(c * 255 for c in rgb)


def recolour_flat(text):
    """Maps every colour in `text` by hue band."""

    def replace(match):
        rgb = parse(match)
        return match.group(0) if is_grey(rgb) else shade(band(rgb), rgb)

    return COLOUR.sub(replace, text)


def recolour_gradient(block):
    """Turns the coloured stops of one gradient into a ramp from its start colour to magenta."""
    matches = [m for m in COLOUR.finditer(block) if not is_grey(parse(m))]
    if not matches:
        return block
    start = CYAN if band(parse(matches[0])) == CYAN else YELLOW
    last = len(matches) - 1
    out, position = [], 0
    for index, match in enumerate(matches):
        t = index / last if last else 0.0
        out.append(block[position : match.start()])
        out.append(shade(blend(start, MAGENTA, t), parse(match)))
        position = match.end()
    out.append(block[position:])
    return "".join(out)


def recolour(text):
    """Recolours one SVG document: gradients as ramps, everything else by hue band."""
    parts = GRADIENT.split(text)
    out = []
    for index in range(0, len(parts), 3):
        out.append(recolour_flat(parts[index]))
        if index + 1 < len(parts):
            out.append(recolour_gradient(parts[index + 1]))
    return "".join(out)


def main(root):
    """Rewrites every regular SVG file below `root` in place."""
    for path in pathlib.Path(root).rglob("*.svg"):
        if path.is_symlink() or not path.is_file():
            continue
        text = path.read_text(encoding="utf-8", errors="surrogateescape")
        updated = recolour(text)
        if updated != text:
            path.write_text(updated, encoding="utf-8", errors="surrogateescape")


if __name__ == "__main__":
    main(sys.argv[1])
