#!/usr/bin/env python3
"""Registers a brand-new prop with the Blender pipeline.

    python .claude/skills/last-haul-maps/scripts/new_prop.py rowboat --size 1.4 0.6 3.2 \
        --mats wood,wood_dark,rust --class large --surface wood --pen 15

tools/props/blender/build_props.py checks every model against tools/props/baseline.json, which
was recorded from the props that already existed. For a new prop the entry is its spec instead:
the size, materials and collision the model has to meet. This writes that entry, lists the kind
in waves.py and prints the GDScript stub that gives the game its collision and surface info.

Size is width (x), height (y), depth (z) in metres. Floor props are centred on the origin with
their base at y = 0. Wall props have their back at z = 0. Front faces +Z.
"""
import argparse
import json
import re
import sys
from pathlib import Path

NEW_WAVE = 9  # waves 1-8 are the remodel of the original props


def fail(message):
    sys.exit("error: " + message)


def num(v):
    return f"{v:g}"


def vec(v):
    return "Vector3(%s)" % ", ".join(num(c) for c in v)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("kind")
    p.add_argument("--size", nargs=3, type=float, required=True, metavar=("W", "H", "D"))
    p.add_argument("--mats", required=True, help="comma-separated Mats keys the model may use")
    p.add_argument("--class", dest="cls", required=True, help="triangle budget class from waves.py")
    p.add_argument("--surface", default="metal", help="impact surface: metal, wood, concrete...")
    p.add_argument("--pen", type=float, default=25.0, help="penetration resistance")
    p.add_argument("--box", nargs=6, type=float, action="append", metavar=("CX", "CY", "CZ", "SX", "SY", "SZ"),
                   help="collision box; repeat for more. Default: one box around the prop")
    p.add_argument("--no-collision", action="store_true")
    p.add_argument("--no-shadow", action="store_true")
    p.add_argument("--wall", action="store_true", help="hangs on a wall")
    p.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[4])
    a = p.parse_args()

    baseline_path = a.root / "tools" / "props" / "baseline.json"
    waves_path = a.root / "tools" / "props" / "blender" / "waves.py"
    baseline = json.loads(baseline_path.read_text(encoding="utf-8"))
    waves = waves_path.read_text(encoding="utf-8")

    if not re.fullmatch(r"[a-z][a-z0-9_]*", a.kind):
        fail("kind must be snake_case")
    if a.kind in baseline:
        fail(f"'{a.kind}' already exists; edit its builder in tools/props/blender/kinds_*.py")
    mats = [m.strip() for m in a.mats.split(",") if m.strip()]
    known = set(re.findall(r'"(\w+)": \[Color\(', (a.root / "scripts" / "art" / "mats.gd").read_text(encoding="utf-8")))
    if unknown := [m for m in mats if m not in known]:
        fail("not Mats keys: " + ", ".join(unknown))
    budgets = re.search(r"BUDGETS = \{(.*?)\n\}", waves, re.S)[1]
    classes = re.findall(r'"(\w+)": \(', budgets)
    if a.cls not in classes:
        fail("--class must be one of " + ", ".join(classes))
    w, h, d = a.size
    if min(w, h, d) <= 0:
        fail("--size values must be positive")

    z0, z1 = (0.0, d) if a.wall else (-d / 2, d / 2)
    boxes = [] if a.no_collision else a.box or [[0.0, h / 2, (z0 + z1) / 2, w, h, d]]
    baseline[a.kind] = {
        "cols": [[b[:3], b[3:]] for b in boxes],
        "mats": {m: 0 for m in mats},
        "max": [w / 2, h, z1],
        "min": [-w / 2, 0.0, z0],
        "pen": a.pen,
        "shadow": not a.no_shadow,
        "surface": a.surface,
        "tris": 0,
    }

    # waves.py: list the kind in the new-prop wave, and give it a budget class.
    entry = re.search(r'\n\t%d: """(.*?)""",' % NEW_WAVE, waves, re.S)
    if entry:
        waves = waves[:entry.end(1)] + " " + a.kind + waves[entry.end(1):]
    else:
        end = waves.index("\n}\nWAVES = ")
        waves = waves[:end] + f'\n\t# New map props\n\t{NEW_WAVE}: """{a.kind}""",' + waves[end:]
    marker = "\n\ndef wave_of("
    waves = waves.replace(marker, f'\nCLASS["{a.kind}"] = "{a.cls}"\n' + marker, 1)

    baseline_path.write_text(json.dumps(baseline, indent="\t", sort_keys=True), encoding="utf-8", newline="\n")
    waves_path.write_text(waves, encoding="utf-8", newline="\n")

    print(f"registered '{a.kind}' in baseline.json and waves.py (wave {NEW_WAVE}, {a.cls})\n")
    print("Add this branch to the match in Props._draw (scripts/art/props.gd), above `_:`.")
    print("The model replaces the mesh; the game still takes collision and surface from here.\n")
    print(f'\t\t"{a.kind}":')
    # A stand-in massing box, shown only if the model is missing.
    print(f'\t\t\tmk.box("{mats[0]}", {vec([0.0, h / 2, (z0 + z1) / 2])}, {vec([w, h, d])})')
    for b in boxes:
        print(f"\t\t\tcols.append([{vec(b[:3])}, {vec(b[3:])}])")
    print(f'\t\t\tinfo.surface = "{a.surface}"')
    print(f"\t\t\tinfo.pen = {a.pen:.1f}")
    if a.no_shadow:
        print("\t\t\tinfo.shadow = false")


if __name__ == "__main__":
    main()
