#!/usr/bin/env python3
"""KocValley Sprite Forge wrapper built on agent-sprite-forge.

Provides an art_style.md-locked pipeline for:
1) Compiling PixelSpec v1 JSON specs via render_pixelspec.py (--strict-qc --build-clips)
2) Snapping any external/AI sprite via pixel_reduce.py + palette_tool.py (--palette locked)
3) Running pixel_qa.py and copying verified 1x art-pixel PNG frames into godot/assets/sprites/.
"""

from __future__ import annotations

import argparse
import json
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SKILLS = ROOT / ".agents" / "skills"
PALETTE_LOCKED = ROOT / "tools" / "sprite_forge" / "palette_locked" / "palette.json"
BUILD_ROOT = ROOT / "tools" / "sprite_forge" / "build"


def run_step(cmd: list[str]) -> str:
    proc = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(
            f"Command failed ({proc.returncode}): {' '.join(cmd)}\n"
            f"STDOUT:\n{proc.stdout}\nSTDERR:\n{proc.stderr}"
        )
    return proc.stdout.strip()


def compile_spec(spec_path: Path, dest_dir: Path, preview_scale: int = 4) -> dict:
    spec = json.loads(spec_path.read_text(encoding="utf-8"))
    name = spec.get("name") or spec_path.stem
    out_dir = BUILD_ROOT / name
    if out_dir.exists():
        shutil.rmtree(out_dir)

    render_script = SKILLS / "codeart2d" / "scripts" / "render_pixelspec.py"
    palette_script = SKILLS / "generate2dsprite" / "scripts" / "palette_tool.py"
    qa_script = SKILLS / "codeart2d" / "scripts" / "pixel_qa.py"

    # 1) Render with strict pixel-art QA and clip bundle compilation
    cmd = [
        sys.executable,
        str(render_script),
        "--spec", str(spec_path),
        "--output-dir", str(out_dir),
        "--preview-scale", str(preview_scale),
        "--strict-qc",
    ]
    if spec.get("clips") and spec.get("anchor_px"):
        cmd.extend(["--clips-manifest", "--build-clips"])
    run_step(cmd)

    # Locate rendered base frames
    base_frames = out_dir / "base" / "frames"
    if not base_frames.exists():
        variants = [p for p in out_dir.iterdir() if p.is_dir() and (p / "frames").exists()]
        if not variants:
            raise RuntimeError(f"No rendered frames directory found in {out_dir}")
        base_frames = variants[0] / "frames"

    # 2) Snap & verify against KocValley's locked OKLab palette (0 off-palette guarantee)
    snapped_dir = BUILD_ROOT / f"{name}_pal"
    if snapped_dir.exists():
        shutil.rmtree(snapped_dir)
    run_step([
        sys.executable,
        str(palette_script),
        "apply",
        "--input", str(base_frames),
        "--palette", str(PALETTE_LOCKED),
        "--output-dir", str(snapped_dir),
        "--strict",
    ])

    # 3) Copy verified 1x frames into Godot sprite destination
    dest_dir.mkdir(parents=True, exist_ok=True)
    exported: list[str] = []
    pngs = sorted(p for p in snapped_dir.glob("*.png") if p.is_file())
    for idx, png in enumerate(pngs):
        # Verify individual frame QA
        qa_out = run_step([
            sys.executable,
            str(qa_script),
            "--input", str(png),
            "--palette", str(PALETTE_LOCKED),
            "--strict",
        ])
        qa_data = json.loads(qa_out.splitlines()[-1])
        if qa_data.get("partial_alpha", 0) > 0 or qa_data.get("off_palette", 0) > 0:
            raise RuntimeError(f"QA failed on {png.name}: {qa_data}")

        target_name = f"{name}_{idx}.png" if len(pngs) > 1 else f"{name}.png"
        shutil.copy2(png, dest_dir / target_name)
        exported.append(str((dest_dir / target_name).relative_to(ROOT)))

    return {
        "name": name,
        "frames": len(exported),
        "exported": exported,
        "preview": str((out_dir / f"preview-x{preview_scale}.png").relative_to(ROOT)),
    }


def reduce_image(input_png: Path, dest_png: Path, period: int | None = None) -> dict:
    """Grid-reduce & OKLab palette-lock an external / Nano Banana PNG sprite."""
    reduce_script = SKILLS / "generate2dsprite" / "scripts" / "pixel_reduce.py"
    out_dir = BUILD_ROOT / f"reduce_{input_png.stem}"
    if out_dir.exists():
        shutil.rmtree(out_dir)

    cmd = [
        sys.executable,
        str(reduce_script),
        "--input", str(input_png),
        "--output-dir", str(out_dir),
        "--palette", str(PALETTE_LOCKED),
    ]
    if period:
        cmd.extend(["--period", str(period)])
    run_step(cmd)

    reduced = out_dir / f"{input_png.stem}.png"
    dest_png.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(reduced, dest_png)
    return {"input": str(input_png), "output": str(dest_png)}


def main() -> int:
    parser = argparse.ArgumentParser(description="KocValley art_style.md-locked Sprite Forge pipeline")
    sub = parser.add_subparsers(dest="cmd", required=True)

    p_spec = sub.add_parser("spec", help="Compile a PixelSpec v1 JSON into locked KocValley frames")
    p_spec.add_argument("--spec", type=Path, required=True)
    p_spec.add_argument("--dest", type=Path, required=True)
    p_spec.add_argument("--preview-scale", type=int, default=4)

    p_red = sub.add_parser("reduce", help="Grid-reduce & palette-lock an external/AI pixel-art PNG")
    p_red.add_argument("--input", type=Path, required=True)
    p_red.add_argument("--dest", type=Path, required=True)
    p_red.add_argument("--period", type=int, default=None)

    args = parser.parse_args()
    if args.cmd == "spec":
        res = compile_spec(args.spec.resolve(), args.dest.resolve(), args.preview_scale)
    else:
        res = reduce_image(args.input.resolve(), args.dest.resolve(), args.period)
    print(json.dumps(res, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
