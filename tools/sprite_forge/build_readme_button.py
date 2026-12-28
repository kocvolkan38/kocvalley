#!/usr/bin/env python3
"""
Builds a KocValley pixel-art 'TARAYICIDA OYNA (WEB)' button for the GitHub README homepage.
Output: docs/assets/play_web_button.png (340x68 @ 2x crisp nearest-neighbor = 680x136).
Matches art_style.md: #23150e outline, wood-and-brass bevelled frame, emerald play badge,
KocValley PixelFont Turkish glyphs.
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image, ImageDraw
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprite_forge"))
from build_boot_splash import (
    OUT, WOOD_DK, WOOD_MD, WOOD_LT, BRASS_DK, BRASS, BRASS_HI, CREAM,
    CHECK_DK, CHECK_LT, glyph_bitmap,
)

OUT_PATH = ROOT / "docs" / "assets" / "play_web_button.png"
W, H = 310, 62

GREEN_DK = (22, 86, 40, 255)
GREEN_MD = (36, 134, 62, 255)
GREEN_LT = (68, 184, 86, 255)
GREEN_HI = (146, 232, 138, 255)


def draw_text_at(
    img: Image.Image,
    x0: int,
    cy: int,
    text: str,
    scale: int,
    fill: tuple[int, int, int, int],
    hi_fill: tuple[int, int, int, int] | None = None,
    tracking: int = 1,
    bold: bool = False,
) -> int:
    glyphs = [glyph_bitmap(ch) for ch in text]
    extra = 1 if bold else 0
    start_y = cy - (7 * scale) // 2
    fg: set[tuple[int, int]] = set()
    hi: set[tuple[int, int]] = set()
    cx = 0
    for pts, gw in glyphs:
        for gx, gy in pts:
            for bx in range(1 + extra):
                px_x = x0 + (cx + gx + bx) * scale
                px_y = start_y + gy * scale
                for sy in range(scale):
                    for sx in range(scale):
                        fg.add((px_x + sx, px_y + sy))
                        if hi_fill is not None and gy <= 1 and sy == 0:
                            hi.add((px_x + sx, px_y + sy))
        cx += gw + extra + tracking
    px = img.load()
    for x, y in fg:
        for dx, dy in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1), (0, 2)]:
            tx, ty = x + dx, y + dy
            if 0 <= tx < W and 0 <= ty < H and (tx, ty) not in fg:
                px[tx, ty] = OUT
    for x, y in fg:
        if 0 <= x < W and 0 <= y < H:
            px[x, y] = hi_fill if (x, y) in hi and hi_fill is not None else fill
    return x0 + cx * scale


def build() -> None:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)

    # Drop shadow
    draw.rectangle([4, 6, W - 2, H - 1], fill=(20, 12, 8, 160))

    # Main wood & brass outer body
    x0, y0, x1, y1 = 2, 2, W - 5, H - 5
    draw.rectangle([x0, y0, x1, y1], fill=WOOD_DK, outline=OUT, width=2)
    draw.rectangle([x0 + 2, y0 + 2, x1 - 2, y1 - 2], fill=WOOD_MD)
    # Bevel highlights (light from top-left)
    draw.line([(x0 + 2, y0 + 2), (x1 - 2, y0 + 2)], fill=WOOD_LT)
    draw.line([(x0 + 2, y0 + 3), (x1 - 2, y0 + 3)], fill=WOOD_LT)
    draw.line([(x0 + 2, y0 + 2), (x0 + 2, y1 - 2)], fill=WOOD_LT)
    draw.line([(x0 + 2, y1 - 2), (x1 - 2, y1 - 2)], fill=WOOD_DK)
    draw.line([(x1 - 2, y0 + 2), (x1 - 2, y1 - 2)], fill=WOOD_DK)

    # Inner dark recessed emerald-green action plate (art_style.md: yeşil = onay/başla!)
    px0, py0, px1, py1 = x0 + 6, y0 + 6, x1 - 6, y1 - 6
    draw.rectangle([px0, py0, px1, py1], fill=GREEN_MD, outline=OUT, width=2)
    draw.rectangle([px0 + 2, py0 + 2, px1 - 2, py0 + 4], fill=GREEN_LT)
    draw.line([(px0 + 2, py0 + 2), (px1 - 2, py0 + 2)], fill=GREEN_HI)
    draw.rectangle([px0 + 2, py1 - 4, px1 - 2, py1 - 2], fill=GREEN_DK)

    # Checkered micro-accent on right edge of plate
    for r in range(10):
        for c in range(2):
            col = CHECK_LT if (r + c) % 2 == 0 else CHECK_DK
            cx0 = px1 - 12 + c * 4
            cy0 = py0 + 4 + r * 4
            if cy0 + 3 <= py1 - 3:
                draw.rectangle([cx0, cy0, cx0 + 3, cy0 + 3], fill=col)
    draw.line([(px1 - 13, py0 + 2), (px1 - 13, py1 - 2)], fill=OUT)

    # Brass corner brackets & rivets on wood frame
    for rvx, rvy in [(x0 + 4, y0 + 4), (x1 - 4, y0 + 4), (x0 + 4, y1 - 4), (x1 - 4, y1 - 4)]:
        draw.rectangle([rvx - 2, rvy - 2, rvx + 2, rvy + 2], fill=BRASS_DK, outline=OUT)
        draw.rectangle([rvx - 1, rvy - 1, rvx + 1, rvy + 1], fill=BRASS)
        draw.point((rvx - 1, rvy - 1), fill=BRASS_HI)

    # Golden pixel Play badge on left inside green plate
    bx0, by0, bx1, by1 = px0 + 8, py0 + 8, px0 + 38, py1 - 8
    draw.rectangle([bx0, by0, bx1, by1], fill=BRASS, outline=OUT, width=2)
    draw.line([(bx0 + 2, by0 + 2), (bx1 - 2, by0 + 2)], fill=BRASS_HI)
    draw.line([(bx0 + 2, by1 - 2), (bx1 - 2, by1 - 2)], fill=BRASS_DK)
    # Crisp pixel play triangle
    tri_x = bx0 + 10
    tri_cy = (by0 + by1) // 2
    for step in range(11):
        hh = max(0, (10 - step) * 7 // 10)
        draw.line([(tri_x + step, tri_cy - hh), (tri_x + step, tri_cy + hh)], fill=OUT)

    # Main label & sublabel
    draw_text_at(img, bx1 + 14, py0 + 16, "TARAYICIDA OYNA", scale=2, fill=CREAM, hi_fill=(255, 255, 240, 255), tracking=1, bold=False)
    draw_text_at(img, bx1 + 14, py0 + 33, "KOÇVADİSİ • WEB SÜRÜMÜ • TIKLA BAŞLA", scale=1, fill=BRASS_HI, tracking=1, bold=False)

    # Upscale 2x crisp nearest-neighbor for Retina GitHub displays
    out = img.resize((W * 2, H * 2), Image.Resampling.NEAREST)
    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    out.save(OUT_PATH, optimize=True)
    print(f"Wrote {OUT_PATH} ({out.width}x{out.height}, {OUT_PATH.stat().st_size} bytes)")


if __name__ == "__main__":
    build()
