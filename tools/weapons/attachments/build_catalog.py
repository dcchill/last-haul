"""Writes data/attachments.json (attachment definitions and stat limits) and the
placement sidecar JSON beside each of the 62 library models. The numbers here are the balance
catalog; edit them here, not in the generated files.

    python tools/weapons/attachments/build_catalog.py [--catalog-only]
"""
import argparse
import json
from copy import deepcopy
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
LIB = ROOT / "assets/weapons/attachments"
OUT = ROOT / "data/attachments.json"

# ---------------------------------------------------------------- stat configuration
# better: which direction is good (+1 more, -1 less). limit: largest passive improvement.
STATS = {
    "vr": {"label": "V. recoil", "better": -1, "limit": 0.35},
    "hr": {"label": "H. recoil", "better": -1, "limit": 0.35},
    "erg": {"label": "Ergonomics", "better": 1, "limit": 0.30},
    "sw": {"label": "Aim sway", "better": -1, "limit": 0.40},
    "stb": {"label": "Stability", "better": 1, "limit": 0.30},
    "sd": {"label": "Aim fatigue", "better": -1, "limit": 0.25},
    "ns": {"label": "Noise", "better": -1, "limit": 0.60},
    "heat": {"label": "Heat", "better": -1},
    "hfs": {"label": "Hip spread", "better": -1, "limit": 0.25},
    "flash": {"label": "Flash", "better": -1},
    "range": {"label": "Range", "better": 1},
    "heat_penalty": {"label": "Heat spread", "better": -1},
}
# Conditional effects (bipod deployed, laser on...) are limited separately from passive ones.
CONDITIONAL_LIMITS = {"vr": 0.5, "sw": 0.75, "hfs": 0.4, "stb": 0.5, "hr": 0.5}
FLOOR = 0.1  # no derived multiplier ever falls below this

# ---------------------------------------------------------------- weapon groups
RIFLES = ["ak47", "ar15", "galil", "bolt"]
LONG = RIFLES + ["smg", "vektor"]
# Existing parts say platform ar15 and list the rest in "also".
OLD_ALSO = ["galil", "ak47", "shotgun", "smg", "bolt"]

FINISHES = ["black", "tan", "olive", "worn"]


def part(item_id, name, short, rarity, slot, platforms, desc, *, weight, value, size=(1, 1),
         mods=None, base=None, when=None, icon=None, model=None, folder=None, time=None, **extra):
    p = {"platform": platforms[0], "slot": slot, "model": model or item_id[5:]}
    if len(platforms) > 1:
        p["also"] = platforms[1:]
    if folder:
        p["set"] = folder
    p["mods"] = mods or {}
    if base:
        p["base"] = base
    if when:
        p["when"] = when
    if time:
        p["time"] = time
    p.update(extra)
    d = {"name": name, "short": short, "category": "part", "w": size[0], "h": size[1],
         "weight": weight, "value": value, "rarity": rarity, "desc": desc, "part": p}
    if icon:
        d["icon"] = icon
    return item_id, d


def when(state, **mods):
    return {"state": state, "mods": mods}


# Models with their own placement sidecars.
EXISTING = [
    # Supplied akm_zntc2.fbx, zenitcoacs1 material. Confirm redistribution rights before release.
    part("part_ak_zenit_liderhg", "Zenit Lider", "LIDER", "rare", "handguard", ["ak47"],
         "Long graphite panels with open slots and worn edges. Part of the Zenit set.",
         weight=0.42, value=950, size=(3, 1), model="ak47/zenit_liderhg", folder="attachments",
         opens=["under", "side", "cover"]),
    part("part_ak_zenit_pt1", "Zenit PT1", "PT1", "rare", "stock", ["ak47"],
         "An open frame with dark pads and exposed hardware. Part of the Zenit set.",
         weight=0.55, value=960, size=(3, 1), model="ak47/zenit_pt1", folder="attachments"),
    part("part_ak_zenit_rk3a", "Zenit RK3A", "RK3A", "uncommon", "grip", ["ak47"],
         "Black textured finish with scuffed contact edges. Part of the Zenit set.",
         weight=0.12, value=310, model="ak47/zenit_rk3a", folder="attachments"),
    part("part_ak_zenit_b13", "Zenit B13", "B13", "rare", "mount", ["ak47"],
         "An angular black frame with pale markings. Part of the Zenit set.",
         weight=0.25, value=650, size=(2, 1), model="ak47/zenit_b13", folder="attachments", opens=["optic"]),
    part("part_ak_zenit_npn2", "Zenit NPN2 Trim", "ZEN NPN2", "uncommon", "cover", ["ak47"],
         "A row of graphite panels with pale scuffs on the ribs. Cosmetic AK trim.",
         weight=0.06, value=90, model="ak47/zenit_npn2", folder="attachments", needs={"handguard": ["part_ak_zenit_liderhg"]}),
    part("part_ak_zenit_rl1", "Zenit RL1 Trim", "ZEN RL1", "uncommon", "under", ["ak47"],
         "A short, sculpted accent in worn black. Cosmetic AK trim.",
         weight=0.08, value=110, model="ak47/zenit_rl1", folder="attachments", needs={"handguard": ["part_ak_zenit_liderhg"]}),
    part("part_ak_zenit_rp5", "Zenit RP5 Trim", "ZEN RP5", "uncommon", "side", ["ak47"],
         "A small cylindrical accent with a dark, textured finish. Cosmetic AK trim.",
         weight=0.03, value=75, model="ak47/zenit_rp5", folder="attachments", needs={"handguard": ["part_ak_zenit_liderhg"]}),
    part("part_barrel_145", '14.5" Carbine Barrel', '14.5"', "uncommon", "barrel", ["ar15"],
         "Carbine barrel with a fixed front sight post. Takes a muzzle device.",
         weight=0.75, value=450, size=(3, 1), model="barrel_145", opens=["muzzle"], front_sight=True),
    part("part_barrel_145_no_sight", '14.5" Carbine Barrel (No Front Sight)', '14.5" No Sight', "uncommon",
         "barrel", ["ar15"], "The standard carbine barrel without its fixed front sight post. Takes a muzzle device.",
         weight=0.75, value=450, size=(3, 1), model="barrel_145", icon="part_barrel_145",
         opens=["muzzle"], front_sight=False, hides=["FrontSight"]),
    part("part_barrel_20", '20" Rifle Barrel', '20"', "uncommon", "barrel", ["ar15"],
         "Full-length rifle barrel. Tighter groups and longer reach, slower to swing.",
         weight=1.0, value=550, size=(4, 1), model="barrel_20", opens=["muzzle"], front_sight=False, hides=["FrontSight"],
         mods={"erg": -8, "range": 12, "sw": -4}, base={"spread_ads": 0.5, "ads_fov": 0.93}),
    part("part_handguard_m4", "M4 Handguard", "M4 HG", "common", "handguard", ["ar15"],
         "Ribbed polymer carbine handguard. No rails.", weight=0.28, value=120, size=(2, 1),
         model="handguard_m4", needs={"barrel": ["part_barrel_145", "part_barrel_145_no_sight"]}),
    part("part_handguard_m16", "M16 Handguard", "M16 HG", "common", "handguard", ["ar15"],
         "Long ribbed polymer handguard for the rifle barrel. No rails.", weight=0.38, value=130, size=(3, 1),
         model="handguard_m16", needs={"barrel": ["part_barrel_20"]}, base={"recoil_v": 0.97, "handling": 0.98}),
    part("part_handguard_ris", "Quad Rail Handguard", "Quad", "uncommon", "handguard", ["ar15"],
         "Aluminum carbine handguard with a rail on every side. Takes a grip, a light and rail covers.",
         weight=0.45, value=520, size=(2, 1), model="handguard_ris", opens=["under", "side", "cover"],
         needs={"barrel": ["part_barrel_145", "part_barrel_145_no_sight"]}, front_rail=True,
         mods={"vr": -3, "hr": -3, "erg": -4}),
    part("part_handguard_slim", "Slim Long Handguard", "Slim", "rare", "handguard", ["ar15"],
         "Slim free-floating handguard that clears either barrel. Replaces the front sight post with a low gas block. Takes a grip, a light and rail covers.",
         weight=0.42, value=780, size=(3, 1), model="handguard_slim", opens=["under", "side", "cover"],
         needs={"barrel": ["part_barrel_145", "part_barrel_145_no_sight", "part_barrel_20"]},
         front_rail=True, hides_front=True, mods={"erg": 4, "hr": -3}),
    part("part_stock_m4", "M4 Stock", "M4 ST", "common", "stock", ["ar15"], "Collapsible carbine stock.",
         weight=0.35, value=160, size=(2, 1), model="stock_m4"),
    part("part_stock_m16", "M16 Stock", "M16 ST", "common", "stock", ["ar15"],
         "Solid full-length stock. Steadier on the shoulder and slower to raise.", weight=0.55, value=160,
         size=(3, 1), model="stock_m16", base={"recoil_v": 0.9, "ads_time": 1.08, "handling": 0.94}),
    part("part_carry_handle", "Carry Handle", "Handle", "common", "rear", ["ar15"],
         "Carry handle with an adjustable rear sight. Needs a front sight post, and leaves no room for an optic.",
         weight=0.3, value=140, size=(2, 1), model="carry_handle", blocks=["optic"], mods={"erg": -2}),
    part("part_flip_sights", "Flip-up Sights", "BUIS", "uncommon", "rear", ["ar15"],
         "Folding front and rear sights. Needs a railed handguard. They line up through an optic.",
         weight=0.15, value=260, model="flip_rear", own_front=True),
    part("part_scope_6x", "6× Sniper Scope", "6× Scope", "rare", "optic", ["ar15", "galil", "ak47", "smg", "bolt", "vektor"],
         "Fixed six-power scope with a clear lens and a narrow field of view.", weight=0.42, value=2100,
         size=(2, 1), model="scope_6x", sight="scope", zoom=[6, 6], mods={"erg": -9, "sd": 4}),
    part("part_scope_1_4x", "1–4× Variable Scope", "1–4×", "rare", "optic", ["ar15"] + OLD_ALSO + ["vektor"],
         "Variable-power scope. While aiming, use the mouse wheel to smoothly change magnification from 1× to 4×.",
         weight=0.36, value=1750, size=(2, 1), model="scope_1_4x", sight="scope", zoom=[1, 4], mods={"erg": -5}),
    part("part_holo_compact", "Compact Holographic Sight", "MINI HOLO", "rare", "optic", ["ar15"] + OLD_ALSO + ["vektor"],
         "Holographic reticle with a wide window.", weight=0.24, value=1150,
         sight="dot", mods={"erg": -1}),
    part("part_laser_sight", "Laser Sight", "Laser", "uncommon", "side", ["ar15"] + OLD_ALSO + ["pistol", "parallax", "vektor"],
         "Visible aiming point and better hip fire while switched on. Fits a side rail.", weight=0.13,
         value=700, model="laser_sight", when=[when("laser", hfs=-12)], device={"laser": "visible"}),
    part("part_bipod", "Bipod", "Bipod", "uncommon", "under", ["ar15", "galil", "ak47", "parallax", "smg", "bolt", "vektor"],
         "Very steady while crouched, grounded and stationary. Dead weight otherwise. Fits an under rail.",
         weight=0.38, value=560, size=(2, 1), model="bipod", bipod=True, mods={"erg": -5},
         when=[when("bipod", sw=-60, vr=-25)]),
    part("part_grip_angled", "Angled Foregrip", "Angled", "uncommon", "under", ["ar15", "galil", "ak47", "smg", "bolt", "vektor"],
         "Angled foregrip for a rail. Quicker to the shoulder.", weight=0.1, value=240,
         model="grip_angled", mods={"hr": -5, "erg": 4}),
    part("part_grip_vertical", "Vertical Foregrip", "V Grip", "uncommon", "under", ["ar15", "galil", "ak47", "smg", "bolt", "vektor"],
         "Vertical foregrip for a rail. Holds the muzzle down.", weight=0.14, value=240,
         model="grip_vertical", mods={"vr": -7, "hr": -2}),
    part("part_hand_stop", "Hand Stop", "Stop", "common", "under", ["ar15", "galil", "ak47", "smg", "bolt", "vektor"],
         "Small hand stop for a rail. Costs nothing to carry and helps a little.", weight=0.05, value=120,
         model="hand_stop", mods={"erg": 5, "hr": -2}),
    part("part_weapon_light", "Weapon Light", "Light", "uncommon", "side", ["ar15"] + OLD_ALSO + ["pistol", "parallax", "vektor"],
         "Bright, narrow light for a side rail. Replaces the handheld flashlight while the weapon is up. Infected see it just as well.",
         weight=0.15, value=420, model="weapon_light", mods={"erg": -2},
         device={"light": {"energy": 5.5, "range": 38, "angle": 21, "color": "ffe6b8", "detect": 1.5}}),
    part("part_suppressor", "Rifle Suppressor", "Supp.", "rare", "muzzle", ["ar15", "galil", "ak47", "smg", "bolt", "vektor"],
         "Hides the flash and cuts how far a shot carries. It does not make the gun quiet.", weight=0.5,
         value=1600, size=(2, 1), model="suppressor", suppressed=True, mods={"ns": -40, "erg": -6, "heat": 12}),
    part("part_galil_barrel_long", "Galil 460 mm Barrel", "GAL BRL", "rare", "barrel", ["galil"],
         "Long Galil barrel with a hooded front sight post. Tight groups, a little slower to swing.",
         weight=0.55, value=700, size=(4, 1), model="barrel_long", opens=["muzzle"], front_sight=True,
         base={"spread_ads": 0.8, "recoil_v": 0.96, "ads_time": 1.06, "handling": 0.95, "noise": 1.04}),
    part("part_galil_handguard_classic", "Galil Wood Handguard", "GAL WOOD", "uncommon", "handguard", ["galil"],
         "Grooved wooden handguard with a folding carry handle. No rails.", weight=0.30, value=260, size=(3, 1),
         model="handguard_classic", needs={"barrel": ["part_galil_barrel_long"]}, base={"recoil_v": 0.98}),
    part("part_galil_handguard_modern", "Galil ACE Handguard", "GAL ACE HG", "epic", "handguard", ["galil"],
         "Ribbed polymer handguard with an under rail. Only the Collector has one.", weight=0.36, value=2400,
         size=(3, 1), model="handguard_modern", opens=["under", "side", "cover"],
         needs={"barrel": ["part_galil_barrel_long"]}, mods={"hr": -4, "erg": 2}),
    part("part_galil_stock_folding", "Galil Folding Stock", "GAL FOLD", "uncommon", "stock", ["galil"],
         "Tubular side-folding stock, held out. Thin on the shoulder.", weight=0.45, value=240, size=(3, 1),
         model="stock_folding", base={"recoil_v": 1.05, "handling": 1.02}),
    part("part_galil_stock_modern", "Galil ACE Stock", "GAL ACE ST", "epic", "stock", ["galil"],
         "Adjustable stock with a cheek riser and a rubber pad. Only the Collector has one.", weight=0.50,
         value=2200, size=(2, 1), model="stock_modern", mods={"vr": -5, "hr": -3, "erg": 3}),
    part("part_galil_grip_vertical", "Galil Vertical Foregrip", "GAL V GRIP", "uncommon", "under", ["galil"],
         "Vertical foregrip for the Galil's under rail. Holds the muzzle down.", weight=0.14, value=260,
         model="grip_vertical", mods={"vr": -6, "hr": -3}),
]

# The artwork for these items is extracted by split_factory.py. Their mass
# and price come out of the host so a complete factory build costs the same.
FACTORY = [
    part("part_smg_stock_factory", "K-45 Factory Stock", "K-45 STOCK", "common", "stock", ["smg"],
         "The original Hornet frame stock with its rear sling loop.", size=(2, 1),
         weight=0.3, value=140, model="stock_factory", hosts=["smg"]),
    part("part_smg_handguard_factory", "K-45 Factory Handguard", "K-45 GUARD", "common", "handguard", ["smg"],
         "The Hornet's molded handguard, front sling loop and rails.", size=(2, 1),
         weight=0.24, value=120, model="handguard_factory", hosts=["smg"], opens=["under", "side"]),
    part("part_smg_muzzle_factory", "K-45 Muzzle Collar", "K-45 COLLAR", "common", "muzzle", ["smg"],
         "Short dark collar from the Hornet.", weight=0.06, value=60, model="muzzle_factory", hosts=["smg"]),
    part("part_vektor_stock_factory", "M45 Factory Stock", "M45 STOCK", "common", "stock", ["vektor"],
         "The Vektor's full-length factory stock.", size=(2, 1),
         weight=0.34, value=170, model="stock_factory", folder="vektor_m45", hosts=["vektor_m45"]),
    part("part_vektor_handguard_factory", "M45 Factory Handguard", "M45 GUARD", "common", "handguard", ["vektor"],
         "Vektor fore-end with the original lower and side rails.", size=(2, 1),
         weight=0.25, value=150, model="handguard_factory", folder="vektor_m45", hosts=["vektor_m45"], opens=["under", "side"]),
    part("part_vektor_muzzle_factory", "M45 Muzzle Collar", "M45 COLLAR", "common", "muzzle", ["vektor"],
         "Dark steel factory collar for the M45.", weight=0.06, value=70, model="muzzle_factory",
         folder="vektor_m45", hosts=["vektor_m45"]),
    part("part_ak_grip_factory", "AK Bakelite Grip", "AK BAKELITE", "common", "grip", ["ak47"],
         "Mottled brown grip with a smooth patch where the thumb rests.", weight=0.1, value=80, model="grip_factory", hosts=["ak47"]),
    part("part_ak_muzzle_factory", "AK Factory Muzzle Cap", "AK CAP", "common", "muzzle", ["ak47"],
         "A short steel cap with a slanted front edge.", weight=0.06, value=70, model="muzzle_factory", hosts=["ak47"]),
    part("part_mcx_flash_hider", "MCX Factory Flash Hider", "MCX HIDER", "common", "muzzle", ["ar15"],
         "Short slotted tip from the Station 07 carbine.", weight=0.08, value=120,
         model="flash_hider", folder="mcx", hosts=["mcx"]),
    part("part_ar_grip_factory", "Service Rifle Grip", "AR GRIP", "common", "grip", ["ar15"],
         "The original black grip from the checkpoint rifles.", weight=0.1, value=80, model="grip_factory", hosts=["ar15"]),
    part("part_ar_muzzle_factory", "Service Rifle Flash Hider", "AR HIDER", "common", "muzzle", ["ar15"],
         "Issued with both lengths of the checkpoint rifle.", weight=0.08, value=90, model="muzzle_factory", hosts=["ar15"]),
    part("part_galil_grip_factory", "Galil Factory Grip", "GAL GRIP", "common", "grip", ["galil"],
         "The Galil's worn factory grip.", weight=0.1, value=80, model="grip_factory", hosts=["galil"]),
    part("part_galil_muzzle_factory", "Galil Flash Hider", "GAL HIDER", "common", "muzzle", ["galil"],
         "A steel flash hider from the Collector's rifle.", weight=0.08, value=90, model="muzzle_factory", hosts=["galil"]),
]

# ================================================================ the 62 library parts
# (library id, item id, name, short, rarity, slot, platforms, weight, value, size, desc, fields)
NEW = []


def new(lib, item_id, name, short, rarity, slot, platforms, weight, value, desc, size=(1, 1), **fields):
    NEW.append((lib, part(item_id, name, short, rarity, slot, platforms, desc, weight=weight, value=value,
                          size=size, model=lib, folder="attachments", **fields)))


AK = ["ak47"]
new("ak47/side_scope_mount", "part_ak_side_mount", "AK Side Scope Mount", "AK MOUNT", "common", "mount", AK,
    0.28, 220, "Steel dovetail that clamps to the receiver's side rail and carries an optic over the dust cover.",
    mods={"erg": -3}, opens=["optic"])
new("ak47/railed_dust_cover", "part_ak_railed_cover", "AK Railed Dust Cover", "AK RAIL TOP", "uncommon", "mount", AK,
    0.24, 480, "Replacement dust cover with a top rail for an optic.", size=(2, 1), mods={"erg": -1}, opens=["optic"])
new("ak47/wooden_handguard", "part_ak_handguard_wood", "AK Wooden Handguard", "AK WOOD HG", "common", "handguard", AK,
    0.35, 120, "The original laminated hardwood furniture. No rails.", size=(2, 1))
new("ak47/polymer_handguard", "part_ak_handguard_polymer", "AK Polymer Handguard", "AK POLY HG", "common", "handguard", AK,
    0.30, 180, "Ribbed polymer furniture. Quicker in the hands, with more flex. No rails.", size=(2, 1),
    mods={"erg": 4, "stb": -2})
new("ak47/short_tactical_handguard", "part_ak_handguard_short", "AK Short Tactical Handguard", "AK SHORT HG", "uncommon",
    "handguard", AK, 0.38, 620, "Short railed handguard. Takes a grip, a light and rail covers.", size=(2, 1),
    mods={"erg": 6, "hr": -2}, opens=["under", "side", "cover"])
new("ak47/extended_tactical_handguard", "part_ak_handguard_long", "AK Extended Tactical Handguard", "AK LONG HG", "rare",
    "handguard", AK, 0.52, 1150, "Long railed handguard that steadies the muzzle and drags on handling.", size=(3, 1),
    mods={"vr": -4, "hr": -5, "erg": -4}, opens=["under", "side", "cover"])
new("ak47/wooden_stock", "part_ak_stock_wood", "AK Wooden Stock", "AK WOOD ST", "common", "stock", AK,
    0.55, 160, "The original solid hardwood stock.", size=(3, 1))
new("ak47/polymer_stock", "part_ak_stock_polymer", "AK Polymer Stock", "AK POLY ST", "common", "stock", AK,
    0.42, 220, "Lighter polymer stock. Handles faster and absorbs less.", size=(3, 1), mods={"erg": 4, "vr": 2})
new("ak47/skeleton_folding_stock", "part_ak_stock_skeleton", "AK Skeleton Folding Stock", "AK SKEL ST", "uncommon", "stock", AK,
    0.30, 480, "Wire side-folder. Very handy and not much to lean on.", size=(2, 1), mods={"erg": 8, "vr": 5, "sw": 3})
new("ak47/adjustable_tactical_stock", "part_ak_stock_tactical", "AK Adjustable Tactical Stock", "AK TAC ST", "uncommon", "stock", AK,
    0.50, 650, "Adjustable stock with a padded butt.", size=(2, 1), mods={"vr": -5, "hr": -3, "erg": 2})
new("ak47/precision_stock", "part_ak_stock_precision", "AK Precision Stock", "AK PREC ST", "rare", "stock", AK,
    0.85, 1400, "Heavy stock with a cheek riser, built for deliberate fire.", size=(3, 1),
    mods={"vr": -8, "sw": -12, "erg": -8})
new("ak47/ergonomic_pistol_grip", "part_ak_grip_ergo", "AK Ergonomic Pistol Grip", "AK GRIP", "uncommon", "grip", AK,
    0.10, 260, "Shaped grip with a palm swell.", mods={"erg": 6, "sw": -3})

OPTIC = LONG + ["shotgun"]
new("optics/open_reflex_sight", "part_reflex_open", "Open Reflex Sight", "REFLEX", "common", "optic", OPTIC,
    0.12, 320, "Scratched open reflex window. Better than the irons.", sight="dot", mods={"erg": 2}, time=2.0)
new("optics/micro_red_dot", "part_red_dot_micro", "Micro Red Dot", "MICRO DOT", "common", "optic", OPTIC,
    0.09, 480, "Tiny sealed red dot. Nearly weightless.", sight="dot", mods={"erg": 3}, time=2.0)
new("optics/3x_prism_optic", "part_prism_3x", "3× Prism Optic", "3× PRISM", "uncommon", "optic", LONG,
    0.32, 850, "Fixed three-power prism sight.", size=(2, 1), sight="scope", zoom=[3, 3], mods={"erg": -4}, time=2.5)
new("optics/4x_fixed_combat_optic", "part_combat_4x", "4× Fixed Combat Optic", "4× COMBAT", "uncommon", "optic", LONG,
    0.40, 1200, "Rugged fixed four-power optic.", size=(2, 1), sight="scope", zoom=[4, 4], mods={"erg": -6}, time=2.5)
new("optics/1_8x_variable_scope", "part_scope_1_8x", "1–8× Variable Scope", "1–8×", "rare", "optic", LONG,
    0.62, 2600, "Long variable scope, from close work to long shots.", size=(3, 1), sight="scope", zoom=[1, 8],
    mods={"erg": -9, "sd": 4}, time=3.0)
new("optics/8_16x_precision_scope", "part_scope_8_16x", "8–16× Precision Scope", "8–16×", "rare", "optic", RIFLES,
    0.85, 3100, "Very high magnification. Useless up close.", size=(3, 1), sight="scope", zoom=[8, 16],
    mods={"erg": -14, "sd": 8}, time=3.0)
new("optics/digital_night_vision_scope", "part_scope_nv", "Digital Night Vision Scope", "NV SCOPE", "rare", "optic", LONG,
    0.80, 3400, "Low-light digital sight. A grainy picture that bright light washes out.", size=(3, 1),
    sight="scope", zoom=[1, 4], mods={"erg": -10, "sd": 5}, time=3.0,
    device={"optic": {"modes": ["night"]}})
new("optics/experimental_thermal_scope", "part_scope_thermal_exp", "Experimental Thermal Scope", "EXP THERMAL",
    "experimental", "optic", LONG, 0.95, 6800,
    "Eidolon prototype thermal sight. Warm shapes through the dark, with plenty of warm clutter.", size=(3, 1),
    sight="scope", zoom=[1, 6], mods={"erg": -12, "sd": 6}, time=3.0,
    device={"optic": {"modes": ["white_hot", "black_hot"], "thermal": True, "noise": 0.09}})

# Muzzle devices
new("muzzle/flash_hider", "part_flash_hider", "Flash Hider", "HIDER", "common", "muzzle", LONG,
    0.08, 180, "Slotted birdcage that breaks up the flash.", mods={"flash": -40}, time=2.5)
new("muzzle/standard_compensator", "part_compensator", "Standard Compensator", "COMP", "common", "muzzle", LONG,
    0.12, 340, "Ported compensator. Flatter shooting and louder.", mods={"vr": -6, "hr": -4, "ns": 8}, time=2.5)
new("muzzle/heavy_muzzle_brake", "part_muzzle_brake", "Heavy Muzzle Brake", "BRAKE", "uncommon", "muzzle", RIFLES,
    0.26, 650, "Wide-ported brake. Tames recoil and announces you to the district.",
    mods={"vr": -12, "hr": -6, "ns": 15, "erg": -4}, time=2.5)
new("muzzle/compact_smg_suppressor", "part_supp_compact", "Compact SMG Suppressor", "SMG SUPP", "uncommon", "muzzle",
    ["smg", "vektor"], 0.34, 900, "Short .45 suppressor.", size=(2, 1),
    mods={"ns": -40, "erg": -3, "heat": 10}, suppressed=True, time=3.0)
new("muzzle/precision_suppressor", "part_supp_precision", "Precision Suppressor", "PREC SUPP", "rare", "muzzle", RIFLES,
    0.62, 2400, "Long suppressor that settles the muzzle and slows it.", size=(2, 1),
    mods={"ns": -45, "sw": -3, "erg": -8, "heat": 12}, suppressed=True, time=3.0)
new("muzzle/improvised_oil_can_suppressor", "part_supp_oilcan", "Improvised Oil-Can Suppressor", "OIL CAN", "common", "muzzle",
    LONG, 0.55, 180, "A can, washers and wire wool. It works until it doesn't.", size=(2, 1),
    mods={"ns": -25, "erg": -10, "heat": 20}, suppressed=True, durability=120, time=3.0)
new("muzzle/advanced_military_suppressor", "part_supp_military", "Advanced Military Suppressor", "MIL SUPP", "rare", "muzzle",
    LONG, 0.42, 3300, "Modern composite suppressor.", size=(2, 1),
    mods={"ns": -50, "erg": -4, "heat": 8}, suppressed=True, time=3.0)

# Rail accessories
UNDER = ["ar15", "galil", "ak47", "smg", "bolt", "vektor"]
SIDE = ["ar15", "galil", "ak47", "smg", "vektor", "shotgun", "pistol", "parallax"]
COVER = ["ar15", "galil", "ak47", "smg", "vektor"]
new("rail/stubby_vertical_grip", "part_grip_stubby", "Stubby Vertical Grip", "STUBBY", "common", "under", UNDER,
    0.09, 150, "Short vertical grip.", mods={"vr": -4, "erg": 3})
new("rail/skeleton_foregrip", "part_grip_skeleton", "Skeleton Foregrip", "SKEL GRIP", "uncommon", "under", UNDER,
    0.07, 320, "Hollow foregrip.", mods={"hr": -4, "erg": 5})
new("rail/folding_foregrip", "part_grip_folding", "Folding Foregrip", "FOLD GRIP", "uncommon", "under", UNDER,
    0.13, 380, "Hinged foregrip. A bit of everything.", mods={"vr": -3, "hr": -3, "erg": 2})
new("rail/improvised_flashlight", "part_light_improvised", "Improvised Flashlight", "TAPED LAMP", "common", "side", SIDE,
    0.24, 60, "A hand torch taped to a rail clamp. Dim, wide and yellow.", mods={"erg": -3},
    device={"light": {"energy": 3.6, "range": 22, "angle": 34, "color": "ffd08a", "detect": 1.35}})
new("rail/high_output_flashlight", "part_light_high", "High-Output Flashlight", "HI LAMP", "uncommon", "side", SIDE,
    0.22, 640, "Very bright beam that carries a long way and gives you away from further off.", mods={"erg": -4},
    device={"light": {"energy": 8.0, "range": 48, "angle": 24, "color": "eef2ff", "detect": 1.8}})
new("rail/combined_laser_and_flashlight", "part_laser_light", "Combined Laser and Flashlight", "LASER LAMP", "rare", "side",
    SIDE, 0.28, 1500, "Light and laser in one housing.", mods={"erg": -4}, when=[when("laser", hfs=-15)],
    device={"laser": "visible", "light": {"energy": 5.0, "range": 34, "angle": 23, "color": "f4f0e0", "detect": 1.5}})
new("rail/infrared_tactical_module", "part_ir_module", "Infrared Tactical Module", "IR MOD", "rare", "side", SIDE,
    0.19, 1700, "Infrared aiming laser. Invisible to the eye and only useful in the dark.", mods={"erg": -2},
    when=[when("ir", hfs=-12)], device={"laser": "ir"})
new("rail/rubber_rail_covers", "part_rail_covers", "Rubber Rail Covers", "COVERS", "common", "cover", COVER,
    0.06, 60, "Rubber ladder covers that keep a hot rail off your hand.", mods={"erg": 1, "heat_penalty": -5}, time=1.5)

# M4 and M16
AR = ["ar15"]
CARBINE = {"barrel": ["part_barrel_145", "part_barrel_145_no_sight"]}
new("ar_platform/short_lightweight_handguard", "part_handguard_light", "Short Lightweight Handguard", "LITE HG", "uncommon",
    "handguard", AR, 0.24, 640, "Pared-down carbine handguard with slots for accessories.", size=(2, 1),
    mods={"erg": 7, "hr": 2}, opens=["under", "side", "cover"], needs=CARBINE, front_rail=True)
new("ar_platform/skeleton_stock", "part_stock_skeleton", "Skeleton Stock", "SKEL ST", "uncommon", "stock", AR,
    0.24, 450, "Minimal stock.", size=(2, 1), mods={"erg": 8, "vr": 4})
new("ar_platform/padded_tactical_stock", "part_stock_padded", "Padded Tactical Stock", "PAD ST", "uncommon", "stock", AR,
    0.52, 600, "Thick butt pad and a solid cheek weld.", size=(2, 1), mods={"vr": -6, "sw": -4, "erg": -2})
new("ar_platform/adjustable_precision_stock", "part_stock_precision", "Adjustable Precision Stock", "PREC ST", "rare", "stock", AR,
    0.78, 1500, "Heavy adjustable stock for deliberate fire.", size=(3, 1), mods={"vr": -8, "sw": -12, "erg": -7})
new("ar_platform/ergonomic_pistol_grip", "part_ar_grip_ergo", "Ergonomic Pistol Grip", "AR GRIP", "uncommon", "grip", AR,
    0.10, 260, "Shaped grip with a palm swell.", mods={"erg": 5, "sw": -2})
new("ar_platform/rubberized_pistol_grip", "part_ar_grip_rubber", "Rubberized Pistol Grip", "RUBBER GRIP", "uncommon", "grip", AR,
    0.11, 290, "Soft, tacky overmoulded grip.", mods={"erg": 3, "hr": -3})

# Vektor M45
VK = ["vektor"]
new("vektor_m45/compact_stock", "part_vektor_stock_compact", "M45 Compact Stock", "M45 SHORT ST", "common", "stock", VK,
    0.30, 240, "Short stock. Quick, with little to brace on.", size=(2, 1), mods={"erg": 6, "vr": 4})
new("vektor_m45/skeleton_stock", "part_vektor_stock_skeleton", "M45 Skeleton Stock", "M45 SKEL ST", "uncommon", "stock", VK,
    0.26, 420, "Open frame stock.", size=(2, 1), mods={"erg": 9, "sw": 5})
new("vektor_m45/reinforced_tactical_stock", "part_vektor_stock_reinforced", "M45 Reinforced Tactical Stock", "M45 TAC ST",
    "rare", "stock", VK, 0.60, 1100, "Braced stock that soaks up the .45.", size=(2, 1),
    mods={"vr": -7, "hr": -5, "erg": -4})
new("vektor_m45/compact_handguard", "part_vektor_handguard_compact", "M45 Compact Handguard", "M45 SHORT HG", "uncommon",
    "handguard", VK, 0.22, 380, "Short polymer handguard.", size=(2, 1), mods={"erg": 5, "stb": -3},
    opens=["under", "side", "cover"])
new("vektor_m45/extended_handguard", "part_vektor_handguard_long", "M45 Extended Handguard", "M45 LONG HG", "rare",
    "handguard", VK, 0.40, 900, "Long handguard for a steadier support hand.", size=(2, 1),
    mods={"vr": -4, "hr": -4, "erg": -3}, opens=["under", "side", "cover"])

# SMG
SMG = ["smg"]
new("smg/skeleton_folding_stock", "part_smg_stock_skeleton", "SMG Skeleton Folding Stock", "SMG SKEL ST", "common", "stock",
    SMG, 0.25, 220, "Folding frame stock.", size=(2, 1), mods={"erg": 7, "vr": 4})
new("smg/adjustable_tactical_stock", "part_smg_stock_tactical", "SMG Adjustable Tactical Stock", "SMG TAC ST", "uncommon",
    "stock", SMG, 0.42, 560, "Adjustable stock.", size=(2, 1), mods={"vr": -5, "hr": -4, "erg": 1})
new("smg/short_tactical_handguard", "part_smg_handguard_short", "SMG Short Tactical Handguard", "SMG SHORT HG", "uncommon",
    "handguard", SMG, 0.30, 480, "Short railed handguard.", size=(2, 1), mods={"erg": 5, "hr": -2},
    opens=["under", "side", "cover"])
new("smg/extended_tactical_handguard", "part_smg_handguard_long", "SMG Extended Tactical Handguard", "SMG LONG HG", "rare",
    "handguard", SMG, 0.46, 950, "Long railed handguard.", size=(2, 1), mods={"vr": -4, "hr": -5, "erg": -4},
    opens=["under", "side", "cover"])

# Galil
GAL = ["galil"]
GALIL_BARREL = {"barrel": ["part_galil_barrel_long"]}
new("galil/polymer_handguard", "part_galil_handguard_polymer", "Galil Polymer Handguard", "GAL POLY HG", "common",
    "handguard", GAL, 0.26, 280, "Light polymer handguard. No rails.", size=(3, 1), mods={"erg": 5, "stb": -2},
    needs=GALIL_BARREL)
new("galil/extended_tactical_handguard", "part_galil_handguard_long", "Galil Extended Tactical Handguard", "GAL LONG HG",
    "rare", "handguard", GAL, 0.55, 1500, "Long railed handguard that weighs the muzzle down.", size=(3, 1),
    mods={"vr": -5, "hr": -6, "erg": -5}, opens=["under", "side", "cover"], needs=GALIL_BARREL)
new("galil/precision_stock", "part_galil_stock_precision", "Galil Precision Stock", "GAL PREC ST", "rare", "stock", GAL,
    0.82, 1500, "Fixed precision stock with a cheek riser.", size=(3, 1), mods={"vr": -9, "sw": -10, "erg": -8})
new("galil/ergonomic_pistol_grip", "part_galil_grip_ergo", "Galil Ergonomic Pistol Grip", "GAL GRIP", "uncommon", "grip", GAL,
    0.10, 270, "Shaped grip.", mods={"erg": 5, "hr": -2})

# Bolt action
BOLT = ["bolt"]
new("bolt_action/wooden_hunting_stock", "part_bolt_stock_wood", "Wooden Hunting Stock", "WOOD STOCK", "common", "stock", BOLT,
    0.90, 250, "The plain hardwood stock the rifle left the factory with.", size=(4, 1), opens=["cheek"])
new("bolt_action/polymer_hunting_stock", "part_bolt_stock_polymer", "Polymer Hunting Stock", "POLY STOCK", "common", "stock",
    BOLT, 0.70, 380, "Light weatherproof stock. Easy to carry, a little lively.", size=(4, 1),
    mods={"erg": 5, "sd": -4, "sw": 3}, opens=["cheek"])
new("bolt_action/tactical_precision_chassis", "part_bolt_chassis_precision", "Tactical Precision Chassis", "PREC CHASSIS",
    "rare", "stock", BOLT, 1.60, 2600, "Heavy aluminium chassis. Rock steady and slow.", size=(4, 1),
    mods={"sw": -18, "stb": 10, "erg": -10}, opens=["cheek"])
new("bolt_action/lightweight_skeleton_chassis", "part_bolt_chassis_skeleton", "Lightweight Skeleton Chassis", "SKEL CHASSIS",
    "rare", "stock", BOLT, 0.55, 2400, "Cut-down chassis for carrying all day.", size=(4, 1),
    mods={"erg": 10, "sd": -12, "sw": 5}, opens=["cheek"])
new("bolt_action/adjustable_cheek_rest", "part_cheek_rest", "Adjustable Cheek Rest", "CHEEK", "uncommon", "cheek", BOLT,
    0.15, 300, "Strap-on riser that holds your eye steady behind the sight.", mods={"sw": -6, "stb": 3}, time=1.5)

# Parallax (experimental Eidolon equipment)
PX = ["parallax"]
new("parallax/enhanced_thermal_module", "part_px_thermal", "Enhanced Thermal Module", "EIDOLON TH", "experimental", "sensor",
    PX, 0.40, 7200, "Eidolon sensor package for the M-77's scope. A cleaner thermal picture with less grain.",
    size=(3, 1), mods={"erg": -4}, device={"enhance": {"noise": 0.35, "blur": 0.5, "battery": 0.8}})
new("parallax/electronic_stabilization_module", "part_px_stabilizer", "Electronic Stabilization Module", "EIDOLON STAB",
    "experimental", "module", PX, 0.55, 6900, "Eidolon active stabiliser. Holds the sight still while switched on.",
    size=(2, 1), when=[when("stabilizer", sw=-25, stb=15)], device={"stabilizer": True})
new("parallax/composite_stock_assembly", "part_px_stock", "Composite Stock Assembly", "EIDOLON ST", "experimental", "stock",
    PX, 0.60, 5600, "Eidolon composite stock, much lighter than the original.", size=(3, 1), mods={"erg": 8, "sd": -10})


# ================================================================ placement sidecars
# Weapon-frame position of each host model's own origin: [forward, up, right].
HOST_ORIGIN = {
    "ak47": [-0.064, -0.087, 0.0], "ar_platform": [-0.052, -0.092, 0.0], "galil": [-0.052, -0.092, 0.0],
    "vektor_m45": [-0.060413, -0.117432, 0.0], "smg": [-0.053, -0.086, 0.0],
    "bolt_action": [-0.0573, -0.0725, 0.0], "parallax": [-0.059, -0.092, 0.0],
}
# Mounts a fitted part offers to others, in weapon-frame [forward, up, right].
OFFERS = {
    "bolt_action/lightweight_skeleton_chassis": {"under": [0.266, -0.059, 0]},
    "bolt_action/tactical_precision_chassis": {"under": [0.3, -0.053, 0]},
    "bolt_action/polymer_hunting_stock": {"under": [0.224, -0.049, 0]},
    "bolt_action/wooden_hunting_stock": {"under": [0.266, -0.043, 0]},
    "ak47/side_scope_mount": {"optic": [0.0, 0.072, 0]},
    "ak47/railed_dust_cover": {"optic": [0.03, 0.055, 0]},
    "ak47/short_tactical_handguard": {"under": [0.25, -0.032, 0], "side": [0.25, 0.0, -0.022], "cover": [0.269, 0.033, 0]},
    "ak47/extended_tactical_handguard": {"under": [0.28, -0.032, 0], "side": [0.3, 0.0, -0.022], "cover": [0.269, 0.033, 0]},
    "ar_platform/short_lightweight_handguard": {"under": [0.25, -0.023, 0], "side": [0.27, 0.0, -0.024], "cover": [0.24, 0.030, 0], "front": [0.30, 0.030, 0]},
    "galil/extended_tactical_handguard": {"under": [0.34, -0.027, 0], "side": [0.34, 0.0, -0.031], "cover": [0.3, 0.041, 0]},
    "smg/short_tactical_handguard": {"under": [0.25, -0.044, 0], "side": [0.25, 0.0, -0.025], "cover": [0.25, 0.045, 0]},
    "smg/extended_tactical_handguard": {"under": [0.29, -0.044, 0], "side": [0.29, 0.0, -0.025], "cover": [0.26, 0.045, 0]},
    "vektor_m45/compact_handguard": {"under": [0.23, -0.039, 0], "side": [0.23, 0.0, -0.037], "cover": [0.205, 0.051, 0]},
    "vektor_m45/extended_handguard": {"under": [0.24, -0.04, 0], "side": [0.27, 0.0, -0.037], "cover": [0.205, 0.051, 0]},
}
# Host nodes a fitted part replaces (modular receivers list real node names; single-piece
# guns use the furniture groups in their weapon JSON).
HIDES = {
    "ak47/railed_dust_cover": ["dustcover"],
    "ar_platform/ergonomic_pistol_grip": ["PistolGrip"], "ar_platform/rubberized_pistol_grip": ["PistolGrip"],
    "galil/ergonomic_pistol_grip": ["PistolGrip"],
    "parallax/electronic_stabilization_module": ["ElectronicsHousing"],
    "parallax/composite_stock_assembly": ["StockLower", "ButtPad", "CheekPad"],
    "parallax/enhanced_thermal_module": ["ScopeMount", "ScopeBody", "ScopeFrontLens", "ScopeWindow", "ScopeKnob", "ScopeEyepiece"],
}


def bounds(path: Path):
    """Model-space AABB of a GLB, in weapon-frame (forward, up, right)."""
    raw = path.read_bytes()
    doc = json.loads(raw[20:20 + struct.unpack_from("<I", raw, 12)[0]])
    lo, hi = [1e9] * 3, [-1e9] * 3

    def matrix(n):
        if "matrix" in n:
            m = n["matrix"]
            return [[m[c * 4 + r] for c in range(4)] for r in range(4)]
        t = n.get("translation", [0, 0, 0])
        x, y, z, w = n.get("rotation", [0, 0, 0, 1])
        s = n.get("scale", [1, 1, 1])
        rot = [[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
               [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
               [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]
        return [[rot[r][c] * s[c] for c in range(3)] + [t[r]] for r in range(3)] + [[0, 0, 0, 1]]

    def walk(i, parent):
        n = doc["nodes"][i]
        local = matrix(n)
        world = [[sum(parent[r][k] * local[k][c] for k in range(4)) for c in range(4)] for r in range(4)]
        if "mesh" in n:
            for prim in doc["meshes"][n["mesh"]]["primitives"]:
                a = doc["accessors"][prim["attributes"]["POSITION"]]
                for corner in range(8):
                    v = [(a["max"] if corner >> k & 1 else a["min"])[k] for k in range(3)] + [1]
                    p = [sum(world[r][c] * v[c] for c in range(4)) for r in range(3)]
                    for k in range(3):
                        lo[k] = min(lo[k], p[k])
                        hi[k] = max(hi[k], p[k])
        for child in n.get("children", []):
            walk(child, world)

    identity = [[1 if r == c else 0 for c in range(4)] for r in range(4)]
    for i in doc["scenes"][doc.get("scene", 0)]["nodes"]:
        walk(i, identity)
    # glTF (right, up, back) -> weapon (forward, up, right)
    return [-hi[2], lo[1], lo[0]], [-lo[2], hi[1], hi[0]]


def r4(v):
    return [round(float(x), 4) for x in v]


# [axis height, bore radius] of sight tubes modelled with solid ends; the loader drops those caps.
OPEN_TUBES = {"optics/micro_red_dot": [0.029, 0.0132]}


def sidecar(row, definition):
    lib, p = row["id"], definition["part"]
    folder = lib.split("/")[0]
    lo, hi = bounds(LIB / (lib + ".glb"))
    meta = {"nodes": "*", "origin": [0.0, 0.0, 0.0], "markers": {}, "mounts": {}}
    # godot_visual_origin is [right, up, back] in the host model's frame.
    x, y, z = row["godot_visual_origin"]
    if folder in HOST_ORIGIN:
        o = HOST_ORIGIN[folder]
        meta["origin"] = r4([o[0] - z, o[1] + y, x])
        # Fitted at an absolute place on its host, whatever mounts the host offers.
        meta["absolute"] = True
    if lib == "galil/precision_stock":
        meta["origin"][0] = -0.085
    at = meta["origin"]
    slot = p["slot"]
    marks = meta["markers"]
    if slot == "optic" or slot == "sensor":
        meta["optic"] = True
        if p.get("sight") == "dot":
            # The pane in front of the eye: the shooter looks through it.
            meta["see_through"] = "Optical coating"
        if lib in OPEN_TUBES:
            height = OPEN_TUBES[lib][0]
            meta["open_tube"] = OPEN_TUBES[lib]
        eye = lo[0] + 0.006  # just inside the rear face
        height = lo[1] + (hi[1] - lo[1]) * 0.66
        if p.get("sight") == "scope" or slot == "sensor":
            meta["lens_radius"] = round(min(0.022, max(0.013, (hi[2] - lo[2]) * 0.30)), 4)
        marks["Sight"] = r4([at[0] + eye - 0.012, at[1] + height, at[2]])
        marks["ScopeLens"] = r4([eye - 0.001, height, 0.0])
    elif slot == "muzzle":
        # Screws on where the host's own muzzle device starts.
        meta["seat"] = "muzzle_base"
        meta["hides"] = ["FlashHider"]
        marks["Muzzle"] = r4([hi[0], 0, 0])
    elif slot == "under":
        marks["GripL"] = r4([(lo[0] + hi[0]) * 0.5, lo[1] * 0.6, 0])
    elif slot == "side":
        # Keep emitter centres in the same right-side frame as the mesh.
        # See the lamp glass, small front window and sensor in rail_accessories.
        meta["mirror_side"] = True
        if lib == "rail/combined_laser_and_flashlight":
            marks["Light"] = r4([hi[0], 0, 0.019])
            marks["Laser"] = [0.0585, 0.003, 0.001]
        elif lib == "rail/infrared_tactical_module":
            marks["Laser"] = r4([hi[0], 0, 0.019])
        else:
            marks["Light"] = r4([hi[0], 0.003, 0.013])
    elif slot == "handguard":
        marks["GripL"] = r4([at[0] + (lo[0] + hi[0]) * 0.55, at[1] + lo[1], 0])
    if lib in OFFERS:
        meta["mounts"] = OFFERS[lib]
    if lib in HIDES:
        meta["hides"] = HIDES[lib]
    return meta


# What the host guns need so parts can go on them, merged over each model's own JSON at load.
# Single-piece guns load <model>_split.glb (split_hosts.py), whose F_<group> nodes a part can hide.
def _split(*groups, **extra):
    return dict({"parts": {"Body": ["F_" + g for g in groups]}, "groups": {g: ["F_" + g] for g in groups}}, **extra)


HOSTS = {
    "ak47/ak47": _split("stock", "handguard", "grip", "muzzle", "dustcover", glb="ak47_split",
                        mounts={"muzzle_base": [0.505, 0, 0]}),
    "vektor_m45/vektor_m45": _split("stock", "handguard", "muzzle", glb="vektor_m45_split", mounts={
        "optic": [0.05, 0.05, 0], "muzzle": [0.361, 0, 0], "muzzle_base": [0.322, 0, 0],
        "bare_muzzle": [0.3231, 0, 0],
        "under": [0.23, -0.037, 0], "side": [0.23, -0.006, -0.036]}),
    "rem700/rem700": _split("stock", glb="rem700_split"),
    # The K-45 already has a node per component.
    "smg/smg": {"groups": {"stock": ["Stock", "SlingLoopRear"], "handguard": ["Handguard", "SlingLoopFront"],
                           "muzzle": ["Muzzle"]}, "mounts": {"muzzle_base": [0.375, 0, 0], "bare_muzzle": [0.395, 0, 0]}},
    "ar15/barrel_145": {"mounts": {"muzzle_base": [0.503, 0, 0]}},
    "ar15/barrel_20": {"mounts": {"muzzle_base": [0.643, 0, 0]}},
    "ar15/handguard_ris": {"mounts": {"cover": [0.272, 0.036, 0]}},
    "ar15/handguard_slim": {"mounts": {"cover": [0.37, 0.037, 0]}},
    "galil/barrel_long": {"mounts": {"muzzle_base": [0.463, 0, 0]}},
    "galil/handguard_modern": {"mounts": {"cover": [0.248, 0.049, 0]}},
}


REPLACEMENTS = {
    "red_dot_micro": "vzor_collimator", "holo_compact": "holo_compact",
    "combat_4x": "acog_4x", "prism_3x": "elcan_3x", "scope_6x": "sniper_6x",
    "grip_angled": "afg_squared", "grip_skeleton": "afg_hexcut",
    "grip_vertical": "vfg_basic", "grip_stubby": "vfg_argus",
}

# New visual variants share the existing balance profiles.
VARIANTS = {
    "magnifier_3x": ("prism_3x", "3× Magnifier"),
    "magnifier_compact": ("prism_3x", "Compact 3× Magnifier"),
    "afg_futuristic": ("grip_angled", "FUTURISTIC Angled Grip"),
    "afg_gwh": ("grip_angled", "GWH Angled Grip"),
    "afg_hera": ("grip_angled", "HERA Angled Grip"),
    "afg_jrc3": ("grip_angled", "JRC3 Angled Grip"),
    "afg_keymod": ("grip_angled", "KEYMOD Angled Grip"),
    "vfg_minimal": ("grip_vertical", "MINIMAL Vertical Grip"),
    "vfg_freeman": ("grip_vertical", "FREEMAN Vertical Grip"),
    "vfg_heretic": ("grip_vertical", "HERETIC Vertical Grip"),
    "vfg_ridged": ("grip_vertical", "RIDGED Vertical Grip"),
    "vfg_rvg": ("grip_vertical", "RVG Vertical Grip"),
    "vfg_bcm": ("grip_vertical", "BCM Vertical Grip"),
}


def supplied_parts(parts):
    from supplied import ITEMS
    models = {key.split("/")[1]: key for key in ITEMS}
    assert sorted(models) == sorted([*REPLACEMENTS.values(), *VARIANTS, "mro_dot", "holo_exps"])
    for slug, (base, name) in VARIANTS.items():
        entry = deepcopy(parts["part_" + base])
        entry.pop("icon", None)
        short = {"magnifier_3x": "MAG 3×", "magnifier_compact": "MINI 3×"}.get(slug, slug.split("_")[1].upper())
        entry.update(name=name, short=short)
        if slug == "magnifier_compact":
            entry["desc"] = "Fixed three-power view. Occupies the optic slot."
        parts["part_" + slug] = entry
    for key, slug in (REPLACEMENTS | {s: s for s in VARIANTS}).items():
        p = parts["part_" + key]["part"]
        p.update(model=models[slug], set="attachments", library=models[slug])
    # Keep the art library available for rework. Retire specific devices so
    # future side-rail models can use the existing sockets and fit rules.
    retired = """
        reflex_open scope_1_4x scope_1_8x scope_8_16x
        ak_handguard_polymer ak_handguard_short ak_handguard_long
        ak_stock_polymer ak_stock_tactical ak_stock_precision ak_side_mount ak_railed_cover ak_grip_ergo
        compensator suppressor supp_compact supp_precision supp_oilcan supp_military grip_folding
        handguard_ris handguard_slim handguard_light stock_skeleton stock_padded stock_precision
        ar_grip_ergo ar_grip_rubber galil_handguard_polymer galil_handguard_long galil_stock_precision
        carry_handle flip_sights ak_zenit_rp5 laser_sight weapon_light light_improvised light_high
        laser_light ir_module
    """
    for slug in retired.split():
        del parts["part_" + slug]
    # Preserve the shipped AK-105 rail and host restrictions when regenerating
    # the catalog. Both AR optics inherit the compact holographic mount.
    for slug in ["holo_compact", "red_dot_micro", "magnifier_3x", "grip_angled",
                 "grip_vertical", "hand_stop", "grip_stubby", "grip_skeleton",
                 *(key for key in VARIANTS if key.startswith(("afg_", "vfg_")))]:
        part = parts["part_" + slug]["part"]
        part["also"] = ["ak105", *part["also"]]
    parts["part_ak_zenit_rk3a"]["part"].update(also=["ak105"], hosts=["ak47", "ak105"])
    for slug in ("stock_m4", "stock_m16"):
        parts["part_" + slug]["part"]["hosts"] = ["ar15"]
    # The two AR assemblies have dedicated shell materials and no paint override.
    for slug, name, maker, value, weight, rarity, erg, desc in [
        ("ar_sentinel", "AR-1 Sentinel", "Northline Optics", 20000, 0.35, "epic", -3,
         "Northline holographic sight. The camera marks people, infected and machines it can see."),
        ("ar_spectre", "AR-2 Spectre", "Eidolon", 95000, 0.55, "experimental", -6,
         "Eidolon recognition sight. Switch to scan for a rough return through light cover. The cell drains fast.")
    ]:
        part = deepcopy(parts["part_holo_compact"]["part"])
        part.pop("library", None)
        part.pop("finishes", None)
        part.update(model="optics/" + slug, mods={"erg": erg}, opens=["magnifier"])
        modes = ["holographic", "recognition"]
        if slug == "ar_spectre":
            modes.append("scan")
        parts["part_" + slug] = dict(name=name, short=name[:4], category="part", w=2, h=1,
                                     manufacturer=maker, weight=weight, value=value, rarity=rarity,
                                     desc=desc, ar_modes=modes, part=part)
    dots = [key for key, entry in parts.items() if entry["part"].get("sight") == "dot"]
    for key in dots:
        parts[key]["part"]["opens"] = ["magnifier"]
    armory = json.loads((ROOT / "data/armory.json").read_text(encoding="utf8"))["items"]
    dots.extend(k for k, v in armory.items() if "magnifier" in v.get("part", {}).get("opens", []))
    mag = parts["part_magnifier_3x"]
    mag["desc"] = "Adds a fixed 3× view to a red dot or holographic sight."
    mag["part"].update(slot="magnifier", needs={"optic": dots}, also=parts["part_red_dot_micro"]["part"]["also"])


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--catalog-only", action="store_true", help="Keep existing model sidecars")
    args = parser.parse_args()
    manifest = json.loads((LIB / "manifest.json").read_text(encoding="utf-8-sig"))
    rows = {r["id"]: r for r in manifest}
    assert sorted(rows) == sorted(lib for lib, _ in NEW), set(rows) ^ {lib for lib, _ in NEW}
    parts = dict(EXISTING)
    assert len(parts) == 34, len(parts)
    for lib, (item_id, definition) in NEW:
        assert item_id not in parts, item_id
        definition["part"]["library"] = lib
        # Shared finishes apply to coated surfaces; wood keeps its own.
        if "wood" not in item_id:
            definition["part"]["finishes"] = FINISHES
        parts[item_id] = definition
        if args.catalog_only:
            continue
        text = json.dumps(sidecar(rows[lib], definition), indent=1)
        (LIB / (lib + ".json")).write_text(text + "\n", encoding="utf-8", newline="\n")
    assert len(parts) == 96, len(parts)
    supplied_parts(parts)
    for item_id, definition in FACTORY:
        assert item_id not in parts, item_id
        parts[item_id] = definition
    doc = {"version": 1, "stats": STATS, "conditional_limits": CONDITIONAL_LIMITS, "floor": FLOOR, "items": parts}
    lines = ["{", ' "version": 1,', ' "hosts": ' + json.dumps(HOSTS) + ",", ' "stats": ' + json.dumps(STATS) + ",",
             ' "conditional_limits": ' + json.dumps(CONDITIONAL_LIMITS) + ",", ' "floor": %s,' % FLOOR, ' "items": {']
    body = [' %s: %s' % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in doc["items"].items()]
    lines.append(",\n".join(body))
    lines += [" }", "}"]
    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
    write_doc(parts)
    print("wrote %d parts and %d sidecars" % (len(parts), 0 if args.catalog_only else len(NEW)))


DOC = ROOT / "Documentation/development/Weapon Attachments/CATALOG.md"
GUNS = {"ak47": "AK-47", "ak105": "AK-105", "ar15": "AR-15", "galil": "Galil", "vektor": "Vektor", "smg": "Hornet", "bolt": "M700",
        "shotgun": "Shotgun", "pistol": "Pistol", "parallax": "Parallax"}


def effects(mods):
    return ", ".join("%s %+d%%" % (STATS[k]["label"], v) for k, v in mods.items()) or "none"


def notes(p):
    out = ["while %s: %s" % (w["state"], effects(w["mods"])) for w in p.get("when", [])]
    device = p.get("device", {})
    if "light" in device:
        light = device["light"]
        out.append("light %s m, %s deg, seen x%s" % (light["range"], light["angle"], light["detect"]))
    if "optic" in device:
        out.append("modes " + "/".join(device["optic"]["modes"]))
    if "enhance" in device:
        out.append("cleaner M-77 thermal picture")
    if "zoom" in p:
        low, high = p["zoom"]
        out.append("%dx" % low if low == high else "%d-%dx" % (low, high))
    if "durability" in p:
        out.append("%d shots" % p["durability"])
    if "base" in p:
        out.append("platform baseline: " + ", ".join("%s x%s" % kv for kv in p["base"].items()))
    if "opens" in p:
        out.append("opens " + ", ".join(p["opens"]))
    return "; ".join(out)


def write_doc(parts):
    lines = ["# Attachment catalog", "",
             "Generated by `tools/weapons/attachments/build_catalog.py`; edit the numbers there.",
             "Modifiers multiply. Which guns actually take a part also depends on what is fitted (rails, mounts).", ""]
    for slot in sorted({d["part"]["slot"] for d in parts.values()}):
        lines += ["## " + slot.capitalize(), "",
                  "| Part | Id | Guns | Rarity | kg | Value | Modifiers | Also |", "|---|---|---|---|---|---|---|---|"]
        for item_id, d in parts.items():
            p = d["part"]
            if p["slot"] != slot:
                continue
            guns = ", ".join(GUNS.get(g, g.upper()) for g in p.get("hosts", [p["platform"]] + p.get("also", [])))
            lines.append("| %s | `%s` | %s | %s | %.2f | %d | %s | %s |" % (
                d["name"], item_id, guns, d["rarity"], d["weight"], d["value"], effects(p["mods"]), notes(p)))
        lines.append("")
    DOC.parent.mkdir(parents=True, exist_ok=True)
    DOC.write_text("\n".join(lines), encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
