"""List review packages and bind explicit developer review to one immutable revision."""
import argparse
from datetime import datetime, timezone
import hashlib
import json
from pathlib import Path
import re

STUDIO = Path(__file__).resolve().parent
GAME = STUDIO.parents[1]
BUILDS = STUDIO / "builds"
REVIEWS = BUILDS / ".reviews"


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def inspect(folder):
    meta = read(folder / "metadata.json")
    report = read(folder / "validation.json")
    check = report["isolated_check"]
    if report["gameplay"] != "isolated_checks_passed" or check["ok"] is not True or check["failures"]:
        raise ValueError("Missing passing isolated check")
    scene = folder / "building.tscn"
    files = {name: digest(folder / name) for name in
             ("building.tscn", "blueprint.json", "metadata.json", "validation.json", "preview_materials.pck")}
    if meta["scene_sha256"] != files["building.tscn"] or meta.get("blueprint_sha256") != files["blueprint.json"]:
        raise ValueError("Stale or missing source/scene digest. Rebuild for review.")
    shots = check["shots"] + report.get("site_trial", {}).get("shots", [])
    for shot in shots:
        path = (folder / shot).resolve()
        if not path.is_relative_to(folder) or path.suffix != ".png":
            raise ValueError("Invalid review image path")
        files[shot] = digest(path)
    with scene.open(encoding="utf-8") as stream:
        for line in stream:
            if line.startswith("[sub_resource") or line.startswith("[node"):
                break
            if not line.startswith("[ext_resource"):
                continue
            match = re.search(r'path="res://([^"]+)"', line)
            if not match:
                raise ValueError("External resource is not a game path")
            path = (GAME / match[1]).resolve()
            if not path.is_relative_to(GAME) or path.is_relative_to(STUDIO):
                raise ValueError("Runtime dependency outside the game asset library")
            files["res://"+match[1]] = digest(path)
    revision = hashlib.sha256(json.dumps(files, sort_keys=True).encode()).hexdigest()
    receipt = REVIEWS / (revision+".json")
    state = "pending_review" if check["shots"] else "validated"
    if receipt.is_file():
        review = read(receipt)
        if review["revision"] == revision and review["reviewer"].strip():
            state = "approved"
    placement = meta["placement"]
    return dict(package=folder.name, id=meta["building_id"], name=meta["name"], revision=revision,
                state=state, levels=len(meta["levels"]), rooms=[room["purpose"] for room in meta["rooms"]],
                dimensions=[round(b-a, 3) for a,b in zip(placement["bounds_min"], placement["bounds_max"])],
                entrances=placement["entrances"], foundations=placement["foundations"], metrics=meta["metrics"],
                thumbnail=check["shots"][0] if check["shots"] else None)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--all", action="store_true", help="Include candidates and invalid older packages")
    parser.add_argument("--search", default="", help="Filter by name, ID or room purpose")
    parser.add_argument("--approve", metavar="REVISION", help="Record developer approval after visual review")
    parser.add_argument("--reviewer", help="Name of the developer who reviewed this exact revision")
    args = parser.parse_args()
    if args.approve and not (args.reviewer or "").strip():
        parser.error("Approval requires --reviewer")
    rows = []
    for folder in sorted(BUILDS.glob("*")):
        if folder.name.startswith(".") or not (folder / "metadata.json").is_file():
            continue
        try:
            row = inspect(folder)
        except (ValueError, KeyError, TypeError, OSError, AttributeError) as exc:
            if args.all and not args.search:
                rows.append(dict(package=folder.name, state="invalid", reason=str(exc)))
            continue
        if args.approve:
            if row["revision"] != args.approve:
                continue
            if row["state"] != "pending_review":
                parser.error("Approval requires a pending package with review renders")
            REVIEWS.mkdir(exist_ok=True)
            receipt = dict(reviewer=args.reviewer.strip(), revision=args.approve, package=folder.name,
                           timestamp=datetime.now(timezone.utc).isoformat())
            with (REVIEWS / (args.approve+".json")).open("x", encoding="utf-8") as target:
                json.dump(receipt, target, indent=2)
            print(json.dumps(receipt))
            return
        fields = [row["id"], row["name"], *row["rooms"]]
        if args.search.casefold() in " ".join(fields).casefold() and (args.all or row["state"]=="approved"):
            rows.append(row)
    if args.approve:
        parser.error("No matching current revision")
    print(json.dumps(rows, indent=2))


if __name__ == "__main__":
    main()
