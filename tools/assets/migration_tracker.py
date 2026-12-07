"""Writes the project-wide migration tracker (art transition, Phase 6).

  python tools/assets/migration_tracker.py          # rewrite Documentation/MIGRATION_TRACKER.csv
  python tools/assets/migration_tracker.py --summary # print the counts only

One row per area, per asset group and per measured asset, with the fields the brief asks for:
status, existing quality, required changes, sourcing, licence, integration, validation.
Area status is read from the built scenes, not typed in: a building is Migrated when its scene
holds kit pieces (MapKit), so the tracker can't drift from the maps. Group rows and the
validation notes are the hand-kept part (GROUPS, AREAS below); asset rows come from the audit
(tools/assets/audit_models.py) and keep its reviewed_class. Standard library only.
"""
import csv
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
AUDIT = ROOT / "Documentation" / "AssetProduction" / "EXISTING_ASSET_AUDIT.csv"
OUT = ROOT / "Documentation" / "MIGRATION_TRACKER.csv"
MAPS = ROOT / "scenes" / "maps"
FIELDS = ["kind", "id", "name", "priority", "batch", "status", "existing_quality", "class", "required_changes",
          "sourcing", "licence", "integration", "validation"]

# Statuses: Legacy (not started), Planned (batch defined), In progress, Migrated (in game, validated),
# Prototype (built beside the game, not yet placed), Kept (reviewed, stays), Deferred (reason given).

# (id, name, priority score = impact + reuse + gameplay, batch, status override or "", notes...)
GROUPS = [
    ("lighting", "Lighting, atmosphere and rendering settings", 9, "6.1", "In progress",
     "Rendering switch (D8) applied project-wide; room lights keep their legacy grid",
     "Per-room light identities and reflection probes (art bible); per-zone presets", "Original", "Original",
     "Game.settings defaults, ScreenFx", "Phase 4 captures; Phase 6 views per zone"),
    ("architecture", "Architecture and shared materials", 8, "6.2", "In progress",
     "Eidolon shells finished with the kit and PBR families; the other three zones are legacy",
     "Kit dressing on Perimeter, Terminal and Everglades shells; facades and ground families", "Original + CC0 (Poly Haven, ambientCG)",
     "CC0 / original, see ASSET_ACQUISITION_CATALOG.xlsx", "MapKit, Realism.assign (Eidolon); PbrRemat", "Map QA, test_kit, V10 views"),
    ("loot", "Loot containers and interactables", 8, "6.3", "In progress",
     "In migrated rooms they are rematerialed (remat) with their own model and collision",
     "Readable forms and looted states for containers outside migrated areas", "Original", "Original",
     "map_container remat, data/pbr_remat.json", "Per zone with its areas"),
    ("weapons", "Weapons, arms and equipment", 8, "6.4", "Planned",
     "AK-47 passed V4 as a test scene only; the other weapons use flat Mats colours",
     "Atlas per weapon (albedo, normal, ORM) via tools/realism/blender/remat.py, keep markers and part system; Galil entries test first",
     "Original", "Original (weapons_hd/ak47 is under licence review, D6/D7)", "Not integrated", "V4 (one weapon)"),
    ("props", "Environmental props (262 models, 109 modular, code-built)", 7, "6.5", "In progress",
     "Kit props and PbrRemat cover what migrated rooms use; 213 of 262 models have no UVs",
     "Rematerial by use count (data/pbr_remat.json); UV unwrap by priority; slot merging for 143 over-slot models",
     "Original + Poly Haven", "Original / CC0", "PbrRemat, KitLib", "V4 (one prop), V6"),
    ("infected", "Infected: Runner, Brute, Stalker", 7, "6.6", "Planned",
     "Runner passed V4 as a test scene; silhouettes and biological identity preserved",
     "Atlas per creature on the existing mesh; keep rig, skin and ragdoll; check deformation", "Original (AI pipeline, source sheets unrecorded)",
     "Open: record model licences and sheet origin before reuse", "Not integrated", "V4 (Runner)"),
    ("humans", "Human characters and bosses (9 scavs, 11 survivor parts)", 6, "6.7", "Planned",
     "Collector passed V4 as a test scene; painted textures kept underneath",
     "Rematerial per scav; keep rig and gear split", "Original (AI pipeline, origin unrecorded)",
     "Open: as infected", "Not integrated", "V4 (Collector)"),
    ("vegetation", "Vegetation, vehicles, distant scenery", 5, "6.8", "Planned",
     "12 trees with silhouettes that work and flat materials; vehicles are single-colour props",
     "Bark and foliage families, far meshes", "Original", "Original", "Not integrated", "None"),
    ("ui", "UI kit", 0, "-", "Deferred", "PSX horror skin", "D10: keep or replace", "Original", "Original", "UITheme", "None"),
    ("audio", "Audio", 0, "-", "Kept", "Recorded CC0/CC-BY, direction-neutral", "None", "Recorded", "CC0 / CC-BY, CREDITS.md", "Sfx", "n/a"),
]

# Areas that aren't read from a built scene. Eidolon buildings are, see eidolon_rows().
AREAS = [
    ("hub", "Hub and menus", "Legacy", "Unreviewed; UI is D10", "Zone order step 2", "Original", "Original", "None", "None"),
    ("perimeter", "Outbreak Perimeter", "Legacy", "PS2 look: flat colours, vertex grime decals", "Kit dressing, PBR families, grade", "Original + CC0", "Original / CC0", "None", "None"),
    ("terminal", "Shipping Terminal (generated)", "Legacy", "PS2 look; generated, so the generator changes, not the scenes", "tools/maps/terminal specs and dressing", "Original + CC0", "Original / CC0", "None", "None"),
    ("everglades", "Everglades (generated)", "Legacy", "PS2 look; read docs/development/River Map/brief.md first", "tools/maps/everglades generator", "Original + CC0", "Original / CC0", "None", "None"),
]

EIDOLON = {
    "rd": ("Eidolon R&D (ground and first floor)", "Both storeys finished by recipe (auto); open-top prototype hall keeps no ceiling"),
    "hq": ("Eidolon HQ", "Archive, cafeteria, offices finished by recipe (auto)"),
    "security": ("Eidolon Security Operations", "Ops, bay, records, armory and watch floor finished (auto)"),
    "stairhouse": ("Eidolon Substructure Access", "Stair head finished as a hall"),
    "sub": ("Eidolon Substructure", "Flooded, nest and core rooms deferred: they need the contaminated finish (biological and wet variants); cooling, if any, would be utility"),
    "bridge": ("Eidolon Skybridge (structure)", "Exterior structure, not an interior; follows the exterior batch"),
    "garage": ("Eidolon Garage (structure)", "Exterior structure, not an interior; follows the exterior batch"),
}


def kit_pieces(scene: Path) -> int:
    text = scene.read_text(encoding="utf-8", errors="replace")
    m = re.search(r'\[ext_resource type="Script"[^\]]*map_kit\.gd"[^\]]*id="([^"]+)"', text)
    if not m:
        return 0
    return len(re.findall(r'script = ExtResource\("%s"\)' % re.escape(m.group(1)), text))


def eidolon_rows():
    rows = []
    for key, (name, note) in EIDOLON.items():
        scene = MAPS / "eidolon" / "buildings" / (key + ".tscn")
        n = kit_pieces(scene) if scene.exists() else 0
        if key in ("bridge", "garage"):
            status = "Planned"
        elif key == "sub":
            status = "In progress" if n else "Deferred"
        else:
            status = "Migrated" if n else "Legacy"
        rows.append({"kind": "area", "id": "eidolon/" + key, "name": name, "priority": "9", "batch": "6.2",
                     "status": status, "existing_quality": "%d kit pieces in the built scene" % n, "class": "Upgradeable",
                     "required_changes": note, "sourcing": "Original kit + CC0 props", "licence": "Original / CC0",
                     "integration": "tools/maps/eidolon realism pass" if n else "None",
                     "validation": "Map QA, kit suites, V10 views (Phase 6 report)" if n else "None"})
    return rows


def asset_rows():
    if not AUDIT.exists():
        return []
    rows = []
    for r in csv.DictReader(AUDIT.open(encoding="utf-8")):
        group = r["group"]
        path = r["path"]
        migrated = group in ("kit", "realism_props") or "polyhaven" in path
        if group in ("kit", "realism_props"):
            licence, sourcing = "Original (project)", "Original"
        elif group == "third_party":
            licence, sourcing = "CC0, LICENSE.txt beside the file", "Poly Haven, adapted"
        elif group == "weapons_hd":
            licence, sourcing = "Under review: Hunyuan3D 2.1 output (D6/D7)", "AI-generated"
        elif group in ("infected", "survivor", "scavs"):
            licence, sourcing = "Open: model licence and source sheets not recorded", "AI pipeline, original design"
        else:
            licence, sourcing = "Original (project)", "Original"
        status = "Prototype" if group in ("kit", "realism_props") else ("Migrated" if group == "third_party" else "Legacy")
        if r["provisional_class"] == "No work":
            status = "Kept"
        problems = [p for p in r["flags"].split("; ") if p]
        rows.append({"kind": "asset", "id": path, "name": Path(path).stem, "priority": "", "batch": "",
                     "status": status, "existing_quality": "; ".join(problems) if problems else "within version 3 budgets",
                     "class": r["reviewed_class"] or r["provisional_class"], "required_changes": r["reason"],
                     "sourcing": sourcing, "licence": licence,
                     "integration": "Placed by the Eidolon realism pass" if migrated and group in ("kit", "realism_props", "third_party") else "None",
                     "validation": "test_kit" if migrated else "None"})
    return rows


def build():
    rows = []
    for g in GROUPS:
        gid, name, score, batch, status, quality, changes, sourcing, licence, integration, validation = g
        rows.append({"kind": "group", "id": gid, "name": name, "priority": str(score), "batch": batch, "status": status,
                     "existing_quality": quality, "class": "Upgradeable", "required_changes": changes,
                     "sourcing": sourcing, "licence": licence, "integration": integration, "validation": validation})
    for a in AREAS:
        aid, name, status, quality, changes, sourcing, licence, integration, validation = a
        rows.append({"kind": "area", "id": aid, "name": name, "priority": "", "batch": "", "status": status,
                     "existing_quality": quality, "class": "Upgradeable", "required_changes": changes,
                     "sourcing": sourcing, "licence": licence, "integration": integration, "validation": validation})
    rows.extend(eidolon_rows())
    rows.extend(asset_rows())
    return rows


def main():
    rows = build()
    counts = {}
    for r in rows:
        counts.setdefault(r["kind"], {}).setdefault(r["status"], 0)
        counts[r["kind"]][r["status"]] += 1
    if "--summary" not in sys.argv:
        with OUT.open("w", encoding="utf-8", newline="\n") as f:
            w = csv.DictWriter(f, FIELDS, lineterminator="\n")
            w.writeheader()
            w.writerows(rows)
        print("wrote", OUT.relative_to(ROOT), len(rows), "rows")
    for kind, c in counts.items():
        print(kind, dict(sorted(c.items())))


if __name__ == "__main__":
    main()
