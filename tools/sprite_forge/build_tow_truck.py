#!/usr/bin/env python3
"""Build KocValley's top-down flatbed tow truck (v_tow_truck_0/1.png) via agent-sprite-forge.

Strictly locked to KocValley's 48-color OKLab palette and 1:2 art-pixel grid so an 80x48
player vehicle sits naturally on top of the rear flatbed deck during tow-truck rescue.
"""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SPECS_DIR = ROOT / "tools" / "sprite_forge" / "specs"
FORGE = ROOT / "tools" / "sprite_forge" / "kocvalley_forge.py"
DEST_ANIM = ROOT / "godot" / "assets" / "sprites" / "props_anim"
DEST_ROOT = ROOT / "godot" / "assets" / "sprites"

# Exact colors from tools/sprite_forge/palette_locked/palette.json
PAL = {
    "k": "#23150e",  # outline dark brown
    "d": "#17181d",  # rubber tire / deep black hazard
    "z": "#26262f",  # steel deck recessed / winch drum
    "a": "#48464d",  # flatbed dark steel
    "m": "#8d95a1",  # steel deck highlight / rails
    "q": "#c2d2de",  # chrome bumper / winch cable / bright rail
    "u": "#2f7bbd",  # windshield mid blue
    "s": "#4c617e",  # windshield shadow blue
    "n": "#7df9ff",  # windshield reflection streak
    "g": "#f2b83a",  # cab golden yellow main
    "y": "#f5d138",  # cab bright yellow roof / hazard yellow
    "l": "#ffd98a",  # headlight glow / top cab shine
    "w": "#fff3d6",  # bright beacon core / headlight core
    "o": "#ff9a3c",  # amber beacon glow / turn signal
    "c": "#c9743a",  # cab orange-amber shade
    "r": "#e0463a",  # tail brake lights
}


def make_tow_frame(beacon_phase: int) -> list[str]:
    W, H = 74, 30
    g = [["." for _ in range(W)] for _ in range(H)]

    def rect(x0: int, y0: int, x1: int, y1: int, ch: str) -> None:
        for y in range(max(1, y0), min(H - 1, y1 + 1)):
            for x in range(max(1, x0), min(W - 1, x1 + 1)):
                g[y][x] = ch

    # --- 1) Rear Flatbed Deck (x=2..47, y=4..25) ---
    rect(2, 4, 47, 25, "a")
    # Recessed deck floor with subtle steel slats
    rect(4, 6, 45, 23, "z")
    for y in range(7, 23, 3):
        for x in range(5, 45):
            g[y][x] = "a"
    # Side metallic guard rails (top y=4..5, bottom y=24..25)
    rect(3, 4, 46, 5, "m")
    rect(3, 4, 46, 4, "q")
    rect(3, 24, 46, 25, "a")
    rect(3, 25, 46, 25, "z")
    # Tire tie-down notches along rails
    for x in (9, 19, 29, 39):
        g[5][x] = "z"; g[24][x] = "z"
    # Rear hazard-striped ramp edge (x=2..3, y=5..24) + red tail lights
    for y in range(6, 24):
        g[y][2] = "y" if (y // 2) % 2 == 0 else "d"
        g[y][3] = "d" if (y // 2) % 2 == 0 else "y"
    g[5][2] = "r"; g[6][2] = "r"
    g[23][2] = "r"; g[24][2] = "r"
    # Rear dual-wheel fenders poking top/bottom (x=11..19)
    rect(11, 3, 19, 3, "d")
    rect(11, 26, 19, 26, "d")

    # --- 2) Heavy Winch & Headache Rack behind cab (x=45..49, y=5..24) ---
    rect(46, 5, 48, 24, "m")
    rect(47, 5, 48, 24, "a")
    rect(45, 11, 47, 18, "z")
    for y in range(12, 18, 2):
        g[y][46] = "q"  # wound steel cable

    # --- 3) 90s Utility Truck Cab (x=49..71, y=5..24) ---
    rect(49, 5, 70, 24, "g")
    # Top-left highlight + bottom-right shade
    rect(49, 5, 69, 6, "y")
    rect(49, 23, 69, 24, "c")
    # Front hood / nose slightly tapered (x=66..71)
    rect(66, 6, 71, 23, "g")
    rect(66, 6, 70, 7, "y")
    rect(66, 22, 70, 23, "c")
    # Hood center ridge lines
    for x in range(65, 70):
        g[10][x] = "c"; g[19][x] = "c"
        g[11][x] = "y"; g[18][x] = "y"
    # Chrome front bumper + glowing headlights (x=71)
    rect(71, 7, 71, 22, "q")
    g[7][71] = "o"; g[8][71] = "l"; g[9][71] = "w"; g[10][71] = "l"
    g[19][71] = "l"; g[20][71] = "w"; g[21][71] = "l"; g[22][71] = "o"
    # Front wheels (x=61..67)
    rect(61, 4, 67, 4, "d")
    rect(61, 25, 67, 25, "d")
    # Side wing mirrors (x=59..61)
    rect(59, 3, 61, 4, "y")
    rect(59, 25, 61, 26, "c")

    # Cab windshield (x=60..64, y=7..22)
    rect(60, 7, 64, 22, "s")
    rect(61, 8, 63, 21, "u")
    # Crisp cyan glass reflections (matching KocValley car windshields!)
    g[9][62] = "n"; g[10][61] = "n"; g[11][61] = "n"
    g[16][62] = "n"; g[17][61] = "n"
    # Side cab windows
    rect(52, 6, 59, 6, "s")
    rect(52, 23, 59, 23, "s")
    # Cab roof panel (x=50..59, y=8..21)
    rect(50, 8, 59, 21, "y")
    rect(50, 8, 58, 9, "l")
    rect(51, 20, 59, 21, "g")

    # --- 4) Alternating Roof Emergency Amber Lightbar (x=53..55, y=9..20) ---
    rect(53, 9, 55, 20, "z")
    g[14][54] = "m"; g[15][54] = "m"
    if beacon_phase == 0:
        # Top lamp bright white-amber flash, bottom lamp dim orange
        rect(53, 10, 55, 13, "o")
        g[11][54] = "w"; g[12][54] = "w"; g[11][53] = "l"; g[12][55] = "l"
        rect(53, 16, 55, 19, "c")
        g[17][54] = "o"; g[18][54] = "o"
    else:
        # Bottom lamp bright white-amber flash, top lamp dim orange
        rect(53, 10, 55, 13, "c")
        g[11][54] = "o"; g[12][54] = "o"
        rect(53, 16, 55, 19, "o")
        g[17][54] = "w"; g[18][54] = "w"; g[17][53] = "l"; g[18][55] = "l"

    return ["".join(r) for r in g]


def main() -> int:
    SPECS_DIR.mkdir(parents=True, exist_ok=True)
    f0 = make_tow_frame(0)
    f1 = make_tow_frame(1)
    spec = {
        "schema": "codeart2d.pixelspec.v1",
        "name": "prop_tow_truck",
        "canvas": [74, 30],
        "anchor_px": [37, 15],
        "palette": PAL,
        "outline": {"mode": "solid", "color": "k"},
        "poses": {"f0": f0, "f1": f1},
        "layers": [{"name": "main", "z": 0, "origin": [0, 0], "rows": "f0"}],
        "frames": [
            {"name": "prop_tow_truck_0", "layers": {"main": {"rows": "f0"}}},
            {"name": "prop_tow_truck_1", "layers": {"main": {"rows": "f1"}}},
        ],
        "clips": {
            "drive": {
                "frames": ["prop_tow_truck_0", "prop_tow_truck_1"],
                "duration_ms": 220,
                "loop": True,
            }
        },
    }
    spec_path = SPECS_DIR / "prop_tow_truck.pixelspec.json"
    spec_path.write_text(json.dumps(spec, indent=2), encoding="utf-8")

    out = subprocess.check_output(
        [sys.executable, str(FORGE), "spec", "--spec", str(spec_path), "--dest", str(DEST_ANIM), "--preview-scale", "4"],
        cwd=ROOT,
        text=True,
    )
    res = json.loads(out.strip().splitlines()[-1])
    print("FORGED:", res)

    # Also save 2x nearest preview copy to scratch for inspection
    im0 = Image.open(DEST_ANIM / "prop_tow_truck_0.png").convert("RGBA")
    im1 = Image.open(DEST_ANIM / "prop_tow_truck_1.png").convert("RGBA")
    prev = Image.new("RGBA", (im0.width * 4 + 24, im0.height * 8 + 36), (34, 32, 42, 255))
    prev.paste(im0.resize((im0.width * 4, im0.height * 4), Image.Resampling.NEAREST), (12, 12))
    prev.paste(im1.resize((im1.width * 4, im1.height * 4), Image.Resampling.NEAREST), (12, im0.height * 4 + 24))
    prev_path = Path("/Users/volkankoc/.gemini/antigravity/brain/0bb7775b-611e-4145-af35-d0c0b7a296d1/scratch/tow_truck_preview.png")
    prev.save(prev_path)
    print("Preview:", prev_path)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
