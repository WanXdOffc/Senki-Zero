"""
Generate typed UnitData .tres resources from the converted unit JSON.
"""
import argparse, os, json
from pathlib import Path

DEFAULT_GODOT = Path(__file__).resolve().parents[2]
GODOT = os.environ.get("NARUTO_SENKI_GODOT", str(DEFAULT_GODOT))
UNITS = os.path.join(GODOT, "assets", "data", "units")

def gd(v):
    if v is None:
        return "null"
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    if isinstance(v, (int, float)):
        return str(v)
    if isinstance(v, list):
        return "[" + ", ".join(gd(x) for x in v) + "]"
    if isinstance(v, dict):
        return "{" + ", ".join('%s: %s' % (json.dumps(k, ensure_ascii=False), gd(x)) for k, x in v.items()) + "}"
    raise TypeError(str(type(v)))

def main():
    global GODOT, UNITS
    parser = argparse.ArgumentParser(description="Generate typed UnitData .tres resources from unit JSON files.")
    parser.add_argument("--godot", default=GODOT,
                        help="Path to Godot project root (default: repo root or NARUTO_SENKI_GODOT).")
    args = parser.parse_args()
    GODOT = os.path.abspath(args.godot)
    UNITS = os.path.join(GODOT, "assets", "data", "units")

    count = 0
    for root, _, files in os.walk(UNITS):
        for fn in files:
            if not fn.endswith(".json"):
                continue
            jp = os.path.join(root, fn)
            data = json.load(open(jp, encoding="utf-8"))
            tp = jp[:-5] + ".tres"
            body = (
                '[gd_resource type="Resource" script_class="UnitData" load_steps=2 format=3]\n\n'
                '[ext_resource type="Script" path="res://scripts/data/unit_data.gd" id="1_script"]\n\n'
                '[resource]\n'
                'script = ExtResource("1_script")\n'
                'id = %s\n'
                'source = %s\n'
                'actions = Array[Dictionary](%s)\n'
            ) % (gd(data["id"]), gd(data["source"]), gd(data["actions"]))
            with open(tp, "w", encoding="utf-8") as f:
                f.write(body)
            count += 1
    print("unit tres written:", count)

if __name__ == "__main__":
    main()
