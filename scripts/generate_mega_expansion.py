#!/usr/bin/env python3
"""
KocValley Mega Expansion Pixel Art Bakery:
1. Brand-new crisp App-Store-grade Game Icon (64x64 -> 256x256 + 512x512 Android Launcher Icon + KocHome SVG/PNG)
2. 7 Iconic 90s & 2000s JDM / Euro Tuner Cars (R34 Skyline, Supra MK4, RX-7 FD, Civic EK9, Evo VI, BMW E36, Silvia S15)
3. 11 Stardew-Valley-grade Specialty Shop Buildings:
   - Barbershop (with spinning barber pole!)
   - Clothing Boutique (with mannequin window!)
   - Shoe Store (Koç Kundura)
   - Furniture Workshop (Vadi Mobilya)
   - Appliances & Electronics Store (Koç Ev Aletleri)
   - Spare Parts Depot (Parçacı Tarık)
   - 4 Separate Tuner Shops: Paint Shop, Bodykit Shop, Neon & Audio Shop, Engine Performance Shop
   - Vacant / For-Rent Commercial Shop + Junkyard Corrugated Scrap Shack
4. Junkyard Props (Crushed Scrap Car Wrecks, Scrap Metal Piles, Glittering Salvage Parts)
5. Updated 5-Region Stardew World Map including Hurdalık (Junkyard)!
"""

import math
import os
import random
from PIL import Image, ImageDraw

OUT_DIR = "/DATA/AppData/kocvalley/public/assets"
PREVIEW_DIR = "/DATA/AppData/kocvalley/assets_preview"
KOCHOME_IMG = "/DATA/AppData/kochome/public/img"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

OUTLINE = (38, 22, 16, 255)
OUTLINE_SOFT = (68, 42, 30, 255)
SHADOW = (22, 16, 30, 96)


def hex_rgba(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def clamp(v):
    return max(0, min(255, int(round(v))))


def hue_shift(rgba, lum):
    r, g, b, a = rgba
    if lum > 0:
        return (clamp(r + lum * 1.06), clamp(g + lum * 1.0), clamp(b + lum * 0.74), a)
    return (clamp(r + lum * 1.1), clamp(g + lum * 0.98), clamp(b + lum * 0.74), a)


def blend(c1, c2, t):
    return (
        clamp(c1[0] * (1 - t) + c2[0] * t),
        clamp(c1[1] * (1 - t) + c2[1] * t),
        clamp(c1[2] * (1 - t) + c2[2] * t),
        clamp(c1[3] * (1 - t) + c2[3] * t),
    )


def ellipse(img, cx, cy, rx, ry, col):
    px = img.load()
    w, h = img.size
    for y in range(max(0, int(cy - ry - 1)), min(h, int(cy + ry + 2))):
        for x in range(max(0, int(cx - rx - 1)), min(w, int(cx + rx + 2))):
            if ((x - cx) / max(0.5, rx)) ** 2 + ((y - cy) / max(0.5, ry)) ** 2 <= 1.0:
                px[x, y] = col


def add_outline(img, col=OUTLINE, top_col=OUTLINE_SOFT):
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] >= 128:
                continue
            n = y > 0 and src[x, y - 1][3] >= 128
            s = y < h - 1 and src[x, y + 1][3] >= 128
            l = x > 0 and src[x - 1, y][3] >= 128
            r = x < w - 1 and src[x + 1, y][3] >= 128
            if n or s or l or r:
                dst[x, y] = top_col if (s and not n) else col
    return out


# =============================================================================
# 1. BRAND-NEW SLEEK MODERN-RETRO GAME ICON (64x64 -> 512x512 Android + Web + KocHome)
#    Deep twilight-teal badge, crossed silver turbo-wrench, golden sunset mountains,
#    and an iconic front-3/4 neon-underglow 90s Tuner Coupe + subtle K badge on hood!
# =============================================================================
def build_fresh_icon():
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    px = im.load()

    # Rounded square app icon silhouette with warm metallic bezel
    d.rounded_rectangle([1, 1, 62, 62], radius=14, fill=hex_rgba("#181f2e"))
    d.rounded_rectangle([3, 3, 60, 60], radius=12, fill=hex_rgba("#e8a838"))
    d.rounded_rectangle([5, 5, 58, 58], radius=10, fill=hex_rgba("#1d2b44"))

    # Rich retro twilight gradient sky (deep indigo -> coral sunset -> warm gold)
    for y in range(6, 40):
        t = (y - 6) / 34.0
        if t < 0.55:
            col = blend(hex_rgba("#18294a"), hex_rgba("#5e366e"), t / 0.55)
        else:
            col = blend(hex_rgba("#c94d5c"), hex_rgba("#f5b853"), (t - 0.55) / 0.45)
        d.line([(6, y), (57, y)], fill=col)

    # Retro glowing sun disc & valley mountain silhouettes
    ellipse(im, 32, 23, 12, 12, hex_rgba("#ffe47a"))
    ellipse(im, 32, 21, 10, 8, hex_rgba("#fff6bd"))
    # Sun scanlines (classic 90s tuner sunset vibe!)
    for sy in [27, 30, 33]:
        d.line([(20, sy), (44, sy)], fill=hex_rgba("#e67848"))

    # Mountain silhouettes & green valley hills
    d.polygon([(6, 39), (18, 26), (30, 39)], fill=hex_rgba("#273b59"))
    d.polygon([(34, 39), (47, 25), (57, 39)], fill=hex_rgba("#22344f"))
    d.rectangle([6, 38, 57, 43], fill=hex_rgba("#387842"))
    # Asphalt foreground + glowing cyan tuner underglow reflection!
    d.rectangle([6, 43, 57, 57], fill=hex_rgba("#2a2f3b"))
    ellipse(im, 32, 51, 21, 5, hex_rgba("#29e3ff", 140))
    ellipse(im, 32, 51, 16, 3, hex_rgba("#99f6ff", 190))

    # Crisp diagonal silver mechanic wrench crossing behind the car!
    for i in range(-14, 15):
        wx, wy = 32 + i, 26 + int(i * 0.45)
        d.rectangle([wx - 2, wy - 2, wx + 2, wy + 2], fill=hex_rgba("#cfd8e3"))
    ellipse(im, 17, 20, 5, 5, hex_rgba("#e8eef5"))
    ellipse(im, 15, 19, 2.5, 2.5, hex_rgba("#2a3a57"))  # wrench jaw opening
    ellipse(im, 47, 32, 4.5, 4.5, hex_rgba("#e8eef5"))
    ellipse(im, 47, 32, 2, 2, hex_rgba("#2a3a57"))

    # HERO FRONT-3/4 90s TUNER COUPE (vivid Bayside Blue + GT Wing + glowing Xenon headlights!)
    # Rear GT Wing Spoiler
    d.rectangle([14, 31, 49, 34], fill=hex_rgba("#171b24"))
    d.rectangle([15, 32, 48, 33], fill=hex_rgba("#3b4459"))
    # Cabin & Roof
    d.polygon([(19, 39), (23, 32), (41, 32), (45, 39)], fill=hex_rgba("#1d5ec4"))
    d.polygon([(21, 38), (24, 33), (40, 33), (43, 38)], fill=hex_rgba("#7be0ff"))
    d.line([(25, 37), (29, 34)], fill=hex_rgba("#ffffff"))
    # Widebody Lower Chassis
    d.rounded_rectangle([12, 38, 52, 49], radius=4, fill=hex_rgba("#1e64d1"))
    d.rectangle([14, 39, 50, 42], fill=hex_rgba("#4d97ff"))  # hood sheen
    d.rectangle([14, 46, 50, 49], fill=hex_rgba("#123c82"))
    # Aggressive front intercooler grille
    d.rectangle([23, 44, 41, 48], fill=hex_rgba("#181c24"))
    for gx in range(25, 40, 3):
        d.line([(gx, 45), (gx, 47)], fill=hex_rgba("#7c8799"))
    # Twin glowing Xenon headlights + cyan halo rings
    d.rectangle([14, 41, 21, 44], fill=hex_rgba("#ffffff"))
    d.rectangle([43, 41, 50, 44], fill=hex_rgba("#ffffff"))
    d.rectangle([14, 44, 17, 45], fill=hex_rgba("#ffaa26"))
    d.rectangle([47, 44, 50, 45], fill=hex_rgba("#ffaa26"))
    # Golden K hood emblem!
    d.rectangle([30, 39, 34, 43], fill=hex_rgba("#ffd24c"))
    im.putpixel((31, 40), hex_rgba("#2b1912"))
    im.putpixel((33, 40), hex_rgba("#2b1912"))
    im.putpixel((32, 41), hex_rgba("#2b1912"))
    im.putpixel((31, 42), hex_rgba("#2b1912"))
    im.putpixel((33, 42), hex_rgba("#2b1912"))
    # Wide Tires
    d.rectangle([13, 48, 19, 52], fill=hex_rgba("#14161c"))
    d.rectangle([45, 48, 51, 52], fill=hex_rgba("#14161c"))

    # Crisp corner accent stars
    for sx, sy in [(11, 11), (51, 10), (47, 15)]:
        im.putpixel((sx, sy), hex_rgba("#fff6c2"))

    # Save web, favicon, 512px Android icon, and KocHome icon!
    im.resize((256, 256), Image.NEAREST).save(os.path.join(OUT_DIR, "logo_kocvalley.png"))
    im.resize((512, 512), Image.NEAREST).save(os.path.join(OUT_DIR, "icon_512.png"))
    im.save("/DATA/AppData/kocvalley/public/favicon.png")

    if os.path.isdir(KOCHOME_IMG):
        im.resize((256, 256), Image.NEAREST).save(os.path.join(KOCHOME_IMG, "kocvalley.png"))
        rects = []
        for y in range(64):
            for x in range(64):
                r, g, b, a = px[x, y]
                if a > 128:
                    rects.append(f'<rect x="{x}" y="{y}" width="1" height="1" fill="#{r:02x}{g:02x}{b:02x}"/>')
        svg = (
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64" shape-rendering="crispEdges">'
            + "".join(rects)
            + "</svg>"
        )
        with open(os.path.join(KOCHOME_IMG, "kocvalley.svg"), "w") as f:
            f.write(svg)


# =============================================================================
# 2. 7 ICONIC 90s & 2000s TUNER CARS (74x42 high-detail top-down facing RIGHT)
# =============================================================================
def draw_tuner_car(filename, base_hex, accent_hex, style):
    w, h = 74, 42
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    body = hex_rgba(base_hex)
    hi = hue_shift(body, 32)
    hi2 = hue_shift(body, 56)
    dark = hue_shift(body, -30)
    accent = hex_rgba(accent_hex)

    ellipse(img, w // 2, h // 2 + 2, w // 2 - 4, h // 2 - 4, SHADOW)
    x1, x2, y1, y2 = 6, w - 7, 7, h - 8

    # Wide tuner tires
    for wx in [14, w - 25]:
        d.rounded_rectangle([wx, y1 - 3, wx + 11, y1 + 1], radius=1, fill=hex_rgba("#181a21"))
        d.rounded_rectangle([wx, y2 - 1, wx + 11, y2 + 3], radius=1, fill=hex_rgba("#181a21"))

    # Aggressive aerodynamic silhouette
    rad = 6 if style in ("supra", "rx7") else 3
    d.rounded_rectangle([x1, y1, x2, y2], radius=rad, fill=body)
    d.rectangle([x1 + 3, y1 + 1, x2 - 3, y1 + 4], fill=hi)
    d.rectangle([x1 + 4, y2 - 4, x2 - 4, y2 - 1], fill=dark)

    # Cabin & Glass
    rx1, rx2 = (13, 44) if style == "civic" else (18, 45)
    d.rectangle([rx1 - 5, y1 + 4, rx1 + 2, y2 - 4], fill=hex_rgba("#32698a"))
    d.rectangle([rx2 - 2, y1 + 3, rx2 + 8, y2 - 3], fill=hex_rgba("#4faae0"))
    d.line([(rx2 + 1, y1 + 5), (rx2 + 6, y1 + 11)], fill=hex_rgba("#ccf2ff"))
    d.line([(rx2 + 1, y1 + 9), (rx2 + 6, y1 + 15)], fill=hex_rgba("#ccf2ff"))
    d.rounded_rectangle([rx1, y1 + 4, rx2, y2 - 4], radius=2, fill=hi)
    d.rectangle([rx1 + 3, y1 + 6, rx2 - 3, y1 + 10], fill=hi2)

    # Side mirrors
    d.rectangle([rx2 + 2, y1, rx2 + 6, y1 + 3], fill=dark)
    d.rectangle([rx2 + 2, y2 - 3, rx2 + 6, y2], fill=dark)

    # Model-specific 90s/2000s JDM & Euro signature details!
    if style == "skyline":
        # Bayside Blue R34: iconic twin circular red taillights + big rear wing + hood scoop!
        d.rectangle([x1 + 1, y1 + 2, x1 + 5, y2 - 2], fill=hex_rgba("#1a2233"))
        d.rectangle([rx2 + 9, h // 2 - 4, rx2 + 15, h // 2 + 4], fill=hex_rgba("#1c2433"))
        for ty in [y1 + 5, y1 + 9, y2 - 9, y2 - 5]:
            d.rectangle([x1, ty - 1, x1 + 2, ty + 1], fill=hex_rgba("#ff2e2e"))
    elif style == "supra":
        # MK4 Supra: sweeping curved body-color rear wing + dual hood vents + vinyl stripe!
        d.rounded_rectangle([x1 + 1, y1 + 2, x1 + 6, y2 - 2], radius=2, fill=hi)
        d.rectangle([x1 + 6, y1 + 3, x2 - 8, y1 + 5], fill=accent)
        d.rectangle([x1 + 6, y2 - 5, x2 - 8, y2 - 3], fill=accent)
        d.rectangle([rx2 + 10, y1 + 6, rx2 + 15, y1 + 9], fill=hex_rgba("#242830"))
        d.rectangle([rx2 + 10, y2 - 9, rx2 + 15, y2 - 6], fill=hex_rgba("#242830"))
    elif style == "rx7":
        # FD3S RX-7: sleek pop-up headlight creases & carbon rear lip
        d.rectangle([x2 - 9, y1 + 4, x2 - 3, y1 + 10], fill=dark)
        d.rectangle([x2 - 9, y2 - 10, x2 - 3, y2 - 4], fill=dark)
        d.rectangle([x1 + 1, y1 + 4, x1 + 4, y2 - 4], fill=hex_rgba("#1e2026"))
    elif style == "civic":
        # EK9 Type-R Hatch: red Type-R roof stripe & hatch spoiler + red Honda-style badge
        d.rectangle([x1 + 1, y1 + 3, x1 + 5, y2 - 3], fill=accent)
        d.rectangle([x1 + 6, y1 + 2, x2 - 6, y1 + 3], fill=accent)
        d.rectangle([x1 + 6, y2 - 3, x2 - 6, y2 - 2], fill=accent)
    elif style == "evo":
        # Evo VI Rally: aggressive rally livery + big intercooler & twin hood vents!
        d.rectangle([x1 + 1, y1 + 2, x1 + 5, y2 - 2], fill=accent)
        d.polygon([(rx2 + 8, h // 2 - 6), (x2 - 4, h // 2 - 4), (x2 - 4, h // 2 + 4), (rx2 + 8, h // 2 + 6)], fill=hex_rgba("#262b33"))
        d.rectangle([x1 + 8, y1 + 2, rx2, y1 + 5], fill=accent)
        d.rectangle([x1 + 8, y2 - 5, rx2, y2 - 2], fill=accent)
    elif style == "e36":
        # Euro E36 M3: tri-color motorsport fender stripe + boxy aggressive front
        d.line([(rx2 + 9, y1 + 2), (rx2 + 13, y1 + 6)], fill=hex_rgba("#38a1ff"), width=2)
        d.line([(rx2 + 11, y1 + 2), (rx2 + 15, y1 + 6)], fill=hex_rgba("#d92929"), width=2)
        d.rectangle([x1 + 1, y1 + 3, x1 + 4, y2 - 3], fill=dark)
    elif style == "s15":
        # Silvia S15 Drift: black carbon hood + drift wing + side tribal accent!
        d.rectangle([rx2 + 8, y1 + 4, x2 - 3, y2 - 4], fill=hex_rgba("#282c36"))
        d.rectangle([x1 + 1, y1 + 2, x1 + 5, y2 - 2], fill=hex_rgba("#1a1d24"))
        d.line([(16, y1 + 2), (44, y1 + 4)], fill=accent, width=2)
        d.line([(16, y2 - 2), (44, y2 - 4)], fill=accent, width=2)

    # Xenon Headlights & Taillights
    d.rectangle([x2 - 3, y1 + 4, x2, y1 + 10], fill=hex_rgba("#e0fbff"))
    d.rectangle([x2 - 3, y2 - 10, x2, y2 - 4], fill=hex_rgba("#e0fbff"))
    if style != "skyline":
        d.rectangle([x1, y1 + 4, x1 + 3, y1 + 10], fill=hex_rgba("#e02b2b"))
        d.rectangle([x1, y2 - 10, x1 + 3, y2 - 4], fill=hex_rgba("#e02b2b"))

    add_outline(img).save(os.path.join(OUT_DIR, filename))


def generate_tuners():
    draw_tuner_car("v_tuner_skyline.png", "#1e66cc", "#ffffff", "skyline")
    draw_tuner_car("v_tuner_supra.png", "#eb6826", "#22252c", "supra")
    draw_tuner_car("v_tuner_rx7.png", "#cf2929", "#1e2026", "rx7")
    draw_tuner_car("v_tuner_civic.png", "#f2f4f7", "#d92b2b", "civic")
    draw_tuner_car("v_tuner_evo.png", "#eef2f5", "#d92b2b", "evo")
    draw_tuner_car("v_tuner_e36.png", "#6a3c9e", "#38a1ff", "e36")
    draw_tuner_car("v_tuner_s15.png", "#f2c12e", "#e83b3b", "s15")


# =============================================================================
# 3. 11 STARDEW-GRADE SPECIALTY SHOP BUILDINGS & JUNKYARD PROPS
# =============================================================================
def build_specialty_shop(filename, roof_hex, wall_hex, awning_c1, awning_c2, accent_kind, w=144, h=108):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    px = im.load()

    # Shingled or corrugated Stardew roof
    roof = hex_rgba(roof_hex)
    r_hi = hue_shift(roof, 24)
    r_dark = hue_shift(roof, -28)
    r_deep = hue_shift(roof, -48)
    is_metal = accent_kind in ("parts", "paint", "bodykit", "neon", "engine", "junk")

    for y in range(8, 44):
        t = (y - 8) / 36.0
        inset = 0 if is_metal else int((1 - t) * 5)
        for x in range(4 + inset, w - 4 - inset):
            if is_metal:
                rib = x % 6
                col = r_dark if rib == 0 else (r_hi if rib == 1 and t < 0.6 else roof)
            else:
                row = (y - 8) // 4
                tx = (x + (row % 2) * 3) % 6
                ty = (y - 8) % 4
                col = r_deep if ty == 3 else (r_dark if tx == 0 else (r_hi if ty == 0 and t < 0.6 else roof))
            px[x, y] = col

    # Wall + stone foundation
    wall = hex_rgba(wall_hex)
    d.rectangle([8, 44, w - 9, h - 7], fill=wall)
    for y in range(48, h - 10, 6):
        d.line([(9, y), (w - 10, y)], fill=hue_shift(wall, -16))
    d.rectangle([8, h - 12, w - 9, h - 7], fill=hex_rgba("#7a756d"))
    # Timber corner beams
    for tx0 in [8, w - 12]:
        d.rectangle([tx0, 44, tx0 + 3, h - 12], fill=hex_rgba("#5c3820"))

    # Striped fabric awning (for town shops)
    if awning_c1 and awning_c2:
        c1, c2 = hex_rgba(awning_c1), hex_rgba(awning_c2)
        for x in range(14, w - 14):
            col = c1 if ((x - 14) // 6) % 2 == 0 else c2
            d.line([(x, 45), (x, 54)], fill=col)
            d.line([(x, 55), (x, 57)], fill=hue_shift(col, -32))

    # Doorway (garage door for sanayi/tuner shops, wooden/glass door for town shops)
    door_x = w // 2 - 12
    if is_metal and accent_kind != "junk":
        gx = w // 2 - 24
        d.rectangle([gx, 56, gx + 48, h - 8], fill=hex_rgba("#7c8799"))
        for gy in range(60, h - 10, 5):
            d.line([(gx, gy), (gx + 48, gy)], fill=hex_rgba("#525c6b"))
    else:
        d.rectangle([door_x, 66, door_x + 24, h - 8], fill=hex_rgba("#6e4124"))
        d.rectangle([door_x + 3, 70, door_x + 21, 84], fill=hex_rgba("#ffe08a"))
        d.rectangle([door_x + 19, 86, door_x + 21, 89], fill=hex_rgba("#f0be3c"))

    # Display Windows with shop-specific Stardew visual storytelling!
    for wx in [18, w - 44]:
        d.rectangle([wx, 60, wx + 26, 82], fill=hex_rgba("#4a2d1b"))
        d.rectangle([wx + 2, 62, wx + 24, 80], fill=hex_rgba("#99dcf7") if accent_kind != "vacant" else hex_rgba("#525a66"))
        if accent_kind == "clothes":
            # Colorful shirts & mannequin inside boutique window!
            d.rectangle([wx + 7, 67, wx + 13, 77], fill=hex_rgba("#e84a5f"))
            d.rectangle([wx + 15, 68, wx + 21, 77], fill=hex_rgba("#3885c4"))
        elif accent_kind == "shoes":
            # Shelves of sneakers & boots inside window!
            for sy in [68, 75]:
                d.line([(wx + 3, sy), (wx + 23, sy)], fill=hex_rgba("#6e4124"))
                d.rectangle([wx + 5, sy - 3, wx + 10, sy - 1], fill=hex_rgba("#d9362b"))
                d.rectangle([wx + 14, sy - 3, wx + 20, sy - 1], fill=hex_rgba("#2b568a"))
        elif accent_kind == "furniture":
            d.rectangle([wx + 6, 70, wx + 20, 78], fill=hex_rgba("#a86432"))
        elif accent_kind == "appliances":
            d.rectangle([wx + 5, 66, wx + 13, 79], fill=hex_rgba("#eef4fa"))
            d.rectangle([wx + 15, 70, wx + 22, 79], fill=hex_rgba("#2b3038"))
        elif accent_kind == "vacant":
            # Wooden planks boarding up vacant shop!
            d.line([(wx + 2, 64), (wx + 24, 78)], fill=hex_rgba("#9c6838"), width=3)
            d.line([(wx + 2, 78), (wx + 24, 64)], fill=hex_rgba("#9c6838"), width=3)
        else:
            d.line([(wx + 4, 68), (wx + 10, 63)], fill=hex_rgba("#ffffff"))

    # Iconic Exterior Storytelling Clutter per Shop!
    if accent_kind == "barber":
        # Spinning red-white-blue barber pole right next to entrance!
        px0 = door_x - 10
        d.rectangle([px0, 62, px0 + 6, 86], fill=hex_rgba("#ffffff"))
        for by in range(64, 84, 6):
            d.rectangle([px0, by, px0 + 6, by + 2], fill=hex_rgba("#d92b2b"))
            d.rectangle([px0, by + 3, px0 + 6, by + 4], fill=hex_rgba("#2b68c4"))
        d.rectangle([px0 - 1, 60, px0 + 7, 62], fill=hex_rgba("#cfd6de"))
        d.rectangle([px0 - 1, 86, px0 + 7, 88], fill=hex_rgba("#cfd6de"))
    elif accent_kind == "paint":
        # Colorful paint cans stacked outside Paint Shop!
        for i, c in enumerate(["#e63946", "#38a1ff", "#f4d35e", "#45d46e"]):
            d.rectangle([16 + i * 7, 89, 21 + i * 7, 98], fill=hex_rgba(c))
    elif accent_kind == "neon":
        # Glowing cyan/magenta neon light strips framing the shop!
        d.rectangle([10, 44, w - 11, 47], fill=hex_rgba("#ff52e5"))
        d.rectangle([10, 47, w - 11, 49], fill=hex_rgba("#4df5ff"))
    elif accent_kind == "junk":
        # Rusty patched metal roof + scrap barrels outside!
        d.rectangle([18, 22, 46, 36], fill=hex_rgba("#8c4a26"))
        d.rectangle([92, 16, 118, 32], fill=hex_rgba("#6e442c"))
        d.rectangle([16, 84, 30, 99], fill=hex_rgba("#8c4124"))
    elif accent_kind == "vacant":
        # Bright "KİRALIK" yellow wooden placard
        d.rectangle([w // 2 - 22, 56, w // 2 + 22, 68], fill=hex_rgba("#f5d24c"))
        d.rectangle([w // 2 - 18, 60, w // 2 + 18, 64], fill=hex_rgba("#b82924"))

    add_outline(im).save(os.path.join(OUT_DIR, filename))


def generate_shops_and_junkyard():
    build_specialty_shop("b_barber.png", "#3b6e8c", "#d9e8e6", "#d9362b", "#ffffff", "barber")
    build_specialty_shop("b_clothes.png", "#a8445c", "#f5e3d8", "#d95b7a", "#fff2e6", "clothes")
    build_specialty_shop("b_shoes.png", "#6e4e35", "#ede0c7", "#8c5933", "#f7ecd5", "shoes")
    build_specialty_shop("b_furniture.png", "#7a4424", "#e3cca8", "#9c5c32", "#f5e6c8", "furniture", w=156)
    build_specialty_shop("b_appliances.png", "#2b5c8f", "#e6edf5", "#3875b5", "#ffffff", "appliances", w=156)
    build_specialty_shop("b_parts.png", "#c97a22", "#d8dce3", None, None, "parts", w=152)
    build_specialty_shop("b_tuner_paint.png", "#8c3b9c", "#e8e3eb", None, None, "paint")
    build_specialty_shop("b_tuner_body.png", "#364c6e", "#cfd6e0", None, None, "bodykit")
    build_specialty_shop("b_tuner_neon.png", "#241d3d", "#33394d", None, None, "neon")
    build_specialty_shop("b_tuner_engine.png", "#a82924", "#d4d8de", None, None, "engine")
    build_specialty_shop("b_vacant.png", "#5e646e", "#c9c4ba", None, None, "vacant")
    build_specialty_shop("b_junk_shack.png", "#704a32", "#9e8873", None, None, "junk")

    # Junkyard Props: Crushed Scrap Car Stack (68x48), Scrap Metal Pile (52x36), Cargo Box (36x34)
    sc = Image.new("RGBA", (68, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(sc)
    ellipse(sc, 34, 42, 30, 5, SHADOW)
    # Bottom crushed rusty sedan
    d.rounded_rectangle([6, 24, 62, 41], radius=3, fill=hex_rgba("#7a462c"))
    d.rectangle([10, 26, 58, 32], fill=hex_rgba("#9c5a38"))
    d.rectangle([14, 37, 24, 42], fill=hex_rgba("#22252c"))
    d.rectangle([44, 37, 54, 42], fill=hex_rgba("#22252c"))
    # Top crushed teal wreck stacked on top!
    d.rounded_rectangle([12, 8, 56, 25], radius=3, fill=hex_rgba("#466e75"))
    d.rectangle([16, 10, 50, 16], fill=hex_rgba("#649199"))
    d.rectangle([20, 13, 38, 22], fill=hex_rgba("#8c4a26"))  # rust patch
    add_outline(sc).save(os.path.join(OUT_DIR, "prop_scrap_stack.png"))

    sp = Image.new("RGBA", (52, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(sp)
    ellipse(sp, 26, 30, 22, 4, SHADOW)
    ellipse(sp, 26, 22, 20, 11, hex_rgba("#6e5344"))
    ellipse(sp, 22, 18, 12, 8, hex_rgba("#8c6b58"))
    ellipse(sp, 33, 21, 10, 7, hex_rgba("#596270"))
    # Metallic glint gears & pipes
    d.rectangle([16, 14, 24, 18], fill=hex_rgba("#cfd6de"))
    d.rectangle([28, 18, 38, 21], fill=hex_rgba("#b85d28"))
    add_outline(sp).save(os.path.join(OUT_DIR, "prop_scrap_pile.png"))

    cb = Image.new("RGBA", (36, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(cb)
    ellipse(cb, 18, 29, 14, 3, SHADOW)
    d.rectangle([5, 8, 30, 29], fill=hex_rgba("#c79152"))
    d.rectangle([6, 9, 29, 16], fill=hex_rgba("#dba667"))
    d.rectangle([15, 8, 20, 29], fill=hex_rgba("#e8d4a2"))  # packing tape!
    d.rectangle([8, 19, 14, 24], fill=hex_rgba("#ffffff"))   # shipping label
    add_outline(cb).save(os.path.join(OUT_DIR, "prop_cargo_box.png"))


# =============================================================================
# 4. UPDATED 5-REGION WORLD MAP (includes Hurdalık / Junkyard in SE!)
# =============================================================================
def generate_5region_world_map():
    w, h = 420, 260
    img = Image.new("RGBA", (w, h), hex_rgba("#69a64c"))
    px = img.load()
    d = ImageDraw.Draw(img)
    rng = random.Random(2027)

    # Sky & clouds
    for y in range(48):
        d.line([(0, y), (w - 1, y)], fill=blend(hex_rgba("#66b4e8"), hex_rgba("#cdeefc"), y / 48.0))
    for cx, cy in [(56, 13), (185, 11), (342, 14)]:
        ellipse(img, cx, cy, 18, 5, hex_rgba("#ffffff"))

    # Organic snowy mountain horizon
    for x in range(w):
        h_near = int(42 - abs(math.sin(x * 0.03)) * 16 - math.cos(x * 0.1) * 3)
        for y in range(max(0, h_near), 58):
            is_shade = math.cos(x * 0.03) > 0
            px[x, y] = hex_rgba("#ffffff") if y < h_near + 5 else (hex_rgba("#4e6a82") if not is_shade else hex_rgba("#3c5369"))

    # Rolling hills + dusty brown junkyard terrain patch on far south-east!
    for y in range(46, h):
        for x in range(w):
            dist_junk = math.hypot(x - 0.84 * w, y - 0.72 * h)
            if dist_junk < 48:
                col = hex_rgba("#9c8360") if (x + y) % 3 != 0 else hex_rgba("#8a7252")
            else:
                hill = math.sin(x * 0.025 + y * 0.015) + math.cos(y * 0.045 - x * 0.012)
                col = hex_rgba("#7cbd4d") if hill > 0.75 else (hex_rgba("#6ca844") if hill > -0.2 else hex_rgba("#58913a"))
            px[x, y] = col

    # Winding KoçVadisi River across bottom
    for x in range(w):
        ry = int(222 + math.sin(x * 0.026) * 8)
        for dy in range(-12, 14):
            y = ry + dy
            if 0 <= y < h:
                px[x, y] = hex_rgba("#c9a46d") if abs(dy) >= 11 else (hex_rgba("#276694") if abs(dy) >= 9 else (hex_rgba("#54b6e8") if dy < -2 else hex_rgba("#388fc4")))

    # Exact 5 World Map Nodes:
    # home(0.16,0.42), town(0.46,0.24), ind(0.76,0.34), hwy(0.46,0.70), hurdalik(0.84,0.72)
    pts = {
        "home": (int(0.16 * w), int(0.42 * h)),
        "town": (int(0.46 * w), int(0.24 * h)),
        "ind": (int(0.76 * w), int(0.34 * h)),
        "hwy": (int(0.46 * w), int(0.70 * h)),
        "junk": (int(0.84 * w), int(0.72 * h)),
    }
    roads = [
        (pts["home"], pts["town"]),
        (pts["town"], pts["ind"]),
        (pts["ind"], pts["hwy"]),
        (pts["hwy"], pts["home"]),
        (pts["town"], pts["hwy"]),
        (pts["ind"], pts["junk"]),
        (pts["hwy"], pts["junk"]),
    ]
    for a, b in roads:
        d.line([a, b], fill=hex_rgba("#c9a26b"), width=13)
        d.line([a, b], fill=hex_rgba("#525763"), width=9)
        d.line([a, b], fill=hex_rgba("#f2cb57"), width=1)

    mini_tree = Image.open(os.path.join(OUT_DIR, "p_tree_summer.png")).resize((14, 19), Image.NEAREST)
    for _ in range(95):
        tx = rng.randint(6, w - 20)
        ty = rng.randint(48, 196)
        if any(math.hypot(tx - p[0], ty - p[1]) < 36 for p in pts.values()):
            continue
        img.alpha_composite(mini_tree, (tx, ty))

    def paste_mini(name, cx, cy, scale=0.23):
        p = os.path.join(OUT_DIR, name)
        if not os.path.exists(p):
            return
        im = Image.open(p)
        im = im.resize((max(12, int(im.width * scale)), max(12, int(im.height * scale))), Image.NEAREST)
        img.alpha_composite(im, (cx - im.width // 2, cy - im.height // 2))

    paste_mini("b_home.png", pts["home"][0] - 12, pts["home"][1] - 4)
    paste_mini("b_garage.png", pts["home"][0] + 14, pts["home"][1] - 2)
    paste_mini("b_market.png", pts["town"][0] - 16, pts["town"][1] - 6)
    paste_mini("b_restaurant.png", pts["town"][0] + 16, pts["town"][1] - 6)
    paste_mini("b_shop_player.png", pts["ind"][0] - 14, pts["ind"][1] - 4)
    paste_mini("b_tuner_neon.png", pts["ind"][0] + 16, pts["ind"][1] - 4)
    paste_mini("b_gas_station.png", pts["hwy"][0], pts["hwy"][1] - 4, 0.25)
    paste_mini("b_junk_shack.png", pts["junk"][0] - 6, pts["junk"][1] - 6)
    paste_mini("prop_scrap_stack.png", pts["junk"][0] + 16, pts["junk"][1] + 6, 0.35)

    img.save(os.path.join(OUT_DIR, "world_map.png"))


def build_preview():
    sheet = Image.new("RGBA", (860, 560), hex_rgba("#6ea843"))
    icon = Image.open(os.path.join(OUT_DIR, "logo_kocvalley.png")).resize((128, 128), Image.NEAREST)
    sheet.alpha_composite(icon, (12, 12))

    # 7 Tuner cars
    x, y = 156, 12
    for t in [
        "v_tuner_skyline.png", "v_tuner_supra.png", "v_tuner_rx7.png", "v_tuner_civic.png",
        "v_tuner_evo.png", "v_tuner_e36.png", "v_tuner_s15.png",
    ]:
        im = Image.open(os.path.join(OUT_DIR, t))
        im2 = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        if x + im2.width > 850:
            x = 156
            y += 90
        sheet.alpha_composite(im2, (x, y))
        x += im2.width + 8

    # Specialty shop buildings
    x, y = 12, 200
    for b in [
        "b_barber.png", "b_clothes.png", "b_shoes.png", "b_furniture.png", "b_appliances.png",
        "b_parts.png", "b_tuner_paint.png", "b_tuner_body.png", "b_tuner_neon.png",
        "b_tuner_engine.png", "b_vacant.png", "b_junk_shack.png",
    ]:
        im = Image.open(os.path.join(OUT_DIR, b))
        im = im.resize((int(im.width * 0.82), int(im.height * 0.82)), Image.NEAREST)
        if x + im.width > 850:
            x = 12
            y += 100
        sheet.alpha_composite(im, (x, y))
        x += im.width + 10

    sheet.save(os.path.join(PREVIEW_DIR, "mega_expansion_sheet.png"))
    print("Generated brand-new icon, 7 iconic 90s/2000s tuners, 12 specialty buildings, scrapyard props & 5-region map!")


if __name__ == "__main__":
    build_fresh_icon()
    generate_tuners()
    generate_shops_and_junkyard()
    generate_5region_world_map()
    build_preview()
