"""Writes the SVG sources of the boot splash's log into the given directory, plus `log.script`.

The log works like the one on the login splash: a header with a flickering checksum, then the
last six entries of a list of subsystems, each with its address, a dotted leader and a spinner
that turns into "OK" once the next entry starts. Plymouth scripts cannot lay out text in a chosen
font, so every piece is rendered here and the script only swaps images:

- `log-header-boot.svg`, `log-header-shutdown.svg`: the "// BOOT LOG" and "// SHUTDOWN LOG" headers.
- `log-sum.svg` and `log-hex-0.svg` to `log-hex-15.svg`: the "SUM 0x" prefix and one cell per
  hex digit, numbered by its value.
- `log-<mode>-<n>-active.svg`, `log-<mode>-<n>-done.svg`: entry n of the boot or shutdown list,
  while it runs and once it is done.
- `log-ok.svg`, `log-spin-0.svg` to `log-spin-3.svg`: the result column.

`log.script` defines how many entries each list has; the build puts it in front of the theme
script.
"""

import sys
from pathlib import Path
from xml.sax.saxutils import escape

from svgparts import ACCENT, DETAIL, PRIMARY, TEXT, document

DIM = "#5c6f80"
FONT = "Hack"
LINE_WIDTH = 510
LINE_HEIGHT = 18
LINE_GAP = 3
LINE_FONT_SIZE = 13
LINE_CHARS = 56
SMALL_FONT_SIZE = 11
HEX_CELL_WIDTH = 8
RESULT_WIDTH = 28

BOOT = [
    "POWER-ON SELF TEST",
    "VERIFYING FIRMWARE SIGNATURE",
    "UNPACKING KERNEL IMAGE",
    "PROBING HARDWARE BUS",
    "LOADING DRIVER MODULES",
    "MOUNTING /deck/root",
    "CHECKING FILESYSTEM INTEGRITY",
    "SEEDING ENTROPY POOL",
    "STARTING SYSTEM DAEMONS",
    "BRINGING UP NET.UPLINK",
    "SYNCING CHRONOMETER",
    "ARMING ACCESS GATE",
]

SHUTDOWN = [
    "SIGNALLING ACTIVE PROCESSES",
    "SAVING SESSION STATE",
    "STOPPING SYSTEM DAEMONS",
    "CLOSING NET.UPLINK",
    "FLUSHING WRITE CACHE",
    "UNMOUNTING /deck/home",
    "UNMOUNTING /deck/root",
    "PARKING KERNEL SHARDS",
    "CUTTING POWER RAILS",
]

BASE_ADDRESS = {"boot": 0x0100, "shutdown": 0x7F00}


def text(width, height, content, colour, size, anchor="start", bold=False, spacing=0):
    """Returns a single line of text as a document of the given size."""
    x = {"start": 0, "middle": width / 2, "end": width}[anchor]
    weight = ' font-weight="bold"' if bold else ""
    return document(width, height, [
        f'<text x="{x:g}" y="{height * 0.75:g}" text-anchor="{anchor}" font-family="{FONT}" '
        f'font-size="{size}" letter-spacing="{spacing}" fill="{colour}"{weight} '
        f'xml:space="preserve">{escape(content)}</text>'
    ])


def entry_line(mode, index, name):
    """Returns the address, name and dotted leader of one entry."""
    address = f"0x{BASE_ADDRESS[mode] + index * 0x2C:04X}"
    return f"{address}  " + f"{name} ".ljust(LINE_CHARS, ".")


def small(width, content, colour, anchor="start", spacing=1):
    """Returns a line in the small header size."""
    return text(width, 16, content, colour, SMALL_FONT_SIZE, anchor, spacing=spacing)


def main():
    """Writes every SVG source and `log.script` into the directory given as the first argument."""
    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)
    files = {
        "log-header-boot.svg": small(200, "// BOOT LOG", DIM, spacing=2),
        "log-header-shutdown.svg": small(200, "// SHUTDOWN LOG", DIM, spacing=2),
        "log-sum.svg": small(48, "SUM 0x", DETAIL, "end"),
        "log-ok.svg": text(RESULT_WIDTH, LINE_HEIGHT, "OK", ACCENT, LINE_FONT_SIZE, "end", True),
    }
    for value in range(16):
        files[f"log-hex-{value}.svg"] = small(HEX_CELL_WIDTH, f"{value:X}", DETAIL, "middle", 0)
    for frame, glyph in enumerate("|/-\\"):
        files[f"log-spin-{frame}.svg"] = text(
            RESULT_WIDTH, LINE_HEIGHT, glyph, DETAIL, LINE_FONT_SIZE, "end", True
        )
    for mode, entries in (("boot", BOOT), ("shutdown", SHUTDOWN)):
        for index, name in enumerate(entries):
            line = entry_line(mode, index, name)
            for state, colour in (("active", PRIMARY), ("done", TEXT)):
                files[f"log-{mode}-{index}-{state}.svg"] = text(
                    LINE_WIDTH, LINE_HEIGHT, line, colour, LINE_FONT_SIZE
                )
    for name, content in files.items():
        (out / name).write_text(content)
    (out / "log.script").write_text(
        f"bootEntries = {len(BOOT)};\nshutdownEntries = {len(SHUTDOWN)};\n"
        f"hexCellWidth = {HEX_CELL_WIDTH};\nlogLineGap = {LINE_GAP};\n"
    )


if __name__ == "__main__":
    main()
