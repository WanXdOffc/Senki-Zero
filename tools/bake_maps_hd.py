#!/usr/bin/env python3
"""
Pre-bake all 5 battle maps (1..5.tmx) directly from _assets_sd_backup/maps/
into seamless flat chunked images for LOW (1x), MEDIUM (2x), and HD (4x sharp).

Every output PNG is strictly <= 4096px wide/tall (zero YATI TileSet drift, zero gray gaps).
Also applies lossy import compression (compress/mode=1, lossy_quality=0.88) + mipmaps
on any existing .png.import files under assets/maps_baked/.
"""
from __future__ import annotations

import base64
import gzip
import json
import pathlib
import re
import shutil
import struct
import subprocess
import tempfile
import time
import xml.etree.ElementTree as ET
import zlib
from typing import Dict, List, Tuple

from PIL import Image, ImageChops, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parents[1]
ASSETS_DIR = ROOT / "assets"
BACKUP_MAPS = ROOT / "_assets_sd_backup" / "maps"
OUT_DIR = ASSETS_DIR / "maps_baked"
OLD_MED_DIR = ASSETS_DIR / "maps_med"
OLD_HD_DIR = ASSETS_DIR / "maps_hd"

MAX_DIM = 4096
FLIP_H = 0x80000000
FLIP_V = 0x40000000
FLIP_D = 0x20000000
GID_MASK = 0x1FFFFFFF
OVERLAP = 32


def find_realesrgan() -> pathlib.Path:
    which = shutil.which("realesrgan-ncnn-vulkan")
    if which:
        return pathlib.Path(which)
    fallback = pathlib.Path("/tmp/realesrgan/realesrgan-ncnn-vulkan")
    if fallback.is_file():
        return fallback
    raise FileNotFoundError("realesrgan-ncnn-vulkan not found")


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


def decode_data(data_el: ET.Element) -> List[int]:
    comp = data_el.get("compression")
    raw = "".join(data_el.itertext()).strip()
    b = base64.b64decode(raw)
    if comp == "gzip":
        b = gzip.decompress(b)
    elif comp == "zlib":
        b = zlib.decompress(b)
    elif comp not in (None, ""):
        raise ValueError(f"unsupported compression {comp}")
    n = len(b) // 4
    return list(struct.unpack(f"<{n}I", b[: n * 4]))


def bake_tmx_1x(map_id: int) -> Image.Image:
    tmx_path = BACKUP_MAPS / f"{map_id}.tmx"
    root = ET.parse(tmx_path).getroot()
    w = int(root.get("width"))
    h = int(root.get("height"))
    tw = int(root.get("tilewidth"))
    th = int(root.get("tileheight"))

    tilesets = []
    texcache: Dict[str, Image.Image] = {}
    for ts in root.findall("tileset"):
        img_el = ts.find("image")
        stw = int(ts.get("tilewidth"))
        sth = int(ts.get("tileheight"))
        src = img_el.get("source")
        tex = Image.open(BACKUP_MAPS / src).convert("RGBA")
        texcache[src] = tex
        iw, ih = tex.size
        cols = int(ts.get("columns")) if ts.get("columns") else iw // stw
        tilesets.append({
            "firstgid": int(ts.get("firstgid")),
            "tw": stw, "th": sth, "src": src, "columns": cols,
        })

    comp = Image.new("RGBA", (w * tw, h * th), (0, 0, 0, 0))
    for layer in root.findall("layer"):
        if layer.get("name") == "tower":
            continue
        gids = decode_data(layer.find("data"))
        for i, gid in enumerate(gids):
            base = gid & GID_MASK
            if base == 0:
                continue
            ts = None
            for cand in tilesets:
                if base >= cand["firstgid"]:
                    ts = cand
            if ts is None:
                continue
            local = base - ts["firstgid"]
            cx = local % ts["columns"]
            cy = local // ts["columns"]
            tile = texcache[ts["src"]].crop((
                cx * ts["tw"], cy * ts["th"],
                cx * ts["tw"] + ts["tw"], cy * ts["th"] + ts["th"],
            ))
            # Tiled flip order: D (transpose) -> H -> V
            if gid & FLIP_D:
                tile = tile.transpose(Image.Transpose.TRANSPOSE)
            if gid & FLIP_H:
                tile = tile.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            if gid & FLIP_V:
                tile = tile.transpose(Image.Transpose.FLIP_TOP_BOTTOM)
            x = (i % w) * tw
            y = (i // w) * th
            comp.alpha_composite(tile, (x, y))
    return comp


def run_esrgan(binary: pathlib.Path, models_dir: pathlib.Path, model: str, scale: int, in_p: pathlib.Path, out_p: pathlib.Path) -> None:
    cmd = [
        str(binary), "-i", str(in_p), "-o", str(out_p),
        "-n", model, "-s", str(scale), "-g", "0", "-m", str(models_dir), "-f", "png",
    ]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0 or not out_p.exists():
        raise RuntimeError(f"realesrgan failed on {in_p}: {proc.stderr}")


def upscale_chunk(
    rgba: Image.Image,
    binary: pathlib.Path,
    models_dir: pathlib.Path,
    model: str,
    scale: int,
    tmp_dir: pathlib.Path,
    tag: str,
    unsharp: bool = False,
) -> Image.Image:
    w, h = rgba.size
    dilated = dilate_rgb(rgba, passes=6)
    in_p = tmp_dir / f"{tag}_in.png"
    out_p = tmp_dir / f"{tag}_out.png"
    dilated.convert("RGB").save(in_p, format="PNG")
    run_esrgan(binary, models_dir, model, scale, in_p, out_p)
    up_rgb = Image.open(out_p).convert("RGB")
    target = (w * scale, h * scale)
    if up_rgb.size != target:
        up_rgb = up_rgb.resize(target, Image.Resampling.LANCZOS)
    if unsharp:
        up_rgb = up_rgb.filter(ImageFilter.UnsharpMask(radius=1.2, percent=90, threshold=2))
    up_a = rgba.getchannel("A").resize(target, Image.Resampling.LANCZOS)
    keep = up_a.point(lambda v: 255 if v > 0 else 0)
    clean_rgb = Image.composite(up_rgb, Image.new("RGB", target, (0, 0, 0)), keep)
    r, g, b = clean_rgb.split()
    return Image.merge("RGBA", (r, g, b, up_a))


def update_import_compression(png_path: pathlib.Path, enable_mipmaps: bool) -> None:
    imp = png_path.with_name(png_path.name + ".import")
    if not imp.exists():
        return
    txt = imp.read_text(encoding="utf-8")
    txt = re.sub(r"compress/mode=\d+", "compress/mode=1", txt)
    txt = re.sub(r"compress/lossy_quality=[0-9.]+", "compress/lossy_quality=0.88", txt)
    txt = re.sub(r"mipmaps/generate=(true|false)", "mipmaps/generate=true" if enable_mipmaps else "mipmaps/generate=false", txt)
    imp.write_text(txt, encoding="utf-8")


def copy_or_upscale_bg(map_id: int, tier: str, src_old_dir: pathlib.Path, dst_path: pathlib.Path, binary: pathlib.Path, models_dir: pathlib.Path, tmp_dir: pathlib.Path) -> None:
    old_bg = src_old_dir / f"map_bg{map_id}.png"
    if old_bg.exists():
        shutil.copy2(old_bg, dst_path)
        return
    sd_bg = Image.open(BACKUP_MAPS / f"map_bg{map_id}.png").convert("RGB")
    scale = 2 if tier == "med" else 4
    model = "realesr-animevideov3" if tier == "med" else "realesrgan-x4plus-anime"
    in_p = tmp_dir / f"bg_{tier}_{map_id}_in.png"
    out_p = tmp_dir / f"bg_{tier}_{map_id}_out.png"
    sd_bg.save(in_p, format="PNG")
    run_esrgan(binary, models_dir, model, scale, in_p, out_p)
    up = Image.open(out_p).convert("RGB")
    if tier == "hd":
        up = up.filter(ImageFilter.UnsharpMask(radius=1.2, percent=90, threshold=2))
    up.save(dst_path, format="PNG", optimize=True, compress_level=9)


def main() -> None:
    binary = find_realesrgan()
    models_dir = binary.parent / "models"
    for sub in ("low", "med", "hd"):
        (OUT_DIR / sub).mkdir(parents=True, exist_ok=True)

    t_start = time.time()
    manifest: Dict = {"version": 1, "maps": {}}

    with tempfile.TemporaryDirectory(prefix="ns_bake_") as td:
        tmp_dir = pathlib.Path(td)
        for map_id in range(1, 6):
            t0 = time.time()
            baked_1x = bake_tmx_1x(map_id)
            bw, bh = baked_1x.size
            assert bw == 3072 and bh == 320, f"Unexpected map {map_id} size: {bw}x{bh}"

            # LOW: 1x single PNG (3072x320)
            low_p = OUT_DIR / "low" / f"map{map_id}.png"
            baked_1x.save(low_p, format="PNG", optimize=True, compress_level=9)
            update_import_compression(low_p, enable_mipmaps=False)

            # MED: 2 chunks (1536x320 each) with 32px overlap -> 2x (3072x640 each)
            med_chunks = []
            for ci in range(2):
                x0 = ci * 1536
                x1 = x0 + 1536
                pad_l = OVERLAP if x0 > 0 else 0
                pad_r = OVERLAP if x1 < bw else 0
                crop = baked_1x.crop((x0 - pad_l, 0, x1 + pad_r, bh))
                up = upscale_chunk(crop, binary, models_dir, "realesr-animevideov3", 2, tmp_dir, f"m{map_id}_med_c{ci}", unsharp=False)
                out_c = up.crop((pad_l * 2, 0, up.width - pad_r * 2, up.height))
                assert out_c.size == (3072, 640), f"Bad med chunk size: {out_c.size}"
                out_p = OUT_DIR / "med" / f"map{map_id}_c{ci}.png"
                out_c.save(out_p, format="PNG", optimize=True, compress_level=9)
                update_import_compression(out_p, enable_mipmaps=True)
                med_chunks.append({"path": f"res://assets/maps_baked/med/map{map_id}_c{ci}.png", "x": x0, "w": 1536, "h": 320})

            med_bg = OUT_DIR / "med" / f"map_bg{map_id}.png"
            copy_or_upscale_bg(map_id, "med", OLD_MED_DIR, med_bg, binary, models_dir, tmp_dir)
            update_import_compression(med_bg, enable_mipmaps=True)

            # HD: 3 chunks (1024x320 each) with 32px overlap -> 4x sharp (4096x1280 each)
            hd_chunks = []
            for ci in range(3):
                x0 = ci * 1024
                x1 = x0 + 1024
                pad_l = OVERLAP if x0 > 0 else 0
                pad_r = OVERLAP if x1 < bw else 0
                crop = baked_1x.crop((x0 - pad_l, 0, x1 + pad_r, bh))
                up = upscale_chunk(crop, binary, models_dir, "realesrgan-x4plus-anime", 4, tmp_dir, f"m{map_id}_hd_c{ci}", unsharp=True)
                out_c = up.crop((pad_l * 4, 0, up.width - pad_r * 4, up.height))
                assert out_c.size == (4096, 1280), f"Bad hd chunk size: {out_c.size}"
                out_p = OUT_DIR / "hd" / f"map{map_id}_c{ci}.png"
                out_c.save(out_p, format="PNG", optimize=True, compress_level=9)
                update_import_compression(out_p, enable_mipmaps=True)
                hd_chunks.append({"path": f"res://assets/maps_baked/hd/map{map_id}_c{ci}.png", "x": x0, "w": 1024, "h": 320})

            hd_bg = OUT_DIR / "hd" / f"map_bg{map_id}.png"
            copy_or_upscale_bg(map_id, "hd", OLD_HD_DIR, hd_bg, binary, models_dir, tmp_dir)
            update_import_compression(hd_bg, enable_mipmaps=True)

            manifest["maps"][str(map_id)] = {
                "orig_w": bw, "orig_h": bh,
                "low": [{"path": f"res://assets/maps_baked/low/map{map_id}.png", "x": 0, "w": bw, "h": bh}],
                "med": med_chunks,
                "hd": hd_chunks,
            }
            print(f"[Map {map_id}/5] baked LOW/MED/HD in {time.time()-t0:.1f}s")

    (OUT_DIR / "manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    # Clean up obsolete duplicate map tier folders
    for old in (OLD_MED_DIR, OLD_HD_DIR):
        if old.exists():
            shutil.rmtree(old)
            print(f"Removed obsolete {old}")

    print(f"Done baking all 5 maps (3 tiers) in {time.time()-t_start:.1f}s.")


if __name__ == "__main__":
    main()
