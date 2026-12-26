#!/usr/bin/env python3
"""
Upgrades Market & Gas Station to realistic Turkish pixel-art architecture,
creates the brand-new K + Car pixel-art Logo (for game + KocHome),
and generates 10 additional street/sanayi/nature props + animated pet sprites.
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

OUTLINE = (43, 25, 18, 255)
OUTLINE_SOFT = (74, 46, 33, 255)
SHADOW = (24, 18, 32, 92)


def hex_rgba(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def clamp(v):
    return max(0, min(255, int(round(v))))


def hue_shift(rgba, lum):
    r, g, b, a = rgba
    if lum > 0:
        return (clamp(r + lum * 1.06), clamp(g + lum * 1.0), clamp(b + lum * 0.72), a)
    return (clamp(r + lum * 1.12), clamp(g + lum * 0.98), clamp(b + lum * 0.72), a)


def ellipse(img, cx, cy, rx, ry, col):
    px = img.load()
    w, h = img.size
    for y in range(max(0, int(cy - ry - 1)), min(h, int(cy + ry + 2))):
        for x in range(max(0, int(cx - rx - 1)), min(w, int(cx + rx + 2))):
            if ((x - cx) / max(0.5, rx)) ** 2 + ((y - cy) / max(0.5, ry)) ** 2 <= 1.0:
                px[x, y] = col


def outline(img, col=OUTLINE, top_col=OUTLINE_SOFT):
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
# 1. REALISTIC TURKISH NEIGHBORHOOD MARKET & MANAV (168x116)
# =============================================================================
def build_realistic_market():
    img = Image.new("RGBA", (168, 116), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    px = img.load()

    # Sloped terracotta/dark-green tiled upper roof
    for y in range(6, 26):
        t = (y - 6) / 20.0
        inset = int((1 - t) * 4)
        for x in range(6 + inset, 162 - inset):
            row = (y - 6) // 4
            tx = (x + (row % 2) * 3) % 6
            ty = (y - 6) % 4
            base = hex_rgba("#2d6e43")
            if ty == 3:
                col = hue_shift(base, -40)
            elif tx == 0:
                col = hue_shift(base, -22)
            elif ty == 0:
                col = hue_shift(base, 22)
            else:
                col = base
            px[x, y] = col

    # Modern Turkish Market Fascia Signboard (deep green + warm wood + golden accent stripe)
    d.rectangle([5, 25, 162, 43], fill=hex_rgba("#1e5934"))
    d.rectangle([7, 27, 160, 41], fill=hex_rgba("#297845"))
    d.rectangle([7, 39, 160, 42], fill=hex_rgba("#f0be3c"))  # gold accent strip
    # Warm facade lighting dots under fascia
    for lx in range(16, 156, 18):
        d.rectangle([lx, 42, lx + 3, 44], fill=hex_rgba("#fff4bd"))

    # Stucco & warm brick storefront walls
    d.rectangle([8, 44, 159, 108], fill=hex_rgba("#f0e3c9"))
    for y in range(44, 108, 5):
        d.line([(9, y), (158, y)], fill=hex_rgba("#e0d0b0"))
    # Stone lower plinth
    d.rectangle([8, 102, 159, 108], fill=hex_rgba("#87827a"))

    # Large Left & Right Illuminated Storefront Windows showing stocked shelves inside!
    for wx0 in [14, 108]:
        d.rectangle([wx0, 56, wx0 + 46, 86], fill=hex_rgba("#382315"))
        d.rectangle([wx0 + 2, 58, wx0 + 44, 84], fill=hex_rgba("#c2e9fa"))
        # Warm glowing interior market shelves visible behind glass
        for sy in [63, 70, 77]:
            d.rectangle([wx0 + 3, sy, wx0 + 43, sy + 2], fill=hex_rgba("#8c6239"))
            for bx in range(wx0 + 5, wx0 + 41, 6):
                prod_col = hex_rgba(["#d94136", "#f0b829", "#4ca346", "#3b7ec2"][(bx + sy) % 4])
                d.rectangle([bx, sy - 4, bx + 4, sy], fill=prod_col)
        # Diagonal glass glare
        d.line([(wx0 + 4, 65), (wx0 + 12, 59)], fill=hex_rgba("#ffffff"))
        d.line([(wx0 + 4, 72), (wx0 + 18, 59)], fill=hex_rgba("#ffffff"))

    # Wide Automatic Glass Sliding Market Entrance in Center!
    d.rectangle([66, 56, 102, 107], fill=hex_rgba("#2f3842"))
    d.rectangle([68, 58, 100, 106], fill=hex_rgba("#9dd9f2"))
    d.rectangle([70, 60, 83, 104], fill=hex_rgba("#c2ecfc"))
    d.rectangle([85, 60, 98, 104], fill=hex_rgba("#b0e3f7"))
    # Warm yellow indoor floor glimpsed through glass door
    d.rectangle([70, 92, 98, 104], fill=hex_rgba("#e8d39b"))
    # Red PUSH bars & welcome mat
    d.rectangle([79, 82, 82, 88], fill=hex_rgba("#c9382c"))
    d.rectangle([86, 82, 89, 88], fill=hex_rgba("#c9382c"))
    d.rectangle([70, 107, 98, 111], fill=hex_rgba("#8f4a32"))

    # Striped Green-and-Cream Awning over both windows
    for ax0 in [11, 105]:
        for x in range(ax0, ax0 + 52):
            col = hex_rgba("#2f8748") if ((x - ax0) // 6) % 2 == 0 else hex_rgba("#faf0d7")
            d.line([(x, 45), (x, 54)], fill=col)
            d.line([(x, 55), (x, 57)], fill=hue_shift(col, -32))

    # Stepped Turkish Manav (Outdoor Greengrocer) Crates overflowing with fruits/veggies on LEFT
    d.rectangle([12, 86, 62, 108], fill=hex_rgba("#754826"))
    crates = [
        (14, 88, "#d9342b"),  # Domates
        (30, 88, "#4ba83b"),  # Biber / Karpuz
        (46, 88, "#f09b26"),  # Portakal
        (14, 98, "#f2d138"),  # Limon
        (30, 98, "#9c3232"),  # Elma
        (46, 98, "#599c38"),  # Salatalık
    ]
    for cx, cy, col in crates:
        d.rectangle([cx, cy, cx + 14, cy + 8], fill=hex_rgba("#a86e3e"))
        d.rectangle([cx + 1, cy + 1, cx + 13, cy + 7], fill=hex_rgba(col))
        d.rectangle([cx + 2, cy + 2, cx + 5, cy + 4], fill=hue_shift(hex_rgba(col), 36))
        d.rectangle([cx + 8, cy + 3, cx + 11, cy + 5], fill=hue_shift(hex_rgba(col), 24))

    # Iconic Turkish Red-and-White Ice Cream Freezer (Dondurma Dolabı) + Beverage Cooler on RIGHT!
    d.rectangle([110, 89, 138, 108], fill=hex_rgba("#f5f5f5"))
    d.rectangle([110, 96, 138, 104], fill=hex_rgba("#d93232"))
    d.rectangle([112, 90, 136, 95], fill=hex_rgba("#a8dff5"))  # glass lid
    # Beverage fridge next to it
    d.rectangle([141, 80, 157, 108], fill=hex_rgba("#c9322c"))
    d.rectangle([143, 83, 155, 103], fill=hex_rgba("#9dd9f2"))
    for dy in [87, 93, 99]:
        d.line([(144, dy), (154, dy)], fill=hex_rgba("#f0be3c"))

    img = outline(img)
    img.save(os.path.join(OUT_DIR, "b_market.png"))


# =============================================================================
# 2. REALISTIC TURKISH GAS STATION (OPET / PETROL OFİSİ VIBES - 180x114)
# =============================================================================
def build_realistic_gas_station():
    img = Image.new("RGBA", (180, 114), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Rear Modern Glass Convenience Store & Car Wash Office
    d.rectangle([28, 36, 152, 86], fill=hex_rgba("#e8edf2"))
    d.rectangle([28, 36, 152, 46], fill=hex_rgba("#1f3b66"))  # navy roof fascia
    d.rectangle([28, 46, 152, 49], fill=hex_rgba("#f09424"))  # bright orange stripe
    # Sleek panoramic glass market front
    d.rectangle([36, 54, 144, 84], fill=hex_rgba("#2b3847"))
    d.rectangle([38, 56, 74, 82], fill=hex_rgba("#8cd0ed"))
    d.rectangle([106, 56, 142, 82], fill=hex_rgba("#8cd0ed"))
    # Central automatic entrance
    d.rectangle([78, 56, 102, 84], fill=hex_rgba("#b5e6fa"))
    d.line([(90, 56), (90, 84)], fill=hex_rgba("#2b3847"))
    # Glass reflections
    d.line([(42, 66), (52, 57)], fill=hex_rgba("#ffffff"))
    d.line([(110, 66), (120, 57)], fill=hex_rgba("#ffffff"))

    # Concrete forecourt shadow under massive cantilevered fuel canopy
    d.rectangle([8, 86, 172, 108], fill=(32, 36, 46, 70))

    # Twin Heavy Structural Canopy Steel Columns + Yellow/Black Safety Bollards!
    for cx in [20, 152]:
        d.rectangle([cx, 32, cx + 8, 96], fill=hex_rgba("#cfd6e0"))
        d.rectangle([cx + 1, 32, cx + 3, 96], fill=hex_rgba("#ffffff"))
        d.rectangle([cx + 6, 32, cx + 8, 96], fill=hex_rgba("#8c96a6"))
        # Yellow safety crash base
        d.rectangle([cx - 2, 86, cx + 10, 97], fill=hex_rgba("#f0b829"))
        d.rectangle([cx - 2, 90, cx + 10, 93], fill=hex_rgba("#24262b"))

    # Twin Modern Digital Multi-Nozzle Fuel Dispenser Pumps directly under Canopy!
    for ix in [46, 104]:
        # Concrete island curb
        d.rounded_rectangle([ix - 4, 92, ix + 34, 102], radius=3, fill=hex_rgba("#b8bfc9"))
        d.rectangle([ix - 2, 99, ix + 32, 101], fill=hex_rgba("#f0b829"))
        # Sleek red & navy fuel dispenser
        d.rounded_rectangle([ix + 4, 68, ix + 26, 96], radius=2, fill=hex_rgba("#d9362b"))
        d.rectangle([ix + 5, 69, ix + 25, 76], fill=hex_rgba("#1f3b66"))  # top navy header
        d.rectangle([ix + 7, 78, ix + 23, 85], fill=hex_rgba("#d4f7e6"))  # backlit price LCD
        d.rectangle([ix + 9, 80, ix + 21, 82], fill=hex_rgba("#1b3328"))
        # Twin black hoses hanging on sides
        d.line([(ix + 4, 77), (ix + 1, 85), (ix + 4, 91)], fill=hex_rgba("#1e2026"))
        d.line([(ix + 26, 77), (ix + 29, 85), (ix + 26, 91)], fill=hex_rgba("#1e2026"))

    # MASSIVE Iconic Cantilevered Gas Station Canopy Roof (Bold Orange + Navy + White + Glowing Downlights!)
    d.rectangle([4, 6, 176, 33], fill=hex_rgba("#1d3c6e"))   # Deep corporate navy
    d.rectangle([6, 8, 174, 19], fill=hex_rgba("#e8861e"))   # Vibrant petrol orange
    d.rectangle([6, 8, 174, 12], fill=hex_rgba("#ffae42"))   # Sunlit top rim
    d.rectangle([6, 19, 174, 24], fill=hex_rgba("#ffffff"))  # Crisp white stripe
    d.rectangle([6, 30, 174, 34], fill=hex_rgba("#112342"))  # Deep canopy underside
    # Bright ceiling canopy LED panels glowing underneath
    for lx in [34, 66, 98, 130]:
        d.rectangle([lx, 31, lx + 16, 34], fill=hex_rgba("#fff8c7"))

    img = outline(img)
    img.save(os.path.join(OUT_DIR, "b_gas_station.png"))


# =============================================================================
# 3. BRAND NEW PIXEL-ART LOGO: BOLD "K" + CLASSIC RED CAR (96x96 & SVG)
# =============================================================================
def build_k_car_logo():
    # Crisp 48x48 logical pixel art, scaled 4x nearest-neighbor for crispness
    im = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # Cozy Stardew shield / wooden emblem badge background
    d.rounded_rectangle([2, 2, 45, 45], radius=8, fill=hex_rgba("#3b2314"))
    d.rounded_rectangle([4, 4, 43, 43], radius=6, fill=hex_rgba("#7a4a26"))
    d.rounded_rectangle([6, 6, 41, 41], radius=5, fill=hex_rgba("#243952"))  # twilight sky
    # Warm sunset band + valley hills + asphalt road strip inside emblem
    d.rectangle([6, 20, 41, 29], fill=hex_rgba("#e08738"))
    d.rectangle([6, 25, 41, 31], fill=hex_rgba("#529642"))
    d.rectangle([6, 31, 41, 41], fill=hex_rgba("#424752"))
    for rx in range(9, 40, 8):
        d.rectangle([rx, 36, rx + 4, 37], fill=hex_rgba("#f0c850"))

    # BOLD GOLDEN PIXEL LETTER "K" (left-center hero!)
    k_col = hex_rgba("#ffd24c")
    k_hi = hex_rgba("#fff4b3")
    k_sh = hex_rgba("#c97e1c")
    k_pixels = [
        # Vertical spine
        (10, 9, 4, 21),
        # Upper diagonal arm
        (14, 17, 3, 4), (16, 15, 3, 4), (18, 13, 3, 4), (20, 11, 3, 4), (22, 9, 4, 4),
        # Lower diagonal leg
        (15, 20, 3, 4), (17, 22, 3, 4), (19, 24, 3, 4), (21, 26, 4, 4),
    ]
    # Dark brown drop shadow behind K
    for x, y, w, h in k_pixels:
        d.rectangle([x - 1, y - 1, x + w, y + h], fill=OUTLINE)
        d.rectangle([x + 1, y + 1, x + w + 1, y + h + 1], fill=OUTLINE)
    for x, y, w, h in k_pixels:
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=k_col)
        d.rectangle([x, y, x + w - 1, y + 1], fill=k_hi)
        d.rectangle([x, y + h - 2, x + w - 1, y + h - 1], fill=k_sh)

    # SLEEK CLASSIC RED PIXEL CAR (Doğan SLX profile) on bottom-right!
    # Outline
    d.rounded_rectangle([20, 29, 42, 37], radius=2, fill=OUTLINE)
    d.polygon([(23, 29), (26, 24), (35, 24), (38, 29)], fill=OUTLINE)
    # Red body
    d.rectangle([21, 30, 41, 36], fill=hex_rgba("#d92e28"))
    d.rectangle([22, 30, 40, 32], fill=hex_rgba("#f5584c"))
    # Cabin & sky-blue windows
    d.polygon([(24, 30), (27, 25), (34, 25), (37, 30)], fill=hex_rgba("#d92e28"))
    d.rectangle([27, 26, 30, 29], fill=hex_rgba("#8ce0ff"))
    d.rectangle([32, 26, 35, 29], fill=hex_rgba("#8ce0ff"))
    # Headlight & taillight
    d.rectangle([40, 31, 41, 33], fill=hex_rgba("#fff6b8"))
    d.rectangle([21, 31, 22, 33], fill=hex_rgba("#ff5c5c"))
    # Wheels with shiny rims
    for wx in [25, 36]:
        ellipse(im, wx, 36, 3, 3, hex_rgba("#1a1c21"))
        ellipse(im, wx, 36, 1.5, 1.5, hex_rgba("#dce3eb"))

    # Crisp 4x PNG for game title screen + favicon
    im_big = im.resize((192, 192), Image.NEAREST)
    im_big.save(os.path.join(OUT_DIR, "logo_kocvalley.png"))
    im.resize((64, 64), Image.NEAREST).save("/DATA/AppData/kocvalley/public/favicon.png")
    if os.path.isdir(KOCHOME_IMG):
        im_big.save(os.path.join(KOCHOME_IMG, "kocvalley.png"))
        # Also write an SVG wrapper embedding crisp pixel rects so existing /img/kocvalley.svg updates too!
        svg_rects = []
        px = im.load()
        for y in range(48):
            for x in range(48):
                r, g, b, a = px[x, y]
                if a > 128:
                    svg_rects.append(f'<rect x="{x}" y="{y}" width="1" height="1" fill="#{r:02x}{g:02x}{b:02x}"/>')
        svg = (
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 48 48" shape-rendering="crispEdges">'
            + "".join(svg_rects)
            + "</svg>"
        )
        with open(os.path.join(KOCHOME_IMG, "kocvalley.svg"), "w") as f:
            f.write(svg)


# =============================================================================
# 4. 10 EXTRA STREET, SANAYI & COZY PROPS
# =============================================================================
def build_extra_props():
    def save(img, name):
        outline(img).save(os.path.join(OUT_DIR, name))

    # 1. Red Fire Hydrant (18x26)
    im = Image.new("RGBA", (18, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 9, 22, 5, 2, SHADOW)
    d.rectangle([6, 9, 11, 22], fill=hex_rgba("#cf2e28"))
    d.rectangle([7, 10, 9, 21], fill=hex_rgba("#f0544a"))
    d.rectangle([4, 12, 13, 15], fill=hex_rgba("#a8221d"))
    d.rounded_rectangle([5, 6, 12, 10], radius=2, fill=hex_rgba("#cf2e28"))
    d.rectangle([8, 4, 9, 6], fill=hex_rgba("#dfe6ed"))
    save(im, "prop_hydrant.png")

    # 2. Terracotta Potted Olive/Citrus Tree (28x38)
    im = Image.new("RGBA", (28, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 14, 34, 8, 3, SHADOW)
    d.polygon([(8, 24), (20, 24), (18, 34), (10, 34)], fill=hex_rgba("#bf5c38"))
    d.rectangle([7, 22, 21, 25], fill=hex_rgba("#db744b"))
    d.rectangle([13, 16, 15, 24], fill=hex_rgba("#6e4225"))
    ellipse(im, 14, 12, 9, 8, hex_rgba("#2f7337"))
    ellipse(im, 13, 10, 7, 6, hex_rgba("#52a845"))
    ellipse(im, 11, 8, 4, 3, hex_rgba("#82d458"))
    for ox, oy in [(10, 12), (17, 10), (15, 15)]:
        im.putpixel((ox, oy), hex_rgba("#ffaa2b"))  # tiny tangerines!
    save(im, "prop_planter_tree.png")

    # 3. Parked Vintage Bicycle (38x28)
    im = Image.new("RGBA", (38, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 19, 23, 15, 3, SHADOW)
    for wx in [9, 29]:
        d.ellipse([wx - 6, 13, wx + 6, 25], outline=hex_rgba("#262930"), width=2)
        d.ellipse([wx - 4, 15, wx + 4, 23], outline=hex_rgba("#cfd6de"), width=1)
    # Frame (teal)
    d.line([(9, 19), (18, 19), (26, 12), (15, 12), (9, 19)], fill=hex_rgba("#3896a8"), width=2)
    d.line([(29, 19), (25, 9)], fill=hex_rgba("#3896a8"), width=2)
    d.rectangle([12, 9, 17, 11], fill=hex_rgba("#5c361e"))  # leather seat
    d.rectangle([23, 7, 29, 9], fill=hex_rgba("#cfd6de"))   # handlebar
    save(im, "prop_bike.png")

    # 4. Town Newspaper & Magazine Kiosk (46x46)
    im = Image.new("RGBA", (46, 46), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 23, 41, 19, 4, SHADOW)
    d.rectangle([6, 14, 39, 41], fill=hex_rgba("#366996"))
    d.rectangle([8, 16, 37, 29], fill=hex_rgba("#c2ebfc"))
    # Colorful magazines on display ledge
    for mx, col in [(10, "#e63946"), (17, "#f4d35e"), (24, "#4ca346"), (31, "#ff9f1c")]:
        d.rectangle([mx, 27, mx + 5, 34], fill=hex_rgba(col))
    d.rectangle([4, 8, 41, 15], fill=hex_rgba("#c9382c"))
    d.rectangle([5, 9, 40, 12], fill=hex_rgba("#eb5a4d"))
    save(im, "prop_kiosk.png")

    # 5. Rolling Mechanic Tool Trolley (30x30)
    im = Image.new("RGBA", (30, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 15, 26, 11, 3, SHADOW)
    d.rectangle([6, 9, 23, 24], fill=hex_rgba("#c9322b"))
    d.rectangle([7, 10, 22, 13], fill=hex_rgba("#eb564b"))
    for ry in [14, 18, 21]:
        d.rectangle([8, ry, 21, ry + 2], fill=hex_rgba("#911f1a"))
        d.rectangle([12, ry, 17, ry + 1], fill=hex_rgba("#e6edf5"))
    # Caster wheels + handle
    d.rectangle([7, 24, 10, 27], fill=hex_rgba("#222222"))
    d.rectangle([19, 24, 22, 27], fill=hex_rgba("#222222"))
    d.line([(23, 10), (26, 10), (26, 15)], fill=hex_rgba("#cfd6de"), width=2)
    save(im, "prop_toolbox_cart.png")

    # 6. Hydraulic Floor Jack & Oil Drain Pan (34x24)
    im = Image.new("RGBA", (34, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 17, 19, 13, 3, SHADOW)
    d.rectangle([6, 13, 20, 19], fill=hex_rgba("#2c6cb0"))
    d.line([(20, 15), (29, 6)], fill=hex_rgba("#cfd6de"), width=2)
    ellipse(im, 25, 18, 6, 3, hex_rgba("#2b2f38"))
    ellipse(im, 25, 17, 4, 2, hex_rgba("#403529"))
    save(im, "prop_car_jack.png")

    # 7. Mossy Valley Boulder & Wildflowers (32x24)
    im = Image.new("RGBA", (32, 24), (0, 0, 0, 0))
    ellipse(im, 16, 19, 12, 4, SHADOW)
    ellipse(im, 15, 14, 10, 7, hex_rgba("#7a7d82"))
    ellipse(im, 13, 11, 7, 4, hex_rgba("#a8acb3"))
    ellipse(im, 22, 17, 5, 4, hex_rgba("#676a70"))
    ellipse(im, 11, 10, 4, 2, hex_rgba("#529e42"))  # moss
    save(im, "prop_rock.png")

    # 8. Cozy Wooden Street Signpost (26x36)
    im = Image.new("RGBA", (26, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 13, 32, 6, 2, SHADOW)
    d.rectangle([11, 8, 14, 32], fill=hex_rgba("#6e4124"))
    d.polygon([(4, 10), (20, 10), (23, 13), (20, 16), (4, 16)], fill=hex_rgba("#2e66a8"))
    d.line([(6, 13), (18, 13)], fill=hex_rgba("#ffffff"))
    d.polygon([(22, 18), (6, 18), (3, 21), (6, 24), (22, 24)], fill=hex_rgba("#e8b835"))
    d.line([(8, 21), (19, 21)], fill=hex_rgba("#2b1912"))
    save(im, "prop_signpost.png")

    # 9. Small Town ATM / Phone Booth Kiosk (28x42)
    im = Image.new("RGBA", (28, 42), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 14, 38, 10, 3, SHADOW)
    d.rounded_rectangle([5, 6, 22, 38], radius=3, fill=hex_rgba("#2c588c"))
    d.rectangle([7, 8, 20, 14], fill=hex_rgba("#f0be3c"))
    d.rectangle([8, 16, 19, 24], fill=hex_rgba("#6ce3ff"))  # glowing screen
    d.rectangle([9, 26, 18, 30], fill=hex_rgba("#cfd6de"))  # keypad
    save(im, "prop_atm.png")

    # 10. Cozy Wooden River Pier / Dock (52x38)
    im = Image.new("RGBA", (52, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for px0 in [6, 42]:
        d.rectangle([px0, 26, px0 + 4, 35], fill=hex_rgba("#52311b"))
    for py in range(4, 28, 5):
        d.rectangle([4, py, 47, py + 4], fill=hex_rgba("#b57b45"))
        d.line([(5, py), (46, py)], fill=hex_rgba("#d49a5e"))
    d.rectangle([4, 2, 8, 10], fill=hex_rgba("#6e4124"))
    d.rectangle([43, 2, 47, 10], fill=hex_rgba("#6e4124"))
    save(im, "prop_pier.png")


def build_upgrade_preview():
    sheet = Image.new("RGBA", (780, 440), hex_rgba("#6ea843"))
    # Row 1: Logo + Market + Gas Station
    logo = Image.open(os.path.join(OUT_DIR, "logo_kocvalley.png")).resize((120, 120), Image.NEAREST)
    sheet.alpha_composite(logo, (14, 14))
    mkt = Image.open(os.path.join(OUT_DIR, "b_market.png"))
    sheet.alpha_composite(mkt, (150, 16))
    gas = Image.open(os.path.join(OUT_DIR, "b_gas_station.png"))
    sheet.alpha_composite(gas, (336, 18))

    # Row 2: 10 new props at 2x
    names = [
        "prop_hydrant.png", "prop_planter_tree.png", "prop_bike.png", "prop_kiosk.png",
        "prop_toolbox_cart.png", "prop_car_jack.png", "prop_rock.png", "prop_signpost.png",
        "prop_atm.png", "prop_pier.png",
    ]
    x, y = 14, 160
    for n in names:
        p = Image.open(os.path.join(OUT_DIR, n))
        p2 = p.resize((p.width * 2, p.height * 2), Image.NEAREST)
        if x + p2.width > 765:
            x = 14
            y += 110
        sheet.alpha_composite(p2, (x, y))
        x += p2.width + 12
    sheet.save(os.path.join(PREVIEW_DIR, "upgrade_sheet.png"))
    print("Generated realistic market, gas station, K+Car logo, and 10 extra props!")


if __name__ == "__main__":
    build_realistic_market()
    build_realistic_gas_station()
    build_k_car_logo()
    build_extra_props()
    build_upgrade_preview()
