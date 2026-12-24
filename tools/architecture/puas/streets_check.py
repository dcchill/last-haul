"""Standard-library checks and explicit promotion of the reviewed city ground."""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import shutil


ROOT = Path(__file__).resolve().parents[3]
DATA = ROOT / "data/puas/richmond"
WORK = ROOT / "temp/puas"
SCENE = ROOT / "assets/puas/streets.scn"
RECEIPT = DATA / "streets.json"
SOURCES = [
    "tools/architecture/puas/streets.py",
    "tools/architecture/puas/streets_bridges.py",
    "tools/architecture/puas/streets_fittings.py",
    "tools/architecture/puas/boundary.py",
    "tools/architecture/puas/sites.py",
    "data/puas/richmond/boundary.json",
    "data/puas/richmond/sites.json",
    "data/puas/richmond/trace.json",
    "scripts/world/puas/streets.gd",
    "scripts/world/puas/streets.gdshader",
    "scripts/world/puas/streets_fittings.gd",
    "scripts/world/puas/streets_bake.gd",
    "scripts/world/puas/streets_check.gd",
]


def require(test, message):
    if not test:
        raise ValueError(message)


def file_hash(path):
    require(path.is_file(), f"Missing downtown source {path}")
    return sha256(path.read_bytes()).hexdigest()


def fingerprints():
    return {p: file_hash(ROOT / p) for p in SOURCES}


def read(path):
    require(path.is_file(), f"Missing {path}")
    return json.loads(path.read_text(encoding="utf-8"))


def validate(record, scene):
    require(record.get("schema") == "puas-richmond-streets/1", "Missing street survey")
    boundary = read(DATA / "boundary.json")
    require(not boundary["fixture"] and record["boundary"] == boundary["id"]
            and record["survey_sha256"] == boundary["roads_sha256"], "Mismatched street boundary")
    require(record["inputs"] == fingerprints(), "Stale street generation inputs")
    require(record["scene_sha256"] == file_hash(scene), "Stale downtown ground scene")
    require(0.9998 < record["area_m2"]/boundary["area_m2"] <= 1., "Incomplete ground coverage")
    require(record["tiles"] == 62 and record["ground_faces"] > 0 and record["contact_samples"] == record["ground_faces"]
            and record["misses"] == 0, "Incomplete ground contact checks")
    ways = set(record["ways"])
    require(len(ways) == len(record["ways"]) and {"way/6037408","way/47969575","way/1453510177"} <= ways,
            "Missing Main and 18th junction")
    spans = record["bridges"]
    require(len(spans) == 9 and {s["way"] for s in spans} <= ways
            and sum(s["piers"] for s in spans) == record["piers"] and min(s["piers"] for s in spans) > 0,
            "Missing elevated structure")
    require(record["parking_bays"] > 0 and min(record["street_fittings"].get(k,0)
            for k in ("signal","cover","drain")) > 0, "Missing municipal street fittings")
    return {k: record[k] for k in ("tiles","ground_faces","piers","parking_bays","contact_samples")}


def verify_streets():
    return validate(read(RECEIPT), SCENE)


def promote():
    """Use a matching Godot contact log and source report. Never overwrite the live scene on failure."""
    candidate = WORK / "streets_next.scn"
    log = (WORK / "streets-check.log").read_text(encoding="utf-8")
    contact = re.search(r"^STREETS CONTACT (\d+) sampled triangle centers, misses (\d+)$", log, re.M)
    require(contact and "SCRIPT ERROR" not in log and "STREETS MISS" not in log, "Failed Godot ground checks")
    fingerprint = file_hash(candidate)
    require("STREETS PACKAGE "+fingerprint in log, "Tested a different ground packet")
    record = read(WORK / "streets_report.json")
    buffers = {name: file_hash(WORK / name) for name in
               ("streets.bin", "streets_bridges.bin", "streets_fittings.json", "streets_report.json")}
    record.update(buffers=buffers, schema="puas-richmond-streets/1", scene_sha256=fingerprint, inputs=fingerprints(),
                  licensing=read(DATA / "sites.json")["licensing"],contact_samples=int(contact[1]),
                  misses=int(contact[2]))
    validate(record, candidate)
    target = SCENE.with_suffix(".scn.tmp")
    if not SCENE.exists() or file_hash(SCENE) != fingerprint:
        shutil.copyfile(candidate,target)
        target.replace(SCENE)
    RECEIPT.write_text(json.dumps(record,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--publish", action="store_true", help="Install the checked candidate and replace its receipt")
    if parser.parse_args().publish:
        promote()
    print(verify_streets())
