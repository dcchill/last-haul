"""Room archetypes. Edit this file to match your game's props.

Each prop: (name, kind, width_x, depth_z, height, placement, role)
  placement: wall | corner | center | free
  role:      landmark | signature | cover | loot | dressing
"""


def P(name, kind, w, d, h, place, role):
    return dict(prop=name, kind=kind, size=[w, d, h], place=place, role=role)


# Generic cover any room may borrow when its own list runs out.
COMMON = [
    P("crate_stack", "cover_full", 1.0, 1.0, 1.8, "free", "cover"),
    P("crate", "cover_half", 0.9, 0.9, 0.9, "free", "cover"),
    P("oil_barrel", "cover_half", 0.6, 0.6, 0.9, "corner", "cover"),
]
DEBRIS = [
    P("paper_litter", "dressing", 0.6, 0.5, 0.02, "free", "dressing"),
    P("rubble", "dressing", 0.7, 0.6, 0.2, "corner", "dressing"),
    P("cans", "dressing", 0.4, 0.3, 0.12, "wall", "dressing"),
    P("plank", "dressing", 1.1, 0.2, 0.08, "wall", "dressing"),
]

A = {}


def arch(key, purpose, keywords, cover_mult, loot, enemies, props):
    A[key] = dict(purpose=purpose, keywords=keywords, cover_mult=cover_mult,
                  loot=loot, enemies=enemies, props=props)


arch("storage", "Stockpile: players search shelves for supplies while aisles break up sightlines.",
     ["storage", "store", "warehouse", "stock", "depot"], 1.2, 2, 1, [
         P("pallet_tower", "landmark", 1.2, 1.2, 2.4, "free", "landmark"),
         P("shelf_unit", "cover_full", 2.0, 0.6, 2.0, "free", "signature"),
         P("shelf_unit", "cover_full", 2.0, 0.6, 2.0, "wall", "signature"),
         P("crate", "cover_half", 0.9, 0.9, 0.9, "free", "cover"),
         P("supply_crate", "loot", 0.8, 0.5, 0.5, "corner", "loot")])
arch("barracks", "Sleeping quarters: scavs rest here and lockers hold personal loot.",
     ["barrack", "bunk", "dorm", "sleep", "quarters", "bedroom"], 1.0, 2, 2, [
         P("wood_stove", "landmark", 0.8, 0.8, 1.2, "free", "landmark"),
         P("bunk_bed", "cover_full", 2.0, 0.9, 1.8, "wall", "signature"),
         P("locker_bank", "cover_full", 1.2, 0.5, 1.9, "wall", "signature"),
         P("footlocker_stack", "cover_half", 1.1, 0.6, 0.9, "free", "cover"),
         P("personal_stash", "loot", 0.6, 0.4, 0.4, "corner", "loot")])
arch("workshop", "Repair bay: players scavenge parts among heavy benches.",
     ["workshop", "garage", "repair", "machine", "forge"], 1.0, 2, 1, [
         P("engine_hoist", "landmark", 1.4, 1.0, 2.2, "free", "landmark"),
         P("workbench", "cover_half", 1.8, 0.8, 0.95, "wall", "signature"),
         P("tool_cabinet", "cover_full", 1.0, 0.5, 1.8, "wall", "signature"),
         P("engine_block", "cover_half", 1.0, 0.8, 0.9, "free", "cover"),
         P("toolbox", "loot", 0.6, 0.35, 0.35, "wall", "loot")])
arch("medbay", "Clinic: the place to hunt for meds, with beds and screens giving broken cover.",
     ["med", "clinic", "infirm", "hospital", "lab"], 1.0, 2, 1, [
         P("surgery_table", "landmark", 1.9, 0.9, 1.9, "free", "landmark"),
         P("hospital_bed", "cover_half", 2.0, 0.9, 0.9, "wall", "signature"),
         P("privacy_screen", "cover_full", 1.4, 0.2, 1.8, "free", "signature"),
         P("med_cabinet", "cover_full", 0.9, 0.45, 1.8, "wall", "cover"),
         P("medkit_case", "loot", 0.5, 0.35, 0.36, "wall", "loot")])
arch("office", "Admin office: documents and keys, with desks forming a low maze.",
     ["office", "admin", "manager", "records"], 1.0, 1, 1, [
         P("map_board", "landmark", 1.8, 0.3, 2.1, "wall", "landmark"),
         P("desk", "cover_half", 1.6, 0.8, 0.85, "free", "signature"),
         P("filing_row", "cover_full", 1.4, 0.55, 1.65, "wall", "signature"),
         P("overturned_desk", "cover_half", 1.6, 0.5, 0.85, "free", "cover"),
         P("safe", "loot", 0.6, 0.6, 0.7, "corner", "loot")])
arch("security", "Guard post: a defended chokepoint that rewards flanking.",
     ["security", "guard", "check", "armory", "armoury"], 1.1, 1, 2, [
         P("monitor_wall", "landmark", 2.0, 0.5, 2.0, "wall", "landmark"),
         P("sandbag_wall", "cover_half", 1.8, 0.6, 1.0, "free", "signature"),
         P("weapon_rack", "cover_full", 1.4, 0.45, 1.8, "wall", "signature"),
         P("riot_barrier", "cover_full", 1.2, 0.3, 1.7, "free", "cover"),
         P("ammo_box", "loot", 0.5, 0.36, 0.36, "wall", "loot")])
arch("canteen", "Mess hall: an open social space where tipped tables become cover.",
     ["canteen", "mess", "kitchen", "dining", "cafe", "bar"], 0.9, 1, 2, [
         P("serving_counter", "landmark", 2.6, 0.7, 1.1, "wall", "landmark"),
         P("mess_table", "cover_half", 1.8, 0.9, 0.8, "free", "signature"),
         P("tipped_table", "cover_half", 1.7, 0.5, 0.95, "free", "signature"),
         P("fridge", "cover_full", 0.9, 0.8, 1.9, "wall", "cover"),
         P("ration_crate", "loot", 0.7, 0.5, 0.45, "corner", "loot")])
arch("loading_bay", "Loading bay: high-value haul zone with long angles between big cover.",
     ["loading", "dock", "bay", "yard", "hangar"], 1.2, 2, 2, [
         P("wrecked_forklift", "landmark", 2.2, 1.2, 2.1, "free", "landmark"),
         P("half_container", "cover_full", 3.0, 1.4, 2.2, "free", "signature"),
         P("pallet_load", "cover_half", 1.2, 1.0, 1.1, "free", "signature"),
         P("concrete_block", "cover_half", 1.4, 0.6, 1.0, "free", "cover"),
         P("cargo_case", "loot", 1.0, 0.6, 0.6, "free", "loot")])
arch("utility", "Power and plant room: a tight space guarding a switch or fuse.",
     ["utility", "power", "generator", "boiler", "server", "pump"], 1.0, 1, 1, [
         P("generator", "landmark", 1.8, 1.0, 1.6, "free", "landmark"),
         P("pipe_stack", "cover_full", 1.6, 0.5, 2.0, "wall", "signature"),
         P("electrical_cabinet", "cover_full", 0.8, 0.5, 1.9, "wall", "signature"),
         P("cable_spool", "cover_half", 1.0, 1.0, 1.0, "free", "cover"),
         P("spare_parts", "loot", 0.6, 0.4, 0.4, "corner", "loot")])
arch("boss_arena", "Boss arena: rotating cover around a central threat with several escape loops.",
     ["boss", "arena", "throne", "vault"], 1.4, 2, 1, [
         P("boss_totem", "landmark", 1.4, 1.4, 2.8, "center", "landmark"),
         P("pillar", "cover_full", 0.9, 0.9, 3.0, "free", "signature"),
         P("barricade", "cover_half", 2.0, 0.5, 1.1, "free", "signature"),
         P("scrap_wall", "cover_full", 2.0, 0.5, 1.9, "free", "cover"),
         P("boss_cache", "loot", 1.0, 0.6, 0.6, "corner", "loot")])
arch("corridor", "Connector: moves players between rooms and offers one place to hold.",
     ["corridor", "hall", "passage", "tunnel"], 0.7, 0, 0, [
         P("broken_vending", "landmark", 0.9, 0.7, 1.9, "wall", "landmark"),
         P("cart", "cover_half", 1.0, 0.6, 0.95, "wall", "signature"),
         P("fallen_cabinet", "cover_half", 1.3, 0.5, 0.85, "wall", "signature")])
arch("safe_room", "Breather room: low threat, a chance to heal and sort loot.",
     ["safe", "extract", "shelter", "hideout"], 0.7, 1, 0, [
         P("campfire", "landmark", 0.9, 0.9, 0.5, "free", "landmark"),
         P("cot", "dressing", 1.9, 0.8, 0.5, "wall", "signature"),
         P("supply_shelf", "cover_full", 1.4, 0.5, 1.8, "wall", "signature"),
         P("water_drum", "cover_half", 0.7, 0.7, 1.0, "corner", "cover"),
         P("stash_box", "loot", 0.9, 0.55, 0.55, "wall", "loot")])
