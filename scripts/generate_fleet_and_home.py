#!/usr/bin/env python3
"""
High-Detail Vehicle Fleet Redesign (12 distinct vehicles using Lospec-inspired warm pixel palette)
+ Home Furniture & Kitchen Appliance Sprites (Toaster, Oven, Coffee Maker, Aquarium, Bookshelf, Big TV, Luxury Sofa, Art)
+ Extra Building Variants (Kaportacı/Boyacı & Village Cottage) for Stardew-scale crowded maps!
"""

import os
import random
from PIL import Image, ImageDraw

OUT_DIR = "/DATA/AppData/kocvalley/public/assets"
PREVIEW_DIR = "/DATA/AppData/kocvalley/assets_preview"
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
        return (clamp(r + lum * 1.05), clamp(g + lum * 1.0), clamp(b + lum * 0.75), a)
    return (clamp(r + lum * 1.1), clamp(g + lum * 0.98), clamp(b + lum * 0.74), a)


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
# 1. ULTRA-DETAILED 12-VEHICLE PIXEL FLEET (76x44 high-detail top-down facing RIGHT)
# =============================================================================
def draw_detailed_vehicle(
    body_hex,
    kind="sedan",
    rust=False,
    primer=False,
    mint_slx=False,
    taxi=False,
):
    w, h = (76, 44) if kind in ("suv", "pickup", "van") else (72, 40)
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    px = img.load()

    body = hex_rgba("#6b4836") if rust else hex_rgba("#9098a3") if primer else hex_rgba(body_hex)
    hi = hue_shift(body, 30)
    hi2 = hue_shift(body, 54)
    dark = hue_shift(body, -28)
    deep = hue_shift(body, -52)

    # Soft ground contact shadow
    ellipse(img, w // 2, h // 2 + 2, w // 2 - 4, h // 2 - 4, SHADOW)

    x1, x2 = 6, w - 7
    y1, y2 = 7, h - 8

    # Sculpted rubber tires sticking slightly out of wheel arches
    wheel_xs = [x1 + 8, x2 - 19]
    for wx in wheel_xs:
        d.rounded_rectangle([wx, y1 - 3, wx + 11, y1 + 1], radius=1, fill=hex_rgba("#1b1e24"))
        d.rounded_rectangle([wx, y2 - 1, wx + 11, y2 + 3], radius=1, fill=hex_rgba("#1b1e24"))
        d.line([(wx + 2, y1 - 2), (wx + 8, y1 - 2)], fill=hex_rgba("#3b404d"))
        d.line([(wx + 2, y2 + 2), (wx + 8, y2 + 2)], fill=hex_rgba("#3b404d"))

    # Main chassis with multi-tone metallic gradient
    rad = 2 if kind in ("classic", "van", "pickup") else 5 if kind == "sport" else 4
    d.rounded_rectangle([x1, y1, x2, y2], radius=rad, fill=body)
    d.rectangle([x1 + 3, y1 + 1, x2 - 3, y1 + 4], fill=hi)
    d.rectangle([x1 + 4, y1 + 1, x2 - 5, y1 + 2], fill=hi2)
    d.rectangle([x1 + 3, y2 - 4, x2 - 3, y2 - 1], fill=dark)
    d.rectangle([x1 + 4, y2 - 2, x2 - 4, y2 - 1], fill=deep)

    # Sculpted fender arches
    for wx in wheel_xs:
        d.line([(wx, y1 + 1), (wx + 11, y1 + 1)], fill=dark)
        d.line([(wx, y2 - 1), (wx + 11, y2 - 1)], fill=deep)

    # Chrome / Matte Bumpers
    bump_col = hex_rgba("#cfd6de") if kind in ("classic", "pickup") and not rust else hex_rgba("#292d36")
    d.rectangle([x1 - 2, y1 + 4, x1 + 1, y2 - 4], fill=bump_col)
    d.rectangle([x2 - 1, y1 + 4, x2 + 2, y2 - 4], fill=bump_col)

    # Cabin, Glass & Interior Details by Vehicle Type!
    glass = hex_rgba("#4c5b63") if rust else hex_rgba("#4ca3cf")
    glass_hi = hex_rgba("#6a7a82") if rust else hex_rgba("#b5ebff")
    glass_dark = hue_shift(glass, -34)

    if kind == "pickup":
        # Open wooden cargo bed on left half + sturdy cab on right!
        d.rectangle([x1 + 3, y1 + 3, 35, y2 - 3], fill=hex_rgba("#4a3322"))
        for by in range(y1 + 5, y2 - 3, 4):
            d.line([(x1 + 4, by), (34, by)], fill=hex_rgba("#754e2e"))
        # Cargo box & spare tire inside pickup bed!
        d.rectangle([x1 + 6, y1 + 6, x1 + 16, y1 + 15], fill=hex_rgba("#c99153"))
        ellipse(img, x1 + 22, y2 - 9, 5, 5, hex_rgba("#22252c"))
        ellipse(img, x1 + 22, y2 - 9, 2, 2, hex_rgba("#9ca6b3"))
        rx1, rx2 = 37, 51
        d.rectangle([rx2 - 1, y1 + 3, rx2 + 7, y2 - 3], fill=glass)
        d.rectangle([rx1 - 2, y1 + 4, rx1 + 1, y2 - 4], fill=glass_dark)
        d.rectangle([rx1, y1 + 4, rx2, y2 - 4], fill=hi)
        d.rectangle([rx1 + 2, y1 + 5, rx2 - 2, y1 + 9], fill=hi2)
    elif kind == "van":
        # Long commercial delivery van roof with ribbing + large panoramic windshield!
        rx1, rx2 = x1 + 5, x2 - 13
        d.rectangle([rx2 - 2, y1 + 3, rx2 + 8, y2 - 3], fill=glass)
        d.rectangle([rx1, y1 + 3, rx2, y2 - 3], fill=hi)
        for ry in range(y1 + 6, y2 - 4, 5):
            d.line([(rx1 + 4, ry), (rx2 - 4, ry)], fill=body)
        # Side delivery stripe
        d.rectangle([rx1 + 3, y1 + 2, rx2 - 2, y1 + 3], fill=hex_rgba("#e08b22"))
        d.rectangle([rx1 + 3, y2 - 3, rx2 - 2, y2 - 2], fill=hex_rgba("#e08b22"))
    else:
        if kind == "suv":
            rx1, rx2 = 14, 48
        elif kind == "hatchback":
            rx1, rx2 = 12, 43
        elif kind == "sport":
            rx1, rx2 = 19, 44
        else:
            rx1, rx2 = 17, 45

        # Rear glass, side windows, and wide curved front windshield
        d.rectangle([rx1 - 6, y1 + 4, rx1 + 2, y2 - 4], fill=glass_dark)
        d.rectangle([rx2 - 2, y1 + 3, rx2 + 8, y2 - 3], fill=glass)
        # Subtle seat headrests visible inside windshield!
        if not rust:
            d.rectangle([rx2 - 1, y1 + 7, rx2 + 2, y1 + 11], fill=hex_rgba("#2f3b47"))
            d.rectangle([rx2 - 1, y2 - 11, rx2 + 2, y2 - 7], fill=hex_rgba("#2f3b47"))
            # Windshield wipers & bright diagonal sky reflection
            d.line([(rx2 + 1, y1 + 5), (rx2 + 6, y1 + 10)], fill=glass_hi)
            d.line([(rx2 + 1, y1 + 9), (rx2 + 6, y1 + 14)], fill=glass_hi)
            d.line([(rx2 + 6, y1 + 7), (rx2 + 4, y1 + 12)], fill=hex_rgba("#22262e"))
            d.line([(rx2 + 6, y2 - 13), (rx2 + 4, y2 - 8)], fill=hex_rgba("#22262e"))

        # Roof panel with 3D metallic highlight
        d.rounded_rectangle([rx1, y1 + 4, rx2, y2 - 4], radius=2, fill=hi)
        d.rectangle([rx1 + 3, y1 + 5, rx2 - 3, y1 + 9], fill=hi2)
        d.rectangle([rx1 + 3, y2 - 8, rx2 - 3, y2 - 5], fill=body)

        # Side mirrors
        d.rectangle([rx2 + 2, y1, rx2 + 6, y1 + 3], fill=dark)
        d.rectangle([rx2 + 2, y2 - 3, rx2 + 6, y2], fill=dark)

        # SUV Roof Rack + Rear Mounted Spare Wheel!
        if kind == "suv":
            d.rectangle([rx1 + 4, y1 + 6, rx2 - 4, y2 - 6], outline=hex_rgba("#2b303a"), width=2)
            for bx in range(rx1 + 10, rx2 - 6, 8):
                d.line([(bx, y1 + 6), (bx, y2 - 6)], fill=hex_rgba("#2b303a"))
            d.rectangle([x1 - 4, h // 2 - 6, x1, h // 2 + 6], fill=hex_rgba("#1e2026"))

        # Sport GT Hood Vents, Racing Stripes & Carbon Rear Wing!
        if kind == "sport":
            mid_y = h // 2
            d.rectangle([x1 + 3, mid_y - 3, x2 - 2, mid_y - 1], fill=hex_rgba("#ffffff"))
            d.rectangle([x1 + 3, mid_y + 1, x2 - 2, mid_y + 3], fill=hex_rgba("#ffffff"))
            d.rectangle([rx2 + 10, y1 + 7, rx2 + 14, y1 + 10], fill=hex_rgba("#22252c"))
            d.rectangle([rx2 + 10, y2 - 10, rx2 + 14, y2 - 7], fill=hex_rgba("#22252c"))
            d.rectangle([x1 + 1, y1 + 2, x1 + 5, y2 - 2], fill=hex_rgba("#1b1d24"))

        # Iconic Turkish Yellow TAXI roof sign & checkered strip!
        if taxi:
            mid_y = h // 2
            d.rectangle([rx1 + 8, mid_y - 5, rx1 + 16, mid_y + 5], fill=hex_rgba("#ffffff"))
            d.rectangle([rx1 + 9, mid_y - 4, rx1 + 15, mid_y + 4], fill=hex_rgba("#ffea70"))
            d.rectangle([rx1 + 11, mid_y - 3, rx1 + 13, mid_y + 3], fill=hex_rgba("#1f2026"))
            for tx in range(x1 + 10, x2 - 10, 4):
                col = hex_rgba("#1a1c21") if ((tx // 4) % 2 == 0) else hex_rgba("#ffffff")
                d.rectangle([tx, y1 + 2, tx + 2, y1 + 3], fill=col)
                d.rectangle([tx, y2 - 3, tx + 2, y2 - 2], fill=col)

        # Mint Restored Tofaş Doğan SLX Chrome Trim & Lip Spoiler!
        if mint_slx:
            d.rectangle([x1 + 1, y1 + 4, x1 + 4, y2 - 4], fill=hex_rgba("#1e2026"))
            d.line([(x1 + 6, y1 + 3), (x2 - 6, y1 + 3)], fill=hex_rgba("#e6edf5"))
            d.line([(x1 + 6, y2 - 3), (x2 - 6, y2 - 3)], fill=hex_rgba("#e6edf5"))

    # Sculpted Hood Creases & Front Grille
    hood_x = x2 - 14
    d.line([(hood_x, y1 + 6), (x2 - 4, y1 + 6)], fill=dark)
    d.line([(hood_x, y2 - 6), (x2 - 4, y2 - 6)], fill=dark)
    d.rectangle([x2 - 2, h // 2 - 5, x2, h // 2 + 5], fill=hex_rgba("#242830"))

    # Dual Headlights + Amber Turn Signals + Taillights
    d.rectangle([x2 - 3, y1 + 4, x2, y1 + 10], fill=hex_rgba("#fff8c7"))
    d.rectangle([x2 - 3, y2 - 10, x2, y2 - 4], fill=hex_rgba("#fff8c7"))
    d.rectangle([x2 - 3, y1 + 2, x2, y1 + 4], fill=hex_rgba("#f59725"))
    d.rectangle([x2 - 3, y2 - 4, x2, y2 - 2], fill=hex_rgba("#f59725"))
    d.rectangle([x1, y1 + 4, x1 + 3, y1 + 10], fill=hex_rgba("#d92929"))
    d.rectangle([x1, y2 - 10, x1 + 3, y2 - 4], fill=hex_rgba("#d92929"))

    # Rust / Wreck damage on Grandpa's scrap Doğan SLX
    if rust:
        rng = random.Random(99)
        for _ in range(46):
            rx = rng.randint(x1 + 4, x2 - 5)
            ry = rng.randint(y1 + 3, y2 - 4)
            px[rx, ry] = hex_rgba("#9c4921") if rng.random() < 0.55 else hex_rgba("#4a2616")
        d.rectangle([x2 - 8, y1 + 2, x2, y1 + 10], fill=hex_rgba("#382319"))
        d.line([(44, y1 + 6), (51, y1 + 18)], fill=hex_rgba("#dce8f0"))
        d.line([(50, y1 + 8), (44, y1 + 17)], fill=hex_rgba("#dce8f0"))

    return add_outline(img)


def generate_vehicle_fleet():
    draw_detailed_vehicle("#b82925", kind="classic", rust=True).save(os.path.join(OUT_DIR, "v_dogan_scrap.png"))
    draw_detailed_vehicle("#9098a3", kind="classic", primer=True).save(os.path.join(OUT_DIR, "v_dogan_mid.png"))
    draw_detailed_vehicle("#cf2823", kind="classic", mint_slx=True).save(os.path.join(OUT_DIR, "v_dogan_mint.png"))
    draw_detailed_vehicle("#e6e9ed", kind="hatchback").save(os.path.join(OUT_DIR, "v_hatchback.png"))
    draw_detailed_vehicle("#e6e9ed", kind="sedan").save(os.path.join(OUT_DIR, "v_sedan.png"))
    draw_detailed_vehicle("#e6e9ed", kind="suv").save(os.path.join(OUT_DIR, "v_suv.png"))
    draw_detailed_vehicle("#f0b829", kind="sport").save(os.path.join(OUT_DIR, "v_sport.png"))
    draw_detailed_vehicle("#e6e9ed", kind="pickup").save(os.path.join(OUT_DIR, "v_pickup.png"))
    draw_detailed_vehicle("#eef2f5", kind="van").save(os.path.join(OUT_DIR, "v_van.png"))
    draw_detailed_vehicle("#f5c22c", kind="sedan", taxi=True).save(os.path.join(OUT_DIR, "v_taxi.png"))
    draw_detailed_vehicle("#2b6cb0", kind="classic", mint_slx=True).save(os.path.join(OUT_DIR, "v_classic_coupe.png"))


# =============================================================================
# 2. HOME APPLIANCES & DECORATIVE ITEMS (Toaster, Oven, Espresso, Bookshelf, Aquarium, Big TV, Luxury Sofa)
# =============================================================================
def generate_home_upgrades():
    def save(img, name):
        add_outline(img).save(os.path.join(OUT_DIR, name))

    # 1. Tost Makinesi (26x24)
    im = Image.new("RGBA", (26, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 13, 20, 10, 3, SHADOW)
    d.rounded_rectangle([4, 9, 21, 19], radius=3, fill=hex_rgba("#c9342b"))
    d.rounded_rectangle([5, 10, 20, 14], radius=2, fill=hex_rgba("#eb5a4f"))
    d.rectangle([6, 15, 19, 17], fill=hex_rgba("#2b2f38"))  # grill plates
    d.rectangle([8, 19, 17, 21], fill=hex_rgba("#1e2026"))  # handle
    im.putpixel((18, 12), hex_rgba("#52ff7a"))  # power LED
    save(im, "home_toaster.png")

    # 2. Ankastre Fırın / Mini Oven (36x38)
    im = Image.new("RGBA", (36, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 18, 34, 14, 3, SHADOW)
    d.rounded_rectangle([4, 6, 31, 33], radius=3, fill=hex_rgba("#cfd6de"))
    d.rectangle([6, 8, 29, 13], fill=hex_rgba("#2b3038"))  # control panel
    for kx in [9, 14, 19]:
        d.rectangle([kx, 9, kx + 2, 11], fill=hex_rgba("#f0be3c"))
    d.rectangle([23, 9, 27, 11], fill=hex_rgba("#52ff7a"))
    # Glowing warm oven window with golden pastry inside!
    d.rectangle([7, 15, 28, 30], fill=hex_rgba("#382b24"))
    d.rectangle([9, 17, 26, 28], fill=hex_rgba("#ff9b38"))
    d.rectangle([11, 22, 24, 26], fill=hex_rgba("#d97828"))
    d.rectangle([10, 14, 25, 16], fill=hex_rgba("#eef4fa"))  # steel handle
    save(im, "home_oven.png")

    # 3. Filtre Kahve & Espresso Makinesi (24x30)
    im = Image.new("RGBA", (24, 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 12, 26, 8, 2, SHADOW)
    d.rounded_rectangle([4, 5, 19, 25], radius=2, fill=hex_rgba("#363b45"))
    d.rectangle([6, 7, 17, 12], fill=hex_rgba("#c9382c"))
    d.rectangle([8, 15, 15, 23], fill=hex_rgba("#241712"))  # glass carafe with coffee
    d.rectangle([9, 18, 14, 22], fill=hex_rgba("#6e3a1e"))
    im.putpixel((15, 9), hex_rgba("#52ff7a"))
    save(im, "home_espresso.png")

    # 4. Ahşap Kitaplık (48x52)
    im = Image.new("RGBA", (48, 52), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 24, 48, 20, 3, SHADOW)
    d.rectangle([4, 4, 43, 47], fill=hex_rgba("#6e4124"))
    d.rectangle([6, 6, 41, 45], fill=hex_rgba("#4a2b17"))
    cols = ["#d93b32", "#3875b5", "#4ca346", "#f0be3c", "#9b4dca", "#e8782c"]
    for sy in [16, 29, 42]:
        d.rectangle([6, sy, 41, sy + 2], fill=hex_rgba("#8f5934"))
        for bx in range(8, 38, 5):
            bh = 7 + ((bx + sy) % 3)
            d.rectangle([bx, sy - bh, bx + 3, sy - 1], fill=hex_rgba(cols[(bx + sy) % len(cols)]))
    save(im, "home_bookshelf.png")

    # 5. Işıklı Akvaryum (56x42)
    im = Image.new("RGBA", (56, 42), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 28, 38, 24, 3, SHADOW)
    d.rectangle([4, 24, 51, 38], fill=hex_rgba("#5c3820"))  # wooden stand
    d.rectangle([5, 6, 50, 26], fill=hex_rgba("#24303d"))
    d.rectangle([7, 8, 48, 24], fill=hex_rgba("#3eb5e8"))   # glowing turquoise tank
    d.rectangle([7, 21, 48, 24], fill=hex_rgba("#d9b97e"))  # sand
    # Seaweed & colorful tiny orange/yellow fish!
    for sx in [12, 38, 43]:
        d.line([(sx, 22), (sx, 14)], fill=hex_rgba("#38a84b"), width=2)
    d.rectangle([18, 13, 23, 16], fill=hex_rgba("#ff7a26"))
    d.rectangle([30, 16, 35, 19], fill=hex_rgba("#ffe047"))
    d.line([(9, 9), (46, 9)], fill=hex_rgba("#c2f3ff"))  # LED tank light
    save(im, "home_aquarium.png")

    # 6. Geniş Ekran Akıllı TV (64x46)
    im = Image.new("RGBA", (64, 46), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 32, 41, 28, 3, SHADOW)
    d.rectangle([4, 28, 59, 41], fill=hex_rgba("#5c361e"))
    d.rectangle([6, 30, 57, 39], fill=hex_rgba("#824f2e"))
    d.rectangle([8, 6, 55, 29], fill=hex_rgba("#1e222b"))
    d.rectangle([10, 8, 53, 26], fill=hex_rgba("#4895d9"))
    d.rectangle([10, 18, 53, 26], fill=hex_rgba("#52a846"))
    d.line([(13, 12), (22, 9)], fill=hex_rgba("#b8ebff"))
    save(im, "home_big_tv.png")

    # 7. Lüks Köşe Koltuk (82x42)
    im = Image.new("RGBA", (82, 42), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    ellipse(im, 41, 36, 36, 4, SHADOW)
    d.rounded_rectangle([4, 6, 77, 32], radius=5, fill=hex_rgba("#2b5678"))
    d.rounded_rectangle([6, 8, 75, 17], radius=4, fill=hex_rgba("#3f78a6"))
    d.rectangle([10, 16, 71, 29], fill=hex_rgba("#5293c4"))
    d.rounded_rectangle([54, 18, 77, 38], radius=4, fill=hex_rgba("#5293c4"))  # L chaise
    for px0, col in [(13, "#f5cf58"), (34, "#e86452"), (58, "#f5cf58")]:
        d.rounded_rectangle([px0, 12, px0 + 9, 20], radius=2, fill=hex_rgba(col))
    save(im, "home_luxury_sofa.png")

    # 8. Village Cottage Building (for Stardew-scale crowded neighborhood streets!)
    b = Image.new("RGBA", (128, 104), (0, 0, 0, 0))
    bd = ImageDraw.Draw(b)
    bd.rectangle([10, 42, 118, 96], fill=hex_rgba("#e8d9c0"))
    bd.rectangle([10, 90, 118, 96], fill=hex_rgba("#827e76"))
    bd.rectangle([4, 10, 124, 44], fill=hex_rgba("#5c7348"))  # mossy sage village roof
    for ry in range(14, 42, 5):
        bd.line([(5, ry), (123, ry)], fill=hex_rgba("#3e522f"))
    bd.rectangle([54, 66, 74, 96], fill=hex_rgba("#7a4a26"))
    bd.rectangle([22, 56, 42, 74], fill=hex_rgba("#ffe08a"))
    bd.rectangle([86, 56, 106, 74], fill=hex_rgba("#ffe08a"))
    save(b, "b_cottage.png")

    # Preview sheet
    sheet = Image.new("RGBA", (820, 400), hex_rgba("#6ea843"))
    vehs = [
        "v_dogan_scrap.png", "v_dogan_mid.png", "v_dogan_mint.png", "v_hatchback.png",
        "v_sedan.png", "v_suv.png", "v_sport.png", "v_pickup.png", "v_van.png",
        "v_taxi.png", "v_classic_coupe.png",
    ]
    x, y = 12, 12
    for v in vehs:
        im = Image.open(os.path.join(OUT_DIR, v))
        im2 = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        if x + im2.width > 805:
            x = 12
            y += 92
        sheet.alpha_composite(im2, (x, y))
        x += im2.width + 10

    items = [
        "home_toaster.png", "home_oven.png", "home_espresso.png",
        "home_bookshelf.png", "home_aquarium.png", "home_big_tv.png", "home_luxury_sofa.png",
    ]
    x, y = 12, 295
    for it in items:
        im = Image.open(os.path.join(OUT_DIR, it))
        sheet.alpha_composite(im, (x, y))
        x += im.width + 14

    sheet.save(os.path.join(PREVIEW_DIR, "fleet_and_home_sheet.png"))
    print("Generated 11 detailed vehicles + 7 home appliances/furniture + cottage!")


if __name__ == "__main__":
    generate_vehicle_fleet()
    generate_home_upgrades()
