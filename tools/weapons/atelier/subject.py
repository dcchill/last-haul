"""Single active item contract. Keep this allowlist independent of Blender and the roster."""

import posixpath

ITEM = "rifle_ak47"
LABEL = "AK-47"
SLUG = "ak47"
ASSEMBLED_BUDGET = (15000, 30000)
STANDALONE_BUDGET = (25000, 30000)
PARTS = ("part_ak_handguard_wood", "part_ak_stock_wood")

# Paths relative to assets/weapons. The loose variants select a single split group.
FILES = {
    "ak47/ak47": "whole",
    "ak47/ak47_split": "split",
    "attachments/ak47/wooden_stock": "F_stock",
    "attachments/ak47/wooden_handguard": "F_handguard",
}
WHOLE_GROUP = "Body_Geometry"
MAPS = {name: f"{SLUG}/{SLUG}_{name}.png" for name in ("albedo", "orm", "normal")}
TARGETS = tuple(f"assets/weapons/{key}.glb" for key in FILES) + tuple(
    f"assets/weapons/{path}" for path in MAPS.values()
)


def image_uris(stem):
    parent = posixpath.dirname(stem)
    return [posixpath.relpath(path, parent) for path in MAPS.values()]


def route(row, layout):
    node = row["node"]
    if layout == "whole" and node.startswith("F_"):
        return WHOLE_GROUP
    if layout in ("whole", "split"):
        return node
    return row["companion"] if node == layout else None
