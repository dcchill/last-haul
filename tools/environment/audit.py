"""Recheck the regional change list, deployed survey and image pairs. Requires Pillow."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import argparse
import csv
import io
import json
import statistics
import subprocess

from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "Documentation/Environment"
CATALOG = json.loads((ROOT / "tools/architecture/catalog.json").read_text())
REV = "0cb14b49406924258f1ffa4bea42949f06176552"
RUNTIME = "addons assets audio data native rendering scenes scripts shaders staging project.godot".split()
FROZEN = {"perimeter", "terminal", "eidolon"}


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT), *args], text=True).strip()


def check(condition, message):
    if not condition:
        raise ValueError(message)


def digest(path):
    data = path.read_bytes()
    if path.suffix in (".gd", ".gdshader", ".uid"):
        data = data.replace(b"\r\n", b"\n")
    return sha256(data).hexdigest()


def table(rows):
    data = io.StringIO()
    csv.writer(data, lineterminator="\n").writerows(rows)
    return data.getvalue()


def runtime():
    edited = set(git("diff", "--name-only", REV, "--", *RUNTIME).splitlines())
    new = set(git("ls-files", "--others", "--exclude-standard", "--", *RUNTIME).splitlines())
    rows = [["path", "maps", "baseline_git_blob", "revision_sha256"]]
    for name in sorted(edited | new):
        base = name.removesuffix(".uid")
        owners = {zone for zone, reg in CATALOG.items() if base in reg["sources"]}
        check(owners and not owners & FROZEN, f"Unscoped or protected change {name}")
        check(not name.startswith(("scenes/", "assets/", "addons/")), f"Check shared resource {name}")
        old = git("ls-tree", REV, "--", name)
        rows.append([name, " ".join(sorted(owners)), old.split()[2] if old else "new", digest(ROOT/name)])
    return table(rows)


def recorded_runtime():
    """For repeat reviews in a shared checkout. Never regenerate the source receipt here."""
    with (OUT/"runtime.csv").open(newline="", encoding="utf8") as file:
        owners = {row["path"]: row for row in csv.DictReader(file)}
    for path, receipt in owners.items():
        check(digest(ROOT/path)==receipt["revision_sha256"], f"Changed since review: {path}")
    current = set(git("diff","--name-only",REV,"--",*RUNTIME).splitlines())
    current.update(git("ls-files","--others","--exclude-standard","--",*RUNTIME).splitlines())
    check(owners.keys() <= current, "Source changes differ from review")
    for path in sorted(current - owners.keys()):
        if path.endswith(".gd.uid") and (ROOT/path.removesuffix(".uid")).is_file():
            print("Unreviewed editor metadata:",path)
            continue
        if path.startswith(("scripts/world/","addons/","scenes/","shaders/","data/terrain/","assets/materials/")):
            raise ValueError(f"Environmental dependency changed: {path}")
        print("Outside the recorded scope:", path)
    print("Checking existing recorded files only. Full isolation requires a clean comparison.")


def surveys():
    rows = []
    differences = [["camera", "mean_absolute_RGB_error_0_to_255"]]
    for zone, reg in CATALOG.items():
        if zone == "bunker":
            continue
        a, b = [OUT/d/(zone+".json") for d in ("before", "after")]
        x, y = [json.loads(p.read_text(encoding="utf8")) for p in (a, b)]
        count = len(y["buildings"])
        if zone == "woodlands":
            extra = y["buildings"].pop("Backcountry/Creek Footbridge")
            check(not extra["sources"] and not extra["rooms"] and not y["searches"], "Bridge inventory")
        else:
            check(digest(a) == digest(b), f"{zone} deployment bytes changed")
        check(x == y, f"{zone} deployment changed")
        record = dict(map=zone, seed=y["seed"], buildings=count, starts=y["starts"],
                      exits=y["exits"], searches=y["searches"], loose=y["loose"],
                      before_sha256=digest(a), after_sha256=digest(b))
        if zone in FROZEN:
            folder = "scenes/maps/" + reg["folder"]
            record["unchanged_scene_tree"] = git("rev-parse", REV+":"+folder)
            frames = sorted(a.parent.glob(zone+"_*.jpg"))
            check(len(frames) >= 7, f"No protected frames for {zone}")
            for p in frames:
                with Image.open(p) as first, Image.open(b.parent/p.name) as second:
                    check(first.size == second.size == (1280, 720), f"Resolution changed at {p}")
                    error = sum(abs(i-j) for i,j in zip(first.tobytes(), second.tobytes())) / (1280*720*3)
                    differences.append([p.stem, round(error, 4)])
        rows.append(record)
    return json.dumps(rows, indent=2)+"\n", table(differences)


def pairs():
    totals = Counter()
    for old, new, count in [("original", "revised", 484), ("detail_before", "detail_after", 124),
                            ("old_stock", "stock", 271), ("old_cloud", "cloud", 96),
                            ("profile_before", "profile_after", 12), ("uhd_before","uhd_after",12)]:
        size = (3840,2160) if new=="uhd_after" else (1280,720)
        for zone in (["badlands"] if new=="cloud" else ["badlands", "woodlands"]):
            paths = [OUT/d/(zone+"_cameras.json") for d in (old,new)]
            a, b = [json.loads(f.read_text()) for f in paths]
            check(a == b and a, f"Different poses for {new}/{zone}")
            for key in a:
                for folder in (old,new):
                    with Image.open(OUT/folder/(key+".jpg")) as im:
                        check(im.size == size, f"{folder}/{key} resolution")
                        im.verify()
                totals[new] += 1
        check(totals[new]==count, f"Unexpected count {dict(totals)}")
    return dict(totals)


def timings():
    rows = []
    for stage in ("original","revised","profile_before","profile_after","uhd_before","uhd_after"):
        for zone in ("woodlands","badlands"):
            with (OUT/stage/(zone+"_timing.csv")).open(newline="") as file:
                for values in csv.DictReader(file):
                    if not rows:
                        rows.append(["batch", "map", *values.keys()])
                    check(int(values["samples"])==120, "Frame sample duration")
                    rows.append([stage,zone,values["camera"], *[round(float(v),3) for v in list(values.values())[1:]]])
        sample = [r[5] for r in rows if r[0]==stage]
        check(len(sample)==7, f"Missing timings for {stage}")
        print(stage,"median p95",statistics.median(sample))
    return table(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--record", action="store_true", help="Write reviewed receipts")
    parser.add_argument("--recorded-scope", action="store_true",
                        help="Recheck the existing recorded source list and report unrelated edits separately")
    args = parser.parse_args()
    reports = {}
    if args.recorded_scope:
        recorded_runtime()
    else:
        reports["runtime.csv"] = runtime()
    reports["deployment.json"], reports["frozen_views.csv"] = surveys()
    print("Camera pairs", pairs())
    reports["timing.csv"] = timings()
    for name, text in reports.items():
        path = OUT/name
        if args.record:
            path.write_text(text, encoding="utf8", newline="\n")
        check(path.read_text(encoding="utf8")==text, f"Stale receipt {name}")
    print("Verified regional files and surveys against", REV)


if __name__ == "__main__":
    main()
