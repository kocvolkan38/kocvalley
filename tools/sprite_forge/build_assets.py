#!/usr/bin/env python3
"""Generate KocValley's art_style.md-locked animated VFX & special decor props via agent-sprite-forge."""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SPECS_DIR = ROOT / "tools" / "sprite_forge" / "specs"
FORGE = ROOT / "tools" / "sprite_forge" / "kocvalley_forge.py"
FX_DEST = ROOT / "godot" / "assets" / "sprites" / "fx"
PROP_DEST = ROOT / "godot" / "assets" / "sprites" / "props_anim"

# Exact colors from tools/sprite_forge/palette_locked/palette.json (art_style.md)
PAL = {
    "k": "#23150e",  # outline dark brown
    "d": "#17181d",  # checkered black / deep shadow
    "w": "#fff3d6",  # cream white highlight
    "h": "#fff0cf",  # warm highlight
    "c": "#f4f0e6",  # checkered white / smoke light
    "e": "#efe8d8",  # smoke mid
    "s": "#aca290",  # smoke shade / curb
    "m": "#8d95a1",  # metal / iron
    "a": "#48464d",  # dark metal / asphalt
    "z": "#26262f",  # dark casing
    "q": "#c2d2de",  # chrome sheen
    "n": "#7df9ff",  # nitro bright core
    "b": "#36e0ee",  # cyan neon / nitro body
    "u": "#2f7bbd",  # deep blue flame edge
    "y": "#f5d138",  # bright yellow / RPM / gold
    "g": "#f2b83a",  # gold / brass
    "l": "#ffd98a",  # lamp glow / warm spark
    "o": "#ff9a3c",  # orange backfire
    "r": "#e0463a",  # red-orange flame / confetti
    "p": "#ef4fb0",  # pink neon / confetti
    "v": "#58c46a",  # green ECU / confetti
    "j": "#9af0ad",  # bright green ECU peak
    "t": "#dcb26c",  # sand dust highlight
    "x": "#c19768",  # dust mid
    "f": "#94795a",  # dirt dust shade
    "i": "#7a4a2b",  # wood grip / deep dirt
    "z2": "#6b4727",
}


def make_spec(
    name: str,
    canvas: list[int],
    anchor: list[int],
    used_keys: str,
    frames_rows: list[list[str]],
    duration_ms: int,
    loop: bool = True,
    outline: dict | None = None,
) -> dict:
    palette = {ch: PAL[ch] for ch in used_keys}
    poses = {}
    frames = []
    for i, rows in enumerate(frames_rows):
        # Validate exact canvas dimensions
        assert len(rows) == canvas[1], f"{name} f{i}: rows={len(rows)} != {canvas[1]}"
        for ry, row in enumerate(rows):
            assert len(row) == canvas[0], f"{name} f{i} r{ry}: len={len(row)} != {canvas[0]}"
        poses[f"f{i}"] = rows
        frames.append({
            "name": f"{name}_{i}",
            "layers": {"main": {"rows": f"f{i}"}},
        })
    spec = {
        "schema": "codeart2d.pixelspec.v1",
        "name": name,
        "canvas": canvas,
        "anchor_px": anchor,
        "palette": palette,
        "poses": poses,
        "layers": [{"name": "main", "z": 0, "origin": [0, 0], "rows": "f0"}],
        "frames": frames,
        "clips": {
            "play": {
                "frames": [f"{name}_{i}" for i in range(len(frames_rows))],
                "duration_ms": duration_ms,
                "loop": loop,
            }
        },
    }
    if outline:
        spec["outline"] = outline
    return spec


def build_all_specs() -> list[tuple[dict, Path]]:
    specs: list[tuple[dict, Path]] = []

    # 1) fx_nitro (24x12, 6 frames) — exhaust jet pointing LEFT (tailpipe at x=23)
    nitro_frames = [
        [
            "........................",
            ".................u......",
            ".............u..bbb.....",
            ".........u..bbbbnnbb....",
            "....b...bbbnnnnwwwwnb...",
            "..u...bbnnnnwwwwwwwwn...",
            ".....bbbnnnnwwwwwwwwn...",
            "........bbbbnnbbnnbb....",
            "............u..bbbb.....",
            ".................u......",
            "........................",
            "........................",
        ],
        [
            "........................",
            "...............u........",
            "..........u...bbbu......",
            "......u..bbbbnnnbnb.....",
            "..b..bbbnnnnwwwwwncnb...",
            "u...bbbnnnnwwwwwwwwwn...",
            "..b..bbbnnnnwwwwwncnb...",
            "......u..bbbbnnnbnb.....",
            "............u.bbbu......",
            "................u.......",
            "........................",
            "........................",
        ],
        [
            "........................",
            "..................u.....",
            ".............ubbb.......",
            "........u..bbbnnnbb.....",
            "...u...bbbnnnwwwwwnb....",
            ".....bbbbnnnwwwwwwwwn...",
            "..b...bbbnnnwwwwwnnb....",
            "........u..bbbnnnbb.....",
            ".............ubbb.......",
            "..................u.....",
            "........................",
            "........................",
        ],
        [
            "........................",
            "..............u.........",
            "..........u..bbbbb......",
            ".....u...bbbbnnnnbb.....",
            ".b...bbbbnnnwwwwwwnnb...",
            "...bbbbnnnnwwwwwwwwwn...",
            ".u..bbbbnnnnwwwwwwnnb...",
            "......u..bbbbnnnnbb.....",
            "...........u.bbbbb......",
            "................u.......",
            "........................",
            "........................",
        ],
        [
            "........................",
            "................u.......",
            "............ubbbbu......",
            ".......u..bbbnnnnbb.....",
            "...b..bbbnnnwwwwwnnb....",
            "....bbbbnnnnwwwwwwwwn...",
            ".....bbbnnnwwwwwwnnb....",
            "........u.bbbnnnnbb.....",
            "............ubbbbu......",
            ".................u......",
            "........................",
            "........................",
        ],
        [
            "........................",
            ".................u......",
            "..............bbbb......",
            ".........u..bbbnnnb.....",
            ".....b..bbbnnnwwwwnnb...",
            "..u....bbbnnnnwwwwwwn...",
            "......bbbbnnnwwwwwncb...",
            ".........u..bbbnnnbb....",
            "..............bbbb......",
            ".................u......",
            "........................",
            "........................",
        ],
    ]
    specs.append((make_spec("fx_nitro", [24, 12], [23, 6], "ubnwc", nitro_frames, 55, True), FX_DEST))

    # 2) fx_backfire (18x12, 5 frames) — hot gear-shift / turbo blow-off exhaust pop
    backfire_frames = [
        [
            "..................",
            "..................",
            ".............r....",
            "...........roo....",
            ".........ooyyhw...",
            "........ooyhwww...",
            ".........ooyyhw...",
            "...........roo....",
            ".............r....",
            "..................",
            "..................",
            "..................",
        ],
        [
            "..................",
            "...........r......",
            "........r..oo.....",
            ".....r..ooyyoo....",
            "...o...ooyhhwwy...",
            "..r..ooyyhhwwww...",
            "....o..ooyhhwwy...",
            "......r.ooyyoo....",
            ".........r.oo.....",
            "............r.....",
            "..................",
            "..................",
        ],
        [
            "..................",
            "........r.........",
            ".....r....o.......",
            "..r....rooyyr.....",
            ".o....ooyyhhwo....",
            "...o.ooyhhwwyo....",
            "..r...ooyyhhro....",
            ".......rooyyr.....",
            "......r....o......",
            "..........r.......",
            "..................",
            "..................",
        ],
        [
            "..................",
            ".....r............",
            "..r.......o.......",
            ".......r..ro......",
            ".o....r..ooyo.....",
            "....r...ooyor.....",
            "......r..ooyo.....",
            "..r.......ro......",
            ".......r..........",
            "..................",
            "..................",
            "..................",
        ],
        [
            "..................",
            "..................",
            "..r...............",
            ".......o..........",
            "...........r......",
            "....r......o......",
            "..........r.......",
            ".....r............",
            "..................",
            "..................",
            "..................",
            "..................",
        ],
    ]
    specs.append((make_spec("fx_backfire", [18, 12], [17, 6], "royhw", backfire_frames, 50, False), FX_DEST))

    # 3) fx_smoke (16x16, 6 frames) — billowing cream-white pixel tire smoke
    smoke_frames = [
        [
            "................",
            "................",
            "................",
            "................",
            "......ccc.......",
            ".....cceec......",
            ".....ceees......",
            ".....ceess......",
            "......ess.......",
            "................",
            "................",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "................",
            "................",
            ".....cccc.......",
            "....ccceec......",
            "...ccceeeec.....",
            "...ceeeeees.....",
            "...ceeeesss.....",
            "....eeesss......",
            ".....ssss.......",
            "................",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "................",
            "....ccccc.......",
            "...ccceecc......",
            "..ccceeeeec.....",
            "..cceeeeeeec....",
            "..ceeeeeeess....",
            "..ceeeeeesss....",
            "...eeeeessss....",
            "....eeessss.....",
            ".....sssss......",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "...cccc.........",
            "..ccceec..cc....",
            ".ccceeeecceec...",
            ".cceeeeeeeeees..",
            ".ceeeeeeeeesss..",
            "..eeeeeeeeesss..",
            "..eee.eeeesss...",
            "...ss..eesss....",
            "........sss.....",
            "................",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "..ccc......cc...",
            ".cceec....ceec..",
            ".ceees....eess..",
            "..ess..cc..ss...",
            "......ceec......",
            ".cc...eess...c..",
            "ceec...ss...es..",
            "eess........ss..",
            ".ss.............",
            "................",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "..cc............",
            ".ces.......c....",
            "..........es....",
            "................",
            "......cc........",
            "..c...es........",
            ".es.........c...",
            "............s...",
            "................",
            "................",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
    ]
    specs.append((make_spec("fx_smoke", [16, 16], [8, 8], "ces", smoke_frames, 85, False), FX_DEST))

    # 4) fx_dust (16x16, 6 frames) — warm ochre rally/desert dust cloud
    dust_frames = [
        [row.replace("c", "t").replace("e", "x").replace("s", "f") for row in fr]
        for fr in smoke_frames
    ]
    specs.append((make_spec("fx_dust", [16, 16], [8, 8], "txf", dust_frames, 90, False), FX_DEST))

    # 5) fx_spark (16x16, 5 frames) — workshop weld/wrench golden starburst
    spark_frames = [
        [
            "................",
            "................",
            "................",
            "................",
            ".......y........",
            "......yl........",
            "....ylwwly......",
            ".....lwwl.......",
            "....ylwwly......",
            "......ly........",
            ".......y........",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "................",
            ".......o........",
            "...o...y...o....",
            "....y..l..y.....",
            ".....llwll......",
            "..oyllwwwllyo...",
            "....llwwwll.....",
            "..oyllwwwllyo...",
            ".....llwll......",
            "....y..l..y.....",
            "...o...y...o....",
            ".......o........",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            ".......o........",
            "..o....y....o...",
            "...y...l...y....",
            "....l..w..l.....",
            ".....ww.ww......",
            ".oylw.....wlyo..",
            "....w..l..w.....",
            ".oylw.....wlyo..",
            ".....ww.ww......",
            "....l..w..l.....",
            "...y...l...y....",
            "..o....y....o...",
            ".......o........",
            "................",
            "................",
        ],
        [
            ".......r........",
            ".r...........r..",
            "..o....y....o...",
            "................",
            "....y.....y.....",
            "................",
            "ro....l.l....or.",
            "................",
            "ro....l.l....or.",
            "................",
            "....y.....y.....",
            "................",
            "..o....y....o...",
            ".r...........r..",
            ".......r........",
            "................",
        ],
        [
            "................",
            ".r...........r..",
            ".......o........",
            "................",
            "................",
            "................",
            ".o...........o..",
            "................",
            "................",
            "................",
            "................",
            "................",
            ".......o........",
            ".r...........r..",
            "................",
            "................",
        ],
    ]
    specs.append((make_spec("fx_spark", [16, 16], [8, 8], "wlyor", spark_frames, 55, False), FX_DEST))

    # 6) fx_confetti (16x16, 6 frames) — victory celebration tumbling pixel confetti
    confetti_frames = [
        [
            "................",
            "....yy..........",
            "....yy.....bb...",
            "................",
            "..rr............",
            "..rr.....vv.....",
            ".........vv.....",
            "....pp..........",
            "....pp....yy....",
            "..........yy....",
            "..bb............",
            "........rr......",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            ".....y..........",
            "....yw.....b....",
            "...........bb...",
            "...r............",
            "..rr......v.....",
            ".........vv.....",
            ".....p..........",
            "....pp.....y....",
            "..........yy....",
            "...b............",
            ".........r......",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "................",
            ".....yy.........",
            "..........bb....",
            "................",
            "...rr.....vv....",
            "................",
            ".....pp.........",
            "...........yy...",
            "................",
            "...bb......rr...",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "................",
            "......y.........",
            ".....yy...b.....",
            ".........bb.....",
            "....r......v....",
            "...rr.....vv....",
            "......p.........",
            ".....pp....y....",
            "..........yy....",
            "....b......r....",
            "...bb.....rr....",
            "................",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "................",
            "................",
            ".....yy...bb....",
            ".....yy.........",
            "....rr..........",
            "..........vv....",
            ".....pp...vv....",
            "................",
            "..........yy....",
            "....bb....rr....",
            "................",
            "......w.........",
            "................",
            "................",
            "................",
        ],
        [
            "................",
            "................",
            "................",
            "......y....b....",
            "................",
            ".....r.....v....",
            "................",
            "......p.........",
            "...........y....",
            "................",
            ".....b.....r....",
            "................",
            "................",
            "................",
            "................",
            "................",
        ],
    ]
    specs.append((make_spec("fx_confetti", [16, 16], [8, 8], "ybvprw", confetti_frames, 85, True), FX_DEST))

    # 7) prop_race_flag (22x32, 4 frames) — crisp billowing checkered start/finish pole flag
    def make_race_flag_frame(wave_offsets: list[int]) -> list[str]:
        g = [["." for _ in range(22)] for _ in range(32)]
        # Pole (x=3..4, y=2..29) + gold finial at top
        g[1][3] = "y"; g[1][4] = "g"
        for y in range(2, 30):
            g[y][3] = "q"
            g[y][4] = "m"
        # Grounded base (x=1..6, y=29..30)
        for x in range(1, 7):
            g[29][x] = "a"
            g[30][x] = "z"
        g[29][2] = "m"; g[29][3] = "m"
        # Checkered cloth: 5 cols x 4 rows of 3x3 art-pixel squares starting at x=5, y=3
        for cx in range(5):
            dy = wave_offsets[cx]
            for cy in range(4):
                is_white = (cx + cy) % 2 == 0
                for sx in range(3):
                    for sy in range(3):
                        px = 5 + cx * 3 + sx
                        py = 3 + cy * 3 + sy + dy
                        if 1 <= px < 21 and 1 <= py < 28:
                            if is_white:
                                g[py][px] = "c" if (sy == 0 or cx < 3) else "e"
                            else:
                                g[py][px] = "d" if (sy > 0 or cx >= 2) else "z"
        return ["".join(r) for r in g]

    race_flag_frames = [
        make_race_flag_frame([0, 0, 1, 1, 0]),
        make_race_flag_frame([0, 1, 1, 0, -1]),
        make_race_flag_frame([0, 0, -1, -1, 0]),
        make_race_flag_frame([0, -1, 0, 1, 1]),
    ]
    specs.append((
        make_spec(
            "prop_race_flag", [22, 32], [4, 31], "kygqmazced",
            race_flag_frames, 130, True,
            outline={"mode": "solid", "color": "k"},
        ),
        PROP_DEST,
    ))

    # 8) prop_hand_flag (14x16, 4 frames) — Race Organizer's waving checkered hand flag
    def make_hand_flag_frame(wave: list[int]) -> list[str]:
        g = [["." for _ in range(14)] for _ in range(16)]
        # Wooden handle x=2, y=2..14
        for y in range(2, 15):
            g[y][2] = "q" if y < 10 else "i"
        # 4 cols x 3 rows of 2x2 checks
        for cx in range(4):
            dy = wave[cx]
            for cy in range(3):
                is_white = (cx + cy) % 2 == 0
                for sx in range(2):
                    for sy in range(2):
                        px = 3 + cx * 2 + sx
                        py = 3 + cy * 2 + sy + dy
                        if 1 <= px < 13 and 1 <= py < 14:
                            g[py][px] = "c" if is_white else "d"
        return ["".join(r) for r in g]

    hand_flag_frames = [
        make_hand_flag_frame([0, 0, 1, 1]),
        make_hand_flag_frame([0, 1, 0, -1]),
        make_hand_flag_frame([0, 0, -1, -1]),
        make_hand_flag_frame([0, -1, 0, 1]),
    ]
    specs.append((
        make_spec(
            "prop_hand_flag", [14, 16], [2, 15], "kqicd",
            hand_flag_frames, 120, True,
            outline={"mode": "solid", "color": "k"},
        ),
        PROP_DEST,
    ))

    # 9) prop_fest_lantern (12x16, 4 frames) — warm glowing festival & final-night lantern
    def make_lantern_frame(flame_h: int, glow_key: str) -> list[str]:
        g = [["." for _ in range(12)] for _ in range(16)]
        # Top ring + iron cap
        g[1][5] = "m"; g[1][6] = "m"
        for x in range(4, 8):
            g[2][x] = "a"
        for x in range(3, 9):
            g[3][x] = "g"
        # Glass body x=3..8, y=4..11
        for y in range(4, 12):
            g[y][3] = "g"
            g[y][8] = "i"
            for x in range(4, 8):
                g[y][x] = glow_key
        # Inner bright flame core
        for y in range(11 - flame_h, 11):
            g[y][5] = "w"
            g[y][6] = "w"
        if flame_h >= 4:
            g[11 - flame_h][5] = "h"
        # Bottom brass base
        for x in range(3, 9):
            g[12][x] = "g"
        for x in range(4, 8):
            g[13][x] = "a"
        return ["".join(r) for r in g]

    lantern_frames = [
        make_lantern_frame(4, "l"),
        make_lantern_frame(5, "l"),
        make_lantern_frame(4, "y"),
        make_lantern_frame(3, "l"),
    ]
    specs.append((
        make_spec(
            "prop_fest_lantern", [12, 16], [6, 15], "kmagilywh",
            lantern_frames, 180, True,
            outline={"mode": "solid", "color": "k"},
        ),
        PROP_DEST,
    ))

    # 10) prop_shop_diag (18x14, 4 frames) — live animated OBD/Dyno diagnostic ECU screen
    def make_diag_frame(phase: int) -> list[str]:
        g = [["." for _ in range(18)] for _ in range(14)]
        # Dark CRT bezel (x=1..16, y=1..12)
        for y in range(1, 13):
            for x in range(1, 17):
                if y in (1, 12) or x in (1, 16):
                    g[y][x] = "a"
                else:
                    g[y][x] = "z"
        # Top status LEDs
        g[2][2] = "v" if phase % 2 == 0 else "j"
        g[2][4] = "b"
        g[2][14] = "y" if phase >= 2 else "o"
        # Animated torque/RPM waveform (x=2..11, y=4..10)
        wave = [9, 8, 7, 6, 5, 6, 7, 5, 4, 6]
        for i in range(10):
            wy = wave[(i + phase * 2) % len(wave)]
            g[wy][2 + i] = "j" if wy <= 5 else "v"
            if wy + 1 <= 10:
                g[wy + 1][2 + i] = "b" if i == (phase * 3) % 10 else "z"
        # Right-side animated boost/RPM vertical bar (x=13..14)
        bar_h = [4, 6, 7, 5][phase]
        for k in range(bar_h):
            by = 10 - k
            col = "r" if k >= 6 else ("y" if k >= 4 else "b")
            g[by][13] = col
            g[by][14] = col
        return ["".join(r) for r in g]

    diag_frames = [make_diag_frame(i) for i in range(4)]
    specs.append((
        make_spec(
            "prop_shop_diag", [18, 14], [9, 13], "kazvjbyor",
            diag_frames, 190, True,
            outline={"mode": "solid", "color": "k"},
        ),
        PROP_DEST,
    ))

    return specs


def main() -> int:
    SPECS_DIR.mkdir(parents=True, exist_ok=True)
    results = []
    for spec, dest in build_all_specs():
        spec_path = SPECS_DIR / f"{spec['name']}.pixelspec.json"
        spec_path.write_text(json.dumps(spec, indent=2), encoding="utf-8")
        out = subprocess.check_output(
            [sys.executable, str(FORGE), "spec", "--spec", str(spec_path), "--dest", str(dest), "--preview-scale", "4"],
            cwd=ROOT,
            text=True,
        )
        res = json.loads(out.strip().splitlines()[-1])
        results.append(res)
        print(f"OK {res['name']}: {res['frames']} frames -> {res['exported'][0]}")

    # Build a visual contact sheet (4x nearest upscale on dark slate background) for inspection
    rows_imgs = []
    for res in results:
        im = Image.open(ROOT / res["preview"]).convert("RGBA")
        rows_imgs.append((res["name"], im))
    max_w = max(im.width for _, im in rows_imgs) + 170
    total_h = sum(im.height + 16 for _, im in rows_imgs) + 20
    sheet = Image.new("RGBA", (max_w, total_h), (34, 32, 42, 255))
    draw = ImageDraw.Draw(sheet)
    y = 12
    for name, im in rows_imgs:
        draw.text((10, y + 4), name, fill=(255, 243, 214, 255))
        sheet.paste(im, (150, y), im)
        y += im.height + 16
    sheet_path = Path("/Users/volkankoc/.gemini/antigravity/brain/0bb7775b-611e-4145-af35-d0c0b7a296d1/scratch/kv_forge_contact_sheet.png")
    sheet_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(sheet_path)
    print(f"Contact sheet saved: {sheet_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
