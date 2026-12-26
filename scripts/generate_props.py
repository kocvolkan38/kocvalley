#!/usr/bin/env python3
"""
Generates 20+ richly detailed Stardew-Valley-grade pixel-art street, town, sanayi,
homestead, and highway landscaping props into /DATA/AppData/kocvalley/public/assets/.
"""

import math
import os
import random
from PIL import Image, ImageDraw

OUT_DIR = "/DATA/AppData/kocvalley/public/assets"
PREVIEW_DIR = "/DATA/AppData/kocvalley/assets_preview"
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


def save(img, name, do_outline=True):
    if do_outline:
        img = outline(img)
    img.save(os.path.join(OUT_DIR, name))


def build_props():
    # 1. Wooden Park Bench (44x28)
    im = Image.new("RGBA", (44, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 22, 23, 18, 3, SHADOW)
    # Cast iron legs
    for lx in [7, 34]:
        d.rectangle([lx, 12, lx + 2, 23], fill=hex_rgba("#2d323b"))
        d.rectangle([lx - 1, 13, lx + 3, 15], fill=hex_rgba("#464d59"))
    # Warm wood slats (backrest + seat)
    for y, col in [(6, "#c2844c"), (9, "#a66c3a"), (15, "#cc8e54"), (18, "#9c6333")]:
        d.rectangle([5, y, 38, y + 2], fill=hex_rgba(col))
        d.line([(6, y), (37, y)], fill=hue_shift(hex_rgba(col), 18))
    save(im, "prop_bench.png")

    # 2. Blooming Stone Flowerbed (48x28)
    im = Image.new("RGBA", (48, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 24, 23, 20, 4, SHADOW)
    # Stone curb box
    d.rounded_rectangle([4, 12, 43, 23], radius=3, fill=hex_rgba("#99948c"))
    d.rounded_rectangle([5, 13, 42, 19], radius=2, fill=hex_rgba("#bfbab0"))
    d.rectangle([7, 13, 40, 19], fill=hex_rgba("#634128"))  # rich soil
    # Lush leaves & bright tulips/marigolds
    for fx in range(9, 39, 4):
        ellipse(im, fx, 13, 3, 3, hex_rgba("#388538"))
        ellipse(im, fx, 11, 2, 2, hex_rgba("#60b848"))
        flower = hex_rgba("#e8414f") if (fx // 4) % 3 == 0 else hex_rgba("#ffd23f") if (fx // 4) % 3 == 1 else hex_rgba("#ff85b3")
        d.rectangle([fx - 1, 7 + (fx % 3), fx + 1, 9 + (fx % 3)], fill=flower)
        im.putpixel((fx, 7 + (fx % 3)), hex_rgba("#fff6cc"))
    save(im, "prop_flowerbed.png")

    # 3. Outdoor Café Table with Striped Umbrella & 2 Chairs (52x50)
    im = Image.new("RGBA", (52, 50), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 26, 42, 20, 6, SHADOW)
    # Two wooden chairs on sides
    for cx in [7, 39]:
        d.rectangle([cx, 28, cx + 6, 40], fill=hex_rgba("#7a4a26"))
        d.rectangle([cx + 1, 29, cx + 5, 34], fill=hex_rgba("#a86c3b"))
    # Round café table
    ellipse(im, 26, 36, 11, 6, hex_rgba("#8c5730"))
    ellipse(im, 26, 34, 10, 5, hex_rgba("#f5ebd6"))  # tablecloth
    # Center pole
    d.rectangle([25, 18, 27, 36], fill=hex_rgba("#52321d"))
    # Striped red & cream umbrella dome
    for y in range(6, 22):
        rx = int(math.sin(((y - 5) / 17.0) * (math.pi * 0.55)) * 20)
        for x in range(26 - rx, 26 + rx + 1):
            stripe = ((x - 6) // 5) % 2 == 0
            col = hex_rgba("#cc3b31") if stripe else hex_rgba("#faf0d7")
            if y > 18:
                col = hue_shift(col, -28)
            elif y < 10:
                col = hue_shift(col, 18)
            im.putpixel((x, y), col)
    d.rectangle([24, 4, 28, 6], fill=hex_rgba("#f0be3c"))
    save(im, "prop_cafe_table.png")

    # 4. Lush Layered Stardew Bush (32x28)
    im = Image.new("RGBA", (32, 28), (0, 0, 0, 0))
    ellipse(im, 16, 23, 12, 4, SHADOW)
    for cx, cy, rx, ry, col in [
        (11, 18, 8, 6, "#27612f"),
        (21, 18, 8, 6, "#27612f"),
        (16, 15, 10, 8, "#3b873a"),
        (12, 13, 6, 5, "#60b548"),
        (20, 14, 6, 4, "#54a341"),
        (15, 10, 5, 3, "#8ad65a"),
    ]:
        ellipse(im, cx, cy, rx, ry, hex_rgba(col))
    # Tiny berries/blossoms
    for bx, by in [(10, 14), (17, 12), (22, 16), (14, 17)]:
        im.putpixel((bx, by), hex_rgba("#ff7597"))
    save(im, "prop_bush.png")

    # 5. Park Trash Bin (20x26)
    im = Image.new("RGBA", (20, 26), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 10, 22, 6, 2, SHADOW)
    d.rectangle([5, 8, 14, 22], fill=hex_rgba("#526b54"))
    d.rectangle([6, 9, 13, 21], fill=hex_rgba("#6d8c6f"))
    for x in [7, 10, 12]:
        d.line([(x, 9), (x, 21)], fill=hex_rgba("#3c523e"))
    d.rectangle([4, 6, 15, 9], fill=hex_rgba("#38423b"))
    save(im, "prop_trash_bin.png")

    # 6. Town Notice Board (38x38)
    im = Image.new("RGBA", (38, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 19, 34, 13, 3, SHADOW)
    d.rectangle([8, 22, 11, 34], fill=hex_rgba("#633b20"))
    d.rectangle([26, 22, 29, 34], fill=hex_rgba("#633b20"))
    # Board frame & cork
    d.rectangle([4, 6, 33, 24], fill=hex_rgba("#7a4a26"))
    d.rectangle([6, 8, 31, 22], fill=hex_rgba("#c99863"))
    # Little wooden roof
    d.rectangle([2, 3, 35, 7], fill=hex_rgba("#9c4433"))
    d.rectangle([3, 4, 34, 5], fill=hex_rgba("#c25c46"))
    # Colorful pinned flyers
    d.rectangle([8, 10, 14, 17], fill=hex_rgba("#fff6db"))
    d.rectangle([16, 11, 22, 19], fill=hex_rgba("#d4f0ff"))
    d.rectangle([24, 10, 29, 16], fill=hex_rgba("#ffe08a"))
    im.putpixel((11, 10), hex_rgba("#d93232"))
    im.putpixel((19, 11), hex_rgba("#3875b5"))
    save(im, "prop_notice_board.png")

    # 7. Village Bus Stop Shelter (64x48)
    im = Image.new("RGBA", (64, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 32, 42, 28, 4, SHADOW)
    # Back glass panel + steel posts
    d.rectangle([8, 16, 55, 38], fill=hex_rgba("#a8dff5"))
    d.rectangle([10, 18, 53, 36], fill=hex_rgba("#cceeff"))
    d.line([(14, 24), (22, 18)], fill=hex_rgba("#ffffff"))
    d.line([(36, 26), (44, 18)], fill=hex_rgba("#ffffff"))
    for px0 in [6, 30, 54]:
        d.rectangle([px0, 12, px0 + 3, 42], fill=hex_rgba("#385678"))
    # Inner bench
    d.rectangle([12, 33, 51, 38], fill=hex_rgba("#a86b3a"))
    # Sloped blue roof
    d.rectangle([4, 6, 59, 15], fill=hex_rgba("#2f6496"))
    d.rectangle([5, 7, 58, 10], fill=hex_rgba("#4c8cc7"))
    # Bus sign pole
    d.rectangle([58, 12, 60, 42], fill=hex_rgba("#cfd6de"))
    d.rectangle([55, 6, 63, 14], fill=hex_rgba("#2d6ec4"))
    d.rectangle([57, 8, 61, 12], fill=hex_rgba("#ffffff"))
    save(im, "prop_bus_stop.png")

    # 8. Ornate Wrought-Iron Street Lamp (22x48)
    im = Image.new("RGBA", (22, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 11, 44, 6, 2, SHADOW)
    d.rectangle([8, 39, 13, 44], fill=hex_rgba("#2b303a"))
    d.rectangle([10, 14, 11, 40], fill=hex_rgba("#3b424f"))
    # Lantern head
    d.rectangle([7, 6, 14, 14], fill=hex_rgba("#ffe48a"))
    d.rectangle([8, 7, 13, 12], fill=hex_rgba("#fff7cc"))
    d.polygon([(5, 6), (11, 2), (17, 6)], fill=hex_rgba("#252a33"))
    d.rectangle([6, 14, 15, 16], fill=hex_rgba("#252a33"))
    save(im, "prop_lamp.png")

    # 9. Stacked Tire Pile (34x32)
    im = Image.new("RGBA", (34, 32), (0, 0, 0, 0))
    ellipse(im, 17, 27, 14, 4, SHADOW)
    # Back stack of 3 tires
    for ty in [23, 17, 11]:
        ellipse(im, 13, ty, 9, 4, hex_rgba("#21242b"))
        ellipse(im, 13, ty - 1, 7, 2, hex_rgba("#3c414d"))
        ellipse(im, 13, ty - 1, 3, 1, hex_rgba("#16181c"))
    # Leaning front tire
    ellipse(im, 24, 21, 7, 7, hex_rgba("#21242b"))
    ellipse(im, 24, 21, 5, 5, hex_rgba("#3b404c"))
    ellipse(im, 24, 21, 3, 3, hex_rgba("#8e96a3"))
    save(im, "prop_tires.png")

    # 10. Oil Barrels & Wooden Pallet (44x34)
    im = Image.new("RGBA", (44, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 22, 29, 19, 4, SHADOW)
    # Wooden pallet underneath
    d.rectangle([4, 23, 39, 30], fill=hex_rgba("#9c6838"))
    for y in [24, 27]:
        d.line([(5, y), (38, y)], fill=hex_rgba("#c28952"))
    # Blue & red steel oil barrels
    for bx, col, stripe in [(7, "#2f6aa8", "#dce6f2"), (23, "#c4382d", "#f0be3c")]:
        d.rounded_rectangle([bx, 7, bx + 13, 26], radius=2, fill=hex_rgba(col))
        d.rectangle([bx + 1, 8, bx + 4, 25], fill=hue_shift(hex_rgba(col), 24))
        d.rectangle([bx, 13, bx + 13, 16], fill=hex_rgba(stripe))
        ellipse(im, bx + 6, 8, 6, 2, hue_shift(hex_rgba(col), -22))
    save(im, "prop_barrels.png")

    # 11. Industrial Steel Dumpster (48x34)
    im = Image.new("RGBA", (48, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 24, 29, 21, 4, SHADOW)
    d.rectangle([6, 12, 41, 29], fill=hex_rgba("#376346"))
    d.rectangle([7, 13, 40, 17], fill=hex_rgba("#4c855e"))
    for rx in [14, 24, 34]:
        d.line([(rx, 14), (rx, 28)], fill=hex_rgba("#264731"))
    # Hinged dark lid
    d.polygon([(4, 12), (9, 5), (39, 5), (43, 12)], fill=hex_rgba("#293038"))
    d.line([(10, 7), (38, 7)], fill=hex_rgba("#434d59"))
    save(im, "prop_dumpster.png")

    # 12. Iconic Turkish Sanayi Tea Table & Wooden Stools (40x32)
    im = Image.new("RGBA", (40, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 20, 26, 16, 4, SHADOW)
    # 2 tiny wooden tabure stools
    for sx in [5, 29]:
        d.rectangle([sx, 16, sx + 6, 20], fill=hex_rgba("#b5763f"))
        d.rectangle([sx + 1, 20, sx + 2, 26], fill=hex_rgba("#754621"))
        d.rectangle([sx + 4, 20, sx + 5, 26], fill=hex_rgba("#754621"))
    # Low square sanayi tea table
    d.rectangle([14, 12, 26, 20], fill=hex_rgba("#c98c52"))
    d.rectangle([15, 13, 25, 18], fill=hex_rgba("#e0a66c"))
    d.rectangle([15, 20, 17, 27], fill=hex_rgba("#754621"))
    d.rectangle([23, 20, 25, 27], fill=hex_rgba("#754621"))
    # 2 tiny ince-belli Turkish tea glasses!
    for gx in [17, 22]:
        d.rectangle([gx, 13, gx + 2, 16], fill=hex_rgba("#b8291f"))
        im.putpixel((gx, 13), hex_rgba("#ffefc7"))
    save(im, "prop_tea_stools.png")

    # 13. Spare Engine Block on Pallet (38x30)
    im = Image.new("RGBA", (38, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 19, 25, 15, 3, SHADOW)
    d.rectangle([5, 20, 32, 26], fill=hex_rgba("#9c6838"))
    # Cast aluminum engine block & cylinder head
    d.rectangle([10, 9, 27, 22], fill=hex_rgba("#7c8694"))
    d.rectangle([12, 7, 25, 12], fill=hex_rgba("#aeb8c7"))
    for cx in [14, 18, 22]:
        d.rectangle([cx, 8, cx + 2, 11], fill=hex_rgba("#4b525e"))
    d.rectangle([8, 14, 11, 19], fill=hex_rgba("#b8362c"))  # pulley/cover
    save(im, "prop_engine_pallet.png")

    # 14. Orange Safety Traffic Cone (16x20)
    im = Image.new("RGBA", (16, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 8, 17, 5, 2, SHADOW)
    d.rectangle([3, 15, 12, 18], fill=hex_rgba("#d9531e"))
    d.polygon([(4, 15), (7, 4), (9, 4), (12, 15)], fill=hex_rgba("#ff6a26"))
    d.rectangle([6, 9, 10, 11], fill=hex_rgba("#ffffff"))
    save(im, "prop_cone.png")

    # 15. Red Industrial Air Compressor (30x34)
    im = Image.new("RGBA", (30, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 15, 29, 11, 3, SHADOW)
    d.rounded_rectangle([6, 15, 23, 27], radius=5, fill=hex_rgba("#c9322b"))
    d.rounded_rectangle([8, 16, 21, 19], radius=2, fill=hex_rgba("#eb5a50"))
    d.rectangle([10, 9, 19, 15], fill=hex_rgba("#383e47"))  # motor head
    ellipse(im, 14, 11, 2, 2, hex_rgba("#f0f4f8"))  # pressure gauge
    save(im, "prop_compressor.png")

    # 16. Cozy Home Veggie Garden Patch (52x34)
    im = Image.new("RGBA", (52, 34), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Raised timber garden bed
    d.rectangle([3, 8, 48, 30], fill=hex_rgba("#7a4a26"))
    d.rectangle([5, 10, 46, 28], fill=hex_rgba("#613d24"))
    for row in [13, 21]:
        d.line([(7, row + 3), (44, row + 3)], fill=hex_rgba("#4a2d19"))
        for px0 in range(10, 43, 8):
            ellipse(im, px0, row, 4, 3, hex_rgba("#3a8538"))
            ellipse(im, px0, row - 1, 2, 2, hex_rgba("#64bd4b"))
            im.putpixel((px0 + 1, row), hex_rgba("#e63939"))  # ripe tomato!
            im.putpixel((px0 - 1, row + 1), hex_rgba("#e63939"))
    save(im, "prop_veggie_patch.png")

    # 17. Stardew Mailbox (20x32)
    im = Image.new("RGBA", (20, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 10, 28, 5, 2, SHADOW)
    d.rectangle([9, 14, 11, 28], fill=hex_rgba("#7a4a26"))
    d.rounded_rectangle([4, 6, 16, 15], radius=3, fill=hex_rgba("#467ab0"))
    d.rectangle([5, 7, 15, 10], fill=hex_rgba("#68a1db"))
    d.rectangle([14, 5, 16, 11], fill=hex_rgba("#d93232"))  # red flag
    save(im, "prop_mailbox.png")

    # 18. Stacked Firewood Pile (38x26)
    im = Image.new("RGBA", (38, 26), (0, 0, 0, 0))
    ellipse(im, 19, 22, 16, 3, SHADOW)
    for ly, count, xoff in [(19, 5, 7), (14, 4, 10), (9, 3, 13)]:
        for i in range(count):
            lx = xoff + i * 6
            ellipse(im, lx, ly, 3, 3, hex_rgba("#6e4124"))
            ellipse(im, lx, ly, 2, 2, hex_rgba("#d9a971"))
    save(im, "prop_woodpile.png")

    # 19. Stone Garden Well (40x44)
    im = Image.new("RGBA", (40, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 20, 38, 15, 4, SHADOW)
    # Stone well ring
    ellipse(im, 20, 33, 13, 6, hex_rgba("#78746e"))
    ellipse(im, 20, 28, 13, 6, hex_rgba("#a8a39b"))
    ellipse(im, 20, 28, 9, 4, hex_rgba("#2c6b99"))
    # Posts & cute shingled well roof
    d.rectangle([9, 14, 11, 28], fill=hex_rgba("#6e4124"))
    d.rectangle([29, 14, 31, 28], fill=hex_rgba("#6e4124"))
    d.polygon([(4, 16), (20, 4), (36, 16)], fill=hex_rgba("#a84332"))
    d.line([(8, 13), (32, 13)], fill=hex_rgba("#cf604c"))
    save(im, "prop_well.png")

    # 20. Gas Station Fuel Island (64x38)
    im = Image.new("RGBA", (64, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 32, 33, 28, 4, SHADOW)
    # Raised yellow-curbed concrete island
    d.rounded_rectangle([4, 24, 59, 34], radius=4, fill=hex_rgba("#b8bfc9"))
    d.rounded_rectangle([5, 25, 58, 30], radius=3, fill=hex_rgba("#dfe5ed"))
    d.rectangle([6, 31, 57, 33], fill=hex_rgba("#e8b835"))
    # Twin retro fuel pumps
    for px0 in [13, 39]:
        d.rounded_rectangle([px0, 5, px0 + 12, 28], radius=2, fill=hex_rgba("#cf342b"))
        d.rectangle([px0 + 1, 6, px0 + 4, 27], fill=hex_rgba("#eb564b"))
        d.rectangle([px0 + 2, 8, px0 + 10, 14], fill=hex_rgba("#e6f7ff"))  # digital readout
        d.rectangle([px0 + 3, 10, px0 + 9, 12], fill=hex_rgba("#243038"))
        # Black fuel hose curve
        d.line([(px0 + 12, 12), (px0 + 15, 18), (px0 + 12, 23)], fill=hex_rgba("#1f2229"))
    save(im, "prop_fuel_island.png")

    # 21. KoçPetrol Price Totem Sign (26x50)
    im = Image.new("RGBA", (26, 50), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 13, 46, 8, 2, SHADOW)
    d.rectangle([10, 34, 15, 46], fill=hex_rgba("#525966"))
    d.rounded_rectangle([4, 4, 21, 36], radius=3, fill=hex_rgba("#e08b22"))
    d.rectangle([6, 6, 19, 13], fill=hex_rgba("#ffffff"))
    d.rectangle([6, 15, 19, 23], fill=hex_rgba("#1c222b"))
    d.rectangle([8, 18, 17, 20], fill=hex_rgba("#45ff7a"))  # glowing green LED price
    d.rectangle([6, 25, 19, 33], fill=hex_rgba("#1c222b"))
    d.rectangle([8, 28, 17, 30], fill=hex_rgba("#ff6352"))
    save(im, "prop_totem.png")

    # 22. Riverbank Reeds & Cattails (24x28)
    im = Image.new("RGBA", (24, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for rx, h, cattail in [(5, 18, True), (9, 14, False), (13, 20, True), (17, 15, False), (20, 16, True)]:
        d.line([(rx, 26), (rx + (1 if cattail else -1), 26 - h)], fill=hex_rgba("#3b8036"))
        if cattail:
            d.rectangle([rx, 26 - h - 2, rx + 2, 26 - h + 3], fill=hex_rgba("#6e3b1e"))
    save(im, "prop_reeds.png")

    # Build preview sheet of all new props
    sheet = Image.new("RGBA", (720, 340), hex_rgba("#6ea843"))
    names = [
        "prop_bench.png", "prop_flowerbed.png", "prop_cafe_table.png", "prop_bush.png",
        "prop_trash_bin.png", "prop_notice_board.png", "prop_bus_stop.png", "prop_lamp.png",
        "prop_tires.png", "prop_barrels.png", "prop_dumpster.png", "prop_tea_stools.png",
        "prop_engine_pallet.png", "prop_cone.png", "prop_compressor.png", "prop_veggie_patch.png",
        "prop_mailbox.png", "prop_woodpile.png", "prop_well.png", "prop_fuel_island.png",
        "prop_totem.png", "prop_reeds.png",
    ]
    x, y, row_h = 10, 10, 0
    for n in names:
        p = Image.open(os.path.join(OUT_DIR, n))
        p2 = p.resize((p.width * 2, p.height * 2), Image.NEAREST)
        if x + p2.width > 710:
            x = 10
            y += row_h + 10
            row_h = 0
        sheet.alpha_composite(p2, (x, y))
        x += p2.width + 10
        row_h = max(row_h, p2.height)
    sheet.save(os.path.join(PREVIEW_DIR, "props_sheet.png"))
    print("Generated 22 detailed landscaping & sanayi props!")


if __name__ == "__main__":
    build_props()
