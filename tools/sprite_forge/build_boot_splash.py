#!/usr/bin/env python3
"""
Builds the KocValley pixel-art boot / loading screen (godot/assets/sprites/boot_splash.png).

Follows art_style.md strictly:
- 640x360 art pixels (exact 1:2 scale of 1280x720 viewport, nearest-neighbor)
- Uses the exact KocValley PixelFont bitmap glyphs (full Turkish support: Ç, İ, Ş, Ü, Ö, Ğ)
- Warm sunset-to-dusk valley panorama framed in wood-and-brass (#23150e outlines),
  horizon-scale Koç Oto Tamir workshop & night-race arch, foreground asphalt road with
  Doğan SLX + 90s Tuner Skyline sprites, tight chassis cyan underglow, and centered emblem.
- Zero Godot Engine branding or text.
"""

from __future__ import annotations

import math
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SPRITES = ROOT / "godot" / "assets" / "sprites"
OUT_PATH = SPRITES / "boot_splash.png"

W, H = 640, 360

# KocValley art_style.md palette
BG_DARK = (22, 15, 11, 255)          # #160f0b
OUT = (35, 21, 14, 255)              # #23150e
WOOD_DK = (74, 43, 26, 255)          # #4a2b1a
WOOD_MD = (122, 74, 43, 255)         # #7a4a2b
WOOD_LT = (165, 106, 60, 255)        # #a56a3c
BRASS_DK = (158, 108, 34, 255)
BRASS = (242, 184, 58, 255)          # #f2b83a
BRASS_HI = (255, 240, 207, 255)      # #fff0cf
CREAM = (255, 243, 214, 255)         # #fff3d6

SKY_BANDS = [
    (22, 20, 44, 255),     # deep night indigo
    (36, 28, 62, 255),     # twilight violet
    (60, 36, 68, 255),     # dusk plum
    (102, 48, 64, 255),    # sunset berry
    (152, 68, 56, 255),    # terracotta
    (198, 104, 54, 255),   # warm amber
    (234, 156, 66, 255),   # golden glow
    (248, 206, 118, 255),  # bright horizon
]

ASPHALT_DK = (38, 38, 47, 255)       # #26262f
ASPHALT_MD = (58, 58, 70, 255)       # #3a3a46
ASPHALT_LT = (72, 70, 77, 255)       # #48464d
CURB_LT = (172, 162, 144, 255)       # #aca290
CURB_DK = (122, 113, 98, 255)
YELLOW_LINE = (245, 209, 56, 255)    # #f5d138
CYAN = (54, 224, 238, 255)           # #36e0ee
NITRO = (125, 249, 255, 255)         # #7df9ff
LAMP_GLOW = (255, 217, 138, 255)     # #ffd98a
CHECK_DK = (23, 24, 29, 255)         # #17181d
CHECK_LT = (244, 240, 230, 255)      # #f4f0e6

BAYER2 = ((0, 2), (3, 1))

# Exact KocValley PixelFont bitmaps (7px tall uppercase + Turkish diacritics)
GLYPHS: dict[str, list[str]] = {
    "A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
    "B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
    "C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
    "D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
    "E": ["1111", "1000", "1000", "1110", "1000", "1000", "1111"],
    "F": ["1111", "1000", "1000", "1110", "1000", "1000", "1000"],
    "G": ["01110", "10001", "10000", "10111", "10001", "10001", "01110"],
    "H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
    "I": ["111", "010", "010", "010", "010", "010", "111"],
    "K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
    "L": ["1000", "1000", "1000", "1000", "1000", "1000", "1111"],
    "M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
    "N": ["10001", "11001", "11001", "10101", "10011", "10011", "10001"],
    "O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
    "P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
    "R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
    "S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
    "T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
    "U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
    "V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
    "W": ["10001", "10001", "10001", "10101", "10101", "11011", "10001"],
    "X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
    "Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
    "Z": ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
    " ": ["000", "000", "000", "000", "000", "000", "000"],
    ".": ["0", "0", "0", "0", "0", "0", "1"],
    "•": ["00", "00", "11", "11", "00", "00", "00"],
}

# Diacritic rules: base_char, top_rows (placed 2px above), bottom_rows (placed 1px below)
DIACRITICS: dict[str, tuple[str, list[str] | None, list[str] | None]] = {
    "Ç": ("C", None, ["00100", "01100"]),
    "Ş": ("S", None, ["00100", "01100"]),
    "İ": ("I", ["010"], None),
    "Ü": ("U", ["01010"], None),
    "Ö": ("O", ["01010"], None),
    "Ğ": ("G", ["01110"], None),
}


def blend_px(dst: tuple[int, int, int, int], src: tuple[int, int, int, int], a: float) -> tuple[int, int, int, int]:
    return (
        int(dst[0] * (1.0 - a) + src[0] * a),
        int(dst[1] * (1.0 - a) + src[1] * a),
        int(dst[2] * (1.0 - a) + src[2] * a),
        255,
    )


def glyph_bitmap(ch: str) -> tuple[list[tuple[int, int]], int]:
    """Returns list of (gx, gy) set pixels (base y in 0..6) and glyph advance width."""
    top = None
    bot = None
    base_ch = ch
    if ch in DIACRITICS:
        base_ch, top, bot = DIACRITICS[ch]
    rows = GLYPHS.get(base_ch, GLYPHS[" "])
    gw = len(rows[0])
    pts: list[tuple[int, int]] = []
    for y, row in enumerate(rows):
        for x, bit in enumerate(row):
            if bit == "1":
                pts.append((x, y))
    if top:
        for i, row in enumerate(top):
            ty = -len(top) - 1 + i
            for x, bit in enumerate(row):
                if bit == "1":
                    pts.append((x, ty))
    if bot:
        for i, row in enumerate(bot):
            by = 7 + i
            for x, bit in enumerate(row):
                if bit == "1":
                    pts.append((x, by))
    return pts, gw


def draw_bitmap_text(
    img: Image.Image,
    cx: int,
    cy: int,
    text: str,
    scale: int,
    fill: tuple[int, int, int, int],
    hi_fill: tuple[int, int, int, int] | None = None,
    outline: tuple[int, int, int, int] = OUT,
    tracking: int = 1,
    bold: bool = False,
) -> None:
    glyphs = [glyph_bitmap(ch) for ch in text]
    extra = 1 if bold else 0
    total_w = sum((gw + extra) for _, gw in glyphs) + tracking * max(0, len(glyphs) - 1)
    start_x = cx - (total_w * scale) // 2
    start_y = cy - (7 * scale) // 2

    # Collect scaled pixel rects
    fg_cells: set[tuple[int, int]] = set()
    hi_cells: set[tuple[int, int]] = set()
    cursor_x = 0
    for pts, gw in glyphs:
        for gx, gy in pts:
            for bx in range(1 + extra):
                px_x = start_x + (cursor_x + gx + bx) * scale
                px_y = start_y + gy * scale
                for sy in range(scale):
                    for sx in range(scale):
                        fg_cells.add((px_x + sx, px_y + sy))
                        if hi_fill is not None and gy <= 1 and sy == 0:
                            hi_cells.add((px_x + sx, px_y + sy))
        cursor_x += gw + extra + tracking

    px = img.load()
    # Crisp 1px outline + bottom drop shadow
    out_offsets = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1), (0, 2)]
    if scale >= 3:
        out_offsets += [(-2, 0), (2, 0), (0, -2), (0, 3), (-1, 2), (1, 2)]
    for x, y in fg_cells:
        for dx, dy in out_offsets:
            tx, ty = x + dx, y + dy
            if 0 <= tx < W and 0 <= ty < H and (tx, ty) not in fg_cells:
                px[tx, ty] = outline
    for x, y in fg_cells:
        if 0 <= x < W and 0 <= y < H:
            px[x, y] = hi_fill if (x, y) in hi_cells and hi_fill is not None else fill


def draw_dither_sky(img: Image.Image, x0: int, y0: int, x1: int, y1: int) -> None:
    px = img.load()
    h = max(1, y1 - y0)
    n = len(SKY_BANDS)
    for y in range(y0, y1):
        t = (y - y0) / float(h)
        pos = t * (n - 1)
        idx = min(n - 2, int(pos))
        frac = pos - idx
        c0 = SKY_BANDS[idx]
        c1 = SKY_BANDS[idx + 1]
        for x in range(x0, x1):
            if frac > 0.70:
                thresh = (BAYER2[y & 1][x & 1] + 0.5) / 4.0
                norm = (frac - 0.70) / 0.30
                px[x, y] = c1 if norm > thresh else c0
            else:
                px[x, y] = c0

    # Low glowing pixel sun behind the valley hills
    sun_cx, sun_cy = (x0 + x1) // 2, y1 - 2
    for y in range(max(y0, sun_cy - 44), min(y1, sun_cy + 12)):
        for x in range(max(x0, sun_cx - 48), min(x1, sun_cx + 48)):
            d = math.hypot(x - sun_cx, y - sun_cy)
            if d < 20:
                px[x, y] = (255, 242, 202, 255)
            elif d < 30 and ((x + y) & 1) == 0:
                px[x, y] = blend_px(px[x, y], (255, 224, 146, 255), 0.50)
            elif d < 42 and (x & 1) == 0 and (y & 1) == 0:
                px[x, y] = blend_px(px[x, y], (255, 196, 108, 255), 0.32)

    # Pixel stars in upper twilight sky
    stars = [
        (46, 30), (74, 48), (104, 28), (138, 42), (170, 26), (198, 52), (222, 34),
        (418, 34), (446, 52), (474, 28), (508, 44), (542, 30), (576, 46), (598, 32),
        (88, 68), (156, 66), (486, 64), (558, 70), (62, 86), (586, 84),
    ]
    for i, (sx, sy) in enumerate(stars):
        if x0 + 2 <= sx < x1 - 2 and y0 + 2 <= sy < y1 - 2:
            col = CREAM if i % 3 == 0 else (206, 210, 234, 255)
            px[sx, sy] = col
            if i % 5 == 0:
                for ox, oy in [(-1, 0), (1, 0), (0, -1), (0, 1)]:
                    px[sx + ox, sy + oy] = blend_px(px[sx + ox, sy + oy], col, 0.45)


def draw_mountains_and_trees(draw: ImageDraw.ImageDraw, x0: int, x1: int, horizon_y: int) -> None:
    # Far misty violet mountains
    far_pts = [(x0, horizon_y + 18)]
    for x in range(x0, x1 + 1, 6):
        dx = (x - x0) / float(x1 - x0)
        h1 = math.sin(dx * math.pi * 2.1 + 0.3) * 22.0 + math.sin(dx * math.pi * 5.2) * 8.0
        center_dip = math.exp(-((dx - 0.5) * 4.0) ** 2) * 22.0
        y = int(horizon_y - 28 - h1 + center_dip)
        far_pts.append((x, y))
    far_pts.append((x1, horizon_y + 18))
    draw.polygon(far_pts, fill=(58, 38, 62, 255))

    # Mid warm valley hills
    mid_pts = [(x0, horizon_y + 22)]
    for x in range(x0, x1 + 1, 6):
        dx = (x - x0) / float(x1 - x0)
        h2 = math.sin(dx * math.pi * 3.0 + 1.9) * 11.0 + math.cos(dx * math.pi * 6.5) * 4.5
        center_dip = math.exp(-((dx - 0.5) * 3.6) ** 2) * 15.0
        y = int(horizon_y - 12 - h2 + center_dip)
        mid_pts.append((x, y))
    mid_pts.append((x1, horizon_y + 22))
    draw.polygon(mid_pts, fill=(42, 29, 40, 255))

    # Valley pine & cypress silhouettes along the hills
    for tx in range(x0 + 16, x1 - 16, 14):
        dx = (tx - x0) / float(x1 - x0)
        if 0.38 < dx < 0.62:
            continue
        base_y = horizon_y + 6
        th = 12 + (tx * 7) % 11
        draw.polygon([(tx, base_y - th), (tx - 5, base_y), (tx + 5, base_y)], fill=(28, 22, 28, 255))
        draw.rectangle([tx - 1, base_y, tx + 1, base_y + 4], fill=OUT)


def draw_dither_glow(img: Image.Image, cx: int, cy: int, rx: int, ry: int, col: tuple[int, int, int, int], strength: float) -> None:
    """Soft pixel-dithered glow (no harsh oval edge)."""
    px = img.load()
    for y in range(max(0, cy - ry), min(H, cy + ry + 1)):
        for x in range(max(0, cx - rx), min(W, cx + rx + 1)):
            nx = (x - cx) / float(max(1, rx))
            ny = (y - cy) / float(max(1, ry))
            d2 = nx * nx + ny * ny
            if d2 >= 1.0:
                continue
            fall = (1.0 - d2) ** 1.6 * strength
            if fall < 0.04:
                continue
            bayer = (BAYER2[y & 1][x & 1] + 0.5) / 4.0
            if fall > bayer * 0.38:
                px[x, y] = blend_px(px[x, y], col, min(0.68, fall))


def draw_headlight_beam(img: Image.Image, x0: int, y0: int, length: int, spread: int, direction: int, col: tuple[int, int, int, int]) -> None:
    """Crisp dithered triangular headlight beam on asphalt."""
    px = img.load()
    for step in range(1, length + 1):
        t = step / float(length)
        x = x0 + direction * step
        if x < 28 or x >= W - 28:
            continue
        half_h = max(2, int(2 + t * spread))
        for dy in range(-half_h, half_h + 1):
            y = y0 + dy
            if y < 0 or y >= H:
                continue
            vf = 1.0 - abs(dy) / float(half_h + 1)
            fall = (1.0 - t) ** 1.3 * vf * 0.44
            if fall > (BAYER2[y & 1][x & 1] + 0.5) * 0.08:
                px[x, y] = blend_px(px[x, y], col, fall)


def draw_mini_workshop(img: Image.Image, draw: ImageDraw.ImageDraw, x: int, ground_y: int) -> None:
    """Horizon-scale Koç Oto Tamir pixel-art workshop (fits cleanly under the skyline)."""
    bw, bh = 114, 52
    y0 = ground_y - bh
    # Corrugated blue pitched roof
    roof_pts = [(x - 4, y0 + 14), (x + 12, y0), (x + bw - 12, y0), (x + bw + 4, y0 + 14)]
    draw.polygon(roof_pts, fill=(52, 86, 128, 255), outline=OUT)
    for rx in range(x + 6, x + bw - 4, 8):
        draw.line([(rx, y0 + 2), (rx, y0 + 13)], fill=(38, 62, 98, 255))
        draw.line([(rx + 1, y0 + 2), (rx + 1, y0 + 13)], fill=(78, 120, 168, 255))
    # Brick body
    draw.rectangle([x, y0 + 14, x + bw, ground_y], fill=(168, 134, 98, 255), outline=OUT)
    draw.rectangle([x + 1, ground_y - 6, x + bw - 1, ground_y - 1], fill=(116, 102, 90, 255))
    # Subtle brick dashes
    for by in range(y0 + 18, ground_y - 8, 5):
        for bx in range(x + 4 + ((by // 5) % 2) * 5, x + bw - 6, 11):
            draw.line([(bx, by), (bx + 4, by)], fill=(138, 104, 74, 255))
    # Warm glowing shop window (left)
    wx0, wy0, wx1, wy1 = x + 10, y0 + 24, x + 32, y0 + 40
    draw.rectangle([wx0, wy0, wx1, wy1], fill=(255, 224, 134, 255), outline=OUT)
    draw.rectangle([wx0 + 2, wy0 + 2, wx1 - 2, wy0 + 6], fill=CREAM)
    draw.line([(wx0 + 11, wy0), (wx0 + 11, wy1)], fill=OUT)
    draw.line([(wx0, wy0 + 8), (wx1, wy0 + 8)], fill=OUT)
    draw_dither_glow(img, (wx0 + wx1) // 2, (wy0 + wy1) // 2, 22, 16, LAMP_GLOW, 0.34)
    # Half-open roller garage door with warm interior glow
    gx0, gy0, gx1, gy1 = x + 44, y0 + 20, x + 98, ground_y - 1
    draw.rectangle([gx0, gy0, gx1, gy1], fill=(42, 34, 34, 255), outline=OUT)
    draw.rectangle([gx0 + 2, gy0 + 2, gx1 - 2, gy0 + 14], fill=(120, 126, 138, 255))
    for sy in range(gy0 + 4, gy0 + 14, 3):
        draw.line([(gx0 + 2, sy), (gx1 - 2, sy)], fill=(78, 84, 94, 255))
    # Warm toolbench inside open bay
    draw.rectangle([gx0 + 6, gy1 - 10, gx1 - 6, gy1 - 1], fill=(122, 74, 43, 255))
    draw.rectangle([gx0 + 10, gy1 - 14, gx0 + 22, gy1 - 1], fill=(184, 52, 42, 255), outline=OUT)
    draw_dither_glow(img, (gx0 + gx1) // 2, gy1 - 6, 26, 14, LAMP_GLOW, 0.30)
    # Tiny shop signboard
    draw.rectangle([x + 36, y0 + 11, x + 104, y0 + 19], fill=WOOD_DK, outline=OUT)
    draw.rectangle([x + 38, y0 + 13, x + 102, y0 + 17], fill=BRASS)
    # Chimney + pixel smoke
    draw.rectangle([x + 18, y0 - 8, x + 25, y0 + 4], fill=(92, 78, 72, 255), outline=OUT)
    for sx, sy, sr in [(x + 24, y0 - 12, 2), (x + 28, y0 - 17, 3), (x + 34, y0 - 22, 2)]:
        draw.rectangle([sx - sr, sy - sr, sx + sr, sy + sr], fill=(168, 152, 162, 180))
    # Stacked tires next to shop
    for ty in range(3):
        draw.rectangle([x + bw + 2, ground_y - 4 - ty * 4, x + bw + 12, ground_y - 1 - ty * 4], fill=(38, 38, 44, 255), outline=OUT)


def draw_mini_race_arch(img: Image.Image, draw: ImageDraw.ImageDraw, x: int, ground_y: int) -> None:
    """Horizon-scale night-race / tuner garage silhouette on the right flank."""
    bw, bh = 104, 46
    y0 = ground_y - bh
    # Dark steel tuner garage with neon cyan fascia
    draw.rectangle([x, y0 + 10, x + bw, ground_y], fill=(66, 64, 78, 255), outline=OUT)
    draw.rectangle([x - 3, y0 + 2, x + bw + 3, y0 + 11], fill=(44, 42, 54, 255), outline=OUT)
    # Neon cyan trim stripe
    draw.rectangle([x + 2, y0 + 6, x + bw - 2, y0 + 8], fill=CYAN)
    draw_dither_glow(img, x + bw // 2, y0 + 7, 52, 12, CYAN, 0.34)
    # Glowing bay door & neon window
    draw.rectangle([x + 10, y0 + 18, x + 58, ground_y - 1], fill=(32, 30, 44, 255), outline=OUT)
    draw.rectangle([x + 12, y0 + 20, x + 56, y0 + 30], fill=(82, 84, 98, 255))
    draw.rectangle([x + 68, y0 + 20, x + 94, y0 + 34], fill=(46, 178, 196, 255), outline=OUT)
    draw.rectangle([x + 70, y0 + 22, x + 92, y0 + 26], fill=NITRO)
    draw_dither_glow(img, x + 81, y0 + 27, 22, 16, CYAN, 0.30)
    # Checkered pennant flags on roof
    for fx in [x + 12, x + bw - 14]:
        draw.line([(fx, y0 - 12), (fx, y0 + 2)], fill=(140, 146, 158, 255))
        draw.rectangle([fx + 1, y0 - 12, fx + 9, y0 - 6], fill=CHECK_LT, outline=OUT)
        draw.rectangle([fx + 1, y0 - 12, fx + 5, y0 - 9], fill=CHECK_DK)
        draw.rectangle([fx + 5, y0 - 9, fx + 9, y0 - 6], fill=CHECK_DK)


def draw_streetlamp(img: Image.Image, draw: ImageDraw.ImageDraw, lx: int, base_y: int) -> None:
    top_y = base_y - 36
    draw.rectangle([lx - 1, top_y, lx + 1, base_y], fill=(56, 54, 64, 255), outline=OUT)
    draw.rectangle([lx - 2, base_y - 3, lx + 2, base_y], fill=(78, 76, 88, 255), outline=OUT)
    draw.rectangle([lx - 4, top_y - 4, lx + 4, top_y], fill=(42, 40, 48, 255), outline=OUT)
    draw.rectangle([lx - 2, top_y - 2, lx + 2, top_y - 1], fill=LAMP_GLOW)
    draw_dither_glow(img, lx, top_y - 1, 20, 14, LAMP_GLOW, 0.36)


def draw_wood_frame(draw: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, y1: int) -> None:
    draw.rectangle([x0, y0, x1, y1], outline=OUT, width=2)
    draw.rectangle([x0 + 2, y0 + 2, x1 - 2, y1 - 2], outline=WOOD_DK, width=4)
    draw.rectangle([x0 + 3, y0 + 3, x1 - 3, y1 - 3], outline=WOOD_MD, width=2)
    draw.line([(x0 + 3, y0 + 3), (x1 - 4, y0 + 3)], fill=WOOD_LT, width=1)
    draw.line([(x0 + 3, y0 + 3), (x0 + 3, y1 - 4)], fill=WOOD_LT, width=1)
    draw.line([(x0 + 3, y1 - 3), (x1 - 3, y1 - 3)], fill=OUT, width=1)
    draw.line([(x1 - 3, y0 + 3), (x1 - 3, y1 - 3)], fill=OUT, width=1)
    draw.rectangle([x0 + 6, y0 + 6, x1 - 6, y1 - 6], outline=OUT, width=1)

    for cx, cy, sx, sy in [
        (x0 + 2, y0 + 2, 1, 1),
        (x1 - 2, y0 + 2, -1, 1),
        (x0 + 2, y1 - 2, 1, -1),
        (x1 - 2, y1 - 2, -1, -1),
    ]:
        draw.rectangle([min(cx, cx + sx * 12), min(cy, cy + sy * 4), max(cx, cx + sx * 12), max(cy, cy + sy * 4)], fill=BRASS_DK, outline=OUT)
        draw.rectangle([min(cx, cx + sx * 4), min(cy, cy + sy * 12), max(cx, cx + sx * 4), max(cy, cy + sy * 12)], fill=BRASS_DK, outline=OUT)
        rx, ry = cx + sx * 3, cy + sy * 3
        draw.rectangle([rx - 1, ry - 1, rx + 1, ry + 1], fill=BRASS)
        draw.point((rx - 1, ry - 1), fill=BRASS_HI)


def draw_checkered_strip(draw: ImageDraw.ImageDraw, x0: int, y0: int, x1: int, cell: int = 4) -> None:
    cols = (x1 - x0 + cell - 1) // cell
    for r in range(2):
        for c in range(cols):
            col = CHECK_LT if (r + c) % 2 == 0 else CHECK_DK
            px0 = x0 + c * cell
            py0 = y0 + r * cell
            px1 = min(x1 - 1, px0 + cell - 1)
            draw.rectangle([px0, py0, px1, py0 + cell - 1], fill=col)


def load_car_clean(path: Path, flip_x: bool = False, scale: int = 2) -> Image.Image:
    im = Image.open(path).convert("RGBA")
    if flip_x:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    if scale != 1:
        im = im.resize((im.width * scale, im.height * scale), Image.Resampling.NEAREST)
    return im


def build() -> None:
    img = Image.new("RGBA", (W, H), BG_DARK)
    draw = ImageDraw.Draw(img)

    dx0, dy0, dx1, dy1 = 22, 12, W - 22, 304
    horizon_y = 198
    road_y = 224

    # 1. Sunset-to-dusk valley sky & mountains
    draw_dither_sky(img, dx0 + 6, dy0 + 6, dx1 - 6, horizon_y + 12)
    draw_mountains_and_trees(draw, dx0 + 6, dx1 - 6, horizon_y)

    # 2. Sidewalk & horizon-scale flanking buildings (open center sky!)
    draw.rectangle([dx0 + 6, horizon_y + 6, dx1 - 6, road_y], fill=(74, 66, 60, 255))
    draw.rectangle([dx0 + 6, road_y - 9, dx1 - 6, road_y], fill=CURB_LT)
    draw.line([(dx0 + 6, road_y - 9), (dx1 - 6, road_y - 9)], fill=CREAM)
    draw.line([(dx0 + 6, road_y - 2), (dx1 - 6, road_y - 2)], fill=CURB_DK)
    draw.line([(dx0 + 6, road_y - 1), (dx1 - 6, road_y - 1)], fill=OUT)

    draw_mini_workshop(img, draw, dx0 + 24, road_y - 8)
    draw_mini_race_arch(img, draw, dx1 - 128, road_y - 8)
    draw_streetlamp(img, draw, dx0 + 184, road_y - 6)
    draw_streetlamp(img, draw, dx1 - 184, road_y - 6)

    # 3. Foreground asphalt road
    draw.rectangle([dx0 + 6, road_y, dx1 - 6, dy1 - 16], fill=ASPHALT_MD)
    draw.rectangle([dx0 + 6, road_y + 34, dx1 - 6, dy1 - 16], fill=ASPHALT_DK)
    px = img.load()
    for y in range(road_y + 4, dy1 - 18, 4):
        for x in range(dx0 + 12, dx1 - 12, 11):
            if ((x * 13 + y * 7) % 19) == 0:
                px[x, y] = ASPHALT_LT
                if x + 1 < dx1 - 6:
                    px[x + 1, y] = ASPHALT_DK
    dash_y = road_y + 28
    for lx in range(dx0 + 18, dx1 - 24, 34):
        draw.rectangle([lx, dash_y, lx + 18, dash_y + 3], fill=YELLOW_LINE, outline=OUT)

    # 4. Authentic KocValley pixel cars (tires cleanly above the checkered border!)
    dogan_path = SPRITES / "vs_dogan_mint.png"
    sky_path = SPRITES / "vs_tuner_skyline.png"

    if dogan_path.exists():
        dogan = load_car_clean(dogan_path, flip_x=False, scale=2)
        cx, cy = dx0 + 52, road_y - 14
        draw.rectangle([cx + 12, cy + dogan.height - 8, cx + dogan.width - 12, cy + dogan.height - 2], fill=(22, 20, 26, 255))
        draw_headlight_beam(img, cx + dogan.width - 4, cy + dogan.height - 22, 74, 15, 1, LAMP_GLOW)
        img.alpha_composite(dogan, (cx, cy))

    if sky_path.exists():
        sky = load_car_clean(sky_path, flip_x=True, scale=2)
        cx, cy = dx1 - 52 - sky.width, road_y - 10
        draw.rectangle([cx + 14, cy + sky.height - 8, cx + sky.width - 14, cy + sky.height - 2], fill=(20, 18, 26, 255))
        draw_dither_glow(img, cx + sky.width // 2, cy + sky.height - 4, 48, 8, CYAN, 0.56)
        draw.rectangle([cx + 36, cy + sky.height - 7, cx + sky.width - 36, cy + sky.height - 4], fill=CYAN)
        draw.line([(cx + 40, cy + sky.height - 6), (cx + sky.width - 40, cy + sky.height - 6)], fill=NITRO)
        draw_headlight_beam(img, cx + 4, cy + sky.height - 20, 72, 15, -1, (190, 242, 255, 255))
        img.alpha_composite(sky, (cx, cy))

    # 5. Centerpiece KocValley Emblem + Crisp PixelFont Title & Ribbon
    logo_path = SPRITES / "logo_kocvalley.png"
    if logo_path.exists():
        logo = Image.open(logo_path).convert("RGBA").resize((84, 84), Image.Resampling.NEAREST)
        lx = (W - logo.width) // 2
        ly = dy0 + 14
        draw_dither_glow(img, W // 2, ly + logo.height // 2, 58, 48, BRASS, 0.24)
        img.alpha_composite(logo, (lx, ly))

    # KOÇVADİSİ title strictly below the logo (zero overlap!)
    draw_bitmap_text(img, W // 2, 128, "KOÇVADİSİ", scale=3, fill=BRASS, hi_fill=BRASS_HI, outline=OUT, tracking=2, bold=True)

    # Wood & brass subtitle ribbon
    ry0, ry1 = 152, 174
    rx0, rx1 = W // 2 - 146, W // 2 + 146
    draw.rectangle([rx0, ry0, rx1, ry1], fill=WOOD_DK, outline=OUT, width=2)
    draw.rectangle([rx0 + 2, ry0 + 2, rx1 - 2, ry1 - 2], outline=BRASS_DK, width=1)
    draw.line([(rx0 + 3, ry0 + 2), (rx1 - 3, ry0 + 2)], fill=BRASS)
    draw_bitmap_text(img, W // 2, (ry0 + ry1) // 2 + 1, "SANAYİ  •  MODİFİYE  •  YARIŞ", scale=1, fill=CREAM, outline=OUT, tracking=1, bold=False)

    # Checkered trim at bottom inside edge of diorama
    draw_checkered_strip(draw, dx0 + 7, dy1 - 15, dx1 - 7, cell=4)
    draw.line([(dx0 + 7, dy1 - 16), (dx1 - 7, dy1 - 16)], fill=OUT)

    # 6. Wood-and-brass diorama frame
    draw_wood_frame(draw, dx0, dy0, dx1, dy1)

    # 7. Bottom Wood-and-Brass Loading Tray (native splash; cleanly overlaid by live bar on Web)
    by0, by1 = 313, 349
    bx0, bx1 = W // 2 - 166, W // 2 + 166
    draw.rectangle([bx0, by0, bx1, by1], fill=WOOD_DK, outline=OUT, width=2)
    draw.rectangle([bx0 + 2, by0 + 2, bx1 - 2, by1 - 2], outline=WOOD_MD, width=1)
    draw.line([(bx0 + 3, by0 + 2), (bx1 - 3, by0 + 2)], fill=WOOD_LT)
    for rvx, rvy in [(bx0 + 6, by0 + 6), (bx1 - 6, by0 + 6), (bx0 + 6, by1 - 6), (bx1 - 6, by1 - 6)]:
        draw.rectangle([rvx - 1, rvy - 1, rvx + 1, rvy + 1], fill=BRASS)

    draw_bitmap_text(img, W // 2, by0 + 11, "MOTOR ISINIYOR • YÜKLENİYOR...", scale=1, fill=CREAM, outline=OUT, tracking=1, bold=False)

    gx0, gy0, gx1, gy1 = bx0 + 20, by0 + 21, bx1 - 20, by1 - 7
    draw.rectangle([gx0, gy0, gx1, gy1], fill=OUT)
    draw.rectangle([gx0 + 1, gy0 + 1, gx1 - 1, gy1 - 1], fill=(28, 19, 15, 255))
    seg_w = 10
    for i in range(22):
        sx = gx0 + 3 + i * (seg_w + 3)
        if sx + seg_w > gx1 - 3:
            break
        col = BRASS if i < 13 else (CYAN if i < 17 else (56, 40, 32, 255))
        draw.rectangle([sx, gy0 + 2, sx + seg_w - 1, gy1 - 2], fill=col)
        if i < 17:
            draw.line([(sx, gy0 + 2), (sx + seg_w - 1, gy0 + 2)], fill=BRASS_HI if i < 13 else NITRO)

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT_PATH, optimize=True)
    print(f"Wrote {OUT_PATH} ({img.width}x{img.height}, {OUT_PATH.stat().st_size} bytes)")


if __name__ == "__main__":
    build()
