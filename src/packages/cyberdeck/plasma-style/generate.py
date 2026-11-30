"""Generates the SVG files of the Cyberdeck Plasma style.

Every file holds nine-slice frames in Plasma's FrameSvg layout: per prefix four corners, four edges
and a centre, the `hint-*-margin` elements that set the content inset, and, where blur applies,
`mask-` copies that mark the blurred area. `hint-stretch-borders` makes edges stretch instead of
tile. All drawing stays inside its cell, since anything reaching outside would enlarge the
element's bounds and make KSvg scale the slices.

Panels, popups, tooltips and plasmoid backgrounds have the top-left and bottom-right corners cut
at an angle, a translucent dark fill and a thin neon edge. Their glow is a soft halo in the
`shadow-*` elements, outside the frame, where it takes no content space. Each of them also comes
as a `solid/` variant, which Plasma uses for an opaque panel (adaptive transparency with a
maximised window, or opaque mode) and its popups. Task manager buttons are flat frames whose state
shows as a tint and a coloured bar on the side facing the screen edge, for every panel location.
"""

import dataclasses
import math
import pathlib
import sys

from svgparts import (
    ACCENT,
    ALERT,
    DIM,
    PRIMARY,
    SURFACE,
    document,
    group,
    polygon,
    rectangle,
)

CELL = 12
CUT = 6
LINE = 2
BAR = 3
SHADOW = 16
SHADOW_MARGIN = 12
GAP = 8
FRAME_SPAN = 3 * CELL + GAP
SHADOW_SPAN = 2 * SHADOW + CELL + GAP
ROW_HEIGHT = max(FRAME_SPAN, SHADOW_SPAN)

POSITIONS = {
    "topleft": (0, 0),
    "top": (CELL, 0),
    "topright": (2 * CELL, 0),
    "left": (0, CELL),
    "center": (CELL, CELL),
    "right": (2 * CELL, CELL),
    "bottomleft": (0, 2 * CELL),
    "bottom": (CELL, 2 * CELL),
    "bottomright": (2 * CELL, 2 * CELL),
}


@dataclasses.dataclass(frozen=True)
class Frame:
    """How one prefixed frame looks.

    `cut` names the cut corners; only "topleft" and "bottomright" are drawn. A state bar along the
    top or bottom of a cut frame stops short of the side edges, so a popup heading leaves the
    popup's own edges and cut corner alone.
    """

    fill: str
    fill_alpha: float
    edge: str | None = None
    edge_alpha: float = 0.0
    cut: tuple = ("topleft", "bottomright")
    bar: str | None = None
    bar_side: str = "bottom"
    margin: int = CELL - 2
    glow: str | None = None


def cut_at(position, frame):
    """Returns whether the frame has a cut corner at this position."""
    return position in frame.cut


def outline(position):
    """Returns the cell outline of a corner, with the cut corner taken off."""
    c, k = CELL, CUT
    if position == "topleft":
        return [(k, 0), (c, 0), (c, c), (0, c), (0, k)]
    return [(0, 0), (c, 0), (c, c - k), (c - k, c), (0, c)]


def side_line(side, start=0.0, end=float(CELL)):
    """Returns the rectangle of a neon line along one side of a cell, between `start` and `end`."""
    if side == "top":
        return (start, 0, end - start, LINE)
    if side == "bottom":
        return (start, CELL - LINE, end - start, LINE)
    if side == "left":
        return (0, start, LINE, end - start)
    return (CELL - LINE, start, LINE, end - start)


def diagonal_line(position):
    """Returns the neon line along a cut corner as a polygon, inside the cell."""
    c, k, d = CELL, CUT, LINE * math.sqrt(2)
    if position == "topleft":
        return [(0, k), (k, 0), (k + d, 0), (0, k + d)]
    return [(c, c - k), (c - k, c), (c - k - d, c), (c, c - k - d)]


def bar_rectangle(side):
    """Returns the rectangle of a task state bar along one side of a cell."""
    if side == "top":
        return (0, 0, CELL, BAR)
    if side == "bottom":
        return (0, CELL - BAR, CELL, BAR)
    if side == "left":
        return (0, 0, BAR, CELL)
    return (CELL - BAR, 0, BAR, CELL)


def touches(position, side):
    """Returns whether a cell at `position` lies along `side` of the frame."""
    return {
        "top": position.startswith("top"),
        "bottom": position.startswith("bottom"),
        "left": position.endswith("left"),
        "right": position.endswith("right"),
    }[side]


def cell_body(position, frame, solid):
    """Returns the drawing of one cell: fill, neon edge and state bar, or the solid blur mask."""
    shape = (
        outline(position)
        if cut_at(position, frame)
        else [(0, 0), (CELL, 0), (CELL, CELL), (0, CELL)]
    )
    if solid:
        return polygon(shape, "#000000", 1)
    body = polygon(shape, frame.fill, frame.fill_alpha)
    if frame.edge and position != "center":
        for side in ("top", "bottom", "left", "right"):
            if not touches(position, side):
                continue
            start, end = 0.0, float(CELL)
            if cut_at(position, frame):
                if position == "topleft":
                    start = CUT
                else:
                    end = CELL - CUT
            body += rectangle(*side_line(side, start, end), frame.edge, frame.edge_alpha)
        if cut_at(position, frame):
            body += polygon(diagonal_line(position), frame.edge, frame.edge_alpha)
    if frame.bar and touches(position, frame.bar_side):
        x, y, width, height = bar_rectangle(frame.bar_side)
        if frame.cut and frame.bar_side in ("top", "bottom") and position != frame.bar_side:
            inset = LINE if position.endswith("left") else 0
            x, width = x + inset, width - LINE
        body += rectangle(x, y, width, height, frame.bar, 1)
    return body


def shadow_elements(prefix, colour, x0, y0, gradient_ids):
    """Returns the `shadow-*` elements: a soft halo in `colour` fading away from the frame."""
    s, e = SHADOW, CELL
    out, defs = [], []
    layout = {
        "topleft": (0, 0, s, s),
        "top": (s, 0, e, s),
        "topright": (s + e, 0, s, s),
        "left": (0, s, s, e),
        "center": (s, s, e, e),
        "right": (s + e, s, s, e),
        "bottomleft": (0, s + e, s, s),
        "bottom": (s, s + e, e, s),
        "bottomright": (s + e, s + e, s, s),
    }
    towards = {
        "top": ("0", "1", "0", "0"),
        "bottom": ("0", "0", "0", "1"),
        "left": ("1", "0", "0", "0"),
        "right": ("0", "0", "1", "0"),
    }
    corner_centre = {
        "topleft": ("1", "1"),
        "topright": ("0", "1"),
        "bottomleft": ("1", "0"),
        "bottomright": ("0", "0"),
    }
    stops = (
        f'<stop offset="0" stop-color="{colour}" stop-opacity="0.22"/>'
        f'<stop offset="1" stop-color="{colour}" stop-opacity="0"/>'
    )
    for position, (x, y, w, h) in layout.items():
        gradient_id = f"glow{len(gradient_ids)}"
        gradient_ids.append(gradient_id)
        if position == "center":
            body = f'<rect x="0" y="0" width="{w}" height="{h}" fill="{colour}" fill-opacity="0"/>'
        elif position in towards:
            x1, y1, x2, y2 = towards[position]
            defs.append(
                f'<linearGradient id="{gradient_id}" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}">'
                f"{stops}</linearGradient>"
            )
            body = f'<rect x="0" y="0" width="{w}" height="{h}" fill="url(#{gradient_id})"/>'
        else:
            cx, cy = corner_centre[position]
            defs.append(
                f'<radialGradient id="{gradient_id}" cx="{cx}" cy="{cy}" r="1">'
                f"{stops}</radialGradient>"
            )
            body = f'<rect x="0" y="0" width="{w}" height="{h}" fill="url(#{gradient_id})"/>'
        out.append(group(f"{prefix}shadow-{position}", x0 + x, y0 + y, body))
    for side in ("top", "bottom", "left", "right"):
        out.append(
            rectangle_element(
                f"{prefix}shadow-hint-{side}-margin", x0, y0 + 2 * s + e + 2, SHADOW_MARGIN
            )
        )
    return defs, out


def rectangle_element(element_id, x, y, size):
    """Returns an invisible square element of `size`, used for margin hints."""
    return (
        f'<rect id="{element_id}" x="{x:g}" y="{y:g}" width="{size}" height="{size}" '
        f'fill="#000000" fill-opacity="0"/>'
    )


def frame_elements(prefix, frame, y0, masks, gradient_ids):
    """Returns the elements of one prefixed frame, its mask and its glow, laid out in one row."""
    defs, out = [], []
    variants = [("", False)] + ([("mask-", True)] if masks else [])
    for column, (mask_prefix, solid) in enumerate(variants):
        for position, (x, y) in POSITIONS.items():
            out.append(
                group(
                    f"{mask_prefix}{prefix}{position}",
                    column * FRAME_SPAN + x,
                    y0 + y,
                    cell_body(position, frame, solid),
                )
            )
    for side in ("top", "bottom", "left", "right"):
        out.append(
            rectangle_element(f"{prefix}hint-{side}-margin", 2 * FRAME_SPAN, y0, frame.margin)
        )
    if frame.glow:
        glow_defs, glow = shadow_elements(
            prefix, frame.glow, 2 * FRAME_SPAN + CELL + GAP, y0, gradient_ids
        )
        defs += glow_defs
        out += glow
    return defs, out


def expander_elements(y0):
    """Returns the four `group-expander-*` arrows that mark grouped tasks."""
    size = 8
    arrows = {
        "top": [(0, size), (size / 2, 1), (size, size)],
        "bottom": [(0, 0), (size / 2, size - 1), (size, 0)],
        "left": [(size, 0), (1, size / 2), (size, size)],
        "right": [(0, 0), (size - 1, size / 2), (0, size)],
    }
    return [
        group(f"group-expander-{side}", index * (size + GAP), y0, polygon(points, ACCENT, 1))
        for index, (side, points) in enumerate(arrows.items())
    ]


def write(root, name, frames, masks=True, extra=None):
    """Writes one SVG file holding the given prefixed frames."""
    defs, parts, gradient_ids = [], [], []
    y = 0
    for prefix, frame in frames:
        frame_defs, elements = frame_elements(prefix, frame, y, masks, gradient_ids)
        defs += frame_defs
        parts += elements
        y += ROW_HEIGHT
    if extra:
        parts += extra(y)
    height = y + CELL + GAP
    width = 2 * FRAME_SPAN + CELL + GAP + SHADOW_SPAN
    stretch = (
        f'<rect id="hint-stretch-borders" x="{width - 4}" y="0" width="2" height="2" '
        f'fill="#000000" fill-opacity="0"/>'
    )
    svg = document(width, height, [stretch] + parts, "".join(defs))
    path = pathlib.Path(root) / name
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(svg, encoding="utf-8")


def surfaces(opaque):
    """Returns the panel, dialog, plasmoid and tooltip files, translucent or nearly opaque."""

    def alpha(translucent):
        return 0.97 if opaque else translucent

    return {
        "widgets/panel-background.svg": Frame(
            SURFACE, alpha(0.86), PRIMARY, 0.75, margin=4, glow=PRIMARY
        ),
        "dialogs/background.svg": Frame(SURFACE, alpha(0.92), PRIMARY, 0.8, glow=PRIMARY),
        "widgets/background.svg": Frame(SURFACE, alpha(0.88), PRIMARY, 0.55, glow=PRIMARY),
        "widgets/tooltip.svg": Frame(SURFACE, alpha(0.95), PRIMARY, 0.8, glow=PRIMARY),
    }


def task_frames():
    """Returns the task manager states for every panel location, the bar facing the screen edge."""
    states = {
        "normal": Frame(SURFACE, 0.0, cut=(), margin=4),
        "hover": Frame(ACCENT, 0.12, cut=(), bar=ACCENT, margin=4),
        "focus": Frame(PRIMARY, 0.12, cut=(), bar=PRIMARY, margin=4),
        "attention": Frame(ALERT, 0.18, cut=(), bar=ALERT, margin=4),
        "minimized": Frame(SURFACE, 0.0, cut=(), bar=DIM, margin=4),
        "progress": Frame(PRIMARY, 0.28, cut=(), margin=4),
    }
    locations = {"": "bottom", "north-": "top", "west-": "left", "east-": "right"}
    return [
        (f"{location}{state}-", dataclasses.replace(frame, bar_side=side))
        for location, side in locations.items()
        for state, frame in states.items()
    ]


def heading_frames():
    """Returns the plasmoid popup header and footer: faint fill, off-magenta rule to the content."""
    return [
        ("header-", Frame(ACCENT, 0.06, cut=("topleft",), bar=ACCENT, bar_side="bottom", margin=6)),
        (
            "footer-",
            Frame(ACCENT, 0.06, cut=("bottomright",), bar=ACCENT, bar_side="top", margin=6),
        ),
    ]


def main(root):
    """Generates every file of the style below `root`."""
    for opaque, directory in ((False, ""), (True, "solid/")):
        for name, frame in surfaces(opaque).items():
            write(root, directory + name, [("", frame)])
    write(root, "widgets/tasks.svg", task_frames(), masks=False, extra=expander_elements)
    write(root, "widgets/plasmoidheading.svg", heading_frames(), masks=False)


if __name__ == "__main__":
    main(sys.argv[1])
