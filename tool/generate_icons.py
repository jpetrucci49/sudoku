"""Draws the app icon and launch images into assets/icon/.

Run from the project root, then regenerate the platform files:

    python3 tool/generate_icons.py
    dart run flutter_launcher_icons
    dart run flutter_native_splash:create

Requires Pillow. Digits use Roboto (Apache 2.0) from the Flutter SDK.
"""

import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUT = Path("assets/icon")
SIZE = 1024
SCALE = 4  # Draw large and downsample for smooth edges.

BACKGROUND_TOP = (74, 91, 196)
BACKGROUND_BOTTOM = (47, 60, 147)
TILE = (255, 255, 255)
GRID = (63, 79, 176)
SELECTED = (221, 225, 255)
GIVEN = (30, 42, 120)
ENTERED = (83, 101, 214)

# (row, col): (digit, color). The center cell is drawn as selected.
DIGITS = {(0, 0): ("5", GIVEN), (1, 1): ("3", ENTERED), (2, 2): ("9", GIVEN)}


def _font(px):
    flutter = Path(shutil.which("flutter")).resolve().parents[1]
    path = flutter / "bin/cache/artifacts/material_fonts/Roboto-Medium.ttf"
    return ImageFont.truetype(str(path), px)


def _gradient(size):
    image = Image.new("RGB", (size, size))
    draw = ImageDraw.Draw(image)
    for y in range(size):
        t = y / (size - 1)
        color = tuple(
            round(a + (b - a) * t) for a, b in zip(BACKGROUND_TOP, BACKGROUND_BOTTOM)
        )
        draw.line([(0, y), (size, y)], fill=color)
    return image


def _draw_tile(image, center, side):
    """Draws the white board tile, a 3x3 box of cells, centered on [center]."""
    draw = ImageDraw.Draw(image)
    left = center[0] - side / 2
    top = center[1] - side / 2
    radius = side * 0.12
    draw.rounded_rectangle(
        [left, top, left + side, top + side], radius=radius, fill=TILE
    )

    pad = side * 0.08
    grid = side - 2 * pad
    cell = grid / 3
    gx, gy = left + pad, top + pad

    draw.rounded_rectangle(
        [gx + cell, gy + cell, gx + 2 * cell, gy + 2 * cell],
        radius=cell * 0.12,
        fill=SELECTED,
    )

    line = max(1, round(side * 0.024))
    for i in (1, 2):
        x = gx + cell * i
        draw.line([(x, gy), (x, gy + grid)], fill=GRID, width=line)
        y = gy + cell * i
        draw.line([(gx, y), (gx + grid, y)], fill=GRID, width=line)

    font = _font(round(cell * 0.68))
    for (row, col), (digit, color) in DIGITS.items():
        cx = gx + cell * (col + 0.5)
        cy = gy + cell * (row + 0.5)
        draw.text((cx, cy), digit, font=font, fill=color, anchor="mm")


def _render(draw_fn, size=SIZE, background=None):
    big = size * SCALE
    image = (
        background(big) if background else Image.new("RGBA", (big, big), (0, 0, 0, 0))
    ).convert("RGBA")
    draw_fn(image, big)
    return image.resize((size, size), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)

    # Full-bleed square; iOS and launchers apply their own corner masks.
    _render(
        lambda img, s: _draw_tile(img, (s / 2, s / 2), s * 0.625),
        background=_gradient,
    ).convert("RGB").save(OUT / "icon.png")

    # Android adaptive foreground. flutter_launcher_icons insets it by 16%, which
    # keeps the tile's corners inside the launcher's circular safe zone.
    _render(lambda img, s: _draw_tile(img, (s / 2, s / 2), s * 0.66)).save(
        OUT / "icon_foreground.png"
    )

    # macOS and Windows show icons unmasked, so draw the rounded shape with a
    # margin, as Apple's icon grid does.
    def desktop(img, s):
        inset = s * 0.1
        mask = Image.new("L", img.size, 0)
        ImageDraw.Draw(mask).rounded_rectangle(
            [inset, inset, s - inset, s - inset], radius=s * 0.18, fill=255
        )
        img.paste(_gradient(s), (0, 0), mask)
        _draw_tile(img, (s / 2, s / 2), s * 0.5)

    _render(desktop).save(OUT / "icon_desktop.png")

    # Launch screen image, centered on the background color.
    _render(lambda img, s: _draw_tile(img, (s / 2, s / 2), s), size=768).save(
        OUT / "splash.png"
    )

    # Android 12+ crops the launch icon to a circle two-thirds of its width.
    _render(lambda img, s: _draw_tile(img, (s / 2, s / 2), s * 0.44), size=1152).save(
        OUT / "splash_android12.png"
    )


if __name__ == "__main__":
    main()
