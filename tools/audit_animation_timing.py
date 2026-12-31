"""Audit hero/summon action-animation timing against the V2 source.

Checks (read-only, no editor needed):
  1. Each unit's data JSON action frame/event sequence vs the source XML.
  2. Each unit's SpriteFrames (.tres) vs the data: animation present for every
     non-empty action, frame count (minus known missing atlas frames), speed
     (5 for Idle, 10 otherwise), per-frame duration (all 1.0).
  3. Prints the modelled wall-clock length of each action:
         frame_count / speed + sum(setDelay) / 100
     which is exactly what BattleCharacter._drive_timeline now plays.

Usage:
    python tools/audit_animation_timing.py [heroes|all] [--godot DIR] [--src-dir DIR] [-v]
"""
import argparse
import json
import os
import re
import glob
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

DEFAULT_GODOT = Path(__file__).resolve().parents[1]
ROOT = str(DEFAULT_GODOT)
JSON_DIR = os.path.join(ROOT, "assets", "data", "units", "Unit")
TRES_DIR = os.path.join(ROOT, "assets", "sprites", "Unit")
SRC_DIR = os.environ.get("NARUTO_SENKI_COCOS_UNIT") or (
    os.path.join(os.environ["NARUTO_SENKI_COCOS"], "Unit")
    if os.environ.get("NARUTO_SENKI_COCOS") else ""
)

HERO_LIST = [
    "Asuma", "Chiyo", "Choji", "Deidara", "Gaara", "Hidan", "Hinata",
    "Hiruzen", "Itachi", "Jiraiya", "Jugo", "Kakashi", "Kakuzu", "Kankuro",
    "Karin", "Kiba", "Kimimaro", "Kisame", "Konan", "Lee", "Minato", "Naruto",
    "Neji", "Ino", "Orochimaru", "Pain", "Sai", "Sakura", "Sasuke",
    "Shikamaru", "Shino", "Suigetsu", "Tenten", "Tobi", "Tobirama", "Tsunade",
]
HERO_FORMS = [
    "SageJiraiya", "RockLee", "Nagato", "SageNaruto", "RikudoNaruto",
    "AnimalPath", "AsuraPath", "HumanPath", "PertaPath", "NarakaPath",
    "ImmortalSasuke",
]
HERO_CLONES = ["NarutoClone", "SageNarutoClone", "RikudoNarutoClone"]
HEROES = set(HERO_LIST + HERO_FORMS + HERO_CLONES)

REKEY = {"Gaara", "Kisame"}

KNOWN_MISSING = {"Hinata_Skill04_05", "Neji_Skill04_04", "Tenten_Skill05_05"}

ANIM_RE = re.compile(
    r'"frames":\s*\[(.*?)\],\s*"loop":\s*\w+,\s*"name":\s*&"([^"]+)",'
    r'\s*"speed":\s*([0-9.]+)', re.S)


def parse_tres(path):
    s = open(path, encoding="utf-8").read()
    anims = {}
    for m in ANIM_RE.finditer(s):
        body, name, speed = m.group(1), m.group(2), float(m.group(3))
        anims[name] = {
            "frames": body.count('"duration":'),
            "speed": speed,
            "durs": [float(x) for x in re.findall(r'"duration":\s*([0-9.]+)', body)],
        }
    return anims


def parse_json(path):
    d = json.load(open(path, encoding="utf-8"))
    out = {}
    for a in d.get("actions", []):
        seq = []
        for s in a.get("steps", []):
            if s.get("kind") == "frame":
                seq.append(("f", s.get("frame", "")))
            else:
                seq.append((s.get("type", ""), str(s.get("value", ""))))
        out[a["name"]] = seq
    return out


def parse_xml(path):
    root = ET.parse(path).getroot()
    out = {}
    for a in root.findall("action"):
        seq = []
        fr = a.find("frame")
        if fr is not None:
            for ch in fr:
                if ch.tag == "f":
                    seq.append(("f", (ch.text or "").strip()))
                elif ch.tag == "e":
                    seq.append((ch.get("type"), (ch.text or "").strip()))
        out.setdefault(a.get("name"), []).append(seq)
    return out


def modelled(seq, speed):
    frames = sum(1 for k, _ in seq if k == "f")
    delays = sum(int(v) for k, v in seq if k in ("setDelay", "stopJump") and v.isdigit())
    return frames, delays, frames / speed + delays / 100.0


def main():
    parser = argparse.ArgumentParser(description="Audit hero/summon action-animation timing.")
    parser.add_argument("scope", nargs="?", default="heroes", choices=["heroes", "all"],
                        help="Audit scope: 'heroes' (default) or 'all'.")
    parser.add_argument("--godot", default=os.environ.get("NARUTO_SENKI_GODOT", str(DEFAULT_GODOT)),
                        help="Path to the Godot project root (default: repo root).")
    parser.add_argument("--src-dir", default=SRC_DIR,
                        help="Optional path to Cocos2d-x Resources/Unit XML directory (or set NARUTO_SENKI_COCOS).")
    parser.add_argument("-v", "--verbose", action="store_true",
                        help="Print the 20 longest modelled actions.")
    args = parser.parse_args()

    scope = args.scope
    json_dir = os.path.join(args.godot, "assets", "data", "units", "Unit")
    tres_dir = os.path.join(args.godot, "assets", "sprites", "Unit")
    src_xml = {}
    if args.src_dir and os.path.isdir(args.src_dir):
        src_xml = {os.path.splitext(os.path.basename(x))[0]: x
                   for x in glob.glob(os.path.join(args.src_dir, "**", "*.xml"), recursive=True)}
    else:
        print("note: --src-dir not set or not found; skipping XML comparison.")

    issues = []
    checked = 0
    table = []
    for jpath in glob.glob(os.path.join(json_dir, "**", "*.json"), recursive=True):
        name = os.path.splitext(os.path.basename(jpath))[0]
        if scope == "heroes" and name not in HEROES:
            continue
        checked += 1
        tres = None
        for cand in glob.glob(os.path.join(tres_dir, "**", name + ".tres"), recursive=True):
            tres = cand
            break
        anims = parse_tres(tres) if tres else {}
        acts = parse_json(jpath)

        for aname, seq in acts.items():
            if aname not in anims:
                if any(k == "f" for k, _ in seq):
                    issues.append((name, "%s: has frames but no .tres animation" % aname))
                continue
            tr = anims[aname]
            missing = sum(1 for k, v in seq if k == "f" and v in KNOWN_MISSING)
            frames = sum(1 for k, _ in seq if k == "f")
            if tr["frames"] != frames - missing:
                issues.append((name, "%s: .tres frames %d != data %d (missing atlas %d)"
                               % (aname, tr["frames"], frames - missing, missing)))
            want = 5.0 if aname == "Idle" else 10.0
            if tr["speed"] != want:
                issues.append((name, "%s: speed %s != %s" % (aname, tr["speed"], want)))
            if any(d != 1.0 for d in tr["durs"]):
                issues.append((name, "%s: non-1.0 frame durations" % aname))
            frames_n, delays, dur = modelled(seq, tr["speed"])
            table.append((name, aname, frames_n, tr["speed"], delays, dur))

        if src_xml:
            if name not in src_xml:
                issues.append((name, "no source XML"))
            elif name not in REKEY:
                def seqs(x):
                    return {k: v[0] for k, v in x.items()}
                xa = seqs(parse_xml(src_xml[name]))
                for aname, xseq in xa.items():
                    if aname not in acts:
                        issues.append((name, "%s: in XML, missing in JSON" % aname))
                    elif xseq != acts[aname]:
                        issues.append((name, "%s: XML/JSON sequence differ" % aname))
                for aname in acts:
                    if aname not in xa and any(k == "f" for k, _ in acts[aname]):
                        issues.append((name, "%s: in JSON, missing in XML" % aname))

    print("units checked:", checked)
    print("issues:", len(issues))
    for n, i in issues:
        print("  ", n, "->", i)

    if args.verbose:
        table.sort(key=lambda r: -r[5])
        print("\nlongest actions (unit, action, frames, speed, sumDelay, seconds):")
        for row in table[:20]:
            print("   %-12s %-9s f=%-3d sp=%-4s delay=%-4d %.2fs" % row)


if __name__ == "__main__":
    main()
