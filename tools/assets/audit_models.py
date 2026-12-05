"""Measures every GLB under assets/ and writes the existing-asset audit.

  python tools/assets/audit_models.py [out.csv]

Triangles, surfaces, materials, textures, UVs and size come from the files. The
class and the migration class are a first sort by folder and size, meant to be
corrected by review: this tool can't judge how a model looks. A row whose
"reviewed_class" is filled in keeps it when the audit is rewritten.
Budgets mirror Documentation/ArtDirection/GEOMETRY_STANDARDS.md.
"""
import csv
import json
import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "Documentation" / "AssetProduction" / "EXISTING_ASSET_AUDIT.csv"

# class: (min triangles, max triangles, max material slots)
BUDGETS = {
    "small": (300, 1500, 2),
    "medium": (1000, 5000, 3),
    "large": (4000, 15000, 5),
    "character": (15000, 25000, 6),
    "infected": (12000, 20000, 3),
    "boss": (30000, 45000, 8),
    "weapon_fp": (15000, 30000, 4),
    "tree": (None, None, 3),
}
RETIRED_WEAPONS = {"m1911", "m4", "rifle", "coachgun"}
FIELDS = ["path", "group", "budget_class", "triangles", "surfaces", "materials", "images",
          "all_uv", "normal_map", "width_m", "height_m", "depth_m", "flags",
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
    return tris, surfaces, all_uv, size


def budget_class(rel, size):
    group = rel.parts[1]
    if group == "scavs":
        return "boss" if rel.stem in ("collector", "overseer") else "character"
    if group == "survivor":
        return "character"
    if group == "infected":
        return "infected"
    if group.startswith("weapons"):
        return "weapon_fp"
    if group == "trees":
        return "tree"
    longest = max(size)
    return "small" if longest < 0.5 else "medium" if longest <= 1.8 else "large"


def provisional(rel, group):
    if group == "infected":
        return "New Production Required", "Faceted palette models; no suitable free replacement identified"
    if group in ("scavs", "survivor"):
        return "New Production Required", "Under budget and not PBR; research MPFB bases first"
    if group == "weapons":
        folder = rel.parts[2]
        if folder in RETIRED_WEAPONS:
            return "Replaceable", "Retired weapon, unused in game; no migration work"
        if folder in ("pistol", "rem700", "shotgun"):
            return "Replaceable", "Single-piece low-poly remake; seek a licensed realistic model"
        return "Upgradeable", "Scripted part-based build; add detail, UVs and PBR"
    if group == "weapons_hd":
        return "Under licence review", "AI-generated with Hunyuan3D; see the migration plan"
    if group == "trees":
        return "Upgradeable", "Good silhouettes; needs bark and foliage materials"
    return "Upgradeable", "Real proportions and Mats keys; needs bevels, UVs or PBR families"


def audit():
    rows = []
    for path in sorted((ROOT / "assets").rglob("*.glb")):
        rel = path.relative_to(ROOT)
        gltf = read_glb(path)
        tris, surfaces, all_uv, size = measure(gltf)
        group = rel.parts[1]
        cls = budget_class(rel, size)
        low, high, slots = BUDGETS[cls]
        part = group.startswith("weapons") or group == "survivor"
        flags = []
        if high and tris > high:
            flags.append("over triangle budget")
        if low and tris < low and not part:
            flags.append("below triangle range")
        materials = len(gltf.get("materials", []))
        if materials > slots:
            flags.append("too many materials")
        if not all_uv:
            flags.append("missing UVs")
        normal = any("normalTexture" in m for m in gltf.get("materials", []))
        if not normal:
            flags.append("no normal map")
        state, reason = provisional(rel, group)
        rows.append({
            "path": rel.as_posix(), "group": group, "budget_class": cls, "triangles": tris,
            "surfaces": surfaces, "materials": materials, "images": len(gltf.get("images", [])),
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
