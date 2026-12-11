"""SVG building blocks and the Cyberdeck palette, shared by the style, decoration
and rEFInd generators.

Colours are named by role: PRIMARY (cyan) for frames, edges and focus, TEXT (a softer cyan)
for running text, ACCENT (off-magenta) for hover and active states, DETAIL (yellow) for tiny
marks, ALERT (off-red) for errors and attention.

The helpers here emit shapes as filled polygons only: a stroke would reach outside its element
and enlarge the bounds that KSvg uses to size frame slices.
"""

SURFACE = "#10101a"
BACKGROUND = "#0a0a12"
PRIMARY = "#00f0ff"
TEXT = "#5ef6ff"
ACCENT = "#ec4f8e"
DETAIL = "#fcee0a"
ALERT = "#ff5f58"
DIM = "#879aa8"


def polygon(points, colour, alpha=1.0):
    """Returns a filled polygon."""
    coords = " ".join(f"{x:g},{y:g}" for x, y in points)
    return f'<polygon points="{coords}" fill="{colour}" fill-opacity="{alpha:g}"/>'


def rectangle(x, y, width, height, colour, alpha=1.0):
    """Returns a filled rectangle as a polygon."""
    return polygon(
        [(x, y), (x + width, y), (x + width, y + height), (x, y + height)], colour, alpha
    )


def group(element_id, x, y, body):
    """Returns one named element translated to its place on the canvas."""
    return f'<g id="{element_id}" transform="translate({x:g},{y:g})">{body}</g>'


def document(width, height, parts, defs=""):
    """Wraps elements into an SVG document."""
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height}" '
        f'viewBox="0 0 {width} {height}"><defs>{defs}</defs>' + "".join(parts) + "</svg>"
    )
