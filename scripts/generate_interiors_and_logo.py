#!/usr/bin/env python3
"""
1. Redesigns the KocValley Pixel-Art Logo (64x64 logical -> 256x256 crisp PNG + KocHome SVG/PNG)
   featuring a bold beveled golden "K" + detailed 3/4 classic crimson car on a sunlit valley crest.
2. Generates 22 richly detailed Stardew-Valley-grade interior furniture & clutter sprites
   so EVERY interior scene (Home, Garage, Repair Shop, Market, Restaurant, Rivals, Gas Shop)
   looks packed, lived-in, cozy, and richly detailed!
"""

import math
import os
from PIL import Image, ImageDraw

OUT_DIR = "/DATA/AppData/kocvalley/public/assets"
PREVIEW_DIR = "/DATA/AppData/kocvalley/assets_preview"
KOCHOME_IMG = "/DATA/AppData/kochome/public/img"
os.makedirs(OUT_DIR, exist_ok=True)
os.makedirs(PREVIEW_DIR, exist_ok=True)

OUTLINE = (43, 25, 18, 255)
OUTLINE_SOFT = (74, 46, 33, 255)
SHADOW = (24, 18, 32, 88)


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
# 1. REDESIGNED MASTERPIECE 64x64 PIXEL-ART LOGO ("K" + CLASSIC CAR)
# =============================================================================
def build_redesigned_logo():
    im = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    px = im.load()

    # Warm gold-rimmed dark-walnut shield crest
    d.rounded_rectangle([2, 2, 61, 61], radius=12, fill=hex_rgba("#2b180e"))
    d.rounded_rectangle([4, 4, 59, 59], radius=10, fill=hex_rgba("#d99b32"))  # brass rim
    d.rounded_rectangle([5, 5, 58, 58], radius=9, fill=hex_rgba("#f5ce62"))   # top gold sheen
    d.rounded_rectangle([7, 7, 56, 56], radius=7, fill=hex_rgba("#4a2b17"))   # inner wood border

    # Cozy sunset valley sky + rolling emerald hills + asphalt highway inside crest
    for y in range(9, 55):
        for x in range(9, 55):
            if y < 22:
                col = hex_rgba("#2f5c8f") if y < 14 else hex_rgba("#e08742") if y > 18 else hex_rgba("#598ec2")
            elif y < 32:
                col = hex_rgba("#f2b655") if y < 26 else hex_rgba("#f7d67c")
            elif y < 40:
                hill = math.sin(x * 0.14) * 3
                col = hex_rgba("#4d943f") if y < 35 + hill else hex_rgba("#387532")
            else:
                col = hex_rgba("#3c414d") if y < 52 else hex_rgba("#2b2f38")
            px[x, y] = col

    # Distant snow peaks in valley background
    d.polygon([(10, 32), (20, 21), (30, 32)], fill=hex_rgba("#4d6985"))
    d.polygon([(17, 24), (20, 21), (23, 24)], fill=hex_rgba("#eef7ff"))
    d.polygon([(36, 32), (48, 20), (54, 32)], fill=hex_rgba("#445f7a"))
    d.polygon([(45, 23), (48, 20), (51, 23)], fill=hex_rgba("#eef7ff"))

    # Glowing sun & dashed highway stripes
    ellipse(im, 45, 22, 5, 5, hex_rgba("#fff4ad"))
    for rx in range(11, 52, 9):
        d.rectangle([rx, 46, rx + 5, 47], fill=hex_rgba("#f5cf58"))

    # BOLD 3D BEVELED GOLDEN PIXEL "K" (crisp hero typography on upper-left!)
    k_blocks = [
        # Vertical spine
        (12, 11, 6, 30),
        # Upper diagonal wing
        (18, 22, 4, 5), (20, 19, 5, 5), (23, 16, 5, 5), (26, 13, 5, 5), (29, 11, 6, 5),
        # Lower diagonal leg
        (19, 26, 4, 5), (22, 29, 5, 5), (25, 32, 5, 5), (28, 35, 6, 6),
    ]
    # Thick dark drop shadow + crisp outline
    for x, y, w, h in k_blocks:
        d.rectangle([x - 1, y - 1, x + w, y + h], fill=OUTLINE)
        d.rectangle([x + 1, y + 2, x + w + 1, y + h + 2], fill=hex_rgba("#24140c"))
    # Rich gold bevel gradient
    for x, y, w, h in k_blocks:
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=hex_rgba("#f2b632"))
        d.rectangle([x, y, x + w - 1, y + 1], fill=hex_rgba("#fff3a8"))
        d.rectangle([x, y, x + 1, y + h - 1], fill=hex_rgba("#ffd966"))
        d.rectangle([x, y + h - 2, x + w - 1, y + h - 1], fill=hex_rgba("#b86b14"))

    # DETAILED CLASSIC CRIMSON CAR (3/4 heroic stance cruising right on lower-right!)
    # Shadow underneath car
    ellipse(im, 39, 51, 16, 3, (18, 14, 22, 160))

    # Car silhouette outline
    d.rounded_rectangle([22, 37, 56, 49], radius=3, fill=OUTLINE)
    d.polygon([(26, 37), (31, 29), (45, 29), (50, 37)], fill=OUTLINE)
    # Main crimson metallic bodywork
    d.rounded_rectangle([23, 38, 55, 48], radius=2, fill=hex_rgba("#cf2923"))
    d.rectangle([24, 38, 54, 41], fill=hex_rgba("#f25549"))  # bright top highlight
    d.rectangle([24, 45, 54, 48], fill=hex_rgba("#8f1a16"))  # lower metallic shadow
    # White classic side trim stripe
    d.rectangle([24, 43, 53, 44], fill=hex_rgba("#f5ebd6"))
    # Cabin roof & sparkling windows
    d.polygon([(27, 38), (32, 30), (44, 30), (49, 38)], fill=hex_rgba("#cf2923"))
    d.line([(32, 30), (44, 30)], fill=hex_rgba("#ff8275"))
    # Rear & front side windows + sky reflection
    d.polygon([(29, 37), (33, 31), (37, 31), (37, 37)], fill=hex_rgba("#76d4f7"))
    d.polygon([(39, 37), (39, 31), (44, 31), (47, 37)], fill=hex_rgba("#9be6ff"))
    d.line([(40, 36), (44, 32)], fill=hex_rgba("#ffffff"))
    # Front chrome grille & twin glowing headlights + amber blinker
    d.rectangle([52, 40, 55, 45], fill=hex_rgba("#fff6b8"))
    d.rectangle([54, 40, 55, 42], fill=hex_rgba("#ff9f1c"))
    d.rectangle([23, 40, 25, 44], fill=hex_rgba("#ff4d4d"))  # taillight
    # Chrome bumpers
    d.rectangle([21, 45, 24, 48], fill=hex_rgba("#cfd6de"))
    d.rectangle([54, 45, 57, 48], fill=hex_rgba("#cfd6de"))
    # Detailed alloy wheels
    for wx in [30, 48]:
        ellipse(im, wx, 48, 4.5, 4.5, OUTLINE)
        ellipse(im, wx, 48, 3.5, 3.5, hex_rgba("#22252c"))
        ellipse(im, wx, 48, 2.0, 2.0, hex_rgba("#dce3eb"))
        im.putpixel((wx, 48), hex_rgba("#6e7785"))

    # Four corner brass rivets on crest
    for rx, ry in [(6, 6), (57, 6), (6, 57), (57, 57)]:
        d.rectangle([rx - 1, ry - 1, rx + 1, ry + 1], fill=hex_rgba("#fff2a6"))

    # Save crisp 4x PNG for game & KocHome + crisp pixel SVG for KocHome!
    im_big = im.resize((256, 256), Image.NEAREST)
    im_big.save(os.path.join(OUT_DIR, "logo_kocvalley.png"))
    im.save("/DATA/AppData/kocvalley/public/favicon.png")

    if os.path.isdir(KOCHOME_IMG):
        im_big.save(os.path.join(KOCHOME_IMG, "kocvalley.png"))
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
# 2. 20+ RICH INTERIOR FURNITURE & CLUTTER PIXEL-ART SPRITES
# =============================================================================
def build_interior_props():
    def save(img, name, do_outline=True):
        if do_outline:
            img = add_outline(img)
        img.save(os.path.join(OUT_DIR, name))

    # 1. Turkish Kilim Carpet (96x64, no heavy outer outline)
    im = Image.new("RGBA", (96, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([4, 2, 91, 61], fill=hex_rgba("#9c2d27"))
    d.rectangle([7, 5, 88, 58], fill=hex_rgba("#d99c38"))
    d.rectangle([10, 8, 85, 55], fill=hex_rgba("#b5372e"))
    # Geometric Anatolian diamonds
    for cx in [28, 48, 68]:
        d.polygon([(cx, 16), (cx + 10, 31), (cx, 46), (cx - 10, 31)], fill=hex_rgba("#2e5b7a"))
        d.polygon([(cx, 21), (cx + 6, 31), (cx, 41), (cx - 6, 31)], fill=hex_rgba("#f2dfb8"))
        d.polygon([(cx, 26), (cx + 3, 31), (cx, 36), (cx - 3, 31)], fill=hex_rgba("#d94136"))
    # Tassel fringe on left/right edges
    for ty in range(4, 60, 4):
        d.line([(0, ty), (3, ty)], fill=hex_rgba("#f0dfc0"))
        d.line([(92, ty), (95, ty)], fill=hex_rgba("#f0dfc0"))
    save(im, "in_kilim_rug.png", do_outline=False)

    # 2. Cozy Sofa / Divan with Cushions (68x34)
    im = Image.new("RGBA", (68, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 34, 29, 30, 4, SHADOW)
    d.rounded_rectangle([4, 6, 63, 28], radius=4, fill=hex_rgba("#7a3a2e"))
    d.rounded_rectangle([6, 8, 61, 16], radius=3, fill=hex_rgba("#a84f3d"))  # backrest
    d.rectangle([10, 15, 57, 25], fill=hex_rgba("#c4634b"))  # cushions
    d.line([(26, 15), (26, 25)], fill=hex_rgba("#7a3a2e"))
    d.line([(42, 15), (42, 25)], fill=hex_rgba("#7a3a2e"))
    # Colorful throw pillows
    d.rounded_rectangle([11, 12, 19, 19], radius=2, fill=hex_rgba("#f0be3c"))
    d.rounded_rectangle([49, 12, 57, 19], radius=2, fill=hex_rgba("#4fa3a5"))
    save(im, "in_sofa.png")

    # 3. Retro CRT TV on Wooden Stand (44x44)
    im = Image.new("RGBA", (44, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 22, 39, 18, 3, SHADOW)
    d.rectangle([5, 22, 38, 39], fill=hex_rgba("#754624"))
    d.rectangle([7, 25, 36, 36], fill=hex_rgba("#9c6236"))
    # Retro TV box + antenna
    d.line([(16, 4), (21, 10)], fill=hex_rgba("#cfd6de"))
    d.line([(28, 3), (23, 10)], fill=hex_rgba("#cfd6de"))
    d.rounded_rectangle([9, 8, 34, 25], radius=3, fill=hex_rgba("#383e47"))
    d.rounded_rectangle([12, 10, 28, 22], radius=2, fill=hex_rgba("#64c4ed"))
    d.line([(14, 13), (20, 11)], fill=hex_rgba("#ffffff"))
    d.rectangle([30, 12, 32, 14], fill=hex_rgba("#e8b835"))
    d.rectangle([30, 16, 32, 18], fill=hex_rgba("#d93232"))
    save(im, "in_tv.png")

    # 4. Full Cozy Kitchen Stove + Teapot (Çaydanlık) & Counter (84x44)
    im = Image.new("RGBA", (84, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([3, 12, 80, 40], fill=hex_rgba("#7a4a26"))
    d.rectangle([5, 14, 78, 24], fill=hex_rgba("#d9c8a9"))  # marble countertop
    # Cabinet doors
    for cx in [7, 25, 62]:
        d.rectangle([cx, 26, cx + 14, 38], fill=hex_rgba("#a36838"))
        d.rectangle([cx + 10, 30, cx + 12, 33], fill=hex_rgba("#f0be3c"))
    # White gas stove in center + glowing burners + Turkish çaydanlık!
    d.rectangle([40, 13, 60, 39], fill=hex_rgba("#eef2f5"))
    d.rectangle([42, 26, 58, 36], fill=hex_rgba("#2b3038"))  # oven door glass
    for bx, by in [(45, 17), (54, 17)]:
        ellipse(im, bx, by, 3, 2, hex_rgba("#262930"))
    # Shiny red Turkish double teapot (çaydanlık) on burner!
    d.rounded_rectangle([42, 9, 49, 16], radius=2, fill=hex_rgba("#d9362b"))
    d.rounded_rectangle([43, 5, 48, 10], radius=2, fill=hex_rgba("#f25a4e"))
    # Cutting board & veggies on left counter
    d.rectangle([10, 15, 24, 22], fill=hex_rgba("#c48b52"))
    d.rectangle([13, 16, 17, 19], fill=hex_rgba("#d9362b"))
    d.rectangle([18, 17, 22, 20], fill=hex_rgba("#4fa346"))
    # Dish rack & sink on right
    d.rectangle([63, 15, 76, 22], fill=hex_rgba("#99b3c7"))
    d.rectangle([68, 10, 71, 16], fill=hex_rgba("#cfd6de"))
    save(im, "in_kitchen.png")

    # 5. Fridge covered in Colorful Magnets (34x52)
    im = Image.new("RGBA", (34, 52), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 17, 48, 14, 3, SHADOW)
    d.rounded_rectangle([4, 4, 29, 47], radius=3, fill=hex_rgba("#dfe8ed"))
    d.rectangle([5, 5, 11, 46], fill=hex_rgba("#f5fafc"))
    d.line([(5, 20), (28, 20)], fill=hex_rgba("#9eb0bd"))
    d.rectangle([24, 10, 26, 17], fill=hex_rgba("#8a9ba8"))
    d.rectangle([24, 24, 26, 34], fill=hex_rgba("#8a9ba8"))
    # Colorful magnets & notes!
    for mx, my, col in [(10, 9, "#e63946"), (16, 12, "#f4d35e"), (12, 26, "#4ca346"), (18, 30, "#3875b5")]:
        d.rectangle([mx, my, mx + 3, my + 3], fill=hex_rgba(col))
    save(im, "in_fridge.png")

    # 6. Cozy Wooden Dining Table with Bread, Plates & 2 Chairs (62x44)
    im = Image.new("RGBA", (62, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 31, 38, 26, 5, SHADOW)
    # Chairs on left & right
    for cx in [4, 50]:
        d.rectangle([cx, 18, cx + 8, 35], fill=hex_rgba("#7a4a26"))
        d.rectangle([cx + 1, 19, cx + 7, 26], fill=hex_rgba("#a86d3d"))
    # Table with checkered runner
    d.rectangle([13, 14, 48, 33], fill=hex_rgba("#9c6234"))
    d.rectangle([15, 16, 46, 30], fill=hex_rgba("#c4864b"))
    d.rectangle([24, 16, 37, 30], fill=hex_rgba("#f5ebd6"))
    # Plates & warm bread basket
    ellipse(im, 20, 23, 3, 3, hex_rgba("#ffffff"))
    ellipse(im, 41, 23, 3, 3, hex_rgba("#ffffff"))
    ellipse(im, 30, 22, 4, 3, hex_rgba("#d49242"))
    d.rectangle([15, 33, 18, 40], fill=hex_rgba("#6e4120"))
    d.rectangle([43, 33, 46, 40], fill=hex_rgba("#6e4120"))
    save(im, "in_dining_table.png")

    # 7. Cozy Indoor Houseplant (26x38)
    im = Image.new("RGBA", (26, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 13, 34, 8, 3, SHADOW)
    d.polygon([(7, 23), (19, 23), (17, 34), (9, 34)], fill=hex_rgba("#b85d38"))
    d.rectangle([6, 21, 20, 24], fill=hex_rgba("#d9784e"))
    for lx, ly, rx, ry, col in [
        (13, 15, 9, 6, "#2c7336"),
        (9, 11, 5, 4, "#4fa346"),
        (17, 12, 5, 4, "#4fa346"),
        (13, 8, 5, 4, "#7ed156"),
    ]:
        ellipse(im, lx, ly, rx, ry, hex_rgba(col))
    save(im, "in_plant.png")

    # 8. Sunlit Interior Window with Curtains (38x32)
    im = Image.new("RGBA", (38, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([3, 3, 34, 28], fill=hex_rgba("#6e4124"))
    d.rectangle([6, 6, 31, 25], fill=hex_rgba("#99dcf7"))
    d.rectangle([6, 17, 31, 25], fill=hex_rgba("#68b352"))  # green valley view!
    d.line([(18, 6), (18, 25)], fill=hex_rgba("#7a4a26"), width=2)
    d.line([(6, 15), (31, 15)], fill=hex_rgba("#7a4a26"), width=2)
    # Cozy fabric side curtains
    d.rectangle([4, 4, 10, 27], fill=hex_rgba("#f5e3bf"))
    d.rectangle([27, 4, 33, 27], fill=hex_rgba("#f5e3bf"))
    d.rectangle([2, 27, 35, 30], fill=hex_rgba("#8c5730"))
    save(im, "in_window.png")

    # 9. Workshop Pegboard Packed with Hanging Wrenches & Tools (64x36)
    im = Image.new("RGBA", (64, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([3, 3, 60, 32], fill=hex_rgba("#5c4738"))
    d.rectangle([5, 5, 58, 30], fill=hex_rgba("#8c745c"))
    # Peg holes
    for py in range(8, 28, 5):
        for px0 in range(8, 56, 6):
            im.putpixel((px0, py), hex_rgba("#4a382b"))
    # Hanging silver wrenches, red screwdrivers, saw, hammer!
    for wx in [10, 17, 24]:
        d.rectangle([wx, 9, wx + 2, 24], fill=hex_rgba("#cfd6de"))
        d.rectangle([wx - 1, 8, wx + 3, 11], fill=hex_rgba("#eef4fa"))
    for sx, col in [(33, "#d9342b"), (39, "#f0be3c"), (45, "#3875b5")]:
        d.rectangle([sx, 8, sx + 3, 14], fill=hex_rgba(col))
        d.rectangle([sx + 1, 14, sx + 2, 25], fill=hex_rgba("#cfd6de"))
    # Saw on right
    d.rectangle([51, 9, 55, 14], fill=hex_rgba("#b85d28"))
    d.rectangle([52, 14, 55, 27], fill=hex_rgba("#aeb8c7"))
    save(im, "in_pegboard.png")

    # 10. Heavy Workshop Workbench with Vise, Toolbox & Spare Parts (76x36)
    im = Image.new("RGBA", (76, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 38, 32, 34, 3, SHADOW)
    d.rectangle([4, 10, 71, 31], fill=hex_rgba("#5c3a21"))
    d.rectangle([4, 9, 71, 18], fill=hex_rgba("#b57a45"))
    d.rectangle([6, 10, 69, 14], fill=hex_rgba("#cf945b"))
    # Lower storage shelf with oil cans
    d.rectangle([8, 21, 67, 29], fill=hex_rgba("#3d2515"))
    for ox, col in [(12, "#e8b835"), (22, "#3875b5"), (54, "#c9342b")]:
        d.rectangle([ox, 20, ox + 7, 28], fill=hex_rgba(col))
    # Red metal toolbox + blue bench vise + wrench on tabletop
    d.rectangle([10, 4, 28, 14], fill=hex_rgba("#c9322b"))
    d.rectangle([16, 2, 22, 5], fill=hex_rgba("#2b2f38"))
    d.rectangle([55, 6, 65, 14], fill=hex_rgba("#2f68a6"))  # bench vise
    d.rectangle([34, 11, 48, 13], fill=hex_rgba("#dfe6ed"))  # wrench
    save(im, "in_workbench.png")

    # 11. Metal Spare Parts Shelving Rack packed with Filter Boxes & Oil Jugs (60x48)
    im = Image.new("RGBA", (60, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 30, 44, 26, 3, SHADOW)
    d.rectangle([4, 4, 55, 44], fill=hex_rgba("#4e5663"))
    for sy in [14, 26, 38]:
        d.rectangle([6, sy, 53, sy + 3], fill=hex_rgba("#7a8494"))
    # Row 1: Yellow & blue motor oil jugs
    for x, col in [(8, "#e6b835"), (17, "#e6b835"), (27, "#3882c4"), (36, "#3882c4"), (45, "#3db3d9")]:
        d.rectangle([x, 6, x + 7, 14], fill=hex_rgba(col))
        d.rectangle([x + 2, 4, x + 5, 6], fill=hex_rgba("#ffffff"))
    # Row 2: Cardboard filter & brake pad boxes
    for x, col in [(8, "#c99259"), (20, "#d94136"), (32, "#c99259"), (43, "#4ba346")]:
        d.rectangle([x, 18, x + 9, 26], fill=hex_rgba(col))
    # Row 3: Batteries & spare parts
    for x in [9, 24, 39]:
        d.rectangle([x, 30, x + 11, 38], fill=hex_rgba("#262b33"))
        d.rectangle([x + 2, 28, x + 4, 30], fill=hex_rgba("#d93232"))
        d.rectangle([x + 7, 28, x + 9, 30], fill=hex_rgba("#3875b5"))
    save(im, "in_parts_rack.png")

    # 12. Wall Tire Rack (56x30)
    im = Image.new("RGBA", (56, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([3, 18, 52, 22], fill=hex_rgba("#c9382c"))
    for tx in range(8, 48, 9):
        d.rounded_rectangle([tx, 5, tx + 7, 25], radius=2, fill=hex_rgba("#22252c"))
        d.rectangle([tx + 2, 7, tx + 5, 23], fill=hex_rgba("#3b404c"))
    save(im, "in_tire_rack.png")

    # 13. Stocked Supermarket Gondola Aisle (76x40)
    im = Image.new("RGBA", (76, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 38, 36, 34, 3, SHADOW)
    d.rectangle([4, 4, 71, 35], fill=hex_rgba("#dfe5eb"))
    d.rectangle([4, 4, 71, 8], fill=hex_rgba("#388547"))  # green top header
    for sy in [16, 25, 33]:
        d.rectangle([6, sy, 69, sy + 2], fill=hex_rgba("#9ca6b3"))
    cols = ["#d93b32", "#f0b829", "#3875b5", "#4ca346", "#e8782c", "#9b4dca", "#f2e2b8"]
    for row_y in [10, 19, 27]:
        for ix in range(8, 66, 7):
            col = hex_rgba(cols[(ix + row_y) % len(cols)])
            d.rectangle([ix, row_y, ix + 5, row_y + 6], fill=col)
            d.rectangle([ix + 1, row_y + 1, ix + 4, row_y + 2], fill=hex_rgba("#ffffff"))
    save(im, "in_market_shelf.png")

    # 14. Glowing Beverage & Dairy Cooler Fridge (56x48)
    im = Image.new("RGBA", (56, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([3, 4, 52, 44], fill=hex_rgba("#2b568a"))
    d.rectangle([6, 8, 26, 40], fill=hex_rgba("#bcebff"))
    d.rectangle([29, 8, 49, 40], fill=hex_rgba("#bcebff"))
    for sy in [16, 24, 32]:
        d.line([(7, sy), (25, sy)], fill=hex_rgba("#527494"))
        d.line([(30, sy), (48, sy)], fill=hex_rgba("#527494"))
        for bx in [9, 14, 19, 32, 37, 42]:
            col = hex_rgba(["#d93232", "#45b858", "#f0be3c", "#ffffff"][(bx + sy) % 4])
            d.rectangle([bx, sy - 5, bx + 3, sy], fill=col)
    save(im, "in_cooler.png")

    # 15. Market Checkout Counter with Cash Register & Scale (72x34)
    im = Image.new("RGBA", (72, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 36, 30, 32, 3, SHADOW)
    d.rectangle([4, 10, 67, 30], fill=hex_rgba("#6e4324"))
    d.rectangle([5, 10, 66, 17], fill=hex_rgba("#d9c8a9"))
    # Cash register
    d.rectangle([12, 4, 27, 15], fill=hex_rgba("#383e47"))
    d.rectangle([14, 6, 23, 10], fill=hex_rgba("#6cf59d"))
    # Digital produce scale
    d.rectangle([44, 6, 58, 15], fill=hex_rgba("#e6edf2"))
    d.rectangle([46, 5, 56, 8], fill=hex_rgba("#b8c2cc"))
    save(im, "in_checkout.png")

    # 16. Turkish Esnaf Lokantası Glass Steam-Table (Benmari) Counter (96x40)
    im = Image.new("RGBA", (96, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 48, 36, 44, 3, SHADOW)
    d.rectangle([4, 14, 91, 36], fill=hex_rgba("#b54632"))
    d.rectangle([6, 16, 89, 34], fill=hex_rgba("#d9c8a9"))
    # Curved glass sneeze-guard over 5 sizzling Turkish dish trays!
    d.rectangle([6, 6, 89, 22], fill=hex_rgba("#c2ecfc"))
    dishes = [
        (10, "#e6a82e"),  # Mercimek çorbası
        (26, "#c95628"),  # Kuru fasulye
        (42, "#f7f1dc"),  # Tereyağlı pilav
        (58, "#7a3622"),  # Izgara köfte
        (74, "#52a346"),  # Salata / cacık
    ]
    for dx, col in dishes:
        d.rectangle([dx, 10, dx + 13, 20], fill=hex_rgba("#cfd6de"))
        d.rectangle([dx + 1, 11, dx + 12, 19], fill=hex_rgba(col))
        d.rectangle([dx + 3, 12, dx + 6, 14], fill=hue_shift(hex_rgba(col), 28))
    # Glass shine
    d.line([(12, 8), (82, 8)], fill=hex_rgba("#ffffff"))
    save(im, "in_benmari.png")

    # 17. Checkered-Tablecloth Lokanta Table with 4 Chairs (58x48)
    im = Image.new("RGBA", (58, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 29, 41, 24, 5, SHADOW)
    for cx, cy in [(4, 18), (46, 18), (24, 5), (24, 33)]:
        d.rectangle([cx, cy, cx + 8, cy + 10], fill=hex_rgba("#754422"))
        d.rectangle([cx + 1, cy + 1, cx + 7, cy + 6], fill=hex_rgba("#a86a3a"))
    # Red & white checkered cloth
    d.rectangle([13, 13, 44, 34], fill=hex_rgba("#faf0dc"))
    for ty in range(13, 34, 4):
        for tx in range(13, 44, 4):
            if ((tx + ty) // 4) % 2 == 0:
                d.rectangle([tx, ty, min(44, tx + 3), min(34, ty + 3)], fill=hex_rgba("#c93b32"))
    # Water jug & bowls
    ellipse(im, 29, 22, 3, 3, hex_rgba("#8cd0ed"))
    ellipse(im, 20, 23, 3, 2, hex_rgba("#ffffff"))
    ellipse(im, 38, 23, 3, 2, hex_rgba("#ffffff"))
    save(im, "in_lokanta_table.png")

    # 18. Döner & Kebap Grill Station (42x46)
    im = Image.new("RGBA", (42, 46), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([4, 6, 37, 42], fill=hex_rgba("#cfd6de"))
    d.rectangle([8, 10, 33, 32], fill=hex_rgba("#2b2422"))
    # Glowing orange burner strips
    d.rectangle([10, 12, 13, 28], fill=hex_rgba("#ff6b26"))
    d.rectangle([28, 12, 31, 28], fill=hex_rgba("#ff6b26"))
    # Juicy rotating döner cone!
    d.polygon([(15, 11), (26, 11), (23, 30), (18, 30)], fill=hex_rgba("#8c4624"))
    d.line([(20, 9), (20, 33)], fill=hex_rgba("#eef4fa"), width=2)
    save(im, "in_doner_grill.png")

    # 19. Wall Car Poster & Retro Clock (32x24)
    im = Image.new("RGBA", (32, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([2, 2, 29, 21], fill=hex_rgba("#f5ebd6"))
    d.rectangle([4, 4, 27, 19], fill=hex_rgba("#386ea8"))
    d.rectangle([8, 11, 23, 16], fill=hex_rgba("#d9322b"))
    d.rectangle([11, 8, 20, 12], fill=hex_rgba("#8ce0ff"))
    save(im, "in_poster.png")

    # 20. Fire Extinguisher & Safety Sign (18x28)
    im = Image.new("RGBA", (18, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 9, 24, 5, 2, SHADOW)
    d.rounded_rectangle([5, 8, 12, 23], radius=2, fill=hex_rgba("#cf2b24"))
    d.rectangle([6, 9, 8, 22], fill=hex_rgba("#f25a4e"))
    d.rectangle([7, 4, 10, 8], fill=hex_rgba("#24262b"))
    d.line([(10, 6), (14, 14)], fill=hex_rgba("#1e2026"), width=2)
    save(im, "in_extinguisher.png")

    # Build visual preview sheet for inspection!
    sheet = Image.new("RGBA", (820, 520), hex_rgba("#8c6239"))
    logo = Image.open(os.path.join(OUT_DIR, "logo_kocvalley.png")).resize((140, 140), Image.NEAREST)
    sheet.alpha_composite(logo, (14, 14))

    names = [
        "in_kilim_rug.png", "in_sofa.png", "in_tv.png", "in_kitchen.png", "in_fridge.png",
        "in_dining_table.png", "in_plant.png", "in_window.png", "in_pegboard.png",
        "in_workbench.png", "in_parts_rack.png", "in_tire_rack.png", "in_market_shelf.png",
        "in_cooler.png", "in_checkout.png", "in_benmari.png", "in_lokanta_table.png",
        "in_doner_grill.png", "in_poster.png", "in_extinguisher.png",
    ]
    x, y, row_h = 170, 14, 0
    for n in names:
        p = Image.open(os.path.join(OUT_DIR, n))
        if x + p.width > 805:
            x = 14
            y += row_h + 12
            row_h = 0
        sheet.alpha_composite(p, (x, y))
        x += p.width + 12
        row_h = max(row_h, p.height)

    sheet.save(os.path.join(PREVIEW_DIR, "interiors_logo_sheet.png"))
    print("Generated redesigned Logo + 20 rich interior furniture sprites!")


if __name__ == "__main__":
    build_redesigned_logo()
    build_interior_props()
