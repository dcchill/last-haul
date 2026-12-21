"""Phase 2-only audit. Compare the work tree to the pre-reconstruction Git revision.

Run at the end of the migration. Future unrelated changes need their own baseline.
"""
from __future__ import annotations

import hashlib
import json
import subprocess
from pathlib import Path

from phase2 import BASE, FROZEN, ROOT

REVISION = "c0ebb4b4b2388bd3c977820e56e70f9f7a2fd6fc"
PATHS = ["addons","assets","audio","data","native","rendering","scenes","scripts","shaders","tools/maps","tools/bunker","project.godot"]
CATALOG = json.loads((Path(__file__).parent/"catalog.json").read_text())


def git(*args):
    return subprocess.check_output(["git",*args],cwd=ROOT,text=True).splitlines()


def main():
    # Only the named regional paths in the source register are allowed to change.
    allowed = set().union(*(set(v["sources"]) for k,v in CATALOG.items() if k not in FROZEN))
    allowed.difference_update(*(set(CATALOG[z]["sources"]) for z in FROZEN))
    allowed -= {"tools/maps/everglades/shells.gd","scripts/world/environmental_loot.gd"}
    for key in ("everglades","whiteout","woodlands"):
        for suffix in (".res",".res.json"):
            allowed.add("addons/peds/published/"+key+suffix)
    for piece in ("bait_marina","boat_shed","bunkhouse","cold_store","cook_shack","family_cabin","gulf_lodge",
                  "ranger_station","wreck_net_shed","wreck_roadside_shack","wreck_smokehouse","wreck_tip_shack"):
        allowed.add(f"scenes/maps/everglades/buildings/{piece}.tscn")
        allowed.add(f"scenes/maps/everglades/meshes/{piece}_mesh.res")
    allowed.update({"tools/maps/badlands/test_interiors.py","tools/maps/badlands/audit_interiors.py"})
    changes = set(git("diff","--name-only",REVISION,"--",*PATHS))
    changes.update(git("ls-files","--others","--exclude-standard","--",*PATHS))
    unexpected = sorted(changes-allowed)
    if unexpected:
        raise ValueError(f"Inspect unregistered dependencies {unexpected}")
    report = {"revision":REVISION,"checked":PATHS,"changed":sorted(changes),"protected":{}}
    for zone in sorted(FROZEN):
        filename = zone+".json"
        before = (BASE/"before"/filename).read_bytes()
        after = (BASE/"current"/filename).read_bytes()
        if before!=after:
            raise ValueError(f"{zone} survey changed")
        folder="scenes/maps/"+CATALOG[zone]["folder"]
        if any(path.startswith(folder+"/") for path in changes):
            raise ValueError("Changed scene in "+zone)
        report["protected"][zone]={
            "unchanged_tree":git("rev-parse",REVISION+":"+folder)[0],
            "matching_survey_sha256":hashlib.sha256(before).hexdigest(),
            "buildings":len(json.loads(before)["buildings"])}
    (BASE/"protection.json").write_text(json.dumps(report,indent=2)+"\n",encoding="utf8")
    print(len(changes),"local files checked. Frozen scenes, shared runtime and protected surveys unchanged.")


if __name__=="__main__":
    main()
