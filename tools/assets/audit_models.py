"""Measures every GLB under assets/ and writes the existing-asset audit.

  python tools/assets/audit_models.py [out.csv]

Triangles, surfaces, materials, textures, UVs and size come from the files. The
class and the migration class are a first sort by folder and size, meant to be
corrected by review: this tool can't judge how a model looks. A row whose
"reviewed_class" is filled in keeps it when the audit is rewritten.
Budgets mirror Documentation/ArtDirection/GEOMETRY_STANDARDS.md (version 3): ceilings only.
Scavs are checked part by part (body and headgear, rig, pack); every other asset as a whole.
"""
import csv
import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "Documentation" / "AssetProduction" / "EXISTING_ASSET_AUDIT.csv"

# class: (max triangles, max material slots). Ceilings; there are no minimums.
BUDGETS = {
    "clutter": (200, 1),
    "small": (600, 2),
    "medium": (2000, 3),
    "large": (5000, 5),
    "vehicle": (8000, 5),
    "architecture": (1000, 3),
    "character": (6000, 6),        # scav body and headgear
    "player": (10000, 6),          # all meshes
    "infected": (8000, 3),
    "boss": (19000, 6),            # all meshes
    "weapon_fp": (10000, 4),
    "tree": (None, 3),
}
# Scav parts outside the body budget: mesh name -> triangles at most.
SCAV_GEAR = {"Vest": 2500, "Rig": 2500, "Backpack": 3500}
VEHICLES = ("ambulance", "airboat", "car", "truck", "van", "bus", "forklift", "humvee", "jeep", "pickup")
RETIRED_WEAPONS = {"m1911", "m4", "rifle", "coachgun"}
FIELDS = ["path", "group", "budget_class", "triangles", "surfaces", "materials", "images",
          "max_mesh_slots", "all_uv", "normal_map", "width_m", "height_m", "depth_m", "flags",
          "provisional_class", "reason", "reviewed_class"]


def read_glb(path):
    data = path.read_bytes()
    if data[:4] != b"glTF":
        raise ValueError("not a binary glTF")
    length = struct.unpack_from("<I", data, 12)[0]
    return json.loads(data[20:20 + length])


def node_matrix(node):
    if "matrix" in node:
        m = node["matrix"]
        return [[m[c * 4 + r] for c in range(4)] for r in range(4)]
    tx, ty, tz = node.get("translation", (0, 0, 0))
    x, y, z, w = node.get("rotation", (0, 0, 0, 1))
    sx, sy, sz = node.get("scale", (1, 1, 1))
    return [
        [(1 - 2 * (y * y + z * z)) * sx, 2 * (x * y - z * w) * sy, 2 * (x * z + y * w) * sz, tx],
        [2 * (x * y + z * w) * sx, (1 - 2 * (x * x + z * z)) * sy, 2 * (y * z - x * w) * sz, ty],
        [2 * (x * z - y * w) * sx, 2 * (y * z + x * w) * sy, (1 - 2 * (x * x + y * y)) * sz, tz],
        [0, 0, 0, 1],
    ]


def mul(a, b):
    return [[sum(a[r][k] * b[k][c] for k in range(4)) for c in range(4)] for r in range(4)]


def measure(gltf):
    """Triangles, surfaces, UV coverage and bounds over every mesh instance."""
    nodes = gltf.get("nodes", [])
    accessors = gltf.get("accessors", [])
    children = {c for n in nodes for c in n.get("children", [])}
    lo, hi = [float("inf")] * 3, [float("-inf")] * 3
    tris = surfaces = 0
    parts = {}                     # node name -> [triangles, material slots]
    all_uv = True
    identity = [[float(r == c) for c in range(4)] for r in range(4)]
    stack = [(i, identity) for i in range(len(nodes)) if i not in children]
    while stack:
        index, parent = stack.pop()
        node = nodes[index]
        world = mul(parent, node_matrix(node))
        stack += [(c, world) for c in node.get("children", [])]
        if "mesh" not in node or node.get("name", "").lower().endswith(("_lod", "_lod1", "_lod2")):
            continue
        for prim in gltf["meshes"][node["mesh"]]["primitives"]:
            surfaces += 1
            position = accessors[prim["attributes"]["POSITION"]]
            count = accessors[prim["indices"]]["count"] if "indices" in prim else position["count"]
            tris += count // 3
            part = parts.setdefault(node.get("name", ""), [0, 0])
            part[0] += count // 3
            part[1] += 1
            all_uv = all_uv and "TEXCOORD_0" in prim["attributes"]
            if "min" not in position:
                continue
            # glTF ignores the node transform of a skinned mesh.
            m = identity if "skin" in node else world
            for i in range(8):
                p = [position["max" if i >> a & 1 else "min"][a] for a in range(3)]
                for a in range(3):
                    v = sum(m[a][k] * p[k] for k in range(3)) + m[a][3]
                    lo[a], hi[a] = min(lo[a], v), max(hi[a], v)
    size = [round(h - l, 2) if h >= l else 0.0 for l, h in zip(lo, hi)]
    return tris, surfaces, all_uv, size, parts


def budget_class(rel, size, kit):
    group = rel.parts[1]
    if rel.stem in kit:
        e = kit[rel.stem]
        return "architecture" if e["group"] == "arch" else e["cls"]
    if rel.stem.startswith(VEHICLES) and max(size) > 1.8:
        return "vehicle"
    if group == "scavs":
        return "boss" if rel.stem in ("collector", "overseer") else "character"
    if group == "survivor":
        return "player"
    if group == "infected":
        return "infected"
    if group.startswith("weapons"):
        return "weapon_fp"
    if group == "trees":
        return "tree"
    longest = max(size)
    return "small" if longest < 0.5 else "medium" if longest <= 1.8 else "large"


def provisional(rel, group):
    """The art bible's version 3 reading of each group (ART_DIRECTION_MIGRATION_PLAN.md)."""
    if group == "infected":
        return "Upgradeable", "Silhouette preserved; needs surfaces, UVs and deformation review"
    if group in ("scavs", "survivor"):
        return "Upgradeable", "Chunky silhouette and gear split fit; needs PBR and UVs"
    if group == "weapons":
        folder = rel.parts[2]
        if folder in RETIRED_WEAPONS:
            return "No work", "Retired weapon, unused in game"
        if folder in ("pistol", "rem700", "shotgun"):
            return "Upgradeable", "Single-piece remake; replace only if the silhouette fails review"
        return "Upgradeable", "Scripted part-based build; needs UVs and PBR"
    if group == "weapons_hd":
        return "Under licence review", "Not in this direction: AI-generated, far over budget"
    if group == "trees":
        return "Upgradeable", "Good silhouettes; needs bark and foliage materials"
    if group in ("kit", "realism_props", "third_party"):
        return "Prototype", "Built in Phase 2; revalidated against version 3 in Phases 2 and 3"
    return "Upgradeable", "Density suits the style; needs UVs, PBR families, fewer slots"


def audit():
    rows = []
    kit = json.loads((ROOT / "data" / "kit.json").read_text(encoding="utf-8"))
    for path in sorted((ROOT / "assets").rglob("*.glb")):
        rel = path.relative_to(ROOT)
        gltf = read_glb(path)
        tris, surfaces, all_uv, size, parts = measure(gltf)
        group = rel.parts[1]
        cls = budget_class(rel, size, kit)
        high, slots = BUDGETS[cls]
        materials = len(gltf.get("materials", []))
        mesh_slots = max((p[1] for p in parts.values()), default=0)
        flags = []
        counted = tris
        if cls == "character":
            counted = tris - sum(p[0] for n, p in parts.items() if n in SCAV_GEAR)
            flags += ["%s over triangle budget" % n.lower() for n, p in parts.items() if p[0] > SCAV_GEAR.get(n, 10 ** 9)]
        if high and counted > high:
            flags.append("over triangle budget")
        # Characters and bosses budget slots per mesh; everything else per asset.
        if (mesh_slots if cls in ("character", "player", "boss") else materials) > slots:
            flags.append("too many materials")
        if not all_uv:
            flags.append("missing UVs")
        normal = any("normalTexture" in m for m in gltf.get("materials", []))
        # Kit and prototype models take library materials by name, so none is embedded.
        if not normal and rel.stem not in kit:
            flags.append("no normal map")
        state, reason = provisional(rel, group)
        rows.append({
            "path": rel.as_posix(), "group": group, "budget_class": cls, "triangles": tris,
            "surfaces": surfaces, "materials": materials, "images": len(gltf.get("images", [])),
            "max_mesh_slots": mesh_slots,
            "all_uv": "yes" if all_uv else "no", "normal_map": "yes" if normal else "no",
            "width_m": size[0], "height_m": size[1], "depth_m": size[2],
            "flags": "; ".join(flags), "provisional_class": state, "reason": reason,
            "reviewed_class": "",
        })
    return rows


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else OUT
    reviewed = {}
    if out.exists():
        with out.open(newline="", encoding="utf-8") as f:
            reviewed = {r["path"]: r.get("reviewed_class", "") for r in csv.DictReader(f)}
    rows = audit()
    for row in rows:
        row["reviewed_class"] = reviewed.get(row["path"], "")
    out.parent.mkdir(parents=True, exist_ok=True)
    with out.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, FIELDS, lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows)
    counts = {}
    for row in rows:
        key = row["reviewed_class"] or row["provisional_class"]
        counts[key] = counts.get(key, 0) + 1
    print("%d models -> %s" % (len(rows), out))
    for key, n in sorted(counts.items()):
        print("  %-26s %d" % (key, n))


if __name__ == "__main__":
    main()
