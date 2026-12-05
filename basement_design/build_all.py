#!/usr/bin/env python3
"""Build the full Eidolon basement (22 rooms) in one process via map-room-forge roomtool.
create -> upgrade -> naturalize per room, saving incrementally; then validate + draw.
"""
import json, os, sys

SCRIPTS = r".claude\skills\map-room-forge\scripts"
sys.path.insert(0, SCRIPTS)

import roomtool  # noqa: E402
from roomtool import create, upgrade, naturalize, validate, report, load, save, draw  # noqa: E402

OUT = "basement_rooms.json"
OUT_PNG = "basement_basement.png"
LOG = []

# (id, archetype, [w,d], doors[{id,pos:[x,z],width}], seed, elevate, name, purpose)
ROOMS = [
    # Batch A - Entry & Power
    ("sub_stair", "utility", [22, 13], [{"id": "door_1", "pos": [11, 13], "width": 1.2}], 3, False,
     "Stair Entry Vestibule",
     "The player's first underground space: a switchback stair descends from the parking garage into a dimly-lit vestibule marked by a red emergency beacon."),
    ("sub_service", "corridor", [22, 16],
     [{"id": "door_1", "pos": [11, 0], "width": 1.2}, {"id": "door_2", "pos": [0, 8], "width": 1.2}], 4, False,
     "North Service Run",
     "A flickering service corridor carrying pipes and cable trays from the stair entry toward the junction and the cooling plant."),
    ("sub_junction", "utility", [16, 16],
     [{"id": "door_1", "pos": [16, 8], "width": 1.2}, {"id": "door_2", "pos": [0, 8], "width": 1.2},
      {"id": "door_3", "pos": [8, 16], "width": 1.2}], 5, False, "East Junction",
     "A T-junction locker room where the east service run meets the stair run; a junction locker and sandbags mark the crossroads."),
    ("sub_cooling_w", "utility", [22, 24],
     [{"id": "door_1", "pos": [22, 12], "width": 1.2}, {"id": "door_2", "pos": [11, 24], "width": 1.2}], 6, False,
     "Cooling Plant West",
     "Cooling plant west: rows of humming generators and compressors under flickering sodium light, steam vents hissing."),
    ("sub_cooling_e", "utility", [22, 24],
     [{"id": "door_1", "pos": [0, 12], "width": 1.2}, {"id": "door_2", "pos": [11, 0], "width": 1.2}], 7, False,
     "Cooling Plant East / Switchgear",
     "Cooling plant east housing the substructure switchgear and a hacking terminal; restoring power here opens the underground lift extract."),
    # Batch B - AI Core
    ("sub_core_a", "boss_arena", [20, 20],
     [{"id": "door_1", "pos": [20, 10], "width": 1.2}, {"id": "door_2", "pos": [0, 10], "width": 1.2}], 8, False,
     "AI Core Compute West",
     "AI core compute west: cold-cyan server aisles under live power, electrified floor patches, the heart's western face."),
    ("sub_core_b", "boss_arena", [20, 20],
     [{"id": "door_1", "pos": [0, 10], "width": 1.2}, {"id": "door_2", "pos": [20, 10], "width": 1.2},
      {"id": "door_3", "pos": [10, 20], "width": 1.2}], 9, False, "AI Core Operations Ring",
     "AI core operations ring: control consoles facing the central compute column, an operator's camp, cold blue light."),
    ("sub_core_c", "boss_arena", [18, 20],
     [{"id": "door_1", "pos": [0, 10], "width": 1.2}, {"id": "door_2", "pos": [9, 0], "width": 1.2}], 10, False,
     "AI Core Tape Library",
     "AI core tape library: archival server racks and retrieval rails, the core's eastern memory."),
    ("sub_core_d", "boss_arena", [18, 20],
     [{"id": "door_1", "pos": [9, 0], "width": 1.2}, {"id": "door_2", "pos": [18, 10], "width": 1.2}], 11, True,
     "AI Core Compute Column",
     "AI core compute column: the central server stack surrounded by glazed cold aisles, electrified floor below the catwalks."),
    # Batch C - Prototype & Security
    ("sub_ante", "office", [18, 18],
     [{"id": "door_1", "pos": [0, 9], "width": 1.2}, {"id": "door_2", "pos": [9, 18], "width": 1.2}], 12, False,
     "Prototype Ante-room",
     "Prototype ante-room: a test observer's desk and control consoles looking into the broken containment pen beyond."),
    ("sub_proto", "workshop", [22, 22],
     [{"id": "door_1", "pos": [11, 0], "width": 1.2}, {"id": "door_2", "pos": [11, 22], "width": 1.2}], 13, False,
     "Prototype Lab",
     "Prototype lab: a gutted containment pen with destroyed platforms, surgical tables, and escaped-prototype evidence behind cracked glass."),
    ("sub_security_hall", "security", [22, 22],
     [{"id": "door_1", "pos": [11, 0], "width": 1.2}, {"id": "door_2", "pos": [0, 11], "width": 1.2},
      {"id": "door_3", "pos": [22, 11], "width": 1.2}, {"id": "door_4", "pos": [11, 22], "width": 1.2}], 14, False,
     "Security Hall",
     "Security hall: guard desk and metal detectors at the approach to the weapon rooms, sandbagged chokepoint."),
    ("sub_security", "security", [18, 22],
     [{"id": "door_1", "pos": [18, 11], "width": 1.2}, {"id": "door_2", "pos": [9, 22], "width": 1.2}], 15, False,
     "Security Room",
     "Security room: weapon lockers, gun safes and the duty officer's post; one door off the bottom lane, key-gated."),
    ("sub_cache", "storage", [18, 22],
     [{"id": "door_1", "pos": [0, 11], "width": 1.2}, {"id": "door_2", "pos": [9, 22], "width": 1.2}], 16, False,
     "Security Cache",
     "Security cache: high-security container and top-tier loot behind a single door off the bottom lane, opened with the boardroom key."),
    # Batch D - West & Depot
    ("sub_west_corr", "corridor", [18, 30],
     [{"id": "door_1", "pos": [9, 0], "width": 1.2}, {"id": "door_2", "pos": [9, 30], "width": 1.2}], 17, False,
     "West Corridor",
     "West corridor: a dark, flooded pipe gallery with standing water, leading from cooling toward the depot."),
    ("sub_cross", "corridor", [22, 20],
     [{"id": "door_1", "pos": [11, 0], "width": 1.2}, {"id": "door_2", "pos": [0, 10], "width": 1.2},
      {"id": "door_3", "pos": [11, 20], "width": 1.2}], 18, False, "West Crossroads",
     "West crossroads: a flooded junction with a dead-end loot nook and a crouch crawlway flanking toward the depot."),
    ("sub_nook", "storage", [20, 20],
     [{"id": "door_1", "pos": [20, 10], "width": 1.2}], 19, False, "Dead-drop Nook",
     "Dead-drop nook: a scav's squat with shelves, a mattress, and a forgotten cache behind mouldered crates."),
    ("sub_depot_w", "loading_bay", [22, 24],
     [{"id": "door_1", "pos": [11, 0], "width": 1.2}, {"id": "door_2", "pos": [22, 12], "width": 1.2}], 20, False,
     "Flooded Depot West",
     "Flooded depot west: an infected nest among forklifts and shipping containers in standing water."),
    ("sub_depot_e", "loading_bay", [22, 24],
     [{"id": "door_1", "pos": [0, 12], "width": 1.2}, {"id": "door_2", "pos": [11, 24], "width": 1.2},
      {"id": "door_3", "pos": [22, 12], "width": 1.2}], 21, False, "Flooded Depot East",
     "Flooded depot east: trucks and military crates in the flooded lane, opening to the vehicle ramp and bottom lane."),
    # Batch E - Ramp & Lane
    ("sub_ramp", "corridor", [20, 24],
     [{"id": "door_1", "pos": [10, 0], "width": 1.2}, {"id": "door_2", "pos": [20, 12], "width": 1.2}], 22, False,
     "Vehicle Ramp Entry",
     "Vehicle ramp entry: the surface vehicle ramp descends into a dark lane guarded by a military checkpoint and burnt cars."),
    ("sub_lane_w", "corridor", [24, 14],
     [{"id": "door_1", "pos": [0, 7], "width": 1.2}, {"id": "door_2", "pos": [12, 0], "width": 1.2},
      {"id": "door_3", "pos": [24, 7], "width": 1.2}], 23, False, "Bottom Lane West",
     "Bottom lane west: a long straight flooded transit lane under the security hall, with cover breaking the sightline."),
    ("sub_lane_e", "corridor", [24, 14],
     [{"id": "door_1", "pos": [0, 7], "width": 1.2}, {"id": "door_2", "pos": [6, 0], "width": 1.2},
      {"id": "door_3", "pos": [18, 0], "width": 1.2}, {"id": "door_4", "pos": [12, 14], "width": 1.2}], 24, False,
     "Bottom Lane East",
     "Bottom lane east: the eastern end of the long straight lane, leading to the prototype room and ramp."),
]

def same_archetype_peer(rid, rooms_so_far, arche):
    return [r for r in rooms_so_far if r.get("archetype") == arche]

def main():
    data = {"rooms": []}
    for (rid, arche, size, doors, seed, elevate, name, purpose) in ROOMS:
        peers = same_archetype_peer(rid, data["rooms"], arche)
        r = create(rid, arche, size, doors, seed, existing=tuple(peers), tries=6, elevate=elevate)
        r["name"] = name
        r["purpose"] = purpose
        if elevate:
            r["elevation"] = True
        # upgrade (keep spawns, score against same-archetype peers)
        up_peers = [q for q in data["rooms"] if q.get("archetype") == arche]
        r = upgrade(r, seed, LOG, spawns=True, others=tuple(up_peers), tries=3, elevate=elevate)
        # naturalize
        r = naturalize(r, seed, LOG, force=False)
        data["rooms"].append(r)
        save(data, OUT)
        issues, stats = validate(r)
        e = [i for i in issues if i[0] == "E"]
        print(f"{rid}: {'FAIL' if e else 'PASS'}  area={stats.get('area')} cover={stats.get('cover')}/{stats.get('cover_needed')} "
              f"refuge={stats.get('refuge')} errors={len(e)} warnings={len(issues)-len(e)} elevate={elevate}")
        for level, code, msg, _ in issues:
            print(f"   {level} {code}: {msg}")

    # final report
    print("\n===== FINAL REPORT =====")
    rc = report(data, strict=False)
    print(f"exit_code={rc}")
    save(data, OUT)
    try:
        draw(data, OUT_PNG)
        print(f"drew {OUT_PNG}")
    except Exception as ex:
        print(f"draw failed: {ex}")
    print("\nLOG:")
    for line in LOG:
        print(" ", line)
    return rc

if __name__ == "__main__":
    sys.exit(main())
