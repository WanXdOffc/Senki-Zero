#!/usr/bin/env python3
"""
Batch AI Upscale 2x HD pipeline for naruto-senki-godot.

Reads original SD source assets from _assets_sd_backup/ (created automatically
if missing) so re-runs are 100% idempotent and never double-upscale.

Features:
- Uses realesrgan-ncnn-vulkan (GPU Vulkan) with animevideov3 -s 2.
- Pure-Pillow C-speed RGB dilation (zero NumPy) to prevent dark alpha halos.
- Repacks sprite/effect atlases with 4px padding into <= 4096x4096 sheets
  (auto fallback 2.0x -> 1.5x -> 1.25x -> skip if an atlas cannot fit).
- Remaps .frames.json and assets/sprites/**/*.tres AtlasTexture Rect2s.
- Updates assets/maps/1..5.tmx tile dimensions (32 -> 64) for HD tilesets.
- Writes assets/hd_scale_manifest.json for zero-drift runtime scale compensation.
- Sets mipmaps/generate=true in .png.import for Unit/Effects/map_bg PNGs.
"""
from __future__ import annotations

import argparse
import json
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET
from typing import Dict, List, Optional, Tuple

from PIL import Image, ImageChops, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[1]
ASSETS_DIR = ROOT / "assets"
BACKUP_DIR = ROOT / "_assets_sd_backup"
MANIFEST_PATH = ASSETS_DIR / "hd_scale_manifest.json"
MAPS_MED_DIR = ASSETS_DIR / "maps_med"
MAPS_HD_DIR = ASSETS_DIR / "maps_hd"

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


def find_realesrgan(explicit: str) -> pathlib.Path:
    if explicit:
        p = pathlib.Path(explicit)
        if p.is_file():
            return p
    which = shutil.which("realesrgan-ncnn-vulkan")
    if which:
        return pathlib.Path(which)
    fallback = pathlib.Path("/tmp/realesrgan/realesrgan-ncnn-vulkan")
    if fallback.is_file():
        return fallback
    raise FileNotFoundError(
        "realesrgan-ncnn-vulkan not found. Pass --realesrgan or install it to /tmp/realesrgan/."
    )


def ensure_backup() -> None:
    if BACKUP_DIR.exists():
        for sub in ("maps", "atlas", "sprites"):
            if not (BACKUP_DIR / sub).exists():
                raise RuntimeError(f"Incomplete backup: missing {BACKUP_DIR / sub}")
        return
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)
    for sub in ("maps", "atlas", "sprites"):
        src = ASSETS_DIR / sub
        dst = BACKUP_DIR / sub
        for p in src.rglob("*"):
            if not p.is_file() or p.suffix == ".import":
                continue
            rel = p.relative_to(src)
            out = dst / rel
            out.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, out)
    print(f"Created SD backup at {BACKUP_DIR}")


def dilate_rgb(rgba: Image.Image, passes: int = 6) -> Image.Image:
    """Flood RGB from opaque pixels into transparent pixels to avoid dark fringes."""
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


def has_transparency(img: Image.Image) -> bool:
    if img.mode not in ("RGBA", "LA", "PA"):
        return False
    rgba = img.convert("RGBA")
    ext = rgba.getchannel("A").getextrema()
    return ext is not None and ext[0] < 255


def run_esrgan(
    binary: pathlib.Path,
    models_dir: pathlib.Path,
    model: str,
    gpu: str,
    in_path: pathlib.Path,
    out_path: pathlib.Path,
    tile_size: int = 0,
    scale: int = 2,
) -> None:
    cmd = [
        str(binary),
        "-i", str(in_path),
        "-o", str(out_path),
        "-n", model,
        "-s", str(scale),
        "-g", str(gpu),
        "-m", str(models_dir),
        "-f", "png",
    ]
    if tile_size > 0:
        cmd.extend(["-t", str(tile_size)])
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0 or not out_path.exists():
        raise RuntimeError(
            f"realesrgan failed (rc={proc.returncode}) on {in_path.name}:\n"
            f"STDOUT: {proc.stdout}\nSTDERR: {proc.stderr}"
        )


def upscale_image_nx(
    img: Image.Image,
    binary: pathlib.Path,
    models_dir: pathlib.Path,
    model: str,
    gpu: str,
    tmp_dir: pathlib.Path,
    tag: str,
    scale: int = 2,
    tile_size: int = 0,
    pad_for_alpha: bool = False,
    unsharp: bool = False,
    target_size: Optional[Tuple[int, int]] = None,
) -> Image.Image:
    orig_w, orig_h = img.size
    use_alpha = has_transparency(img)
    in_png = tmp_dir / f"{tag}_in.png"
    out_png = tmp_dir / f"{tag}_out.png"
    raw_size = (orig_w * scale, orig_h * scale)
    final_size = target_size if target_size is not None else raw_size

    if not use_alpha:
        img.convert("RGB").save(in_png, format="PNG")
        run_esrgan(binary, models_dir, model, gpu, in_png, out_png, tile_size=tile_size, scale=scale)
        up = Image.open(out_png).convert("RGB")
        if up.size != final_size:
            up = up.resize(final_size, Image.Resampling.LANCZOS)
        if unsharp:
            up = up.filter(ImageFilter.UnsharpMask(radius=1.2, percent=90, threshold=2))
        return up.convert("RGBA")

    rgba = img.convert("RGBA")
    if pad_for_alpha:
        p = 4
        padded = Image.new("RGBA", (orig_w + p * 2, orig_h + p * 2), (0, 0, 0, 0))
        padded.paste(rgba, (p, p))
        dilated = dilate_rgb(padded, passes=6)
        dilated.convert("RGB").save(in_png, format="PNG")
        run_esrgan(binary, models_dir, model, gpu, in_png, out_png, tile_size=tile_size, scale=scale)
        up_rgb = Image.open(out_png).convert("RGB")
        exp_p = ((orig_w + p * 2) * scale, (orig_h + p * 2) * scale)
        if up_rgb.size != exp_p:
            up_rgb = up_rgb.resize(exp_p, Image.Resampling.LANCZOS)
        up_rgb = up_rgb.crop((p * scale, p * scale, (p + orig_w) * scale, (p + orig_h) * scale))
    else:
        dilated = dilate_rgb(rgba, passes=6)
        dilated.convert("RGB").save(in_png, format="PNG")
        run_esrgan(binary, models_dir, model, gpu, in_png, out_png, tile_size=tile_size, scale=scale)
        up_rgb = Image.open(out_png).convert("RGB")
        if up_rgb.size != raw_size:
            up_rgb = up_rgb.resize(raw_size, Image.Resampling.LANCZOS)

    if up_rgb.size != final_size:
        up_rgb = up_rgb.resize(final_size, Image.Resampling.LANCZOS)
    if unsharp:
        up_rgb = up_rgb.filter(ImageFilter.UnsharpMask(radius=1.2, percent=90, threshold=2))

    up_a = rgba.getchannel("A").resize(final_size, Image.Resampling.LANCZOS)
    # Zero RGB strictly where alpha == 0 to keep PNG compact and clean
    keep_mask = up_a.point(lambda v: 255 if v > 0 else 0)
    black_rgb = Image.new("RGB", up_rgb.size, (0, 0, 0))
    clean_rgb = Image.composite(up_rgb, black_rgb, keep_mask)
    r, g, b = clean_rgb.split()
    return Image.merge("RGBA", (r, g, b, up_a))


def upscale_image_2x(
    img: Image.Image,
    binary: pathlib.Path,
    models_dir: pathlib.Path,
    model: str,
    gpu: str,
    tmp_dir: pathlib.Path,
    tag: str,
    tile_size: int = 0,
    pad_for_alpha: bool = False,
) -> Image.Image:
    return upscale_image_nx(
        img, binary, models_dir, model, gpu, tmp_dir, tag,
        scale=2, tile_size=tile_size, pad_for_alpha=pad_for_alpha,
    )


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
    if max_dim not in widths:
        widths.append(max_dim)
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
    if best is None:
        return None
    return (best[1], best[2], best[3])


def choose_pack_for_scale(
    frames: Dict[str, List[int]],
) -> Optional[Tuple[float, int, int, Dict[str, Tuple[int, int, int, int]]]]:
    for sc in ALLOWED_SCALES:
        rects = [
            (k, max(1, int(round(r[2] * sc))), max(1, int(round(r[3] * sc))))
            for k, r in frames.items()
        ]
        packed = shelf_pack(rects, max_dim=MAX_DIM, pad=PACK_PAD)
        if packed is not None:
            return (sc, packed[0], packed[1], packed[2])
    return None


def pack_temp_sheets(
    frames: Dict[str, List[int]],
) -> List[Tuple[int, int, Dict[str, Tuple[int, int, int, int]]]]:
    """Pack SD frames into temp sheets (<= TEMP_MAX_DIM) with generous transparent margin."""
    items = sorted(frames.items(), key=lambda kv: (-kv[1][3], -kv[1][2], kv[0]))
    sheets: List[Tuple[int, int, Dict[str, Tuple[int, int, int, int]]]] = []
    remaining = items[:]
    while remaining:
        # Build one shelf-packed sheet up to TEMP_MAX_DIM
        cur_w = TEMP_MARGIN
        cur_y = TEMP_MARGIN
        row_h = 0
        placed: Dict[str, Tuple[int, int, int, int]] = {}
        next_remaining = []
        max_used_w = 0
        for name, rect in remaining:
            fw, fh = rect[2], rect[3]
            slot_w = fw + TEMP_MARGIN * 2
            slot_h = fh + TEMP_MARGIN * 2
            if slot_w > TEMP_MAX_DIM or slot_h > TEMP_MAX_DIM:
                raise RuntimeError(f"Frame '{name}' ({fw}x{fh}) exceeds TEMP_MAX_DIM={TEMP_MAX_DIM}")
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
                if fh > row_h:
                    row_h = fh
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


def update_png_import_mipmaps(png_path: pathlib.Path, enable: bool) -> None:
    imp_path = png_path.with_name(png_path.name + ".import")
    if not imp_path.exists():
        return
    txt = imp_path.read_text(encoding="utf-8")
    target = "mipmaps/generate=true" if enable else "mipmaps/generate=false"
    updated = re.sub(r"mipmaps/generate=(true|false)", target, txt)
    if updated != txt:
        imp_path.write_text(updated, encoding="utf-8")


def update_tmx_for_hd(map_id: int, scale: float) -> None:
    sd_tmx = BACKUP_DIR / "maps" / f"{map_id}.tmx"
    out_tmx = ASSETS_DIR / "maps" / f"{map_id}.tmx"
    if not sd_tmx.exists():
        return
    tree = ET.parse(sd_tmx)
    root = tree.getroot()
    tw = int(root.get("tilewidth", "32"))
    th = int(root.get("tileheight", "32"))
    root.set("tilewidth", str(int(round(tw * scale))))
    root.set("tileheight", str(int(round(th * scale))))
    for ts in root.findall("tileset"):
        stw = int(ts.get("tilewidth", str(tw)))
        sth = int(ts.get("tileheight", str(th)))
        ts.set("tilewidth", str(int(round(stw * scale))))
        ts.set("tileheight", str(int(round(sth * scale))))
        img = ts.find("image")
        if img is not None:
            iw = int(img.get("width", "0"))
            ih = int(img.get("height", "0"))
            if iw > 0 and ih > 0:
                img.set("width", str(int(round(iw * scale))))
                img.set("height", str(int(round(ih * scale))))
    tree.write(out_tmx, encoding="utf-8", xml_declaration=True)


def upscale_map_file(
    rel_name: str,
    binary: pathlib.Path,
    models_dir: pathlib.Path,
    model: str,
    gpu: str,
    tmp_dir: pathlib.Path,
    tile_size: int,
) -> Dict:
    sd_png = BACKUP_DIR / "maps" / rel_name
    out_png = ASSETS_DIR / "maps" / rel_name
    img = Image.open(sd_png)
    orig_w, orig_h = img.size
    res_path = f"res://assets/maps/{rel_name}"
    if orig_w * 2 > MAX_DIM or orig_h * 2 > MAX_DIM:
        shutil.copy2(sd_png, out_png)
        return {"res_path": res_path, "skipped": True, "orig_w": orig_w, "orig_h": orig_h, "reason": "exceeds_4096_at_2x"}

    is_tile = rel_name.startswith("tile")
    up = upscale_image_2x(
        img, binary, models_dir, model, gpu, tmp_dir,
        tag=rel_name.replace(".", "_"), tile_size=tile_size,
        pad_for_alpha=not is_tile,
    )
    out_png.parent.mkdir(parents=True, exist_ok=True)
    up.save(out_png, format="PNG", optimize=True, compress_level=9)
    hd_w, hd_h = up.size
    assert hd_w <= MAX_DIM and hd_h <= MAX_DIM, f"Exceeded MAX_DIM: {rel_name} {hd_w}x{hd_h}"
    update_png_import_mipmaps(out_png, enable=not is_tile)
    if is_tile:
        m = re.match(r"tile(\d+)\.png", rel_name)
        if m:
            update_tmx_for_hd(int(m.group(1)), 2.0)
    return {
        "res_path": res_path,
        "skipped": False,
        "orig_w": orig_w,
        "orig_h": orig_h,
        "hd_w": hd_w,
        "hd_h": hd_h,
        "scale": 2.0,
        "repacked": False,
    }


def upscale_atlas_file(
    rel_atlas: str,
    binary: pathlib.Path,
    models_dir: pathlib.Path,
    model: str,
    gpu: str,
    tmp_dir: pathlib.Path,
    tile_size: int,
) -> Tuple[Dict, Dict[Tuple[int, int, int, int], Tuple[int, int, int, int]]]:
    sd_png = BACKUP_DIR / "atlas" / f"{rel_atlas}.png"
    sd_json = BACKUP_DIR / "atlas" / f"{rel_atlas}.frames.json"
    out_png = ASSETS_DIR / "atlas" / f"{rel_atlas}.png"
    out_json = ASSETS_DIR / "atlas" / f"{rel_atlas}.frames.json"
    res_path = f"res://assets/atlas/{rel_atlas}.png"

    src_img = Image.open(sd_png).convert("RGBA")
    orig_w, orig_h = src_img.size
    meta = json.loads(sd_json.read_text(encoding="utf-8"))
    frames: Dict[str, List[int]] = meta.get("frames", {})
    if not frames:
        shutil.copy2(sd_png, out_png)
        shutil.copy2(sd_json, out_json)
        return (
            {"res_path": res_path, "skipped": True, "orig_w": orig_w, "orig_h": orig_h, "reason": "no_frames"},
            {},
        )

    plan = choose_pack_for_scale(frames)
    if plan is None:
        shutil.copy2(sd_png, out_png)
        shutil.copy2(sd_json, out_json)
        return (
            {"res_path": res_path, "skipped": True, "orig_w": orig_w, "orig_h": orig_h, "reason": "cannot_pack_within_4096"},
            {},
        )

    scale, hd_w, hd_h, final_placed = plan
    temp_sheets = pack_temp_sheets(frames)
    upscaled_frames: Dict[str, Image.Image] = {}

    for si, (sw, sh, placed) in enumerate(temp_sheets):
        sheet = Image.new("RGBA", (sw, sh), (0, 0, 0, 0))
        for fname, (px, py, fw, fh) in placed.items():
            ox, oy, _, _ = frames[fname]
            crop = src_img.crop((ox, oy, ox + fw, oy + fh))
            sheet.paste(crop, (px, py))
        tag = f"{rel_atlas.replace('/', '_')}_s{si}"
        up_sheet = upscale_image_2x(
            sheet, binary, models_dir, model, gpu, tmp_dir,
            tag=tag, tile_size=tile_size, pad_for_alpha=False,
        )
        for fname, (px, py, fw, fh) in placed.items():
            f_up = up_sheet.crop((px * 2, py * 2, (px + fw) * 2, (py + fh) * 2))
            _, _, tw, th = final_placed[fname]
            if f_up.size != (tw, th):
                f_up = f_up.resize((tw, th), Image.Resampling.LANCZOS)
            upscaled_frames[fname] = f_up

    final_img = Image.new("RGBA", (hd_w, hd_h), (0, 0, 0, 0))
    new_frames: Dict[str, List[int]] = {}
    rect_map: Dict[Tuple[int, int, int, int], Tuple[int, int, int, int]] = {}
    for fname, old_rect in frames.items():
        nx, ny, nw, nh = final_placed[fname]
        assert 0 <= nx and 0 <= ny and nx + nw <= hd_w and ny + nh <= hd_h, (
            f"Frame out of bounds in {rel_atlas}:{fname}: {(nx, ny, nw, nh)} vs {(hd_w, hd_h)}"
        )
        final_img.paste(upscaled_frames[fname], (nx, ny))
        new_frames[fname] = [nx, ny, nw, nh]
        rect_map[(int(old_rect[0]), int(old_rect[1]), int(old_rect[2]), int(old_rect[3]))] = (nx, ny, nw, nh)

    out_png.parent.mkdir(parents=True, exist_ok=True)
    final_img.save(out_png, format="PNG", optimize=True, compress_level=9)
    update_png_import_mipmaps(out_png, enable=True)

    new_meta = dict(meta)
    new_meta["atlas"] = [hd_w, hd_h]
    new_meta["hd_scale"] = scale
    new_meta["frames"] = new_frames
    out_json.write_text(json.dumps(new_meta, separators=(",", ":")), encoding="utf-8")

    return (
        {
            "res_path": res_path,
            "skipped": False,
            "orig_w": orig_w,
            "orig_h": orig_h,
            "hd_w": hd_w,
            "hd_h": hd_h,
            "scale": scale,
            "repacked": True,
            "frame_count": len(frames),
            "temp_sheets": len(temp_sheets),
        },
        rect_map,
    )


def remap_all_tres(rect_maps: Dict[str, Dict[Tuple[int, int, int, int], Tuple[int, int, int, int]]]) -> Tuple[int, int]:
    """Always reads from _assets_sd_backup/sprites/ and writes remapped .tres to assets/sprites/."""
    remapped_files = 0
    remapped_rects = 0
    sd_sprites = BACKUP_DIR / "sprites"
    out_sprites = ASSETS_DIR / "sprites"

    for sd_tres in sorted(sd_sprites.rglob("*.tres")):
        rel = sd_tres.relative_to(sd_sprites)
        dst = out_sprites / rel
        txt = sd_tres.read_text(encoding="utf-8")
        exts: Dict[str, str] = {}
        for m in EXT_TEX_RE.finditer(txt):
            pm = PATH_ATTR_RE.search(m.group(0))
            im = ID_ATTR_RE.search(m.group(0))
            if pm and im:
                exts[im.group(1)] = pm.group(1)

        if not any(rp in rect_maps for rp in exts.values()):
            shutil.copy2(sd_tres, dst)
            continue

        file_changed = False

        def repl(m: re.Match) -> str:
            nonlocal file_changed, remapped_rects
            ext_id = m.group(2)
            rp = exts.get(ext_id, "")
            rmap = rect_maps.get(rp)
            if not rmap:
                return m.group(0)
            old_r = (int(m.group(3)), int(m.group(4)), int(m.group(5)), int(m.group(6)))
            new_r = rmap.get(old_r)
            if new_r is None:
                return m.group(0)
            file_changed = True
            remapped_rects += 1
            return f"{m.group(1)}{new_r[0]}, {new_r[1]}, {new_r[2]}, {new_r[3]}{m.group(7)}"

        new_txt = SUB_ATLAS_RE.sub(repl, txt)
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_text(new_txt, encoding="utf-8")
        if file_changed:
            remapped_files += 1

    return remapped_files, remapped_rects


def restore_sd() -> None:
    if not BACKUP_DIR.exists():
        print("No _assets_sd_backup/ found; nothing to restore.")
        return
    for sub in ("maps", "atlas", "sprites"):
        src = BACKUP_DIR / sub
        dst = ASSETS_DIR / sub
        for p in src.rglob("*"):
            if not p.is_file():
                continue
            rel = p.relative_to(src)
            out = dst / rel
            out.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, out)
        # Reset mipmaps/generate=false for PNGs in atlas/maps
        for imp in dst.rglob("*.png.import"):
            txt = imp.read_text(encoding="utf-8")
            updated = re.sub(r"mipmaps/generate=true", "mipmaps/generate=false", txt)
            if updated != txt:
                imp.write_text(updated, encoding="utf-8")
    if MANIFEST_PATH.exists():
        MANIFEST_PATH.unlink()
    print("Restored SD assets from _assets_sd_backup/ and removed hd_scale_manifest.json.")


def collect_unused_generated_skips() -> List[Dict]:
    skips = []
    gen_dir = BACKUP_DIR / "maps" / "generated"
    if gen_dir.exists():
        for p in sorted(gen_dir.glob("*.png")):
            w, h = Image.open(p).size
            skips.append({
                "path": f"res://assets/maps/generated/{p.name}",
                "orig_w": w,
                "orig_h": h,
                "reason": "unused_fallback_png_exceeds_4096_at_2x",
            })
    return skips


def build_map_tiers(
    binary: pathlib.Path,
    models_dir: pathlib.Path,
    gpu: str,
    tile_size: int,
) -> None:
    """
    Generate 2x (assets/maps_med/) and sharp 4x-capped <= 4096px (assets/maps_hd/)
    WITHOUT ever modifying assets/maps/ (SD originals + 1..5.tmx remain untouched).
    """
    MAPS_MED_DIR.mkdir(parents=True, exist_ok=True)
    MAPS_HD_DIR.mkdir(parents=True, exist_ok=True)
    map_files = [f"map_bg{i}.png" for i in range(1, 6)] + [f"tile{i}.png" for i in range(1, 6)]
    t_start = time.time()

    with tempfile.TemporaryDirectory(prefix="ns_map_tiers_") as td:
        tmp_dir = pathlib.Path(td)
        for idx, rel_name in enumerate(map_files, 1):
            sd_png = BACKUP_DIR / "maps" / rel_name
            img = Image.open(sd_png)
            orig_w, orig_h = img.size
            is_tile = rel_name.startswith("tile")

            # MEDIUM tier: 2x via realesr-animevideov3
            t0 = time.time()
            med_out = MAPS_MED_DIR / rel_name
            med_img = upscale_image_nx(
                img, binary, models_dir, "realesr-animevideov3", gpu, tmp_dir,
                tag=f"med_{rel_name.replace('.', '_')}",
                scale=2, tile_size=tile_size, pad_for_alpha=not is_tile,
                unsharp=False, target_size=(orig_w * 2, orig_h * 2),
            )
            med_img.save(med_out, format="PNG", optimize=True, compress_level=9)
            assert med_img.size[0] <= MAX_DIM and med_img.size[1] <= MAX_DIM
            print(f"[MED {idx}/{len(map_files)}] {rel_name}: {orig_w}x{orig_h} -> {med_img.size[0]}x{med_img.size[1]} (2x) in {time.time()-t0:.2f}s")

            # HD tier: 4x via realesrgan-x4plus-anime, capped to max integer factor <= 4096px + UnsharpMask
            t1 = time.time()
            k_cap = 4 if (orig_w * 4 <= MAX_DIM and orig_h * 4 <= MAX_DIM) else 2
            hd_size = (orig_w * k_cap, orig_h * k_cap)
            hd_out = MAPS_HD_DIR / rel_name
            hd_img = upscale_image_nx(
                img, binary, models_dir, "realesrgan-x4plus-anime", gpu, tmp_dir,
                tag=f"hd_{rel_name.replace('.', '_')}",
                scale=4, tile_size=tile_size, pad_for_alpha=not is_tile,
                unsharp=True, target_size=hd_size,
            )
            hd_img.save(hd_out, format="PNG", optimize=True, compress_level=9)
            assert hd_img.size[0] <= MAX_DIM and hd_img.size[1] <= MAX_DIM
            print(f"[HD  {idx}/{len(map_files)}] {rel_name}: {orig_w}x{orig_h} -> {hd_img.size[0]}x{hd_img.size[1]} ({k_cap}x supersampled) in {time.time()-t1:.2f}s")

    print(f"Finished 3-tier map generation in {time.time()-t_start:.1f}s (assets/maps/ SD untouched).")


def main() -> None:
    parser = argparse.ArgumentParser(description="Batch AI Upscale 2x HD for naruto-senki-godot.")
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--test-sample", action="store_true", help="Upscale 1 map + Naruto + SkillEffect sample.")
    mode.add_argument("--all", action="store_true", help="Upscale all 5 maps, all Unit atlases, and all Effects.")
    mode.add_argument("--maps-tiers", action="store_true", help="Build assets/maps_med (2x) and assets/maps_hd (4x sharp <=4096) keeping assets/maps SD untouched.")
    mode.add_argument("--effects-only", action="store_true", help="Upscale ONLY 34 *_Skill atlases + 3 Effects atlases.")
    mode.add_argument("--restore-sd", action="store_true", help="Restore original SD assets from _assets_sd_backup/.")
    parser.add_argument("--realesrgan", default="", help="Path to realesrgan-ncnn-vulkan binary.")
    parser.add_argument("--models-dir", default="", help="Path to Real-ESRGAN models directory.")
    parser.add_argument("--model", default="realesr-animevideov3", help="Real-ESRGAN model name.")
    parser.add_argument("--gpu", default="0", help="Vulkan GPU device index (default 0).")
    parser.add_argument("--tile-size", type=int, default=0, help="Tile size (0=auto).")
    args = parser.parse_args()

    if args.restore_sd:
        restore_sd()
        return

    ensure_backup()
    binary = find_realesrgan(args.realesrgan)
    models_dir = pathlib.Path(args.models_dir) if args.models_dir else (binary.parent / "models")
    if not models_dir.is_dir():
        raise FileNotFoundError(f"Models directory not found: {models_dir}")

    if args.maps_tiers:
        build_map_tiers(binary, models_dir, args.gpu, args.tile_size)
        return

    if args.test_sample:
        map_files = ["map_bg1.png", "tile1.png"]
        atlas_files = [
            "Unit/Ninja/Naruto/Naruto",
            "Unit/Ninja/Naruto/Naruto_Skill",
            "Effects/SkillEffect",
        ]
        print("Mode: TEST SAMPLE (map_bg1, tile1/1.tmx, Naruto, Naruto_Skill, SkillEffect)")
    elif args.effects_only:
        map_files = []
        atlas_files = []
        for sub in ("Unit", "Effects"):
            sd_sub = BACKUP_DIR / "atlas" / sub
            for fj in sorted(sd_sub.rglob("*.frames.json")):
                rel = str(fj.relative_to(BACKUP_DIR / "atlas")).replace("\\", "/")
                if sub == "Unit" and not rel.endswith("_Skill.frames.json"):
                    continue
                atlas_files.append(rel.removesuffix(".frames.json"))
        print(f"Mode: EFFECTS ONLY ({len(atlas_files)} effect/*_Skill atlases)")
    else:
        map_files = [f"map_bg{i}.png" for i in range(1, 6)] + [f"tile{i}.png" for i in range(1, 6)]
        atlas_files = []
        for sub in ("Unit", "Effects"):
            sd_sub = BACKUP_DIR / "atlas" / sub
            for fj in sorted(sd_sub.rglob("*.frames.json")):
                rel = str(fj.relative_to(BACKUP_DIR / "atlas")).replace("\\", "/")
                atlas_files.append(rel.removesuffix(".frames.json"))
        print(f"Mode: ALL ({len(map_files)} map files, {len(atlas_files)} sprite/effect atlases)")

    t_start = time.time()
    manifest_assets: Dict[str, Dict] = {}
    skipped: List[Dict] = collect_unused_generated_skips()
    rect_maps: Dict[str, Dict[Tuple[int, int, int, int], Tuple[int, int, int, int]]] = {}

    with tempfile.TemporaryDirectory(prefix="ns_hd_") as td:
        tmp_dir = pathlib.Path(td)

        # 1. Maps
        for idx, rel_name in enumerate(map_files, 1):
            t0 = time.time()
            info = upscale_map_file(rel_name, binary, models_dir, args.model, args.gpu, tmp_dir, args.tile_size)
            rp = info.pop("res_path")
            if info.pop("skipped", False):
                info["path"] = rp
                skipped.append(info)
                print(f"[map {idx}/{len(map_files)}] SKIP {rel_name}: {info.get('reason')}")
            else:
                manifest_assets[rp] = info
                print(
                    f"[map {idx}/{len(map_files)}] OK {rel_name}: "
                    f"{info['orig_w']}x{info['orig_h']} -> {info['hd_w']}x{info['hd_h']} "
                    f"({info['scale']}x) in {time.time()-t0:.2f}s"
                )

        # 2. Atlases
        for idx, rel_atlas in enumerate(atlas_files, 1):
            t0 = time.time()
            info, rmap = upscale_atlas_file(rel_atlas, binary, models_dir, args.model, args.gpu, tmp_dir, args.tile_size)
            rp = info.pop("res_path")
            if info.pop("skipped", False):
                info["path"] = rp
                skipped.append(info)
                print(f"[atlas {idx}/{len(atlas_files)}] SKIP {rel_atlas}: {info.get('reason')}")
            else:
                manifest_assets[rp] = info
                rect_maps[rp] = rmap
                print(
                    f"[atlas {idx}/{len(atlas_files)}] OK {rel_atlas}: "
                    f"{info['orig_w']}x{info['orig_h']} -> {info['hd_w']}x{info['hd_h']} "
                    f"({info['scale']}x, {info['frame_count']}f, {info['temp_sheets']}sh) in {time.time()-t0:.2f}s"
                )

    # 3. Remap .tres SpriteFrames from SD backup
    remapped_files, remapped_rects = remap_all_tres(rect_maps)
    print(f"Remapped {remapped_rects} AtlasTexture rects across {remapped_files} .tres files.")

    # 4. Write manifest
    manifest = {
        "version": 1,
        "model": args.model,
        "max_dim": MAX_DIM,
        "mode": "sample" if args.test_sample else "all",
        "assets": manifest_assets,
        "skipped": skipped,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    elapsed = time.time() - t_start
    print(f"Done in {elapsed:.1f}s. Upscaled: {len(manifest_assets)}, Skipped: {len(skipped)}. Manifest: {MANIFEST_PATH}")


if __name__ == "__main__":
    main()
