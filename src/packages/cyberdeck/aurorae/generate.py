"""Generates the SVG files of the Cyberdeck window decoration for KWin's Aurorae engine.

`decoration.svg` holds the nine-slice frames `decoration` for the active window and
`decoration-inactive`: a flat dark title bar with the top-left corner cut at an angle, a neon edge
along the top, the cut and the title bar's lower rim, and thin side and bottom borders. The active
frame is off-magenta, the inactive one dim grey. The sizes match `cyberdeckrc`: a 30 px title bar
(4 + 22 + 4) and 3 px borders. FrameSvg sizes the corners by the width of the side tiles, so the
side tiles are as wide as the corners and transparent except for the border line at the outer edge;
the window itself covers the rest, and the top-left corner keeps room for its cut.

A maximised window has no borders, and Aurorae then stretches only a frame's centre across the
title bar, so `decoration-maximized` and `decoration-maximized-inactive` provide a plain dark
centre.

Each button file holds one centre element per state (`active`, `hover`, `pressed`, `inactive`,
`deactivated`, and the `-inactive` variants of hover and pressed): a cyan glyph that turns
off-magenta on hover and yellow when pressed, which is also how a switched-on toggle (on all
desktops, keep above or below, shade) shows; the close button fills off-red on hover.
"""

import math
import pathlib
import sys

from svgparts import (
    ALERT,
    BACKGROUND,
    ACCENT,
    DIM,
    HIGHLIGHT,
    PRIMARY,
    document,
    group,
    polygon,
    rectangle,
)

TITLE = 30
BORDER = 3
CORNER = 14
EDGE = 12
CUT = 9
LINE = 2
BUTTON = 22
GAP = 8

FRAMES = {
    "": (PRIMARY, 0.85, 0.97),
    "inactive-": (DIM, 0.5, 0.94),
}


def decoration_cells(edge, edge_alpha, fill_alpha):
    """Returns the nine cells of one bordered decoration frame as (name, x, y, body)."""
    c, e, t, b, k = CORNER, EDGE, TITLE, BORDER, CUT
    d = LINE * math.sqrt(2)
    rim = t - LINE

    def title_cell(width, left_cut=False, right_border=False):
        if left_cut:
            shape = [(k, 0), (width, 0), (width, t), (0, t), (0, k)]
        else:
            shape = [(0, 0), (width, 0), (width, t), (0, t)]
        body = polygon(shape, BACKGROUND, fill_alpha)
        top_start = k if left_cut else 0
        body += rectangle(top_start, 0, width - top_start, LINE, edge, edge_alpha)
        body += rectangle(0, rim, width, LINE, edge, edge_alpha)
        if left_cut:
            body += polygon([(0, k), (k, 0), (k + d, 0), (0, k + d)], edge, edge_alpha)
            body += rectangle(0, k, b, t - k, edge, edge_alpha)
        if right_border:
            body += rectangle(width - b, 0, b, t, edge, edge_alpha)
        return body

    def side(width, height, line_at):
        x, y, w, h = {
            "left": (0, 0, b, height),
            "right": (width - b, 0, b, height),
            "bottom": (0, height - b, width, b),
        }[line_at]
        return rectangle(0, 0, width, height, BACKGROUND, 0) + rectangle(
            x, y, w, h, edge, edge_alpha
        )

    def bottom_corner(line_at):
        return side(c, b, "bottom") + rectangle(
            0 if line_at == "left" else c - b, 0, b, b, edge, edge_alpha
        )

    return [
        ("topleft", 0, 0, title_cell(c, left_cut=True)),
        ("top", c, 0, title_cell(e)),
        ("topright", c + e, 0, title_cell(c, right_border=True)),
        ("left", 0, t, side(c, e, "left")),
        ("center", c, t, rectangle(0, 0, e, e, BACKGROUND, 0)),
        ("right", c + e, t, side(c, e, "right")),
        ("bottomleft", 0, t + e, bottom_corner("left")),
        ("bottom", c, t + e, side(e, b, "bottom")),
        ("bottomright", c + e, t + e, bottom_corner("right")),
    ]


def maximized_centre(fill_alpha):
    """Returns the title bar of a maximised window: a plain dark fill.

    Aurorae scales this element far beyond its own height, so any line in it would be stretched
    across the bar; a uniform fill looks the same at any scale.
    """
    return rectangle(0, 0, EDGE, TITLE, BACKGROUND, fill_alpha)


def write_decoration(root):
    """Writes decoration.svg with the bordered and the maximised frames, active and inactive."""
    parts = []
    row = TITLE + EDGE + BORDER + GAP
    for index, (state, (edge, edge_alpha, fill_alpha)) in enumerate(FRAMES.items()):
        for name, x, y, body in decoration_cells(edge, edge_alpha, fill_alpha):
            parts.append(group(f"decoration-{state}{name}", x, index * row + y, body))
        maximized = maximized_centre(fill_alpha)
        x = 2 * CORNER + EDGE + GAP
        parts.append(group(f"decoration-maximized-{state}center", x, index * row, maximized))
    width = 2 * CORNER + 2 * EDGE + 2 * GAP
    path = pathlib.Path(root) / "decoration.svg"
    path.write_text(document(width, len(FRAMES) * row, parts), encoding="utf-8")


def bar(x1, y1, x2, y2, thickness):
    """Returns a straight bar of `thickness` between two points as a polygon outline."""
    dx, dy = x2 - x1, y2 - y1
    length = math.hypot(dx, dy)
    nx, ny = -dy / length * thickness / 2, dx / length * thickness / 2
    return [(x1 + nx, y1 + ny), (x2 + nx, y2 + ny), (x2 - nx, y2 - ny), (x1 - nx, y1 - ny)]


def box(x, y, size, thickness):
    """Returns the four bars of a square outline."""
    return [
        [(x, y), (x + size, y), (x + size, y + thickness), (x, y + thickness)],
        [
            (x, y + size - thickness),
            (x + size, y + size - thickness),
            (x + size, y + size),
            (x, y + size),
        ],
        [(x, y), (x + thickness, y), (x + thickness, y + size), (x, y + size)],
        [
            (x + size - thickness, y),
            (x + size, y),
            (x + size, y + size),
            (x + size - thickness, y + size),
        ],
    ]


def chevron(tip_y, base_y):
    """Returns a chevron pointing up (tip above base) or down, centred in the button."""
    return [bar(6, base_y, 11, tip_y, 2), bar(11, tip_y, 16, base_y, 2)]


GLYPHS = {
    "close": lambda: [bar(7, 7, 15, 15, 2), bar(15, 7, 7, 15, 2)],
    "maximize": lambda: box(6, 6, 10, 2),
    "restore": lambda: box(8, 5, 8, 2) + box(5, 9, 8, 2),
    "minimize": lambda: [[(6, 14), (16, 14), (16, 16), (6, 16)]],
    "alldesktops": lambda: (
        box(5, 5, 5, 2) + box(12, 5, 5, 2) + box(5, 12, 5, 2) + box(12, 12, 5, 2)
    ),
    "keepabove": lambda: chevron(7, 12) + [[(6, 15), (16, 15), (16, 17), (6, 17)]],
    "keepbelow": lambda: chevron(15, 10) + [[(6, 5), (16, 5), (16, 7), (6, 7)]],
    "shade": lambda: [[(6, 6), (16, 6), (16, 8), (6, 8)]] + chevron(11, 15),
    "help": lambda: [
        [(10, 15), (12, 15), (12, 17), (10, 17)],
        bar(11, 13, 11, 10, 2),
        bar(8, 7, 11, 5, 2),
        bar(11, 5, 14, 7, 2),
        bar(14, 7, 11, 10, 2),
    ],
}

STATES = {
    "active": (None, 0, HIGHLIGHT, 1.0),
    "hover": (PRIMARY, 0.18, PRIMARY, 1.0),
    "pressed": (ACCENT, 0.18, ACCENT, 1.0),
    "deactivated": (None, 0, DIM, 0.4),
    "inactive": (None, 0, DIM, 0.9),
    "hover-inactive": (PRIMARY, 0.14, PRIMARY, 0.9),
    "pressed-inactive": (ACCENT, 0.14, ACCENT, 0.9),
    "deactivated-inactive": (None, 0, DIM, 0.3),
}


def button_body(name, state):
    """Returns one button state: background tint and glyph, filling the whole button cell."""
    tint, tint_alpha, glyph_colour, glyph_alpha = STATES[state]
    if name == "close" and state.startswith("hover"):
        tint, tint_alpha, glyph_colour = ALERT, 0.9, BACKGROUND
    shape = [(0, 0), (BUTTON, 0), (BUTTON, BUTTON - 5), (BUTTON - 5, BUTTON), (0, BUTTON)]
    body = polygon(shape, tint or BACKGROUND, tint_alpha)
    for points in GLYPHS[name]():
        body += polygon(points, glyph_colour, glyph_alpha)
    return body


def write_button(root, name):
    """Writes one button file with an element per state."""
    parts = [
        group(f"{state}-center", index * (BUTTON + GAP), 0, button_body(name, state))
        for index, state in enumerate(STATES)
    ]
    width = len(STATES) * (BUTTON + GAP)
    (pathlib.Path(root) / f"{name}.svg").write_text(
        document(width, BUTTON, parts), encoding="utf-8"
    )


def main(root):
    """Generates the decoration and every button file below `root`."""
    pathlib.Path(root).mkdir(parents=True, exist_ok=True)
    write_decoration(root)
    for name in GLYPHS:
        write_button(root, name)


if __name__ == "__main__":
    main(sys.argv[1])
