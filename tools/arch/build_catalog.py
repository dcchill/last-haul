"""Writes data/arch/catalog.json, the machine- and human-readable catalog of architectural
components, assemblies, socket kinds, finishes and kits.

    python tools/arch/build_catalog.py

One object per component: category, group, kits, creation type (handcrafted, procedural,
hybrid), generator, parameters and ranges, material slots, rotation rules, and (for
handcrafted pieces) its sockets. A procedural component generates its sockets from its
parameters. Edit the family modules, not the JSON. A component that needs no new generator
can instead be dropped into data/arch/authored/ (see Documentation/ModularSystems/
ARCH_AUTHORING.md); it needs no change here.
"""
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from catalog_lib import *  # noqa: E402,F401,F403
import fam_structural, fam_walls, fam_openings, fam_floors, fam_stairs, fam_details, fam_infra, fam_kit, fam_assemblies  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

comps = []


def add(**c):
    comps.append(c)


for mod in (fam_structural, fam_walls, fam_openings, fam_floors, fam_stairs, fam_details, fam_infra, fam_kit):
    mod.register(add)

for c in comps:
    if c["generator"] != "kit" or c["category"] != "light":
        c["params"].setdefault("colour", "")
        c["params"].setdefault("variant", "")
        c["params"].setdefault("materials", {})
        if c["generator"] != "kit" and c["materials"].get("finish_set"):
            c["params"].setdefault("finish", "")
    c.setdefault("source", "procedural" if c["creation"] == "procedural" else "kit:" + c.get("kit", ""))



def tighten_wall_ranges(c):
    """A range must hold at its ends, so ranges are narrowed to what the wall's own openings and
    profile allow: an opening needs wall around it, and a wall that changes thickness, slopes
    or is damaged cannot carry openings."""
    if c["generator"] != "wall":
        return
    p = c["params"]
    c["ranges"] = {k: list(v) for k, v in c["ranges"].items()}
    r = c["ranges"]
    ops = p.get("openings", [])
    if ops:
        widths = [float(o["width"]) for o in ops if isinstance(o.get("width"), (int, float))]
        heads = [float(o.get("sill", 0.0)) + float(o["height"]) for o in ops if isinstance(o.get("height"), (int, float))]
        if widths and "length" in r:
            r["length"] = [max(r["length"][0], round(max(widths) + 0.2, 2)), r["length"][1]]
        if heads and "height" in r:
            r["height"] = [max(r["height"][0], round(max(heads) + 0.2, 2)), r["height"][1]]
        for o in ops:
            if o.get("kind") == "recess" and isinstance(o.get("depth"), (int, float)) and "thickness" in r:
                r["thickness"] = [max(r["thickness"][0], round(float(o["depth"]) + 0.04, 2)), r["thickness"][1]]
        for k in ("height_end", "thickness_end", "damage"):
            r.pop(k, None)
    sloped = float(p.get("height_end", 0.0)) > 0 or float(p.get("damage", 0.0)) > 0 or bool(p.get("top_profile"))
    if sloped:
        r.pop("thickness_end", None)
    if float(p.get("thickness_end", 0.0)) > 0:
        r.pop("height_end", None)
        r.pop("damage", None)


for c in comps:
    tighten_wall_ranges(c)

assemblies = []
fam_assemblies.register(assemblies.append)

catalog = {
    "schema": 2,
    "units": "metres",
    "conventions": "Godot: x east, y up, -z north. Walls run along local +x with their centreline on z = 0, standing on y = 0. Floors have their top at y = elevation. Socket normals point away from the component.",
    "tolerances": {"wall_thickness": 0.06, "wall_height": 0.02, "socket_position": 0.012, "intersection": 0.02, "level": 0.02},
    "socket_kinds": SOCKET_KINDS,
    "finishes": FINISHES,
    "kits": KITS,
    "generators": GENERATORS,
    "components": comps,
    "assemblies": assemblies,
}
out = os.path.join(ROOT, "data", "arch", "catalog.json")
os.makedirs(os.path.dirname(out), exist_ok=True)
with open(out, "w", newline=chr(10)) as f:
    json.dump(catalog, f, indent=1)
    f.write(chr(10))
print("wrote", out, len(comps), "components,", len(assemblies), "assemblies")
