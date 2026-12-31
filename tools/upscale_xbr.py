#!/usr/bin/env python3
"""
Pixel-art 2xBR upscale pipeline for unit body atlases (assets/atlas/Unit/).

Uses ffmpeg's built-in xbr=2 filter on BOTH dilated RGB and the Alpha mask
so pixel-art faces, eyes, and expressions stay razor-sharp with smooth 2x curves
and zero dark alpha halos (NO AI diffusion/Real-ESRGAN on character bodies).

Keeps the 34 *_Skill atlases + 3 Effects/ atlases at their existing Real-ESRGAN HD 2x.
Applies lossy import compression (compress/mode=1, lossy_quality=0.88, mipmaps=true)
to keep project/APK size compact.
"""
from __future__ import annotations

import argparse
import json
import pathlib
import re
import shutil
import subprocess
import tempfile
import time
from typing import Dict, List, Optional, Tuple

from PIL import Image, ImageChops

ROOT = pathlib.Path(__file__).resolve().parents[1]
ASSETS_DIR = ROOT / "assets"
BACKUP_DIR = ROOT / "_assets_sd_backup"
MANIFEST_PATH = ASSETS_DIR / "hd_scale_manifest.json"

MAX_DIM = 4096
PACK_PAD = 4
TEMP_MARGIN = 8
TEMP_MAX_DIM = 1536
ALLOWED_SCALES = (2.0, 1.5, 1.25)

EXT_TEX_RE = re.compile(r'\[ext_resource\s+[^\]]*type="Texture2D"[^\]]*\]')
PATH_ATTR_RE = re.compile(r'path="(res://[^"]+)"')
ID_ATTR_RE = re.compile(r'\bid="([^"]+)"')
SUB_ATLAS_RE = re.compile(
    r'(\[sub_resource type="AtlasTexture" id="[^"]+"\]\s*'
    r'atlas = ExtResource\("([^"]+)"\)\s*'
    r'region = Rect2\()(\d+)(?:\.0)?,\s*(\d+)(?:\.0)?,\s*(\d+)(?:\.0)?,\s*(\d+)(?:\.0)?(\))'
)


def dilate_rgb(rgba: Image.Image, passes: int = 6) -> Image.Image:
    r, g, b, a = rgba.split()
    mask = a.point(lambda v: 255 if v > 8 else 0)
    if mask.getbbox() is None:
        return rgba.copy()
    r_out, g_out, b_out = r.copy(), g.copy(), b.copy()
    offsets = ((-1, 0), (1, 0), (0, -1), (0, 1))
    for _ in range(passes):
        next_mask = mask.copy()
        for dx, dy in offsets:
            sm = ImageChops.offset(mask, dx, dy)
            new_fill = ImageChops.subtract(sm, next_mask)
            if new_fill.getbbox() is None:
                continue
            sr = ImageChops.offset(r_out, dx, dy)
            sg = ImageChops.offset(g_out, dx, dy)
            sb = ImageChops.offset(b_out, dx, dy)
            r_out = Image.composite(sr, r_out, new_fill)
            g_out = Image.composite(sg, g_out, new_fill)
            b_out = Image.composite(sb, b_out, new_fill)
            next_mask = ImageChops.lighter(next_mask, sm)
        mask = next_mask
    return Image.merge("RGBA", (r_out, g_out, b_out, a))


def run_ffmpeg_xbr2(in_p: pathlib.Path, out_p: pathlib.Path) -> None:
    proc = subprocess.run(
        ["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", str(in_p), "-vf", "xbr=2", str(out_p)],
        capture_output=True, text=True,
    )
    if proc.returncode != 0 or not out_p.exists():
        raise RuntimeError(f"ffmpeg xbr=2 failed on {in_p.name}: {proc.stderr}")


def upscale_sheet_xbr2(rgba: Image.Image, tmp_dir: pathlib.Path, tag: str) -> Image.Image:
    w, h = rgba.size
    dilated = dilate_rgb(rgba, passes=6)
    in_rgb = tmp_dir / f"{tag}_rgb_in.png"
    out_rgb = tmp_dir / f"{tag}_rgb_out.png"
    in_a = tmp_dir / f"{tag}_a_in.png"
    out_a = tmp_dir / f"{tag}_a_out.png"

    dilated.convert("RGB").save(in_rgb, format="PNG")
    run_ffmpeg_xbr2(in_rgb, out_rgb)

    alpha = rgba.getchannel("A")
    Image.merge("RGB", (alpha, alpha, alpha)).save(in_a, format="PNG")
    run_ffmpeg_xbr2(in_a, out_a)

    up_rgb = Image.open(out_rgb).convert("RGB")
    up_a = Image.open(out_a).convert("L")
    if up_rgb.size != (w * 2, h * 2):
        up_rgb = up_rgb.resize((w * 2, h * 2), Image.Resampling.NEAREST)
    if up_a.size != (w * 2, h * 2):
        up_a = up_a.resize((w * 2, h * 2), Image.Resampling.NEAREST)

    keep = up_a.point(lambda v: 255 if v > 0 else 0)
    clean_rgb = Image.composite(up_rgb, Image.new("RGB", (w * 2, h * 2), (0, 0, 0)), keep)
    r, g, b = clean_rgb.split()
    return Image.merge("RGBA", (r, g, b, up_a))


def shelf_pack(
    rects: List[Tuple[str, int, int]],
    max_dim: int = MAX_DIM,
    pad: int = PACK_PAD,
) -> Optional[Tuple[int, int, Dict[str, Tuple[int, int, int, int]]]]:
    if not rects:
        return (16, 16, {})
    items = sorted(rects, key=lambda x: (-x[2], -x[1], x[0]))
    if any(w + pad * 2 > max_dim or h + pad * 2 > max_dim for _, w, h in items):
        return None
    best = None
    widths = [w for w in (128, 256, 512, 1024, 1536, 2048, 3072, 4096) if w <= max_dim]
    for target_w in widths:
        if any(w + pad * 2 > target_w for _, w, h in items):
            continue
        x, y, row_h = pad, pad, 0
        placed: Dict[str, Tuple[int, int, int, int]] = {}
        ok = True
        for k, w, h in items:
            if x + w + pad > target_w:
                x = pad
                y += row_h + pad
                row_h = 0
            if y + h + pad > max_dim:
                ok = False
                break
            placed[k] = (x, y, w, h)
            x += w + pad
            if h > row_h:
                row_h = h
        if ok:
            used_h = y + row_h + pad
            out_h = min(max_dim, max(16, ((used_h + 15) // 16) * 16))
            area = target_w * out_h
            if best is None or area < best[0]:
                best = (area, target_w, out_h, placed)
    return (best[1], best[2], best[3]) if best else None


def choose_pack(frames: Dict[str, List[int]]) -> Optional[Tuple[float, int, int, Dict[str, Tuple[int, int, int, int]]]]:
    for sc in ALLOWED_SCALES:
        rects = [(k, max(1, int(round(r[2] * sc))), max(1, int(round(r[3] * sc)))) for k, r in frames.items()]
        p = shelf_pack(rects, max_dim=MAX_DIM, pad=PACK_PAD)
        if p is not None:
            return (sc, p[0], p[1], p[2])
    return None


def pack_temp_sheets(frames: Dict[str, List[int]]) -> List[Tuple[int, int, Dict[str, Tuple[int, int, int, int]]]]:
    items = sorted(frames.items(), key=lambda kv: (-kv[1][3], -kv[1][2], kv[0]))
    sheets = []
    remaining = items[:]
    while remaining:
        cur_w = TEMP_MARGIN
        cur_y = TEMP_MARGIN
        row_h = 0
        placed: Dict[str, Tuple[int, int, int, int]] = {}
        next_remaining = []
        max_used_w = 0
        for name, rect in remaining:
            fw, fh = rect[2], rect[3]
            if not placed:
                placed[name] = (TEMP_MARGIN, TEMP_MARGIN, fw, fh)
                cur_w = TEMP_MARGIN + fw + TEMP_MARGIN * 2
                max_used_w = max(max_used_w, TEMP_MARGIN + fw + TEMP_MARGIN)
                row_h = fh
                continue
            if cur_w + fw + TEMP_MARGIN <= TEMP_MAX_DIM:
                placed[name] = (cur_w, cur_y, fw, fh)
                max_used_w = max(max_used_w, cur_w + fw + TEMP_MARGIN)
                cur_w += fw + TEMP_MARGIN * 2
                row_h = max(row_h, fh)
            elif cur_y + row_h + TEMP_MARGIN * 2 + fh + TEMP_MARGIN <= TEMP_MAX_DIM:
                cur_y += row_h + TEMP_MARGIN * 2
                placed[name] = (TEMP_MARGIN, cur_y, fw, fh)
                max_used_w = max(max_used_w, TEMP_MARGIN + fw + TEMP_MARGIN)
                cur_w = TEMP_MARGIN + fw + TEMP_MARGIN * 2
                row_h = fh
            else:
                next_remaining.append((name, rect))
        sheet_w = min(TEMP_MAX_DIM, max(16, ((max_used_w + 15) // 16) * 16))
        sheet_h = min(TEMP_MAX_DIM, max(16, ((cur_y + row_h + TEMP_MARGIN + 15) // 16) * 16))
        sheets.append((sheet_w, sheet_h, placed))
        remaining = next_remaining
    return sheets


def update_import_lossy(png_path: pathlib.Path) -> None:
    imp = png_path.with_name(png_path.name + ".import")
    if not imp.exists():
        return
    txt = imp.read_text(encoding="utf-8")
    txt = re.sub(r"compress/mode=\d+", "compress/mode=1", txt)
    txt = re.sub(r"compress/lossy_quality=[0-9.]+", "compress/lossy_quality=0.88", txt)
    txt = re.sub(r"mipmaps/generate=(true|false)", "mipmaps/generate=true", txt)
    imp.write_text(txt, encoding="utf-8")


def upscale_unit_xbr(rel_atlas: str, tmp_dir: pathlib.Path) -> Tuple[Dict, Dict[Tuple[int, int, int, int], Tuple[int, int, int, int]]]:
    sd_png = BACKUP_DIR / "atlas" / f"{rel_atlas}.png"
    sd_json = BACKUP_DIR / "atlas" / f"{rel_atlas}.frames.json"
    out_png = ASSETS_DIR / "atlas" / f"{rel_atlas}.png"
    out_json = ASSETS_DIR / "atlas" / f"{rel_atlas}.frames.json"
    res_path = f"res://assets/atlas/{rel_atlas}.png"

    src_img = Image.open(sd_png).convert("RGBA")
    orig_w, orig_h = src_img.size
    meta = json.loads(sd_json.read_text(encoding="utf-8"))
    frames: Dict[str, List[int]] = meta.get("frames", {})
    plan = choose_pack(frames)
    if plan is None:
        raise RuntimeError(f"Cannot pack {rel_atlas} within {MAX_DIM}px")
    scale, hd_w, hd_h, final_placed = plan

    temp_sheets = pack_temp_sheets(frames)
    upscaled_frames: Dict[str, Image.Image] = {}
    for si, (sw, sh, placed) in enumerate(temp_sheets):
        sheet = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
        for fname, (px, py, fw, fh) in placed.items():
            ox, oy, _, _ = frames[fname]
            sheet.paste(src_img.crop((ox, oy, ox + fw, oy + fh)), (px, py))
        up_sheet = upscale_sheet_xbr2(sheet, tmp_dir, tag=f"{rel_atlas.replace('/', '_')}_s{si}")
        for fname, (px, py, fw, fh) in placed.items():
            f_up = up_sheet.crop((px * 2, py * 2, (px + fw) * 2, (py + fh) * 2))
            _, _, tw, th = final_placed[fname]
            if f_up.size != (tw, th):
                f_up = f_up.resize((tw, th), Image.Resampling.LANCZOS)
            upscaled_frames[fname] = f_up

    final_img = Image.new("RGBA", (hd_w, hd_h), (0, 0, 0, 0))
    new_frames = {}
    rmap = {}
    for fname, old_r in frames.items():
        nx, ny, nw, nh = final_placed[fname]
        final_img.paste(upscaled_frames[fname], (nx, ny))
        new_frames[fname] = [nx, ny, nw, nh]
        rmap[(int(old_r[0]), int(old_r[1]), int(old_r[2]), int(old_r[3]))] = (nx, ny, nw, nh)

    out_png.parent.mkdir(parents=True, exist_ok=True)
    final_img.save(out_png, format="PNG", optimize=True, compress_level=9)
    update_import_lossy(out_png)

    new_meta = dict(meta)
    new_meta["atlas"] = [hd_w, hd_h]
    new_meta["hd_scale"] = scale
    new_meta["method"] = "xbr2"
    new_meta["frames"] = new_frames
    out_json.write_text(json.dumps(new_meta, separators=(",", ":")), encoding="utf-8")

    return (
        {
            "orig_w": orig_w, "orig_h": orig_h,
            "hd_w": hd_w, "hd_h": hd_h,
            "scale": scale, "repacked": True,
            "method": "xbr2", "frame_count": len(frames),
        },
        rmap,
    )


def build_rect_map_from_existing(rel_png: str) -> Dict[Tuple[int, int, int, int], Tuple[int, int, int, int]]:
    sd_fj = BACKUP_DIR / "atlas" / rel_png.replace(".png", ".frames.json")
    cur_fj = ASSETS_DIR / "atlas" / rel_png.replace(".png", ".frames.json")
    if not sd_fj.exists() or not cur_fj.exists():
        return {}
    sd_frames = json.loads(sd_fj.read_text(encoding="utf-8")).get("frames", {})
    cur_frames = json.loads(cur_fj.read_text(encoding="utf-8")).get("frames", {})
    rmap = {}
    for k, old_r in sd_frames.items():
        new_r = cur_frames.get(k)
        if new_r is not None:
            rmap[(int(old_r[0]), int(old_r[1]), int(old_r[2]), int(old_r[3]))] = (
                int(new_r[0]), int(new_r[1]), int(new_r[2]), int(new_r[3])
            )
    return rmap


def remap_all_tres_from_sd(rect_maps: Dict[str, Dict[Tuple[int, int, int, int], Tuple[int, int, int, int]]]) -> Tuple[int, int]:
    remapped_files = 0
    remapped_rects = 0
    sd_sprites = BACKUP_DIR / "sprites"
    out_sprites = ASSETS_DIR / "sprites"
    for sd_tres in sorted(sd_sprites.rglob("*.tres")):
        rel = sd_tres.relative_to(sd_sprites)
        dst = out_sprites / rel
        txt = sd_tres.read_text(encoding="utf-8")
        exts = {}
        for m in EXT_TEX_RE.finditer(txt):
            pm, im = PATH_ATTR_RE.search(m.group(0)), ID_ATTR_RE.search(m.group(0))
            if pm and im:
                exts[im.group(1)] = pm.group(1)
        if not any(rp in rect_maps for rp in exts.values()):
            shutil.copy2(sd_tres, dst)
            continue
        state = [False, 0]

        def repl(m: re.Match) -> str:
            rp = exts.get(m.group(2), "")
            rmap = rect_maps.get(rp)
            if not rmap:
                return m.group(0)
            old_r = (int(m.group(3)), int(m.group(4)), int(m.group(5)), int(m.group(6)))
            new_r = rmap.get(old_r)
            if new_r is None:
                return m.group(0)
            state[0] = True
            state[1] += 1
            return f"{m.group(1)}{new_r[0]}, {new_r[1]}, {new_r[2]}, {new_r[3]}{m.group(7)}"

        dst.write_text(SUB_ATLAS_RE.sub(repl, txt), encoding="utf-8")
        if state[0]:
            remapped_files += 1
            remapped_rects += state[1]
    return remapped_files, remapped_rects


def main() -> None:
    parser = argparse.ArgumentParser(description="Pixel-art 2xBR upscaler for Unit body atlases.")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--test-sample", action="store_true", help="Test 2xBR on Naruto & Kankuro only.")
    mode.add_argument("--all", action="store_true", help="Run 2xBR on all 70 Unit body atlases.")
    args = parser.parse_args()

    # Load existing manifest (holds 34 *_Skill + 3 Effects Real-ESRGAN entries)
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8")) if MANIFEST_PATH.exists() else {"assets": {}}
    assets_meta: Dict[str, Dict] = {}
    rect_maps: Dict[str, Dict] = {}

    # Preserve existing 37 HD effect entries + apply lossy import compression
    for rp, info in manifest.get("assets", {}).items():
        if "_Skill.png" in rp or "/Effects/" in rp:
            assets_meta[rp] = info
            rel_png = rp.removeprefix("res://assets/atlas/")
            rect_maps[rp] = build_rect_map_from_existing(rel_png)
            update_import_lossy(ROOT / rp.removeprefix("res://"))

    if args.test_sample:
        targets = ["Unit/Ninja/Naruto/Naruto", "Unit/Ninja/Kankuro/Kankuro"]
        print(f"Mode: 2xBR SAMPLE ({targets})")
    else:
        targets = []
        for fj in sorted((BACKUP_DIR / "atlas" / "Unit").rglob("*.frames.json")):
            rel = str(fj.relative_to(BACKUP_DIR / "atlas")).replace("\\", "/").removesuffix(".frames.json")
            if rel.endswith("_Skill"):
                continue
            targets.append(rel)
        print(f"Mode: 2xBR ALL ({len(targets)} Unit body atlases)")

    t_start = time.time()
    with tempfile.TemporaryDirectory(prefix="ns_xbr_") as td:
        tmp_dir = pathlib.Path(td)
        for idx, rel in enumerate(targets, 1):
            t0 = time.time()
            info, rmap = upscale_unit_xbr(rel, tmp_dir)
            rp = f"res://assets/atlas/{rel}.png"
            assets_meta[rp] = info
            rect_maps[rp] = rmap
            print(f"[xBR {idx}/{len(targets)}] {rel}: {info['orig_w']}x{info['orig_h']} -> {info['hd_w']}x{info['hd_h']} ({info['scale']}x, {info['frame_count']}f) in {time.time()-t0:.2f}s")

    files_cnt, rects_cnt = remap_all_tres_from_sd(rect_maps)
    print(f"Remapped {rects_cnt} AtlasTexture rects across {files_cnt} .tres files.")

    new_manifest = {
        "version": 3,
        "model": "hybrid_xbr2_body_esrgan_fx",
        "max_dim": MAX_DIM,
        "mode": "sample_xbr" if args.test_sample else "all_xbr_plus_fx",
        "assets": assets_meta,
        "skipped": [],
    }
    MANIFEST_PATH.write_text(json.dumps(new_manifest, indent=2), encoding="utf-8")
    print(f"Done in {time.time()-t_start:.1f}s. Total manifest entries: {len(assets_meta)}.")


if __name__ == "__main__":
    main()
