"""Capture a Parallax baseline, optionally alongside a newly integrated candidate."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys

from PIL import Image

from compare_benchmark import RAID, REFERENCE, STUDIO, compare


ROOT = Path(__file__).resolve().parents[2]
REVIEW = ROOT / "Documentation/AssetProduction/Equipment/Reconstruction"


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def check_benchmark():
    expected = json.loads((REVIEW / "parallax.json").read_text(encoding="utf8"))
    for name, signature in expected.items():
        if digest(ROOT / "assets/weapons/parallax" / name) != signature:
            raise ValueError(f"Parallax source changed: {name}")


def interface_changes(before, after):
    """Report differences without applying an arbitrary art tolerance to the bounds."""
    changed = {}
    for key in ("gameplay", "mounts", "nodes"):
        if before[key] != after[key]:
            changed[key] = "changed"
    for key in ("bounds_min", "bounds_max"):
        if before[key] != after[key]:
            changed[key + "_delta"] = [b - a for a, b in zip(before[key], after[key], strict=True)]
    return changed


def check_photos(folder):
    records = json.loads((folder / "sources.json").read_text(encoding="utf8"))
    hashes = set()
    for row in records:
        path = folder / row["file"]
        if not row["source"].startswith("https://") or not row["license"] or not row["creator"]:
            raise ValueError(f"Incomplete provenance: {path}")
        signature = digest(path)
        if signature != row["sha256"] or signature in hashes:
            raise ValueError(f"Modified or duplicate photograph: {path}")
        hashes.add(signature)
        with Image.open(path) as image:
            if list(image.size) != row["size"]:
                raise ValueError(f"Incorrect dimensions: {path}")
            image.load()
    if len(hashes) < 2:
        raise ValueError(f"Missing multiple photographs in {folder}")
    return records


def supplied_references(folder):
    """Keep owner selections separate from independently sourced photographs."""
    register = folder / "supplied.json"
    if not register.exists():
        return []
    records = json.loads(register.read_text(encoding="utf8"))
    for row in records:
        name = row["file"]
        path = folder / row["duplicate_of"] if "duplicate_of" in row else folder / "supplied" / name
        if not path.exists():
            path = ROOT / "Design References/gunref" / name
        if not row["source"].startswith("https://") or digest(path) != row["sha256"]:
            raise ValueError(f"Check user reference: {name}")
        with Image.open(path) as image:
            image.load()
            if list(image.size) != row["size"]:
                raise ValueError(f"Incorrect dimensions: {path}")
    return records


def check_views(output, item, log):
    for marker in (f"RESTORED {item} parts ", f"BENCH {item} ", "POSE reloading",
                   "inside true on floor true"):
        if marker not in log:
            raise ValueError(f"Missing capture evidence: {marker}")
    frames = {}
    for group, views, suffix, size in (("studio", STUDIO, ".png", (1000, 600)),
                                       ("raid", RAID, ".jpg", (1920, 1080))):
        for name in views:
            path = output / group / item / (name + suffix)
            with Image.open(path) as image:
                darkest, lightest = image.convert("L").getextrema()
                if image.size != size or darkest == lightest:
                    raise ValueError(f"Unexpected size or blank image: {path}")
                signature = hashlib.sha256(image.tobytes()).hexdigest()
            if signature in frames.values():
                raise ValueError(f"Duplicate capture: {path}")
            if group == "raid" and f"SHOT {name} (1920, 1080) 0" not in log:
                raise ValueError(f"Missing successful write: {path}")
            frames[name] = signature
    return frames


def run(log, *command):
    print(log.stem, flush=True)
    with log.open("wb") as stream:
        subprocess.run(command, cwd=ROOT, stdout=stream, stderr=subprocess.STDOUT,
                       check=True, timeout=900)
    return log.read_text(encoding="utf8", errors="replace")


def main():
    catalog = json.loads((ROOT / "data/items.json").read_text(encoding="utf8"))["items"]
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("--candidate", choices=[k for k, v in catalog.items()
                                                if k != REFERENCE and "weapon" in v])
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--blender", help="Blender executable. Defaults to bpy in this Python.")
    parser.add_argument("--low", action="store_true")
    parser.add_argument("--rain", action="store_true")
    args = parser.parse_args()
    out = args.output.resolve()
    if out.is_relative_to(ROOT):
        parser.error("Choose a fresh directory outside the project")
    check_benchmark()
    items = [REFERENCE]
    if args.candidate:
        items.append(args.candidate)
    report = {}
    for item in items:
        photos = REVIEW / "references" / item
        report[item] = {
            "photos": check_photos(photos) if (photos / "sources.json").exists() or item == "rifle_ak47" else [],
            "supplied": supplied_references(photos),
        }
    out.mkdir(parents=True, exist_ok=False)
    godot = [args.godot, "--path", ROOT]
    review = [*godot, "--headless", "res://tools/weapons/review.tscn", "--", out / "export"]
    run(out / "interfaces.log", *review, "--interfaces", *items)
    before = json.loads((REVIEW / "interfaces.json").read_text(encoding="utf8"))
    current = json.loads((out / "export/interfaces.json").read_text(encoding="utf8"))
    for item in items:
        changes = interface_changes(before[item], current[item]) if item in before else None
        report[item]["interface_changes"] = changes
        if changes != {}:
            print(item, "interface differences:", changes if changes else "no baseline", flush=True)
    run(out / "export.log", *review, *items)
    assemblies = json.loads((out / "export/assemblies.json").read_text(encoding="utf8"))
    render = ([args.blender, "-b", "--factory-startup", "--disable-autoexec",
               "--python-exit-code", "1", "-P"] if args.blender else [sys.executable])
    run(out / "studio.log", *render, "tools/weapons/inspect_art.py", "--", out / "export", out / "studio")
    options = ["roundtrip"] + (["low"] if args.low else []) + (["rain"] if args.rain else [])
    for item in items:
        log = run(out / f"{item}.log", *godot, "--position", "-5000,-5000", "--disable-vsync",
                  "res://tools/weapons/raid_review.tscn", "--", out / "raid" / item, item, *options)
        report[item].update(assembly=assemblies[item], frames=check_views(out, item, log),
                            capture_options=options, visual_review="pending")
    if args.candidate:
        compare(out / "studio", out / "raid", out / "pairs", args.candidate)
    check_benchmark()
    (out / "coverage.json").write_text(json.dumps(report, indent=2) + "\n", encoding="utf8")


if __name__ == "__main__":
    main()
