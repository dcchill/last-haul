"""Unattended asset build, raid comparison and budget checks. Run from the project root."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "temp/peds"
MAPS = ("woodlands", "everglades", "whiteout", "terminal")
# Incremental limits per pilot, on top of the project's absolute frame target.
# Rendering time is in ms. Memory counters are in MiB.
LIMITS = {"low": {"cpu": .5, "gpu": 2., "draws": 12, "video_mb": 12, "texture_mb": 5},
          "high": {"cpu": .75, "gpu": 3., "draws": 24, "video_mb": 20, "texture_mb": 8}}


def execute(command, label, expect=None):
    log = OUT / (label + ".log")
    with log.open("w", encoding="utf8") as output:
        proc = subprocess.run(command, cwd=ROOT, stdout=output, stderr=subprocess.STDOUT, timeout=1800)
    text = log.read_text(encoding="utf8", errors="replace")
    if proc.returncode or re.search(r"^(?:SCRIPT |SHADER )?ERROR:|PEDS FAIL", text, re.M) or (expect and not re.search(expect, text)):
        raise RuntimeError(f"{label} failed. See {log}\n{text[-1500:]}")
    print(label, "OK")


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def report(folder, maps, *, verify_only=False):
    rows, flags = [], []
    for scene in maps:
        directory = folder / scene
        data = json.loads((directory / "timing.json").read_text())
        device = data.pop("device")
        bundle = folder / (scene + ".res")
        if bundle.exists() and sha(bundle) != device["bundle"]:
            raise ValueError(f"Stale capture for {scene}")
        for view in ("approach", "near", "interior") if scene == "woodlands" else ("approach", "near"):
            before = data["before_" + view]
            for tier, limits in LIMITS.items():
                name = tier + "_" + view
                after = data[name]
                if before["camera"] != after["camera"] or before["scale"] != after["scale"]:
                    raise ValueError(f"Unmatched comparison {scene}/{name}")
                for metrics in (before, after):
                    if not 0 < metrics["gpu"] < 10000 or metrics.get("gpu_samples", 150) < 145:
                        raise ValueError(f"Unreliable GPU timestamps for {scene}/{name}")
                for k in ("before_" + view, name):
                    if (directory / (k + ".jpg")).stat().st_size < 1024:
                        raise ValueError(f"Empty capture {scene}/{k}")
                delta = {k: round(after[k]-before[k], 3) for k in limits}
                if not all(map(math.isfinite, delta.values())):
                    raise ValueError("Invalid counters")
                # Relative allowance for the integrated GPU on expensive existing views.
                over = [k for k in limits if delta[k] > (max(limits[k], before[k]*.1) if k=="gpu" else limits[k])]
                if over:
                    flags.append([scene, name, over])
                rows.append({"map": scene, "view": view, "tier": tier, "delta": delta,
                             "baseline_ms": before["mean"], "frame_ms": after["mean"],
                             "over": over, "missed_60fps": after["missed"]})
                print(f"{scene:12} {name:16} {delta} {over}")
    result = {"limits": LIMITS, "gpu_relative": .1, "rows": rows, "flags": flags}
    path = folder / "regression.json"
    if verify_only:
        if json.loads(path.read_text()) != result:
            raise ValueError("Stale regression summary")
    else:
        path.write_text(json.dumps(result, indent=2)+"\n")
    return flags


def check_evidence():
    folder = ROOT / "Documentation/PEDS/captures"
    records = json.loads((folder / "equivalence.json").read_text())
    for zone in MAPS:
        record = records[zone]
        measured = json.loads((folder / zone / "timing.json").read_text())
        if record["captured"] != measured["device"]["bundle"]:
            raise ValueError(f"Mismatched capture receipt for {zone}")
        if zone not in ("everglades", "woodlands", "whiteout"):
            continue
        bundle = ROOT / "addons/peds/published" / (zone + ".res")
        manifest = json.loads(bundle.with_suffix(".res.json").read_text())
        if not record["render_equivalent"] or record["published"] != sha(bundle) or manifest["digest"] != sha(bundle):
            raise ValueError(f"Changed published asset for {zone}")
        for key, source in (("shader", "weather.gdshaderinc"), ("adapter", "standard.gdshader"),
                            ("relief", "library/relief.png"), ("normals", "library/relief_n.png"),
                            ("library", "library/details.res"), ("profiles", "profiles.gd"),
                            ("climate", "library/profiles.json")):
            if sha(bundle.parent.parent / source) != manifest["dependencies"][key]:
                raise ValueError(f"Changed {source} for {zone}")
    return report(folder, MAPS, verify_only=True)


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("action", choices=("assets", "build", "capture", "report", "audit", "all"))
    p.add_argument("--godot", default=str(next(ROOT.glob("Godot*_console.exe"), "godot")))
    p.add_argument("--blender", default="blender")
    p.add_argument("--maps", nargs="+", choices=MAPS, default=MAPS)
    p.add_argument("--strict", action="store_true", help="Fail on incremental budget overruns")
    options = p.parse_args()
    if options.action == "audit":
        flags = check_evidence()
        print("Retained capture and publication checks passed")
        return int(options.strict and bool(flags))
    OUT.mkdir(parents=True, exist_ok=True)
    game = [options.godot, "--path", str(ROOT)]
    headless = game + ["--headless"]
    paths = ["res://temp/peds/" + scene + ".res" for scene in options.maps]
    if options.action in ("assets", "all"):
        execute([sys.executable, "-B", "tools/asset_pipeline/peds.py"], "pbr")
        execute([options.blender, "-b", "--factory-startup", "--python-exit-code", "1",
                 "-P", "tools/peds/fracture.py"], "blender")
        execute(headless + ["--import"], "import")
        execute(headless + ["--script", "res://tools/peds/library.gd"], "library")
    if options.action in ("build", "all"):
        execute(headless + ["res://tools/peds/generate.tscn", "--", *options.maps], "generation", r"PEDS completed")
        execute(headless + ["res://tools/peds/verify.tscn", "--", *paths], "verify", r"checks 0 failures")
    if options.action in ("capture", "all"):
        gpu = game + ["--position", "-5000,-5000"]
        execute(gpu + ["--script", "res://tools/peds/shaders.gd"], "shaders", "variants 12 of 12")
        for scene, path in zip(options.maps, paths):
            execute(gpu + ["res://tools/peds/review.tscn", "--", scene, "res://temp/peds", path],
                    scene, "high_near")
    if options.action in ("report", "capture", "all"):
        flags = report(OUT, options.maps)
        if flags and options.strict:
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
