"""
Renders the artwork of the Cyberdeck skin for UltraStar Deluxe into a skin directory: the
backgrounds of the main menu, the loading screen and the calmer screens behind lists and scores,
the cover shown for songs without one, the menu tiles, the two halves of the bottom bar and the
key icons of the legend, at eight times their original resolution. The look follows the Cyberdeck greeter: a perspective
neon grid meeting an off-magenta horizon, faint hex rain, scanlines and the sigil.

Usage: generate.py <skin directory> <monospace font> <label font>
"""

import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

BACKGROUND = (10, 10, 18)
SURFACE = (16, 16, 26)
SURFACE_HIGH = (26, 26, 40)
PRIMARY = (0, 240, 255)
ACCENT = (255, 32, 160)
DETAIL = (252, 238, 10)
TEXT = (94, 246, 255)

WIDTH, HEIGHT = 1600, 1200


def blend(base, colour, alpha):
    """Mixes `colour` over the opaque `base` at `alpha`."""
    return tuple(round(b + (c - b) * alpha) for b, c in zip(base, colour))


def neon_grid(image, horizon, intensity):
    """Draws the floor grid, its fade towards the horizon and the horizon glow and line."""
    horizon_y = round(HEIGHT * horizon)
    floor = HEIGHT - horizon_y
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)

    rays, spread, cx = 26, WIDTH * 3, WIDTH / 2
    for i in range(-rays, rays + 1):
        end = (cx + i * spread / rays, HEIGHT + floor)
        draw.line([(cx, horizon_y), end], fill=PRIMARY + (round(102 * intensity),), width=3)

    for depth in range(1, 23):
        y = horizon_y + floor * 0.6 / depth
        if y < HEIGHT:
            draw.line([(0, y), (WIDTH, y)], fill=ACCENT + (round(128 * intensity),), width=3)

    glow = layer.filter(ImageFilter.GaussianBlur(6))
    image.alpha_composite(glow)
    image.alpha_composite(layer)

    fade = Image.new("RGBA", image.size, (0, 0, 0, 0))
    fade_draw = ImageDraw.Draw(fade)
    fade_height = round(floor * 0.45)
    for row in range(fade_height):
        alpha = round(230 * (1 - row / fade_height))
        fade_draw.line([(0, horizon_y + row), (WIDTH, horizon_y + row)], fill=BACKGROUND + (alpha,))
    image.alpha_composite(fade)

    sky = ImageDraw.Draw(image)
    sky.rectangle([0, 0, WIDTH, horizon_y], fill=BACKGROUND + (255,))

    halo = Image.new("RGBA", image.size, (0, 0, 0, 0))
    halo_draw = ImageDraw.Draw(halo)
    halo_height = round(HEIGHT * 0.2)
    for row in range(halo_height):
        alpha = round(41 * intensity * row / halo_height)
        y = horizon_y - halo_height + row
        halo_draw.line([(0, y), (WIDTH, y)], fill=ACCENT + (alpha,))
    image.alpha_composite(halo)

    line = Image.new("RGBA", image.size, (0, 0, 0, 0))
    ImageDraw.Draw(line).rectangle([0, horizon_y - 2, WIDTH, horizon_y + 2], fill=ACCENT + (255,))
    image.alpha_composite(line.filter(ImageFilter.GaussianBlur(8)))
    image.alpha_composite(line)


def hex_rain(image, font, seed, intensity):
    """Scatters faint falling columns of hex digits, every fifth one in the accent colour."""
    rng = random.Random(seed)
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    columns, step = 22, 30
    for index in range(columns):
        x = (index + rng.random() * 0.6) * WIDTH / columns
        colour = ACCENT if index % 5 == 0 else PRIMARY
        start = rng.randint(-HEIGHT // 2, HEIGHT // 2)
        length = rng.randint(24, 40)
        base_alpha = 0.05 + rng.random() * 0.1
        for row in range(length):
            y = start + row * step
            if 0 <= y < HEIGHT:
                tail = (row + 1) / length
                alpha = round(255 * intensity * base_alpha * (0.3 + 0.7 * tail))
                draw.text((x, y), rng.choice("0123456789ABCDEF"), font=font, fill=colour + (alpha,))
    image.alpha_composite(layer)


def scanlines(image):
    """Darkens every third row, like the greeter's CRT overlay."""
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)
    for y in range(0, HEIGHT, 3):
        draw.line([(0, y), (WIDTH, y)], fill=(0, 0, 0, 56))
    image.alpha_composite(layer)


def vignette(image, strength):
    """Darkens the corners so the middle of the screen carries the light."""
    mask = Image.new("L", (WIDTH // 8, HEIGHT // 8), 0)
    ImageDraw.Draw(mask).ellipse(
        [-WIDTH // 16, -HEIGHT // 16, WIDTH // 8 + WIDTH // 16, HEIGHT // 8 + HEIGHT // 16], fill=255
    )
    mask = mask.filter(ImageFilter.GaussianBlur(14)).resize(image.size, Image.BICUBIC)
    shade = Image.new("RGBA", image.size, BACKGROUND + (0,))
    shade.putalpha(mask.point(lambda v: round((255 - v) * strength)))
    image.alpha_composite(shade)


def sigil(size, line_scale=1.0):
    """Renders the Cyberdeck sigil (outer cyan hexagon, inner magenta hexagon, yellow cap)."""
    scale = size / 256
    layer = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(layer)

    def points(values):
        return [(x * scale, y * scale) for x, y in values]

    outer = points([(128, 10.2), (230, 69.1), (230, 186.9), (128, 245.8), (26, 186.9), (26, 69.1)])
    inner = points([(128, 61.4), (185.7, 94.7), (185.7, 161.3), (128, 194.6), (70.3, 161.3), (70.3, 94.7)])
    cap = points([(128, 10.2), (158.7, 28.2), (128, 46.1), (97.3, 28.2)])

    draw.polygon(inner, fill=ACCENT + (31,))
    draw.line(inner + inner[:1], fill=ACCENT + (255,), width=max(1, round(5.5 * scale * line_scale)), joint="curve")
    draw.line(outer + outer[:1], fill=PRIMARY + (255,), width=max(1, round(9 * scale * line_scale)), joint="curve")
    draw.polygon(cap, fill=DETAIL + (255,))

    glow = layer.filter(ImageFilter.GaussianBlur(size / 40))
    result = Image.new("RGBA", layer.size, (0, 0, 0, 0))
    result.alpha_composite(glow)
    result.alpha_composite(glow)
    result.alpha_composite(layer)
    return result


def backdrop(font, seed, horizon, grid, rain, shade):
    """Composes one background from grid, hex rain, scanlines and vignette."""
    image = Image.new("RGBA", (WIDTH, HEIGHT), BACKGROUND + (255,))
    neon_grid(image, horizon, grid)
    hex_rain(image, font, seed, rain)
    scanlines(image)
    vignette(image, shade)
    return image


def main_background(font):
    """The main menu: the full greeter look with the sigil in the free corner above the tiles."""
    image = backdrop(font, 1, 0.62, 1.0, 1.0, 0.55)
    mark = sigil(250)
    image.alpha_composite(mark, (WIDTH - 250 - 110, 50))
    return image


def loading_background(font):
    """The loading screen: the sigil large in the middle of the sky."""
    image = backdrop(font, 2, 0.66, 1.0, 1.2, 0.5)
    mark = sigil(440)
    image.alpha_composite(mark, ((WIDTH - 440) // 2, round(HEIGHT * 0.66) - 440 - 120))
    return image


def calm_background(font):
    """Screens full of lists and numbers: a low, dim grid and almost no rain."""
    return backdrop(font, 3, 0.78, 0.55, 0.5, 0.7)


def song_cover():
    """The cover for songs without one: the sigil on a dark plate with a cut-corner cyan frame."""
    size = 400
    image = Image.new("RGBA", (size, size), SURFACE + (255,))
    draw = ImageDraw.Draw(image)
    for y in range(size):
        draw.line([(0, y), (size, y)], fill=blend(SURFACE, SURFACE_HIGH, y / size) + (255,))
    grid = Image.new("RGBA", image.size, (0, 0, 0, 0))
    grid_draw = ImageDraw.Draw(grid)
    for x in range(0, size, 20):
        grid_draw.line([(x, 0), (x, size)], fill=PRIMARY + (18,))
        grid_draw.line([(0, x), (size, x)], fill=PRIMARY + (18,))
    image.alpha_composite(grid)

    mark = sigil(260, 1.2)
    image.alpha_composite(mark, ((size - 260) // 2, (size - 260) // 2))

    frame = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    cut, inset = 36, 10
    outline = [
        (inset + cut, inset),
        (size - inset, inset),
        (size - inset, size - inset - cut),
        (size - inset - cut, size - inset),
        (inset, size - inset),
        (inset, inset + cut),
        (inset + cut, inset),
    ]
    ImageDraw.Draw(frame).line(outline, fill=PRIMARY + (255,), width=4)
    ImageDraw.Draw(frame).polygon(
        [(size - inset - cut + 8, size - inset), (size - inset, size - inset - cut + 8), (size - inset, size - inset)],
        fill=ACCENT + (255,),
    )
    image.alpha_composite(frame.filter(ImageFilter.GaussianBlur(5)))
    image.alpha_composite(frame)
    return image


def neon_plate(size, shape, outline, levels, colour=(255, 255, 255), stroke=7, extra=()):
    """
    A translucent plate in `shape` with a glowing frame along `outline`, an open or closed list of
    points. The fill fades from `levels[0]` at the top to `levels[1]` at the bottom, with faint
    scanlines. `extra` holds further polygons drawn solid in the frame colour.
    """
    width, height = size
    mask = Image.new("L", size, 0)
    ImageDraw.Draw(mask).polygon(shape, fill=255)

    fill = Image.new("L", size, 0)
    fill_draw = ImageDraw.Draw(fill)
    for y in range(height):
        level = round(levels[0] + (levels[1] - levels[0]) * y / height)
        fill_draw.line([(0, y), (width, y)], fill=level if y % 4 else max(0, level - 22))

    frame = Image.new("L", size, 0)
    frame_draw = ImageDraw.Draw(frame)
    frame_draw.line(outline, fill=255, width=stroke, joint="curve")
    for polygon in extra:
        frame_draw.polygon(polygon, fill=255)

    glow = frame.filter(ImageFilter.GaussianBlur(stroke)).point(lambda v: round(v * 0.7))
    alpha = ImageChops.multiply(ImageChops.lighter(ImageChops.lighter(fill, glow), frame), mask)

    plate = Image.new("RGBA", size, colour + (0,))
    plate.putalpha(alpha)
    return plate


def menu_tile():
    """
    The menu tile, drawn in white so the game can tint it: a translucent plate with its
    bottom-right corner cut off, a glowing frame and a small solid wedge in the top-left corner.
    The game multiplies it with the tile colour. A selected tile grows upwards with
    `menu_tile_extension` on top, and the top edge of this one then divides the two.
    """
    width, height, cut, half = 600, 200, 30, 4
    shape = [(0, 0), (width, 0), (width, height - cut), (width - cut, height), (0, height)]
    outline = [
        (half, half),
        (width - half, half),
        (width - half, height - cut),
        (width - cut, height - half),
        (half, height - half),
        (half, half),
    ]
    wedge = [(0, 0), (26, 0), (0, 26)]
    return neon_plate((width, height), shape, outline, (70, 40), extra=[wedge])


def menu_tile_extension():
    """
    The part a selected tile grows by, at the same scale as `menu_tile`: the same plate and frame
    with the top-left corner cut off and no bottom edge, so it continues into the tile below.
    """
    width, height, cut, half = 600, 400, 30, 4
    shape = [(cut, 0), (width, 0), (width, height), (0, height), (0, cut)]
    outline = [(half, height), (half, cut), (cut, half), (width - half, half), (width - half, height)]
    return neon_plate((width, height), shape, outline, (70, 70))


def key_shape(width, height, inset, cut):
    """A keycap outline with its top-left and bottom-right corners cut off."""
    left, top, right, bottom = inset, inset, width - inset, height - inset
    return [
        (left + cut, top),
        (right, top),
        (right, bottom - cut),
        (right - cut, bottom),
        (left, bottom),
        (left, top + cut),
    ]


def keycap(shape, size=(256, 240)):
    """
    A dark keycap in `shape`: filled near black, a glowing cyan frame and a neon pink edge along the
    bottom, the way a key lit from below would look.
    """
    width, height = size
    cap = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(cap).polygon(shape, fill=SURFACE_HIGH + (240,))

    bottom = max(y for _, y in shape)
    edge = Image.new("RGBA", size, (0, 0, 0, 0))
    edge_points = sorted((x, y + 8) for x, y in shape if y >= bottom - 1)
    ImageDraw.Draw(edge).line(edge_points, fill=ACCENT + (255,), width=8)

    frame = Image.new("RGBA", size, (0, 0, 0, 0))
    ImageDraw.Draw(frame).line(shape + shape[:1], fill=PRIMARY + (255,), width=7, joint="curve")

    for layer in (edge, frame):
        cap.alpha_composite(layer.filter(ImageFilter.GaussianBlur(7)))
        cap.alpha_composite(layer)
    return cap


def glyph(image, draw_glyph):
    """Draws the label of a key with `draw_glyph(draw)` in cyan, with a soft glow under it."""
    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
    draw_glyph(ImageDraw.Draw(layer))
    image.alpha_composite(layer.filter(ImageFilter.GaussianBlur(6)))
    image.alpha_composite(layer)
    return image


def lettered_key(label, font_path):
    """A plain key with `label` in Rajdhani, sized so longer labels still fit."""
    width, height = 256, 240
    image = keycap(key_shape(width, height, 14, 30))
    font = ImageFont.truetype(font_path, {1: 140, 2: 112, 3: 104}.get(len(label), 92))

    def draw_label(draw):
        draw.text((width / 2, height / 2 - 6), label, font=font, fill=TEXT + (255,), anchor="mm")

    return glyph(image, draw_label)


def enter_key():
    """The Enter key: an L-shaped cap with the return arrow."""
    width, height, inset = 256, 240, 14
    notch_x, notch_y = 104, 104
    shape = [
        (notch_x, inset),
        (width - inset, inset),
        (width - inset, height - inset - 30),
        (width - inset - 30, height - inset),
        (inset, height - inset),
        (inset, notch_y),
        (notch_x, notch_y),
    ]
    image = keycap(shape)

    def draw_arrow(draw):
        draw.line([(180, 66), (180, 170), (96, 170)], fill=TEXT + (255,), width=16, joint="curve")
        draw.polygon([(62, 170), (104, 140), (104, 200)], fill=TEXT + (255,))

    return glyph(image, draw_arrow)


def navigation_key():
    """The arrow cluster: four small caps, up on top and left, down and right below, each with its arrow."""
    width, height = 256, 240
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    key, gap = 80, 6
    row_y = height - key - 14
    places = {
        "up": ((width - key) // 2, row_y - key - gap),
        "left": ((width - 3 * key - 2 * gap) // 2, row_y),
        "down": ((width - key) // 2, row_y),
        "right": ((width + key) // 2 + gap, row_y),
    }
    arrows = {
        "up": [(0.5, 0.3), (0.72, 0.64), (0.28, 0.64)],
        "down": [(0.5, 0.7), (0.72, 0.36), (0.28, 0.36)],
        "left": [(0.3, 0.5), (0.64, 0.28), (0.64, 0.72)],
        "right": [(0.7, 0.5), (0.36, 0.28), (0.36, 0.72)],
    }
    for direction, (x, y) in places.items():
        small = keycap(key_shape(key, key, 5, 12), (key, key + 8))

        def draw_arrow(draw, points=arrows[direction]):
            draw.polygon([(px * key, py * key) for px, py in points], fill=TEXT + (255,))

        image.alpha_composite(glyph(small, draw_arrow), (x, y))
    return image


KEY_LABELS = {
    "13": "1..3",
    "alt": "Alt",
    "az": "a..z",
    "c": "C",
    "del": "Del",
    "esc": "Esc",
    "ins": "Ins",
    "j": "J",
    "m": "M",
    "p": "P",
}


def bar_plate(width, height, base, edge, slant):
    """
    One half of the bottom bar: a dark plate with a bright edge along the top and, where `slant`
    is set, a cut on the right end that leads into the other half.
    """
    image = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    shape = [(0, 0), (width, 0), (width - slant, height), (0, height)]
    plate = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    plate_draw = ImageDraw.Draw(plate)
    plate_draw.polygon(shape, fill=base + (235,))
    for y in range(0, height, 4):
        plate_draw.line([(0, y), (width, y)], fill=(0, 0, 0, 40))
    mask = Image.new("L", (width, height), 0)
    ImageDraw.Draw(mask).polygon(shape, fill=255)

    line = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    ImageDraw.Draw(line).rectangle([0, 0, width, 5], fill=edge + (255,))
    if slant:
        ImageDraw.Draw(line).line([(width, 0), (width - slant, height)], fill=edge + (255,), width=6)
    glow = line.filter(ImageFilter.GaussianBlur(5))

    image.alpha_composite(plate)
    image.alpha_composite(glow)
    image.alpha_composite(line)
    clipped = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    clipped.paste(image, mask=mask)
    return clipped


def bar_left():
    """
    The left half of the bottom bar, which shows where the player is. The game replaces its hue
    with the accent colour and keeps saturation and brightness, so it is drawn in a dark red with
    a bright red edge.
    """
    return bar_plate(1004, 120, (70, 8, 20), (255, 40, 70), 40)


def bar_right():
    """The right half of the bottom bar behind the key legend: near black with a cyan edge."""
    return bar_plate(2200, 120, SURFACE, PRIMARY, 0)


def save_jpeg(image, path):
    """Writes an RGBA image as a high-quality JPEG."""
    image.convert("RGB").save(path, quality=92, optimize=True)


def main():
    skin = Path(sys.argv[1])
    font = ImageFont.truetype(sys.argv[2], 26)

    save_jpeg(main_background(font), skin / "[bg-main]cyberdeck.jpg")
    save_jpeg(loading_background(font), skin / "[bg-load]cyberdeck.jpg")
    save_jpeg(calm_background(font), skin / "[bg-calm]cyberdeck.jpg")
    song_cover().convert("RGB").save(skin / "[main]songCover.png", optimize=True)
    menu_tile().save(skin / "[main]button.png", optimize=True)
    menu_tile_extension().save(skin / "[helper]buttonFade.png", optimize=True)
    enter_key().save(skin / "[button]enter.png", optimize=True)
    navigation_key().save(skin / "[button]navi.png", optimize=True)
    for name, label in KEY_LABELS.items():
        lettered_key(label, sys.argv[3]).save(skin / f"[button]{name}.png", optimize=True)
    bar_left().save(skin / "[special]bar1.png", optimize=True)
    bar_right().save(skin / "[special]bar2.png", optimize=True)


if __name__ == "__main__":
    main()
