"""Writes the SVG sources of the Cyberdeck rEFInd theme into the given directory.

Every file is rendered to a PNG of the same name by the package build:

- `background.svg`: the full-screen banner, drawn for 2560×1440 and scaled by rEFInd to the
  screen. The middle band stays empty, since rEFInd draws its icon rows and the label there.
- `selection_big.svg`, `selection_small.svg`: the cut-corner frames behind the selected entry.
- `os_nixos.svg`, `os_windows.svg`: the entry icons, and `icons/func_*.svg` the tool icons, named as
  rEFInd looks them up (`func_reset` is the reboot tool).
- `font.svg`: the label font. rEFInd reads it as a strip of 96 cells of equal width (ASCII 32 to
  126, then one glyph for anything else) and inverts every pixel when the background is dark, so
  the glyphs are drawn in the inverse of the colour they appear in.
"""

import re
import sys
from pathlib import Path

from svgparts import ACCENT, ALERT, BACKGROUND, DETAIL, DIM, PRIMARY, TEXT, document

WIDTH = 2560
HEIGHT = 1440
SIGIL = Path(__file__).resolve().parent.parent / "assets" / "sigil.svg"

FONT_SIZE = 20
FONT_CELL_WIDTH = 22
FONT_CELL_HEIGHT = 30


def inverse(colour):
    """Returns the colour whose inversion is `colour`."""
    value = int(colour.lstrip("#"), 16)
    return f"#{0xFFFFFF - value:06x}"


def sigil(cx, cy, size, inner=""):
    """Returns the sigil from `assets/sigil.svg` centred on (cx, cy), followed by `inner`."""
    source = SIGIL.read_text()
    body = re.search(r"<svg[^>]*>(.*)</svg>", source, re.S).group(1)
    scale = size / 256
    return (
        f'<g transform="translate({cx - size / 2:g},{cy - size / 2:g}) scale({scale:g})">'
        f"{body}</g>{inner}"
    )


def cut_frame(x, y, width, height, cut, stroke, fill_alpha):
    """Returns a frame with the top left and bottom right corners cut and a yellow notch."""
    points = [
        (x + cut, y), (x + width, y), (x + width, y + height - cut),
        (x + width - cut, y + height), (x, y + height), (x, y + cut),
    ]
    coords = " ".join(f"{px:g},{py:g}" for px, py in points)
    notch = max(4, cut * 0.9)
    return (
        f'<polygon points="{coords}" fill="{PRIMARY}" fill-opacity="{fill_alpha}" '
        f'stroke="{PRIMARY}" stroke-width="{stroke}" stroke-linejoin="miter"/>'
        f'<rect x="{x + cut + stroke * 2:g}" y="{y:g}" width="{notch:g}" height="{stroke * 1.6:g}" '
        f'fill="{DETAIL}"/>'
    )


def grid():
    """Returns the perspective neon grid that fills the lower part of the background."""
    horizon = HEIGHT * 0.74
    lines = []
    for i in range(1, 15):
        y = horizon + (HEIGHT - horizon) * (i / 14) ** 1.8
        lines.append(f'<line x1="0" y1="{y:.1f}" x2="{WIDTH}" y2="{y:.1f}"/>')
    vanish_x = WIDTH / 2
    for i in range(-24, 25):
        x = vanish_x + i * WIDTH / 16
        lines.append(f'<line x1="{vanish_x:.1f}" y1="{horizon:.1f}" x2="{x:.1f}" y2="{HEIGHT}"/>')
    return (
        f'<g stroke="{PRIMARY}" stroke-width="2" mask="url(#gridfade)">' + "".join(lines) + "</g>"
        f'<line x1="0" y1="{horizon:.1f}" x2="{WIDTH}" y2="{horizon:.1f}" stroke="{ACCENT}" '
        f'stroke-width="2" stroke-opacity="0.35"/>'
    )


def corner_brackets():
    """Returns HUD brackets in the four screen corners."""
    m, arm, w = 64, 120, 4
    parts = []
    for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
        x = m if sx > 0 else WIDTH - m
        y = m if sy > 0 else HEIGHT - m
        parts.append(
            f'<polyline points="{x},{y + sy * arm} {x},{y} {x + sx * arm},{y}" fill="none" '
            f'stroke="{PRIMARY}" stroke-opacity="0.6" stroke-width="{w}"/>'
        )
    parts.append(f'<rect x="{m + 12}" y="{m - 2}" width="28" height="6" fill="{DETAIL}"/>')
    return "".join(parts)


def label(x, y, text, size, colour, anchor="start", spacing=4, weight=500, opacity=1.0):
    """Returns a line of Orbitron text."""
    return (
        f'<text x="{x}" y="{y}" text-anchor="{anchor}" font-family="Orbitron" '
        f'font-weight="{weight}" font-size="{size}" letter-spacing="{spacing}" fill="{colour}" '
        f'fill-opacity="{opacity}">{text}</text>'
    )


def background():
    """Returns the full-screen banner."""
    defs = (
        '<linearGradient id="fade" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0" stop-color="white" stop-opacity="0"/>'
        '<stop offset="1" stop-color="white" stop-opacity="0.45"/></linearGradient>'
        f'<mask id="gridfade"><rect width="{WIDTH}" height="{HEIGHT}" fill="url(#fade)"/></mask>'
        '<radialGradient id="glow" cx="0.5" cy="0.74" r="0.5">'
        f'<stop offset="0" stop-color="{PRIMARY}" stop-opacity="0.10"/>'
        f'<stop offset="1" stop-color="{PRIMARY}" stop-opacity="0"/></radialGradient>'
    )
    top = HEIGHT * 0.17
    parts = [
        f'<rect width="{WIDTH}" height="{HEIGHT}" fill="{BACKGROUND}"/>',
        f'<rect width="{WIDTH}" height="{HEIGHT}" fill="url(#glow)"/>',
        grid(),
        corner_brackets(),
        sigil(WIDTH / 2 - 330, top, 150),
        label(WIDTH / 2 - 230, top + 30, "CYBERDECK", 84, ACCENT, spacing=16, weight=900),
        label(WIDTH / 2 - 226, top + 78, "BOOT SELECT // CHOOSE SYSTEM", 22, DIM, spacing=7),
        label(112, HEIGHT - 84, "UEFI // REFIND", 18, DIM, spacing=6, opacity=0.8),
        label(WIDTH - 112, HEIGHT - 84, "LINK STANDBY", 18, DIM, anchor="end", spacing=6,
              opacity=0.8),
    ]
    return document(WIDTH, HEIGHT, parts, defs)


def selection(size, cut, stroke):
    """Returns a selection frame of the given size."""
    inset = stroke
    return document(size, size, [cut_frame(inset, inset, size - 2 * inset, size - 2 * inset, cut,
                                           stroke, 0.10)])


def os_nixos():
    """Returns the NixOS entry icon: the sigil with a lambda in its inner hexagon."""
    lam = (
        f'<path d="M50,40 L78,90 M64,65 L50,90" fill="none" stroke="{TEXT}" stroke-width="7" '
        f'stroke-linecap="square"/>'
    )
    return document(128, 128, [sigil(64, 66, 124, lam)])


def os_windows():
    """Returns the Windows entry icon: four slanted panes."""
    panes = []
    for col in range(2):
        for row in range(2):
            x = 14 + col * 52
            y = 14 + row * 52
            points = f"{x + 8},{y} {x + 50},{y} {x + 42},{y + 46} {x},{y + 46}"
            panes.append(
                f'<polygon points="{points}" fill="{PRIMARY}" fill-opacity="0.14" '
                f'stroke="{PRIMARY}" stroke-width="4" stroke-linejoin="miter"/>'
            )
    return document(128, 128, panes)


def tool(body, colour=PRIMARY):
    """Returns a 48 px tool icon with the given line drawing."""
    return document(48, 48, [
        f'<g fill="none" stroke="{colour}" stroke-width="3.5" stroke-linecap="square">{body}</g>'
    ])


def func_reset():
    """Returns the reboot tool icon: an open ring with an arrow head."""
    return tool(
        '<path d="M36.5,17 A14,14 0 1 0 38,26"/>'
        '<polyline points="29,15 37,16 38,8"/>'
    )


def func_shutdown():
    """Returns the power off tool icon in the alert colour."""
    return tool('<path d="M15,15 A13,13 0 1 0 33,15"/><line x1="24" y1="7" x2="24" y2="24"/>', ALERT)


def func_firmware():
    """Returns the firmware setup tool icon: a chip with pins."""
    pins = "".join(
        f'<line x1="{p}" y1="6" x2="{p}" y2="12"/><line x1="{p}" y1="36" x2="{p}" y2="42"/>'
        f'<line x1="6" y1="{p}" x2="12" y2="{p}"/><line x1="36" y1="{p}" x2="42" y2="{p}"/>'
        for p in (18, 24, 30)
    )
    return tool(f'<rect x="12" y="12" width="24" height="24"/>{pins}'
                f'<rect x="20" y="20" width="8" height="8" fill="{DETAIL}" stroke="none"/>')


def font():
    """Returns the label font strip with ASCII 32 to 126 and a block for anything else."""
    colour = inverse(TEXT)
    cells = []
    for index, code in enumerate(range(32, 127)):
        char = chr(code)
        if char == " ":
            continue
        escaped = {"<": "&lt;", ">": "&gt;", "&": "&amp;", '"': "&quot;"}.get(char, char)
        x = index * FONT_CELL_WIDTH + FONT_CELL_WIDTH / 2
        cells.append(
            f'<text x="{x:g}" y="{FONT_CELL_HEIGHT * 0.72:g}" text-anchor="middle" '
            f'font-family="Orbitron" font-weight="600" font-size="{FONT_SIZE}" '
            f'fill="{colour}">{escaped}</text>'
        )
    last = 95 * FONT_CELL_WIDTH
    cells.append(f'<rect x="{last + 5}" y="6" width="{FONT_CELL_WIDTH - 10}" '
                 f'height="{FONT_CELL_HEIGHT - 12}" fill="{colour}"/>')
    return document(96 * FONT_CELL_WIDTH, FONT_CELL_HEIGHT, cells)


def main():
    """Writes every SVG source into the directory given as the first argument."""
    out = Path(sys.argv[1])
    (out / "icons").mkdir(parents=True, exist_ok=True)
    files = {
        "background.svg": background(),
        "selection_big.svg": selection(144, 22, 3),
        "selection_small.svg": selection(64, 12, 2.5),
        "os_nixos.svg": os_nixos(),
        "os_windows.svg": os_windows(),
        "icons/func_reset.svg": func_reset(),
        "icons/func_shutdown.svg": func_shutdown(),
        "icons/func_firmware.svg": func_firmware(),
        "font.svg": font(),
    }
    for name, content in files.items():
        (out / name).write_text(content)


if __name__ == "__main__":
    main()
