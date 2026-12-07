#!/usr/bin/env python3
"""Checks map scenes against Last Haul's established look.

Usage (from the repo root):
    python .claude/skills/last-haul-maps/scripts/check_look.py [scene folder or .tscn ...]

Exits 1 if there are errors. Warnings are departures from established practice.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
DEFAULT = ROOT / "scenes" / "maps"

DECAL_BUDGET = 2600
DECAL_CULL_MASK = 1044479  # every layer except Zone.CHARACTER_LAYER (bit 12)
DECAL_FADE_BEGIN = 32.0
LIGHT_COLORS = [
    (0.908, 0.938, 0.808), (0.868, 0.95, 0.868),  # stale fluorescent
    (1, 0.85, 0.65), (1, 0.9, 0.7), (1, 0.95, 0.85), (1, 0.78, 0.45),  # warm
    (1, 0.75, 0.3), (1, 0.7, 0.4),  # amber
    (1, 0.3, 0.18), (1, 0.25, 0.15), (1, 0.3, 0.2), (1, 0.2, 0.12),  # emergency
    (0.6, 1, 0.8), (0.75, 0.95, 0.85),  # screen and clinical green
    # lighting identities of kit-finished rooms (tools/maps/eidolon/realism.gd LIGHTING, EMERGENCY, CAGED)
    (0.86, 0.97, 0.92), (1, 0.93, 0.82), (0.96, 0.95, 0.88), (1, 0.87, 0.68),  # lab, office, hall, utility
    (1, 0.66, 0.3), (1, 0.8, 0.55),  # door emergency lamp, caged wall lamp
]
LIGHT_MAX_ENERGY = 2.0
# Recipes in use that have no entry in test_layouts.gd or zone_grade.gd.
PLAIN_RECIPES = {
    "", "hall", "office_cell", "laundry", "supply", "storage", "exec_cell", "empty",
    "den", "garage", "records", "security", "apt_lobby", "pawn", "lobby", "vault",
    "dock", "office_lobby", "police_front", "lockers",
}


def known_recipes():
    out = set(PLAIN_RECIPES)
    tests = (ROOT / "tests" / "test_layouts.gd").read_text(encoding="utf-8")
    block = re.search(r"const REQUIRED := \{(.*?)\n\}", tests, re.S)
    if block:
        out.update(re.findall(r'^\s*"(\w+)":', block[1], re.M))
    grade = (ROOT / "scripts" / "world" / "zone_grade.gd").read_text(encoding="utf-8")
    for line in re.findall(r"^const (?:CLINICAL|CONTAMINATED) := \[(.*)\]", grade, re.M):
        out.update(re.findall(r'"(\w+)"', line))
    return out


def numbers(text):
    return [float(x) for x in re.findall(r"-?\d+(?:\.\d+)?(?:e-?\d+)?", text.split("(", 1)[-1])]


def check_scene(path, recipes, report):
    text = path.read_text(encoding="utf-8")
    ext = {i: p for p, i in re.findall(r'\[ext_resource [^\]]*?path="([^"]+)" id="([^"]+)"\]', text)}
    decals = 0
    for block in re.split(r"\n(?=\[)", text):
        sub = re.match(r'\[sub_resource type="(\w*Material\w*)"', block)
        if sub and sub[1] != "ParticleProcessMaterial":
            report("error", path, sub[1], "embedded material; use a Mats key")
        if not block.startswith("[node"):
            continue
        props = dict(re.findall(r"^([\w/]+) = (.+)$", block, re.M))
        name = re.search(r'name="([^"]+)"', block)[1]
        parent = re.search(r'parent="([^"]+)"', block)
        if parent and parent[1] != ".":
            name = parent[1] + "/" + name
        kind = re.search(r'type="(\w+)"', block)
        kind = kind[1] if kind else ""
        ref = re.search(r'ExtResource\("([^"]+)"\)', props.get("script", ""))
        script = Path(ext.get(ref[1], "")).stem if ref else ""

        if kind in ("WorldEnvironment", "DirectionalLight3D"):
            report("error", path, name, f"{kind} in a map scene; the zone code owns atmosphere")
        if "material_override" in props or any(k.startswith("surface_material_override") for k in props):
            report("error", path, name, "material override; use a Mats key")
        if kind == "MeshInstance3D" and script != "map_mesh":
            report("warn", path, name, "mesh without map_mesh.gd")

        if kind == "Decal":
            decals += 1
            ref = re.search(r'ExtResource\("([^"]+)"\)', props.get("texture_albedo", ""))
            tex = ext.get(ref[1], "") if ref else ""
            if not tex.startswith("res://assets/textures/decals/"):
                report("error", path, name, "decal texture is not from assets/textures/decals")
            if int(props.get("cull_mask", 1048575)) != DECAL_CULL_MASK:
                report("error", path, name, f"cull_mask must be {DECAL_CULL_MASK} (paints onto infected)")
            if props.get("distance_fade_enabled") != "true" or float(props.get("distance_fade_begin", 40)) > DECAL_FADE_BEGIN:
                report("error", path, name, f"distance fade must be on and begin by {DECAL_FADE_BEGIN:g} m")
            tint = numbers(props.get("modulate", "Color(1, 1, 1, 1)"))
            if tint[:3] != [1, 1, 1] or not 0.7 <= tint[3] <= 0.95:
                report("warn", path, name, "modulate should be white with alpha 0.7-0.95")
            for key, want in (("normal_fade", 0.35), ("upper_fade", 0.15), ("lower_fade", 0.15)):
                if abs(float(props.get(key, -1)) - want) > 0.001:
                    report("warn", path, name, f"{key} is usually {want}")

        if kind in ("OmniLight3D", "SpotLight3D"):
            color = numbers(props.get("light_color", "Color(1, 1, 1, 1)"))[:3]
            if not any(max(abs(a - b) for a, b in zip(color, c)) < 0.02 for c in LIGHT_COLORS):
                report("warn", path, name, "light colour %s is not an established practical" % (tuple(round(v, 3) for v in color),))
            energy = float(props.get("light_energy", 1.0))
            if energy > LIGHT_MAX_ENERGY:
                report("warn", path, name, f"energy {energy:g} is above {LIGHT_MAX_ENERGY:g}")
            if props.get("shadow_enabled") == "true":
                report("warn", path, name, "shadows on; map lights usually leave them off")
            # Power lamps are few and must be seen from far off.
            if "power_lamps" not in block and props.get("distance_fade_enabled") != "true":
                report("warn", path, name, "no distance fade")

        if script == "map_room":
            recipe = props.get("recipe", '""').strip('"')
            if recipe not in recipes:
                report("warn", path, name, f'new recipe "{recipe}": add it to zone_grade.gd and test_layouts.gd as needed')
    return decals


def main(args):
    files = []
    for arg in args or [DEFAULT]:
        p = Path(arg)
        files += sorted(p.rglob("*.tscn")) if p.is_dir() else [p]
    if not files or not all(f.is_file() for f in files):
        print("no scenes found")
        return 2
    found = {"error": [], "warn": []}

    def report(level, path, node, message):
        found[level].append((message, f"{path.name}: {node}"))

    recipes = known_recipes()
    decals = sum(check_scene(f, recipes, report) for f in files)
    if decals > DECAL_BUDGET:
        found["error"].append((f"{decals} decals, over the budget of {DECAL_BUDGET}", "all scenes"))
    for level in ("error", "warn"):
        grouped = {}
        for message, where in found[level]:
            grouped.setdefault(message, []).append(where)
        for message, places in grouped.items():
            print(f"{level.upper()}: {message} ({len(places)})")
            for where in places[:8]:
                print(f"    {where}")
            if len(places) > 8:
                print(f"    ... and {len(places) - 8} more")
    print(f"\n{len(files)} scenes, {decals} decals, {len(found['error'])} errors, {len(found['warn'])} warnings")
    return 1 if found["error"] else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
