"""
Builds the Cyberdeck theme file for UltraStar Deluxe from the bundled Modern theme and
`overlay.ini`. Every section of the overlay replaces Modern's section of the same name, or is
added when Modern has none. References to the skin colours (`ColorDark`, `ColorLight`,
`ColorLightest`) are pointed at the Cyberdeck colours of the overlay instead: the game derives
the skin colours from a fixed list and always prefers them over theme colours of the same name.
Menu tiles (`Tex = Button`) get their own colour for the unselected state, because their
texture is a frame that needs a bright tint, where other elements need a dark one. Tiles that
show the dark skin colour when selected, such as the entries inside an opened tile, become cyan
when selected and pale pink otherwise, so they stand out on the pink tile around them.

Usage: theme.py <Modern.ini> <overlay.ini> <output>
"""

import re
import sys

SKIN_COLOURS = {
    "ColorDark": "DeckDark",
    "ColorLight": "DeckLight",
    "ColorLightest": "DeckLightest",
}
TILE_COLOURS = SKIN_COLOURS | {"ColorDark": "DeckFrame"}
INNER_TILE_COLOURS = SKIN_COLOURS | {"ColorDark": "DeckFrame", "ColorLight": "DeckSoft"}
INNER_TILE = re.compile(r"^\s*Color\s*=\s*ColorDark\s*$")
TILE_TEXTURE = re.compile(r"^\s*Tex\s*=\s*Button\s*$")
SECTION = re.compile(r"^\s*\[(?P<name>[^\]]+)\]\s*$")
COLOUR_REFERENCE = re.compile(r"^(?P<key>\s*\w*Col\w*\s*=\s*)(?P<value>\w+)\s*$")


def sections(path):
    """Splits an ini file into an ordered list of (name, lines), the lines without the header."""
    result = []
    with open(path, encoding="utf-8") as file:
        for line in file.read().splitlines():
            match = SECTION.match(line)
            if match:
                result.append((match["name"], []))
            elif result:
                result[-1][1].append(line)
    return result


def recolour(lines):
    """Points the references to skin colours in one section at their Cyberdeck counterparts."""
    colours = SKIN_COLOURS
    if any(TILE_TEXTURE.match(line) for line in lines):
        colours = INNER_TILE_COLOURS if any(INNER_TILE.match(line) for line in lines) else TILE_COLOURS
    result = []
    for line in lines:
        match = COLOUR_REFERENCE.match(line)
        if match and match["value"] in colours:
            line = match["key"] + colours[match["value"]]
        result.append(line)
    return result


def main():
    modern, overlay, output = sys.argv[1:4]
    replacements = dict(sections(overlay))
    merged = []
    for name, lines in sections(modern):
        merged.append((name, replacements.pop(name, None) or recolour(lines)))
    merged.extend(replacements.items())

    with open(output, "w", encoding="utf-8") as file:
        for name, lines in merged:
            file.write(f"[{name}]\n")
            file.write("\n".join(lines).rstrip("\n") + "\n\n")


if __name__ == "__main__":
    main()
