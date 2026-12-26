#!/usr/bin/env python3
"""
KocValley - Stardew Valley Grade 16-bit Pixel Art Asset Generator
Generates crisp, hue-shifted, textured pixel-art PNG assets for:
- 8 Cozy Village & Industrial Buildings
- 7 Detailed Top-Down Vehicles (Scooter, 3-stage Tofaş Doğan SLX, Sedan, SUV, Sport GT)
- 4 Seasonal Layered Trees + Stone Fountain + Street Food Cart
- 8 Expressive 48x48 Stardew-style NPC Portraits
- Interior Props (Hydraulic Lift, Red Tool Cabinet, PC Desk, Luxury Desk, Bed, Stove, Fridge)
- Full 384x240 Illustrated KoçVadisi Pixel Art World Map
"""

import math
import os
import random
from PIL import Image, ImageDraw

OUT_DIR = "/DATA/AppData/kocvalley/public/assets"
PREVIEW_DIR = "/DATA/AppData/kocvalley/assets_preview"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

OUTLINE = (43, 25, 18, 255)      # Warm Stardew dark brown outline
OUTLINE_SOFT = (74, 46, 33, 255) # Sunlit selective outline
SHADOW_COL = (24, 18, 32, 90)    # Cool purple-tinted soft ground shadow


def clamp(v):
    return max(0, min(255, int(round(v))))


def hex_rgba(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def hue_shift(rgba, lum_delta):
    """Authentic pixel-art hue shifting: highlights go warm yellow, shadows go cool plum/indigo."""
    r, g, b, a = rgba
    if lum_delta > 0:
        nr = clamp(r + lum_delta * 1.08)
        ng = clamp(g + lum_delta * 1.02)
        nb = clamp(b + lum_delta * 0.72)
    else:
        nr = clamp(r + lum_delta * 1.12)
        ng = clamp(g + lum_delta * 0.98)
        nb = clamp(b + lum_delta * 0.72)
    return (nr, ng, nb, a)


def blend(c1, c2, t):
    return (
        clamp(c1[0] * (1 - t) + c2[0] * t),
        clamp(c1[1] * (1 - t) + c2[1] * t),
        clamp(c1[2] * (1 - t) + c2[2] * t),
        clamp(c1[3] * (1 - t) + c2[3] * t),
    )


def add_pixel_outline(img, outline_col=OUTLINE, top_col=OUTLINE_SOFT):
    """Adds a crisp 1px selective pixel-art outline around non-transparent pixels."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] >= 128:
                continue
            has_n = y > 0 and src[x, y - 1][3] >= 128
            has_s = y < h - 1 and src[x, y + 1][3] >= 128
            has_w = x > 0 and src[x - 1, y][3] >= 128
            has_e = x < w - 1 and src[x + 1, y][3] >= 128
            if has_n or has_s or has_w or has_e:
                # Top-left exterior edge uses softer selective outline
                dst[x, y] = top_col if (has_s and not has_n) else outline_col
    return out


def draw_dither_rect(px, x0, y0, w, h, c1, c2, vertical=True):
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            t = (y - y0) / max(1, h - 1) if vertical else (x - x0) / max(1, w - 1)
            # 2x2 Bayer threshold
            bayer = ((x & 1) * 2 + (y & 1) * 3) % 4 / 4.0
            col = c2 if t > bayer else c1
            px[x, y] = col


def draw_pixel_circle(img, cx, cy, r, col):
    px = img.load()
    w, h = img.size
    r2 = r * r
    for y in range(max(0, int(cy - r - 1)), min(h, int(cy + r + 2))):
        for x in range(max(0, int(cx - r - 1)), min(w, int(cx + r + 2))):
            if (x - cx) ** 2 + (y - cy) ** 2 <= r2:
                px[x, y] = col


def draw_pixel_ellipse(img, cx, cy, rx, ry, col):
    px = img.load()
    w, h = img.size
    for y in range(max(0, int(cy - ry - 1)), min(h, int(cy + ry + 2))):
        for x in range(max(0, int(cx - rx - 1)), min(w, int(cx + rx + 2))):
            if ((x - cx) / max(0.5, rx)) ** 2 + ((y - cy) / max(0.5, ry)) ** 2 <= 1.0:
                px[x, y] = col


# =============================================================================
# 1. LUSH LAYERED STARDEW TREES (48x64)
# =============================================================================
def generate_trees():
    palettes = {
        "spring": {
            "deep": hex_rgba("#245230"),
            "dark": hex_rgba("#327337"),
            "mid": hex_rgba("#4fa141"),
            "hi": hex_rgba("#82cc52"),
            "accent": hex_rgba("#ffb7d5"),
            "accent_hi": hex_rgba("#ffe0ee"),
            "pine": False,
        },
        "summer": {
            "deep": hex_rgba("#1b472d"),
            "dark": hex_rgba("#296b34"),
            "mid": hex_rgba("#44963b"),
            "hi": hex_rgba("#7ec94b"),
            "accent": hex_rgba("#a8e05c"),
            "accent_hi": hex_rgba("#d8f582"),
            "pine": False,
        },
        "autumn": {
            "deep": hex_rgba("#632022"),
            "dark": hex_rgba("#9c3523"),
            "mid": hex_rgba("#d66424"),
            "hi": hex_rgba("#f0a22e"),
            "accent": hex_rgba("#ffd257"),
            "accent_hi": hex_rgba("#fff099"),
            "pine": False,
        },
        "winter": {
            "deep": hex_rgba("#1e3d47"),
            "dark": hex_rgba("#2d5a63"),
            "mid": hex_rgba("#467c85"),
            "hi": hex_rgba("#cde6f2"),
            "accent": hex_rgba("#eaf6fc"),
            "accent_hi": hex_rgba("#ffffff"),
            "pine": True,
        },
    }

    for season, pal in palettes.items():
        rng = random.Random(hash(season) & 0xFFFF)
        img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)

        # Ground shadow
        draw_pixel_ellipse(img, 24, 57, 15, 5, SHADOW_COL)

        # Textured bark trunk with flared roots
        bark_dark = hex_rgba("#4a291a")
        bark_mid = hex_rgba("#6e3f27")
        bark_hi = hex_rgba("#945c38")
        bark_deep = hex_rgba("#301a11")

        # Trunk silhouette
        for y in range(34, 57):
            half_w = 4 + (1 if y > 49 else 0) + (2 if y > 53 else 0)
            for x in range(24 - half_w, 24 + half_w + 1):
                if x == 24 - half_w or x == 24 + half_w:
                    col = bark_deep
                elif x < 24 - 1:
                    col = bark_hi if (x + y) % 3 != 0 else bark_mid
                elif x > 24 + 1:
                    col = bark_dark
                else:
                    col = bark_mid if (y % 4 != 0) else bark_dark
                img.putpixel((x, y), col)

        # Root notch shadow
        img.putpixel((23, 56), bark_deep)
        img.putpixel((24, 56), bark_deep)

        # Canopy layer built on temporary canvas so we can crisp-outline the foliage separately!
        canopy = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
        if pal["pine"]:
            # Tiered snowy evergreen pine
            tiers = [(24, 34, 17, 9), (24, 25, 14, 8), (24, 17, 10, 7), (24, 10, 6, 5)]
            for cx, cy, rx, ry in tiers:
                draw_pixel_ellipse(canopy, cx, cy + 2, rx, ry, pal["deep"])
                draw_pixel_ellipse(canopy, cx, cy, rx - 1, ry - 1, pal["dark"])
                draw_pixel_ellipse(canopy, cx - 1, cy - 2, rx - 2, ry - 2, pal["mid"])
                # Fluffy snow caps
                draw_pixel_ellipse(canopy, cx - 1, cy - 3, rx - 3, max(2, ry - 4), pal["hi"])
                draw_pixel_ellipse(canopy, cx - 2, cy - 4, max(2, rx - 5), max(1, ry - 5), pal["accent_hi"])
        else:
            # Lush Stardew rounded oak canopy with layered organic leaf puffs
            clusters_deep = [
                (14, 31, 9), (24, 33, 10), (34, 31, 9),
                (11, 24, 9), (37, 24, 9), (24, 22, 13),
                (16, 15, 9), (31, 15, 9), (24, 12, 9),
            ]
            for cx, cy, r in clusters_deep:
                draw_pixel_circle(canopy, cx, cy, r, pal["deep"])

            clusters_dark = [
                (14, 28, 8), (24, 30, 9), (33, 28, 8),
                (12, 22, 8), (35, 22, 8), (24, 20, 12),
                (16, 14, 8), (31, 14, 8), (24, 11, 8),
            ]
            for cx, cy, r in clusters_dark:
                draw_pixel_circle(canopy, cx, cy, r, pal["dark"])

            # Mid sunlit foliage puffs
            clusters_mid = [
                (14, 22, 7), (23, 24, 8), (32, 22, 6),
                (16, 15, 7), (29, 15, 6), (23, 12, 7),
            ]
            for cx, cy, r in clusters_mid:
                draw_pixel_circle(canopy, cx, cy, r, pal["mid"])

            # Top-left bright sunlit leaf clusters
            clusters_hi = [
                (15, 13, 5), (22, 10, 5), (28, 13, 4),
                (12, 20, 4), (21, 18, 5), (29, 19, 3),
            ]
            for cx, cy, r in clusters_hi:
                draw_pixel_circle(canopy, cx, cy, r, pal["hi"])

            # Individual crisp leaf dither & blossoms/sparkles
            cpx = canopy.load()
            for _ in range(42):
                lx = rng.randint(10, 36)
                ly = rng.randint(8, 32)
                if cpx[lx, ly][3] > 0:
                    col = pal["accent"] if ly < 24 else pal["mid"]
                    cpx[lx, ly] = col
                    if lx + 1 < 48 and rng.random() < 0.6:
                        cpx[lx + 1, ly] = pal["accent_hi"] if ly < 18 else col

        canopy = add_pixel_outline(canopy, outline_col=OUTLINE, top_col=hue_shift(pal["deep"], -18))
        img.alpha_composite(canopy)
        img.save(os.path.join(OUT_DIR, f"p_tree_{season}.png"))


# =============================================================================
# 2. TOWN PROPS: STONE FOUNTAIN (48x40) & STREET FOOD CART (48x44)
# =============================================================================
def generate_town_props():
    # Stone fountain
    f = Image.new("RGBA", (48, 40), (0, 0, 0, 0))
    draw_pixel_ellipse(f, 24, 32, 20, 7, SHADOW_COL)
    # Stone basin
    draw_pixel_ellipse(f, 24, 27, 19, 9, hex_rgba("#6b6966"))
    draw_pixel_ellipse(f, 24, 24, 19, 9, hex_rgba("#9c9991"))
    draw_pixel_ellipse(f, 24, 23, 17, 7, hex_rgba("#bfbbb0"))
    # Sparkling water pool
    draw_pixel_ellipse(f, 24, 23, 14, 6, hex_rgba("#2f7fb5"))
    draw_pixel_ellipse(f, 24, 22, 12, 4, hex_rgba("#52b3e3"))
    # Center stone pedestal
    d = ImageDraw.Draw(f)
    d.rectangle([21, 10, 26, 22], fill=hex_rgba("#8c8982"))
    d.rectangle([21, 10, 23, 22], fill=hex_rgba("#b8b4aa"))
    d.rectangle([18, 12, 29, 15], fill=hex_rgba("#a8a49b"))
    # Water jets & foam
    for x, y in [(23, 8), (24, 7), (25, 8), (21, 10), (27, 10), (19, 15), (29, 15), (17, 21), (31, 21), (22, 24), (26, 23)]:
        f.putpixel((x, y), hex_rgba("#d9f6ff"))
    f = add_pixel_outline(f)
    f.save(os.path.join(OUT_DIR, "p_fountain.png"))

    # Street Food Cart (Simit / Kokoreç)
    c = Image.new("RGBA", (48, 44), (0, 0, 0, 0))
    draw_pixel_ellipse(c, 24, 39, 18, 4, SHADOW_COL)
    d = ImageDraw.Draw(c)
    # Wooden wheels
    draw_pixel_circle(c, 13, 36, 5, hex_rgba("#4a2d1b"))
    draw_pixel_circle(c, 13, 36, 3, hex_rgba("#8c5c38"))
    draw_pixel_circle(c, 35, 36, 5, hex_rgba("#4a2d1b"))
    draw_pixel_circle(c, 35, 36, 3, hex_rgba("#8c5c38"))
    # Cart body
    d.rectangle([9, 21, 38, 35], fill=hex_rgba("#9c5f34"))
    d.rectangle([11, 23, 36, 33], fill=hex_rgba("#b87542"))
    for x in range(13, 36, 5):
        d.line([(x, 22), (x, 34)], fill=hex_rgba("#754422"))
    # Glass display box with golden simits
    d.rectangle([11, 14, 36, 21], fill=hex_rgba("#a3ddf2"))
    d.rectangle([12, 15, 35, 20], fill=hex_rgba("#c9eefc"))
    for sx in [15, 20, 25, 30]:
        draw_pixel_circle(c, sx, 18, 2, hex_rgba("#c97e2c"))
        c.putpixel((sx, 18), hex_rgba("#f0be59"))
    # Awning posts
    d.rectangle([10, 7, 11, 21], fill=hex_rgba("#5c3820"))
    d.rectangle([36, 7, 37, 21], fill=hex_rgba("#5c3820"))
    # Striped red & cream awning
    for x in range(7, 41):
        stripe = ((x - 7) // 5) % 2 == 0
        col = hex_rgba("#c9382c") if stripe else hex_rgba("#f7ebd2")
        col_dark = hue_shift(col, -32)
        d.line([(x, 5), (x, 10)], fill=col)
        d.line([(x, 11), (x, 12)], fill=col_dark)
    c = add_pixel_outline(c)
    c.save(os.path.join(OUT_DIR, "p_food_cart.png"))


# =============================================================================
# 3. COZY STARDEW BUILDINGS (128x108 to 160x112 pixel art!)
# =============================================================================
def draw_shingled_roof(img, x0, y0, w, h, base_hex, is_metal=False):
    px = img.load()
    base = hex_rgba(base_hex)
    hi = hue_shift(base, 28)
    dark = hue_shift(base, -28)
    deep = hue_shift(base, -52)

    for y in range(y0, y0 + h):
        t = (y - y0) / max(1, h - 1)
        # Taper slightly at very top for gable perspective
        inset = int((1.0 - t) * 5) if not is_metal else 0
        for x in range(x0 + inset, x0 + w - inset):
            if y == y0 or y == y0 + 1:
                col = hi
            elif y >= y0 + h - 2:
                col = deep
            elif is_metal:
                rib = (x - x0) % 6
                if rib == 0:
                    col = dark
                elif rib == 1:
                    col = hi if t < 0.55 else base
                else:
                    col = base if t < 0.7 else dark
            else:
                row = (y - y0) // 4
                tile_x = ((x - x0) + (row % 2) * 3) % 6
                tile_y = (y - y0) % 4
                if tile_y == 3:
                    col = deep
                elif tile_x == 0:
                    col = dark
                elif tile_y == 0 and t < 0.6:
                    col = hi
                else:
                    col = base if t < 0.72 else dark
            px[x, y] = col


def draw_stucco_wall(img, x0, y0, w, h, base_hex, brick=False, timber=True):
    px = img.load()
    base = hex_rgba(base_hex)
    hi = hue_shift(base, 16)
    dark = hue_shift(base, -20)
    deep = hue_shift(base, -40)
    wood_dark = hex_rgba("#52321d")
    wood_mid = hex_rgba("#784a2a")
    stone_mid = hex_rgba("#807c75")
    stone_dark = hex_rgba("#595651")

    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            # Roof eave shadow at top 4px
            if y < y0 + 4:
                col = deep if y < y0 + 2 else dark
            # Stone foundation skirt at bottom 6px
            elif y >= y0 + h - 6:
                st_x = (x + ((y - y0) // 3) * 4) % 8
                col = stone_dark if (st_x == 0 or y == y0 + h - 6) else stone_mid
                if st_x == 1 and y == y0 + h - 5:
                    col = hue_shift(stone_mid, 18)
            elif brick:
                row = (y - y0) // 4
                bx = (x + (row % 2) * 4) % 8
                by = (y - y0) % 4
                if by == 3 or bx == 0:
                    col = deep
                elif (x * 7 + y * 13) % 11 == 0:
                    col = dark
                elif by == 0:
                    col = hi
                else:
                    col = base
            else:
                # Warm textured stucco / clapboard
                if (y - y0) % 6 == 0:
                    col = dark
                elif (x * 11 + y * 5) % 19 == 0:
                    col = hi
                else:
                    col = base
            px[x, y] = col

    if timber:
        # Cozy Stardew vertical timber corner beams
        for y in range(y0, y0 + h - 5):
            for dx in range(4):
                c = wood_mid if dx == 1 else wood_dark
                px[x0 + dx, y] = c
                px[x0 + w - 1 - dx, y] = c


def draw_window(img, x, y, w=16, h=16, warm_glow=True, flowers=True):
    d = ImageDraw.Draw(img)
    # Frame
    d.rectangle([x, y, x + w, y + h], fill=hex_rgba("#4a2d1b"))
    d.rectangle([x + 1, y + 1, x + w - 1, y + h - 1], fill=hex_rgba("#754829"))
    # Glass
    glass = hex_rgba("#ffd97d") if warm_glow else hex_rgba("#6db8db")
    glass_hi = hex_rgba("#fff4bd") if warm_glow else hex_rgba("#b5e6fa")
    glass_dark = hue_shift(glass, -28)
    d.rectangle([x + 2, y + 2, x + w - 2, y + h - 2], fill=glass)
    d.rectangle([x + 2, y + 2, x + w - 2, y + 4], fill=glass_dark)
    # Diagonal specular shine
    d.line([(x + 3, y + 6), (x + 6, y + 3)], fill=glass_hi)
    d.line([(x + 3, y + 9), (x + 8, y + 4)], fill=glass_hi)
    # Mullions
    mx = x + w // 2
    my = y + h // 2
    d.line([(mx, y + 2), (mx, y + h - 2)], fill=hex_rgba("#5c3720"))
    d.line([(x + 2, my), (x + w - 2, my)], fill=hex_rgba("#5c3720"))
    # Sill
    d.rectangle([x - 1, y + h, x + w + 1, y + h + 2], fill=hex_rgba("#8c5a35"))
    if flowers:
        d.rectangle([x, y + h + 1, x + w, y + h + 4], fill=hex_rgba("#633b22"))
        for fx in range(x + 2, x + w - 1, 3):
            img.putpixel((fx, y + h), hex_rgba("#3c8c38"))
            img.putpixel((fx + 1, y + h - 1), hex_rgba("#e84a5f") if fx % 2 == 0 else hex_rgba("#ffd15c"))


def draw_door(img, x, y, w=20, h=28, garage=False):
    d = ImageDraw.Draw(img)
    if garage:
        d.rectangle([x - 2, y - 2, x + w + 2, y + h], fill=hex_rgba("#383d47"))
        d.rectangle([x, y, x + w, y + h], fill=hex_rgba("#8a94a3"))
        for gy in range(y + 3, y + h - 1, 4):
            d.line([(x, gy), (x + w, gy)], fill=hex_rgba("#596270"))
            d.line([(x, gy + 1), (x + w, gy + 1)], fill=hex_rgba("#aeb8c7"))
        # Dark bottom seal + handle
        d.rectangle([x, y + h - 2, x + w, y + h], fill=hex_rgba("#2a2e36"))
        d.rectangle([x + w // 2 - 3, y + h - 6, x + w // 2 + 3, y + h - 4], fill=hex_rgba("#2f3540"))
    else:
        d.rectangle([x - 2, y - 2, x + w + 2, y + h], fill=hex_rgba("#452917"))
        d.rectangle([x, y, x + w, y + h], fill=hex_rgba("#8f5730"))
        d.rectangle([x + 2, y + 2, x + w - 2, y + h // 2 - 2], fill=hex_rgba("#a86a3d"))
        d.rectangle([x + 2, y + h // 2 + 2, x + w - 2, y + h - 3], fill=hex_rgba("#754423"))
        # Glass transom + brass knob
        d.rectangle([x + 4, y + 4, x + w - 4, y + 10], fill=hex_rgba("#ffe08a"))
        d.rectangle([x + w - 5, y + h // 2 + 1, x + w - 3, y + h // 2 + 3], fill=hex_rgba("#f5c842"))


def draw_awning(img, x0, y0, w, h, c1_hex, c2_hex):
    d = ImageDraw.Draw(img)
    c1, c2 = hex_rgba(c1_hex), hex_rgba(c2_hex)
    for x in range(x0, x0 + w):
        col = c1 if ((x - x0) // 6) % 2 == 0 else c2
        col_dark = hue_shift(col, -32)
        d.line([(x, y0), (x, y0 + h - 3)], fill=col)
        d.line([(x, y0 + h - 2), (x, y0 + h)], fill=col_dark)
    # Cast shadow underneath
    d.rectangle([x0 + 1, y0 + h + 1, x0 + w - 1, y0 + h + 3], fill=(30, 18, 12, 110))


def generate_buildings():
    # 1. Cozy Home (128x104)
    img = Image.new("RGBA", (128, 104), (0, 0, 0, 0))
    draw_stucco_wall(img, 10, 44, 108, 54, "#edd9b7", brick=False, timber=True)
    draw_shingled_roof(img, 4, 10, 120, 40, "#b54836", is_metal=False)
    # Brick chimney
    d = ImageDraw.Draw(img)
    d.rectangle([94, 4, 108, 26], fill=hex_rgba("#8c3d32"))
    d.rectangle([92, 2, 110, 6], fill=hex_rgba("#6b2c23"))
    d.rectangle([96, 8, 101, 11], fill=hex_rgba("#a85143"))
    draw_door(img, 54, 68, 20, 30, garage=False)
    draw_window(img, 22, 60, 18, 16, True, True)
    draw_window(img, 88, 60, 18, 16, True, True)
    img = add_pixel_outline(img)
    img.save(os.path.join(OUT_DIR, "b_home.png"))

    # 2. Home Garage (112x98)
    img = Image.new("RGBA", (112, 98), (0, 0, 0, 0))
    draw_stucco_wall(img, 8, 42, 96, 50, "#c7bfb2", brick=True, timber=False)
    draw_shingled_roof(img, 4, 12, 104, 34, "#4b627a", is_metal=True)
    draw_door(img, 32, 54, 48, 38, garage=True)
    # Hanging wrench emblem above door
    d = ImageDraw.Draw(img)
    d.rectangle([48, 44, 64, 51], fill=hex_rgba("#3b2314"))
    d.rectangle([50, 46, 62, 49], fill=hex_rgba("#f0be3c"))
    img = add_pixel_outline(img)
    img.save(os.path.join(OUT_DIR, "b_garage.png"))

    # 3. Player's Repair Shop - Koç Oto Tamir (160x114)
    img = Image.new("RGBA", (160, 114), (0, 0, 0, 0))
    draw_stucco_wall(img, 8, 44, 144, 64, "#e0ccb0", brick=True, timber=True)
    draw_shingled_roof(img, 3, 8, 154, 40, "#2f6496", is_metal=True)
    draw_door(img, 56, 60, 52, 48, garage=True)
    draw_window(img, 18, 62, 24, 18, True, False)
    draw_window(img, 118, 62, 24, 18, True, False)
    # Spare tires stacked neatly on left & red oil barrel on right
    d = ImageDraw.Draw(img)
    for ty in [96, 90, 84]:
        draw_pixel_ellipse(img, 22, ty, 9, 4, hex_rgba("#24272e"))
        draw_pixel_ellipse(img, 22, ty - 1, 7, 2, hex_rgba("#3e434f"))
    d.rectangle([126, 86, 140, 106], fill=hex_rgba("#c4362c"))
    d.rectangle([126, 91, 140, 94], fill=hex_rgba("#e8b838"))
    d.rectangle([126, 100, 140, 102], fill=hex_rgba("#91221b"))
    img = add_pixel_outline(img)
    img.save(os.path.join(OUT_DIR, "b_shop_player.png"))

    # 4. Rival Repair Shop (144x110)
    img = Image.new("RGBA", (144, 110), (0, 0, 0, 0))
    draw_stucco_wall(img, 8, 42, 128, 62, "#c9ccd4", brick=False, timber=False)
    draw_shingled_roof(img, 4, 8, 136, 38, "#9e2d29", is_metal=True)
    draw_door(img, 48, 58, 48, 46, garage=True)
    draw_window(img, 16, 60, 22, 18, True, False)
    draw_window(img, 106, 60, 22, 18, True, False)
    img = add_pixel_outline(img)
    img.save(os.path.join(OUT_DIR, "b_shop_rival.png"))

    # 5. Koç Market (144x108)
    img = Image.new("RGBA", (144, 108), (0, 0, 0, 0))
    draw_stucco_wall(img, 8, 44, 128, 58, "#f2e5c9", brick=False, timber=True)
    draw_shingled_roof(img, 4, 10, 136, 38, "#387d45", is_metal=False)
    draw_door(img, 62, 70, 20, 32, garage=False)
    draw_window(img, 18, 60, 26, 18, True, False)
    draw_window(img, 100, 60, 26, 18, True, False)
    draw_awning(img, 14, 48, 116, 11, "#3b8f4a", "#f7eed7")
    # Colorful produce crates outside!
    d = ImageDraw.Draw(img)
    for cx, fruit in [(18, "#d93b32"), (34, "#f09d29"), (100, "#52a840"), (116, "#e6c43c")]:
        d.rectangle([cx, 88, cx + 13, 101], fill=hex_rgba("#8c5a32"))
        d.rectangle([cx + 1, 89, cx + 12, 95], fill=hex_rgba(fruit))
        d.rectangle([cx + 2, 90, cx + 5, 92], fill=hue_shift(hex_rgba(fruit), 35))
    img = add_pixel_outline(img)
    img.save(os.path.join(OUT_DIR, "b_market.png"))

    # 6. Ayşe Lokanta (144x108)
    img = Image.new("RGBA", (144, 108), (0, 0, 0, 0))
    draw_stucco_wall(img, 8, 44, 128, 58, "#f5dec0", brick=False, timber=True)
    draw_shingled_roof(img, 4, 10, 136, 38, "#c24c36", is_metal=False)
    draw_door(img, 62, 70, 20, 32, garage=False)
    draw_window(img, 18, 62, 26, 18, True, True)
    draw_window(img, 100, 62, 26, 18, True, True)
    draw_awning(img, 14, 48, 116, 11, "#c93f32", "#faf0dc")
    img = add_pixel_outline(img)
    img.save(os.path.join(OUT_DIR, "b_restaurant.png"))

    # 7. Muhtarlık / Town Hall (128x108)
    img = Image.new("RGBA", (128, 108), (0, 0, 0, 0))
    draw_stucco_wall(img, 8, 44, 112, 58, "#e3d8c5", brick=False, timber=True)
    draw_shingled_roof(img, 4, 10, 120, 38, "#6e4e35", is_metal=False)
    draw_door(img, 54, 70, 20, 32, garage=False)
    draw_window(img, 20, 62, 20, 18, True, True)
    draw_window(img, 88, 62, 20, 18, True, True)
    # Little Turkish flag accent on pole
    d = ImageDraw.Draw(img)
    d.line([(64, 2), (64, 18)], fill=hex_rgba("#cfd4dc"))
    d.rectangle([65, 2, 77, 10], fill=hex_rgba("#d92b2b"))
    d.ellipse([68, 4, 72, 8], fill=hex_rgba("#ffffff"))
    img = add_pixel_outline(img)
    img.save(os.path.join(OUT_DIR, "b_townhall.png"))

    # 8. KoçPetrol Gas Station (160x100)
    img = Image.new("RGBA", (160, 100), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Rear market booth
    draw_stucco_wall(img, 24, 34, 112, 54, "#ebf0f5", brick=False, timber=False)
    draw_door(img, 70, 58, 20, 30, garage=False)
    draw_window(img, 34, 54, 24, 16, True, False)
    draw_window(img, 102, 54, 24, 16, True, False)
    # Big orange & white gas canopy roof
    d.rectangle([6, 8, 154, 32], fill=hex_rgba("#e08b22"))
    d.rectangle([8, 10, 152, 16], fill=hex_rgba("#f7b249"))
    d.rectangle([8, 24, 152, 30], fill=hex_rgba("#ffffff"))
    d.rectangle([8, 30, 152, 34], fill=hex_rgba("#b56212"))
    # Canopy pillars
    d.rectangle([14, 34, 21, 90], fill=hex_rgba("#d8dfe6"))
    d.rectangle([139, 34, 146, 90], fill=hex_rgba("#d8dfe6"))
    img = add_pixel_outline(img)
    img.save(os.path.join(OUT_DIR, "b_gas_station.png"))


# =============================================================================
# 4. DETAILED PIXEL ART VEHICLES (64x36 facing RIGHT)
# =============================================================================
def draw_car_base(body_hex, style="sedan", rust=False, primer=False, mint_slx=False):
    img = Image.new("RGBA", (64, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    px = img.load()

    body = hex_rgba("#6e4b38") if rust else hex_rgba("#9097a1") if primer else hex_rgba(body_hex)
    hi = hue_shift(body, 32)
    hi2 = hue_shift(body, 55)
    dark = hue_shift(body, -30)
    deep = hue_shift(body, -55)

    # Ground shadow
    draw_pixel_ellipse(img, 32, 19, 28, 14, SHADOW_COL)

    # 4 Tires with alloy hubs
    for wx in [11, 44]:
        for wy in [4, 28]:
            d.rectangle([wx, wy, wx + 9, wy + 3], fill=hex_rgba("#1e2026"))
            d.rectangle([wx + 2, wy + 1, wx + 7, wy + 2], fill=hex_rgba("#383c47"))

    # Main chassis body
    x1, x2 = 5, 58
    y1, y2 = 7, 28
    d.rounded_rectangle([x1, y1, x2, y2], radius=4 if style != "classic" else 2, fill=body)
    # Metallic top-to-bottom body shading
    d.rectangle([x1 + 2, y1 + 1, x2 - 2, y1 + 4], fill=hi)
    d.rectangle([x1 + 2, y2 - 4, x2 - 2, y2 - 1], fill=dark)

    # Bumpers (chrome/black trim)
    d.rectangle([x1 - 1, y1 + 3, x1 + 1, y2 - 3], fill=hex_rgba("#2b2f38"))
    d.rectangle([x2 - 1, y1 + 3, x2 + 1, y2 - 3], fill=hex_rgba("#2b2f38"))

    # Cabin & Roof
    if style == "suv":
        rx1, rx2 = 12, 42
    elif style == "sport":
        rx1, rx2 = 16, 40
    else:  # classic Tofaş Doğan SLX / sedan
        rx1, rx2 = 15, 41

    # Windshield (front right) & rear glass (left)
    glass_base = hex_rgba("#526169") if rust else hex_rgba("#5daed4")
    glass_hi = hex_rgba("#76878f") if rust else hex_rgba("#b8ebff")
    glass_dark = hue_shift(glass_base, -32)

    d.rectangle([rx2 - 2, y1 + 3, rx2 + 6, y2 - 3], fill=glass_base)
    d.rectangle([rx1 - 5, y1 + 3, rx1 + 1, y2 - 3], fill=glass_dark)
    # Glass reflections
    if not rust:
        d.line([(rx2, y1 + 5), (rx2 + 4, y1 + 9)], fill=glass_hi)
        d.line([(rx2, y1 + 8), (rx2 + 4, y1 + 12)], fill=glass_hi)

    # Roof panel
    d.rectangle([rx1, y1 + 4, rx2, y2 - 4], fill=hi)
    d.rectangle([rx1 + 2, y1 + 5, rx2 - 2, y1 + 8], fill=hi2)
    d.rectangle([rx1 + 2, y2 - 7, rx2 - 2, y2 - 5], fill=body)

    # Side mirrors
    d.rectangle([rx2 + 1, y1 + 1, rx2 + 4, y1 + 3], fill=dark)
    d.rectangle([rx2 + 1, y2 - 3, rx2 + 4, y2 - 1], fill=dark)

    # Sculpted hood lines
    d.line([(rx2 + 7, y1 + 5), (x2 - 4, y1 + 5)], fill=dark)
    d.line([(rx2 + 7, y2 - 5), (x2 - 4, y2 - 5)], fill=dark)
    d.line([(rx2 + 7, y1 + 6), (x2 - 4, y1 + 6)], fill=hi2)

    # Headlights & amber turn signals
    d.rectangle([x2 - 2, y1 + 3, x2, y1 + 8], fill=hex_rgba("#fff6c4"))
    d.rectangle([x2 - 2, y2 - 8, x2, y2 - 3], fill=hex_rgba("#fff6c4"))
    d.rectangle([x2 - 2, y1 + 2, x2, y1 + 3], fill=hex_rgba("#f09426"))
    d.rectangle([x2 - 2, y2 - 3, x2, y2 - 2], fill=hex_rgba("#f09426"))

    # Taillights
    d.rectangle([x1, y1 + 3, x1 + 2, y1 + 8], fill=hex_rgba("#d92b2b"))
    d.rectangle([x1, y2 - 8, x1 + 2, y2 - 3], fill=hex_rgba("#d92b2b"))

    # Mint SLX / Sport racing details
    if mint_slx or style == "sport":
        # Rear black spoiler
        d.rectangle([x1 + 1, y1 + 3, x1 + 4, y2 - 3], fill=hex_rgba("#1e2026"))
        if style == "sport":
            d.rectangle([rx2 + 6, 16, x2 - 2, 19], fill=hex_rgba("#ffffff"))
            d.rectangle([rx1 + 1, 16, rx2 - 1, 19], fill=hex_rgba("#ffffff"))

    # Wreck / rust / crumpled hood for Grandpa's scrap Doğan SLX
    if rust:
        rng = random.Random(42)
        for _ in range(36):
            rx = rng.randint(x1 + 3, x2 - 4)
            ry = rng.randint(y1 + 2, y2 - 3)
            px[rx, ry] = hex_rgba("#9c4c24") if rng.random() < 0.5 else hex_rgba("#522c19")
        # Crushed front-right fender & cracked glass
        d.rectangle([x2 - 6, y1 + 2, x2, y1 + 9], fill=hex_rgba("#382319"))
        d.line([(rx2, y1 + 5), (rx2 + 5, y1 + 14)], fill=hex_rgba("#d8e6ed"))
        d.line([(rx2 + 4, y1 + 6), (rx2 + 1, y1 + 13)], fill=hex_rgba("#d8e6ed"))

    img = add_pixel_outline(img)
    return img


def generate_vehicles():
    # Scooter (44x26 facing right)
    sc = Image.new("RGBA", (44, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(sc)
    draw_pixel_ellipse(sc, 22, 14, 17, 7, SHADOW_COL)
    # Tires
    d.rounded_rectangle([4, 10, 13, 15], radius=2, fill=hex_rgba("#1f2229"))
    d.rounded_rectangle([30, 10, 39, 15], radius=2, fill=hex_rgba("#1f2229"))
    # Red scooter cowling
    d.rounded_rectangle([8, 8, 34, 17], radius=4, fill=hex_rgba("#d93e30"))
    d.rounded_rectangle([10, 9, 32, 12], radius=2, fill=hex_rgba("#f26b55"))
    # Stitched seat
    d.rounded_rectangle([12, 9, 23, 16], radius=2, fill=hex_rgba("#332a26"))
    d.rectangle([14, 11, 21, 14], fill=hex_rgba("#4a3e38"))
    # Handlebars & chrome grips
    d.rectangle([28, 3, 31, 22], fill=hex_rgba("#cfd6de"))
    d.rectangle([27, 2, 32, 5], fill=hex_rgba("#242424"))
    d.rectangle([27, 20, 32, 23], fill=hex_rgba("#242424"))
    # Round headlight
    d.rectangle([34, 11, 37, 14], fill=hex_rgba("#fff6b8"))
    sc = add_pixel_outline(sc)
    sc.save(os.path.join(OUT_DIR, "v_scooter.png"))

    # Tofaş Doğan SLX 3 stages
    draw_car_base("#b82925", style="classic", rust=True).save(os.path.join(OUT_DIR, "v_dogan_scrap.png"))
    draw_car_base("#9097a1", style="classic", primer=True).save(os.path.join(OUT_DIR, "v_dogan_mid.png"))
    draw_car_base("#c92824", style="classic", mint_slx=True).save(os.path.join(OUT_DIR, "v_dogan_mint.png"))

    # Neutral white/silver tintable sedan & SUV + yellow sport GT
    draw_car_base("#e6e8eb", style="sedan").save(os.path.join(OUT_DIR, "v_sedan.png"))
    draw_car_base("#e6e8eb", style="suv").save(os.path.join(OUT_DIR, "v_suv.png"))
    draw_car_base("#f0b829", style="sport").save(os.path.join(OUT_DIR, "v_sport.png"))


# =============================================================================
# 5. STARDEW-STYLE 48x48 EXPRESSIVE NPC PORTRAITS
# =============================================================================
def generate_portraits():
    specs = [
        ("hasan_usta", "#d4e0eb", "#3b5978", "#b8b8b8", "#e3b38d", "mustache_gray", "stern"),
        ("simsek_usta", "#ebdcd4", "#b5362e", "#26201c", "#deb08a", "shades_spiky", "smirk"),
        ("ayse_abla", "#f5e3cc", "#d97548", "#473026", "#f0c7a5", "headscarf", "warm"),
        ("bakkal_ahmet", "#dcebd5", "#43804c", "#5c4532", "#e6b892", "mustache_brown", "warm"),
        ("memo_satici", "#f5ecc9", "#d99e2b", "#261f1b", "#d9a57c", "flatcap", "grin"),
        ("galerici_selim", "#e4d9ed", "#6b478a", "#302824", "#e3b590", "slick_mustache", "smirk"),
        ("yarisci_emre", "#d6d4e0", "#262a33", "#241d21", "#e0b38d", "red_streak", "smirk"),
        ("muhtar_kemal", "#ede2cf", "#6e5238", "#e0e0e0", "#e3b794", "elder_mustache", "warm"),
    ]

    for npc_id, bg_hex, shirt_hex, hair_hex, skin_hex, style, expr in specs:
        img = Image.new("RGBA", (48, 48), hex_rgba(bg_hex))
        d = ImageDraw.Draw(img)
        bg = hex_rgba(bg_hex)
        # Soft sunlit gradient background + subtle pixel wallpaper pattern
        for y in range(48):
            col = hue_shift(bg, int((22 - y) * 0.65))
            d.line([(0, y), (47, y)], fill=col)
        for y in range(4, 44, 6):
            for x in range(4, 44, 6):
                img.putpixel((x, y), hue_shift(bg, 12))

        shirt = hex_rgba(shirt_hex)
        shirt_hi = hue_shift(shirt, 26)
        shirt_dark = hue_shift(shirt, -28)
        skin = hex_rgba(skin_hex)
        skin_hi = hue_shift(skin, 20)
        skin_dark = hue_shift(skin, -24)
        hair = hex_rgba(hair_hex)
        hair_hi = hue_shift(hair, 32)
        hair_dark = hue_shift(hair, -28)

        # Back headscarf / long hair silhouette behind head if Ayşe Abla
        if style == "headscarf":
            scarf = hex_rgba("#e89343")
            scarf_hi = hex_rgba("#ffc86b")
            scarf_dark = hex_rgba("#b05a1e")
            draw_pixel_ellipse(img, 24, 21, 15, 15, OUTLINE)
            draw_pixel_ellipse(img, 24, 21, 14, 14, scarf)
            d.rectangle([10, 21, 38, 39], fill=scarf)
            d.rectangle([10, 21, 12, 39], fill=scarf_hi)
            d.rectangle([34, 21, 38, 39], fill=scarf_dark)
            # Cute floral print dots on scarf
            for fx, fy in [(13, 14), (34, 15), (12, 27), (35, 28), (24, 9)]:
                img.putpixel((fx, fy), hex_rgba("#fff2c2"))
                img.putpixel((fx + 1, fy), hex_rgba("#e85468"))

        # Shoulders & Outfit
        draw_pixel_ellipse(img, 24, 47, 19, 13, OUTLINE)
        draw_pixel_ellipse(img, 24, 47, 17, 11, shirt)
        draw_pixel_ellipse(img, 20, 44, 8, 5, shirt_hi)

        # Outfit-specific Stardew details
        if npc_id == "hasan_usta":
            # Mechanic workshirt collar + chest pocket
            d.polygon([(19, 36), (29, 36), (24, 44)], fill=hex_rgba("#e6dfd1"))
            d.rectangle([29, 41, 35, 46], fill=shirt_dark)
            d.rectangle([30, 42, 34, 43], fill=hex_rgba("#f0be3c"))
        elif npc_id in ("ayse_abla", "bakkal_ahmet"):
            # Apron straps over warm shirt
            d.rectangle([17, 37, 31, 47], fill=hex_rgba("#f7efe0"))
            d.rectangle([18, 37, 20, 47], fill=shirt_hi)
            d.rectangle([28, 37, 30, 47], fill=shirt_hi)
            d.rectangle([20, 41, 28, 47], fill=shirt)
        elif npc_id == "yarisci_emre":
            # Leather jacket lapels & zipper
            d.polygon([(18, 36), (24, 46), (30, 36)], fill=hex_rgba("#a82424"))
            d.line([(24, 37), (24, 47)], fill=hex_rgba("#cfd6de"))
        elif npc_id == "muhtar_kemal":
            # Tweed vest + white collared shirt + tie
            d.polygon([(20, 36), (28, 36), (24, 45)], fill=hex_rgba("#f5f2eb"))
            d.rectangle([23, 39, 25, 46], fill=hex_rgba("#8c2d2d"))
        else:
            d.polygon([(19, 36), (29, 36), (24, 43)], fill=hex_rgba("#f5ebd8"))
            d.line([(18, 36), (24, 43), (30, 36)], fill=shirt_dark)

        # Neck & chin shadow
        d.rectangle([20, 31, 28, 38], fill=skin_dark)
        d.rectangle([21, 33, 27, 38], fill=skin)

        # Head (varied proportions per character)
        head_rx = 10 if npc_id in ("ayse_abla", "yarisci_emre", "memo_satici") else 11
        draw_pixel_ellipse(img, 24, 22, head_rx + 1, 11, OUTLINE)
        draw_pixel_ellipse(img, 24, 22, head_rx, 10, skin)
        draw_pixel_ellipse(img, 22, 19, head_rx - 3, 6, skin_hi)
        # Chin shading
        d.line([(20, 31), (28, 31)], fill=skin_dark)

        # Ears (if not covered by headscarf)
        if style != "headscarf":
            draw_pixel_circle(img, 24 - head_rx - 1, 23, 2, skin_dark)
            draw_pixel_circle(img, 24 + head_rx + 1, 23, 2, skin_dark)

        # Warm Stardew rosy cheeks
        d.rectangle([16, 24, 18, 25], fill=blend(skin, hex_rgba("#e86b6b"), 0.42))
        d.rectangle([30, 24, 32, 25], fill=blend(skin, hex_rgba("#e86b6b"), 0.42))

        # Expressive Eyes with catchlight & eyelids
        eye_col = hex_rgba("#2b4a6e") if npc_id == "muhtar_kemal" else hex_rgba("#2b1c15")
        for ex in [18, 27]:
            d.rectangle([ex, 20, ex + 3, 23], fill=hex_rgba("#ffffff"))
            d.rectangle([ex + 1, 20, ex + 2, 23], fill=eye_col)
            img.putpixel((ex + 1, 20), hex_rgba("#ffffff"))  # crisp catchlight
            d.line([(ex, 19), (ex + 3, 19)], fill=OUTLINE_SOFT)
            brow_y = 18 if expr == "stern" else 17
            d.line([(ex, brow_y), (ex + 3, brow_y)], fill=hair_dark)

        # Nose
        img.putpixel((24, 23), skin_dark)
        img.putpixel((23, 24), skin_dark)

        # Mouth / Expression
        if expr == "grin":
            d.rectangle([21, 27, 27, 29], fill=hex_rgba("#ffffff"))
            d.line([(20, 27), (28, 27)], fill=hex_rgba("#6e382b"))
        elif expr == "warm":
            d.line([(21, 27), (27, 27)], fill=hex_rgba("#8a3d32"))
            img.putpixel((20, 26), hex_rgba("#8a3d32"))
            img.putpixel((28, 26), hex_rgba("#8a3d32"))
        elif expr == "smirk":
            d.line([(22, 27), (27, 27)], fill=hex_rgba("#6e382b"))
            img.putpixel((28, 26), hex_rgba("#6e382b"))
        else:
            d.line([(21, 27), (27, 27)], fill=hex_rgba("#6e382b"))

        # Top Hair / Hat / Headscarf Front Fringe (strictly ABOVE eyes y <= 15!)
        if style == "headscarf":
            scarf = hex_rgba("#e89343")
            scarf_hi = hex_rgba("#ffc86b")
            # Smooth headscarf arch framing forehead cleanly above eyebrows
            d.pieslice([11, 7, 37, 23], 180, 360, fill=scarf, outline=OUTLINE)
            d.arc([13, 9, 35, 21], 190, 350, fill=scarf_hi)
            # Tiny hair peek under scarf
            d.line([(20, 14), (28, 14)], fill=hair)
        elif style == "flatcap":
            cap = hex_rgba("#63574b")
            cap_hi = hex_rgba("#8c7d6d")
            d.rounded_rectangle([12, 7, 36, 15], radius=4, fill=cap, outline=OUTLINE)
            d.rectangle([15, 9, 31, 12], fill=cap_hi)
            d.rectangle([14, 14, 38, 16], fill=hex_rgba("#3b332c"))
        else:
            # Distinct Stardew hair shapes
            d.pieslice([12, 6, 36, 22], 180, 360, fill=hair, outline=OUTLINE)
            d.rectangle([13, 13, 15, 20], fill=hair_dark)
            d.rectangle([33, 13, 35, 20], fill=hair_dark)
            # Layered hair bangs & specular highlight band
            d.rectangle([16, 9, 31, 12], fill=hair_hi)
            for bx in [16, 20, 25, 29]:
                d.line([(bx, 13), (bx + 1, 15)], fill=hair)
            if style == "shades_spiky":
                # Spiky peaks + sporty shades on forehead
                for sx in [16, 21, 26, 31]:
                    d.polygon([(sx - 2, 10), (sx, 5), (sx + 2, 10)], fill=hair)
                d.rectangle([16, 11, 23, 15], fill=hex_rgba("#181c24"))
                d.rectangle([25, 11, 32, 15], fill=hex_rgba("#181c24"))
                d.line([(17, 12), (20, 12)], fill=hex_rgba("#6bd0ff"))
                d.line([(26, 12), (29, 12)], fill=hex_rgba("#6bd0ff"))
                d.line([(23, 13), (25, 13)], fill=hex_rgba("#f0be3c"))
            elif style == "red_streak":
                d.polygon([(20, 7), (28, 7), (26, 15), (19, 14)], fill=hex_rgba("#db2e34"))
                d.line([(22, 8), (25, 12)], fill=hex_rgba("#ff6b6b"))

        # Mustaches
        if "mustache" in style:
            m_col = hair_hi if ("gray" in style or "elder" in style) else hair_dark
            d.rectangle([19, 25, 29, 27], fill=m_col)
            img.putpixel((18, 26), m_col)
            img.putpixel((30, 26), m_col)

        # Warm Stardew wooden double border
        d.rectangle([0, 0, 47, 47], outline=OUTLINE)
        d.rectangle([1, 1, 46, 46], outline=hex_rgba("#8c5933"))
        img.save(os.path.join(OUT_DIR, f"portrait_{npc_id}.png"))


# =============================================================================
# 6. HIGH-DETAIL WORKSHOP & HOME INTERIOR FURNITURE
# =============================================================================
def generate_interior_props():
    # Hydraulic Lift (88x84)
    lift = Image.new("RGBA", (88, 84), (0, 0, 0, 0))
    d = ImageDraw.Draw(lift)
    for px0 in [4, 72]:
        d.rectangle([px0, 6, px0 + 11, 78], fill=hex_rgba("#285b96"))
        d.rectangle([px0 + 1, 7, px0 + 4, 77], fill=hex_rgba("#4b89cf"))
        d.rectangle([px0 + 8, 7, px0 + 10, 77], fill=hex_rgba("#1b3f6b"))
        d.rectangle([px0 - 2, 74, px0 + 13, 80], fill=hex_rgba("#383e47"))
    # Yellow steel lift arms & rubber pads
    for ay in [26, 54]:
        d.rectangle([14, ay, 30, ay + 5], fill=hex_rgba("#e8b535"))
        d.rectangle([58, ay, 74, ay + 5], fill=hex_rgba("#e8b535"))
        d.rectangle([28, ay - 1, 33, ay + 6], fill=hex_rgba("#24262b"))
        d.rectangle([55, ay - 1, 60, ay + 6], fill=hex_rgba("#24262b"))
    lift = add_pixel_outline(lift)
    lift.save(os.path.join(OUT_DIR, "f_lift.png"))

    # Red Steel Tool Cabinet (44x48)
    cab = Image.new("RGBA", (44, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(cab)
    d.rectangle([4, 6, 39, 43], fill=hex_rgba("#c4332b"))
    d.rectangle([5, 7, 38, 12], fill=hex_rgba("#e05146"))
    for ry in [14, 21, 28, 35]:
        d.rectangle([7, ry, 36, ry + 5], fill=hex_rgba("#9c231c"))
        d.rectangle([15, ry + 1, 28, ry + 3], fill=hex_rgba("#dfe6ed"))
    # Wrenches on top
    d.rectangle([9, 3, 21, 5], fill=hex_rgba("#cfd6de"))
    d.rectangle([25, 2, 34, 5], fill=hex_rgba("#f0be3c"))
    cab = add_pixel_outline(cab)
    cab.save(os.path.join(OUT_DIR, "f_cabinet.png"))

    # Cozy Bed (60x80)
    bed = Image.new("RGBA", (60, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(bed)
    d.rectangle([4, 4, 55, 75], fill=hex_rgba("#6e4124"))
    d.rectangle([6, 6, 53, 14], fill=hex_rgba("#8f5934"))  # headboard
    # Fluffy pillow
    d.rounded_rectangle([10, 15, 49, 28], radius=4, fill=hex_rgba("#f7f2e6"))
    d.rounded_rectangle([12, 16, 47, 22], radius=3, fill=hex_rgba("#ffffff"))
    # Patchwork Stardew quilt
    d.rectangle([8, 29, 51, 71], fill=hex_rgba("#3b6ea5"))
    for qy in range(32, 68, 10):
        for qx in range(10, 48, 10):
            col = hex_rgba("#5791cc") if ((qx + qy) // 10) % 2 == 0 else hex_rgba("#d98b3c")
            d.rectangle([qx, qy, qx + 8, qy + 8], fill=col)
    bed = add_pixel_outline(bed)
    bed.save(os.path.join(OUT_DIR, "f_bed.png"))


# =============================================================================
# 7. FULL 384x240 ILLUSTRATED STARDEW PIXEL-ART WORLD MAP
# =============================================================================
def generate_world_map():
    w, h = 384, 240
    img = Image.new("RGBA", (w, h), hex_rgba("#69a64c"))
    px = img.load()
    d = ImageDraw.Draw(img)
    rng = random.Random(2026)

    # Cozy warm Stardew sky gradient + fluffy pixel clouds
    for y in range(48):
        col = blend(hex_rgba("#66b4e8"), hex_rgba("#cdeefc"), y / 48.0)
        d.line([(0, y), (w - 1, y)], fill=col)

    for cx, cy in [(52, 12), (168, 10), (318, 14)]:
        draw_pixel_ellipse(img, cx, cy, 16, 5, hex_rgba("#ffffff"))
        draw_pixel_ellipse(img, cx - 7, cy + 2, 10, 4, hex_rgba("#eaf7ff"))
        draw_pixel_ellipse(img, cx + 8, cy + 2, 11, 4, hex_rgba("#eaf7ff"))

    # Organic layered Anatolian mountain ridge (distant cool blue + foreground warm slate)
    for x in range(w):
        h_far = int(34 - abs(math.sin(x * 0.025 + 0.5)) * 18 - math.sin(x * 0.08) * 4)
        for y in range(max(0, h_far), 54):
            px[x, y] = hex_rgba("#6f8ea8") if y > h_far + 6 else hex_rgba("#eaf5fc")
        h_near = int(42 - abs(math.sin(x * 0.033)) * 16 - math.cos(x * 0.11) * 3)
        for y in range(max(0, h_near), 58):
            is_shade = math.cos(x * 0.033) > 0
            if y < h_near + 5:
                px[x, y] = hex_rgba("#ffffff") if not is_shade else hex_rgba("#cde3f2")
            else:
                px[x, y] = hex_rgba("#4e6a82") if not is_shade else hex_rgba("#3c5369")

    # Sunlit rolling Stardew hills with organic contour bands & tiny wildflower speckles
    for y in range(46, h):
        for x in range(w):
            hill = math.sin(x * 0.025 + y * 0.015) + math.cos(y * 0.045 - x * 0.012)
            if hill > 0.75:
                col = hex_rgba("#7cbd4d")
            elif hill > -0.2:
                col = hex_rgba("#6ca844")
            else:
                col = hex_rgba("#58913a")
            if (x * 19 + y * 29) % 53 == 0:
                col = hex_rgba("#92cf5b")
            elif (x * 13 + y * 41) % 137 == 0 and y < 185:
                col = hex_rgba("#ffe46b")
            px[x, y] = col

    # Winding sparkling KoçVadisi river along bottom
    for x in range(w):
        ry = int(198 + math.sin(x * 0.028) * 8)
        for dy in range(-12, 14):
            y = ry + dy
            if 0 <= y < h:
                if abs(dy) >= 11:
                    px[x, y] = hex_rgba("#c9a46d")
                elif abs(dy) >= 9:
                    px[x, y] = hex_rgba("#276694")
                elif dy < -2:
                    px[x, y] = hex_rgba("#54b6e8")
                else:
                    px[x, y] = hex_rgba("#388fc4")
        if x % 16 == 0:
            d.line([(x, ry - 2), (x + 6, ry - 2)], fill=hex_rgba("#c7f2ff"))

    # Curved scenic roads connecting the 4 regions
    pts = {
        "home": (int(0.22 * w), int(0.42 * h)),
        "town": (int(0.50 * w), int(0.26 * h)),
        "ind": (int(0.78 * w), int(0.45 * h)),
        "hwy": (int(0.52 * w), int(0.72 * h)),
    }
    curves = [
        (pts["home"], (110, 62), pts["town"]),
        (pts["town"], (265, 68), pts["ind"]),
        (pts["ind"], (278, 152), pts["hwy"]),
        (pts["hwy"], (118, 158), pts["home"]),
        (pts["town"], (185, 118), pts["hwy"]),
    ]

    road_points = []
    for p0, pc, p1 in curves:
        for i in range(60):
            t = i / 59.0
            rx = int((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * pc[0] + t ** 2 * p1[0])
            ry = int((1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * pc[1] + t ** 2 * p1[1])
            road_points.append((rx, ry))

    for rx, ry in road_points:
        draw_pixel_circle(img, rx, ry, 7, hex_rgba("#c9a26b"))
    for rx, ry in road_points:
        draw_pixel_circle(img, rx, ry, 5, hex_rgba("#525763"))
    for idx, (rx, ry) in enumerate(road_points):
        if idx % 4 < 2:
            px[rx, ry] = hex_rgba("#f2cb57")

    # Miniature Stardew tree clusters strictly OUTSIDE roads and region hubs
    mini_tree = Image.open(os.path.join(OUT_DIR, "p_tree_summer.png")).resize((14, 19), Image.NEAREST)
    for _ in range(110):
        tx = rng.randint(6, w - 20)
        ty = rng.randint(46, 174)
        cx, cy = tx + 7, ty + 14
        if any(math.hypot(cx - p[0], cy - p[1]) < 34 for p in pts.values()):
            continue
        if any(math.hypot(cx - r[0], cy - r[1]) < 14 for r in road_points[::3]):
            continue
        img.alpha_composite(mini_tree, (tx, ty))

    # Composite actual miniature pixel-art buildings onto the 4 hubs!
    def paste_mini(name, cx, cy, scale=0.26):
        im = Image.open(os.path.join(OUT_DIR, name))
        nw = max(12, int(im.width * scale))
        nh = max(12, int(im.height * scale))
        im = im.resize((nw, nh), Image.NEAREST)
        img.alpha_composite(im, (cx - nw // 2, cy - nh // 2))

    # Home hub
    hx, hy = pts["home"]
    paste_mini("b_home.png", hx - 14, hy - 6, 0.25)
    paste_mini("b_garage.png", hx + 15, hy - 4, 0.25)

    # Town hub
    tx, ty = pts["town"]
    draw_pixel_ellipse(img, tx, ty + 4, 24, 12, hex_rgba("#d4c5a9"))
    paste_mini("b_market.png", tx - 18, ty - 10, 0.24)
    paste_mini("b_restaurant.png", tx + 18, ty - 10, 0.24)
    paste_mini("p_fountain.png", tx, ty + 3, 0.34)

    # Industrial hub
    ix, iy = pts["ind"]
    d.rounded_rectangle([ix - 30, iy - 14, ix + 30, iy + 14], radius=4, fill=hex_rgba("#9ca3ad"))
    paste_mini("b_shop_player.png", ix - 14, iy - 4, 0.24)
    paste_mini("b_shop_rival.png", ix + 16, iy - 4, 0.24)

    # Gas Station hub
    gx, gy = pts["hwy"]
    paste_mini("b_gas_station.png", gx, gy - 4, 0.27)

    img.save(os.path.join(OUT_DIR, "world_map.png"))


# =============================================================================
# 8. CONTACT SHEET FOR VISUAL INSPECTION
# =============================================================================
def build_preview_sheet():
    sheet = Image.new("RGBA", (860, 540), hex_rgba("#6ea843"))
    d = ImageDraw.Draw(sheet)

    def paste_2x(name, x, y):
        p = os.path.join(OUT_DIR, name)
        if not os.path.exists(p):
            return
        im = Image.open(p)
        im = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        sheet.alpha_composite(im, (x, y))

    # Row 1: Buildings (1x so they fit nicely)
    bx = 12
    for b in ["b_home.png", "b_garage.png", "b_shop_player.png", "b_market.png", "b_restaurant.png", "b_gas_station.png"]:
        im = Image.open(os.path.join(OUT_DIR, b))
        sheet.alpha_composite(im, (bx, 12))
        bx += im.width + 8

    # Row 2: Trees & Props
    tx = 12
    for t in ["p_tree_spring.png", "p_tree_summer.png", "p_tree_autumn.png", "p_tree_winter.png", "p_fountain.png", "p_food_cart.png"]:
        paste_2x(t, tx, 138)
        tx += 104

    # Row 3: Vehicles
    vx = 12
    for v in ["v_scooter.png", "v_dogan_scrap.png", "v_dogan_mid.png", "v_dogan_mint.png", "v_sedan.png", "v_sport.png"]:
        paste_2x(v, vx, 280)
        vx += 136

    # Row 4: Portraits
    px = 12
    for p in ["portrait_hasan_usta.png", "portrait_simsek_usta.png", "portrait_ayse_abla.png", "portrait_bakkal_ahmet.png", "portrait_memo_satici.png", "portrait_galerici_selim.png", "portrait_yarisci_emre.png", "portrait_muhtar_kemal.png"]:
        paste_2x(p, px, 380)
        px += 104

    sheet.save(os.path.join(PREVIEW_DIR, "contact_sheet.png"))
    print("Generated all pixel art assets and contact_sheet.png!")


if __name__ == "__main__":
    generate_trees()
    generate_town_props()
    generate_buildings()
    generate_vehicles()
    generate_portraits()
    generate_interior_props()
    generate_world_map()
    build_preview_sheet()
