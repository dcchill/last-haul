"""Inventory embedded motions and provenance without loading untrusted source scenes."""
import csv
import json
from pathlib import Path
import struct

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "Documentation/HumanAnimation"
BASE = json.loads((ROOT / "data/player_clips.json").read_text())["sources"]
TRAVEL = json.loads((ROOT / "Documentation/ThirdPerson/motions.json").read_text())["clips"]
UAL = "https://quaternius.com/packs/universalanimationlibrary"
CC0 = ("Quaternius", UAL + ".html", "CC0-1.0", "yes", "none")
MASON = ("Ian Mason", "https://www.ianxmason.com/100style/", "CC BY 4.0", "yes", "credit and describe adaptations")
LOCAL = ("Last Haul", "tools/survivor/anim", "project", "internal", "project rights")
P9 = ("1Matzh", "https://sketchfab.com/3d-models/9mm-pistol-first-person-animations-c26d7f5aa72f4b01a6da4578caa8f07f", "CC BY 4.0", "yes", "retain pistol/CREDITS.md and changes")
FISTS = ("1Matzh", "assets/survivor/hands/CREDITS.md", "unresolved", "unverified", "hold distribution")
UNKNOWN = ("unknown", "owner supply", "unresolved", "unverified", "do not integrate")


def source(name):
    if name.startswith(("pivot", "start", "stop")):
        return MASON if name.startswith("pivot") else ("Ian Mason + Quaternius", MASON[1] + " " + CC0[1], "CC BY 4.0 + CC0", "yes", MASON[-1])
    if name.startswith("search"):
        return CC0
    origin = BASE[name]["source"]
    if origin.startswith("UAL2"):
        return ("Quaternius", UAL + "2.html", *CC0[2:])
    if origin.startswith("UAL1") or name == "crouch_still":
        return CC0
    return LOCAL if origin == "keyed" else MASON


def inventory():
    rigs, clips = [], []
    files = sorted(p for p in ROOT.rglob("*.glb") if not any(x.startswith(".") for x in p.relative_to(ROOT).parts))
    for path in files:
        with path.open("rb") as stream:
            stream.seek(12)
            data = json.loads(stream.read(struct.unpack("<I4x", stream.read(8))[0]))
        rel = path.relative_to(ROOT).as_posix()
        for skin in data.get("skins", []):
            bones = [data["nodes"][j]["name"] for j in skin["joints"]]
            rigs.append([rel, len(bones), len(data.get("animations", [])), " ".join(bones)])
        for anim in data.get("animations", []):
            name = anim["name"]
            status = "Requires correction"
            reason = "Contact and transition review open"
            if path.stem == "survivor_clips":
                rights = source(name)
                change = BASE[name]["source"] + " / adapted in place"
            elif path.stem == "p9_view":
                rights, change = P9, "receiver-relative bake"
                reason = "Grip and transition review open"
            elif path.stem == "fists":
                rights, change = FISTS, "arm export and glove fitting"
                reason = "Rights and contact review open"
            else:
                rights, change = UNKNOWN, "archival input"
                status, reason = "Redundant", "Removed by NPC rig builder"
            clips.append([rel, name, status, reason, *rights, change])
    for name, item in TRAVEL.items():
        clips.append(["assets/survivor/anim/travel.res", name, "Requires correction",
                      "Cross-view support and transitions open", *source(name), item["edits"]])
    for name in ("forward-only NPC foot oscillator", "instant scav corpse rotation"):
        clips.append(["scripts/art/scav_model.gd" if "NPC" in name else "scripts/ai/scavenger.gd",
                      name, "Requires replacement", "Baseline deformation or discontinuity", *LOCAL, "procedural"])
    for name in ("vehicle ingress", "vehicle egress", "seated controls", "context seat transfer", "conversation", "eat", "drink", "brace", "ground recovery"):
        clips.append(["", name, "Missing", "No qualified clip", "", "", "", "", "", ""])
    for file, header, rows in [
        ("rigs", "resource,joints,clips,bones", rigs),
        ("motions", "resource,motion,baseline,reason,creator,source,license,commercial,redistribution,changes", clips)
    ]:
        with (OUT / (file + ".csv")).open("w", newline="") as stream:
            writer = csv.writer(stream, lineterminator="\n")
            writer.writerow(header.split(","))
            writer.writerows(rows)
    print(len(files), "GLBs,", len(rigs), "skins,", len(clips), "review rows")


if __name__ == "__main__":
    inventory()
