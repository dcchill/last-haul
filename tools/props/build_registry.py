"""Builds data/props.json, the runtime prop registry, from catalog.py.

    python tools/props/build_registry.py

Edit the catalog or the rule tables below, then rerun. See docs/props.md.
"""
import json
import re
from pathlib import Path

import catalog

ROOT = Path(__file__).resolve().parents[2]

# Variant name -> geometry operations. First match wins; the first variant of a prop is its base.
VARIANT_RULES = [
    (r"overturned|fallen|tipped|detached", ["topple", "dent"]),
    (r"collapsed", ["crush", "break", "dent"]),
    (r"burned", ["burn", "dent"]),
    (r"shattered", ["shatter", "break"]),
    (r"destroyed|wrecked|ruined|smashed|ruptured|sabotaged|breached|crashed", ["break", "dent", "rust"]),
    (r"crushed|trampled|folded|laid out", ["crush", "dent"]),
    (r"curved|bent|bend|loose", ["bend", "dent"]),
    (r"tilted|hanging|leaning|raised|inclined", ["tilt"]),
    (r"scattered", ["topple"]),
    (r"broken|damaged|cracked|torn|forced|split|leaking|fractured|\bcut\b", ["break", "dent"]),
    (r"rust|weathered", ["rust", "dent"]),
    (r"bloody|bloodstained|contaminated|used", ["blood", "dent"]),
    (r"overgrown|decayed|rotten|decaying|stagnant|clogged|infected|discolored|waterlogged", ["grow", "dent"]),
    (r"stripped|looted|ransacked|dismantled|sparse|empty", ["strip", "dent"]),
    (r"extinguished", ["dark"]),
    (r"open|exposed|ajar|extended|missing|unfolded", ["open"]),
    (r"stacked|double", ["stack"]),
    (r"loaded|stocked|full|cargo|overflowing|cluttered|equipped|filled|overstuffed|organized|mixed", ["load"]),
    (r"\boff\b|offline|dead|unpowered|disabled|powerless|depleted|stopped|cold", ["dark"]),
    (r"worn|faded|dirty|stained|wet|abandoned|vandalized|patched|improvised|dried|dry|wilted", ["dent", "rust"]),
    (r"small|short|thin|compact|low|young|portable", ["small"]),
    (r"large|long|massive|heavy|reinforced|tall|fortified|dense|high|mature|industrial", ["large"]),
]
PUDDLES = {"Clear": [], "Muddy": ["mat_stain"], "Oily": ["mat_oil"], "Stagnant": ["mat_vegetation_dark"]}

CATEGORY = {
    "streets": ("obstacle", "exterior", ["street", "parking", "yard"], "civilian"),
    "exteriors": ("decorative", "exterior", ["facade", "street", "roof"], "civilian"),
    "interiors": ("soft_cover", "interior", ["office", "residential", "retail"], "civilian"),
    "industrial": ("hard_cover", "interior", ["factory", "warehouse", "workshop"], "industrial"),
    "utilities": ("partial_cover", "both", ["plant", "basement", "yard"], "industrial"),
    "medical": ("partial_cover", "interior", ["ward", "lab", "clinic"], "medtac"),
    "military": ("hard_cover", "both", ["checkpoint", "armory", "barracks"], "military"),
    "camps": ("obstacle", "both", ["camp", "yard", "ruin"], "survivor"),
    "nature": ("decorative", "exterior", ["park", "yard", "roadside"], "none"),
    "vehicles": ("hard_cover", "exterior", ["street", "parking", "depot"], "civilian"),
    "containers": ("searchable", "both", ["storage", "office", "residential"], "civilian"),
}

CLASS_OVERRIDES = {
    "razor_wire": "hazard", "contaminated_vegetation": "hazard", "chemical_tank": "hazard", "fuel_tanker": "hazard",
    "exterior_staircase": "traversable", "fire_escape_ladder": "traversable", "watch_post": "traversable",
    "drainage_grate": "traversable", "manhole_cover": "traversable", "pavement_slab": "traversable",
    "metal_exterior_door": "interactive", "wooden_exterior_door": "interactive", "fence_gate": "interactive",
    "control_console": "interactive", "diagnostic_terminal": "interactive", "power_distribution_cabinet": "interactive",
    "sandbag_barricade": "hard_cover", "concrete_road_barrier": "hard_cover", "concrete_roadblock": "hard_cover",
    "ballistic_shield": "partial_cover", "weapon_rack": "partial_cover", "fallen_trunk": "hard_cover",
    "rock_formation": "hard_cover", "stump": "partial_cover", "mattress": "soft_cover", "tarp_shelter": "soft_cover",
    "wooden_pallet": "destructible", "window_barricade": "destructible", "scrap_barricade": "destructible",
    "traffic_cone": "decorative", "alarm_beacon": "decorative", "wall_clock": "decorative", "puddle_overlay": "decorative",
    "chain_link_fence": "partial_cover", "construction_fencing": "partial_cover", "bicycle": "obstacle", "motorcycle": "obstacle",
    # Players walk through these.
    "road_sign": "decorative", "trash_bag_cluster": "decorative", "mattress": "decorative", "cable_bundle": "decorative",
    "iv_stand": "decorative", "quarantine_curtain": "decorative", "campfire_ring": "decorative", "bedroll": "decorative",
}
WALL = {"rain_gutter", "drainpipe", "exterior_air_conditioner", "building_awning", "shop_sign", "security_camera",
        "electrical_box", "wall_clock", "junction_panel", "alarm_beacon", "first_aid_cabinet", "wall_safe",
        "wall_compartment", "climbing_vines", "window_frame", "window_barricade", "fire_escape_ladder",
        "metal_exterior_door", "wooden_exterior_door", "rollup_garage_door", "storefront_shutter"}
CEILING = {"crane_hook", "chain_assembly"}
ROOF = {"rooftop_ventilation_unit", "satellite_dish"}
FACTION = {"research_case": "medtac", "pharma_case": "medtac", "high_security_container": "medtac",
           "ammo_box": "military", "military_chest": "military", "weapon_case": "military",
           "buried_cache": "survivor", "wall_compartment": "survivor", "duffel_bag": "survivor"}
CLUSTERS = {"traffic_cone": 5, "trash_bag_cluster": 3, "wooden_pallet": 3, "ammo_box": 3, "food_box": 4, "tall_grass": 6,
            "bush_cluster": 3, "mushroom_cluster": 3, "leaf_litter": 3, "plastic_chemical_barrel": 4, "fuel_drum": 4,
            "propane_cylinder": 3, "sample_rack": 3, "metal_crate": 2, "wooden_crate": 3}

# key: table, label, locked, hidden, compartments. Tables live in data/loot_tables.json.
LOOT = {
    "wooden_crate": ("crate", "Crate", False, False, 1), "metal_crate": ("crate", "Metal Crate", False, False, 1),
    "ammo_box": ("military_crate", "Ammo Can", False, False, 1), "military_chest": ("military_crate", "Military Chest", True, False, 1),
    "medical_case": ("medical_case", "Medical Case", False, False, 1), "first_aid_cabinet": ("bathroom_cabinet", "First Aid Cabinet", False, False, 1),
    "pharma_case": ("medical_case", "Pharma Case", True, False, 1), "tool_box": ("tool_kit", "Tool Box", False, False, 1),
    "tool_chest": ("tool_cabinet", "Tool Chest", False, False, 3), "duffel_bag": ("quick_bag", "Duffel Bag", False, False, 1),
    "backpack": ("quick_bag", "Backpack", False, False, 1), "suitcase": ("quick_bag", "Suitcase", False, False, 1),
    "lockable_locker": ("locker", "Locker", True, False, 1), "wall_safe": ("safe_valuables", "Wall Safe", True, False, 1),
    "floor_safe": ("safe_valuables", "Floor Safe", True, False, 1), "cash_register": ("cash_tray", "Cash Register", False, False, 1),
    "cash_drawer": ("cash_tray", "Cash Drawer", False, False, 1), "electronics_case": ("electronics_case", "Electronics Case", False, False, 1),
    "computer_tower": ("electronics_case", "Computer Tower", False, False, 1), "server_rack": ("server_rack", "Server Rack", True, False, 1),
    "food_box": ("food_supply", "Food Box", False, False, 1), "food_cooler": ("food_supply", "Cooler", False, False, 1),
    "pantry_cabinet": ("house_kitchen", "Pantry", False, False, 2), "garbage_bin": ("scrap_bin", "Garbage Bin", False, False, 1),
    "dumpster": ("scrap_bin", "Dumpster", False, False, 1), "buried_cache": ("hidden_cache", "Buried Cache", False, True, 1),
    "wall_compartment": ("hidden_cache", "Wall Compartment", False, True, 1), "weapon_case": ("weapon_crate", "Weapon Case", True, False, 1),
    "research_case": ("research_case", "Research Case", True, False, 1), "high_security_container": ("high_security", "Secure Container", True, False, 1),
    # Earlier props that can also be searched.
    "filing_cabinet": ("filing_drawer", "File Drawer", False, False, 4), "office_desk": ("office_desk", "Desk", False, False, 1),
    "wardrobe": ("house_bedroom", "Wardrobe", False, False, 1), "kitchen_cabinet": ("house_kitchen", "Kitchen Cabinet", False, False, 1),
    "refrigerator": ("house_kitchen", "Refrigerator", False, False, 1), "tool_trolley": ("tool_kit", "Tool Trolley", False, False, 2),
    "medical_cart": ("medical_cabinet", "Medical Cart", False, False, 1), "pharma_fridge": ("pharmacy_shelf", "Pharma Fridge", False, False, 1),
    "military_locker": ("locker", "Military Locker", True, False, 1), "scrap_storage": ("tool_kit", "Scrap Crates", False, False, 1),
    "ammo_pallet": ("military_crate", "Ammo Pallet", False, False, 2), "supply_stash": ("hidden_cache", "Stash", False, True, 1),
}
HIGH_TIER = {"safe_valuables", "research_case", "high_security", "hidden_cache", "weapon_crate"}


def variant_ops(row):
    if row["key"] == "puddle_overlay":
        return [dict(name=n, ops=PUDDLES[n]) for n in row["variants"]]
    out, seen = [], set()
    for i, name in enumerate(row["variants"]):
        ops = [] if i == 0 else next((list(o) for pat, o in VARIANT_RULES if re.search(pat, name.lower())), ["alt"])
        while tuple(ops) in seen:
            ops = ops + [x for x in ("alt", "dent", "tilt", "rust", "small") if x not in ops][:1]
        seen.add(tuple(ops))
        out.append(dict(name=name, ops=ops))
    return out


def rarity(row, cls):
    loot = LOOT.get(row["key"])
    if loot and loot[0] in HIGH_TIER:
        return "rare"
    if row["category"] == "vehicles" or cls in ("hazard", "traversable"):
        return "uncommon"
    return "common"


def entry(row):
    cls_default, env, rooms, faction = CATEGORY[row["category"]]
    key = row["key"]
    cls = CLASS_OVERRIDES.get(key, "searchable" if key in LOOT else cls_default)
    surface = "wall" if key in WALL else "ceiling" if key in CEILING else "roof" if key in ROOF else "floor"
    kind = key if not row["existing"] or row["existing"] == "@decal" else row["existing"]
    out = dict(id=row["id"], key=key, name=row["name"], category=row["category"], kind=kind, height=row["height"],
               gameplay=cls, variants=variant_ops(row),
               placement=dict(environment="exterior" if surface == "roof" else env, surface=surface, rooms=rooms,
                              faction=FACTION.get(key, faction), rarity=rarity(row, cls),
                              cluster=CLUSTERS.get(key, 1), rotations=4 if surface == "floor" else 1,
                              clearance=0.6 if cls in ("searchable", "interactive") else 0.2))
    if key in LOOT:
        table, label, locked, hidden, compartments = LOOT[key]
        out["loot"] = dict(table=table, label=label, locked=locked, hidden=hidden, compartments=compartments)
    return out


def main():
    rows = catalog.load()
    data = dict(version=1, props=[entry(r) for r in rows.values()])
    path = ROOT / "data" / "props.json"
    path.write_text(json.dumps(data, indent=1) + "\n", encoding="utf-8")
    print(f"{len(data['props'])} props, {sum(len(p['variants']) for p in data['props'])} variants -> {path}")


if __name__ == "__main__":
    main()
