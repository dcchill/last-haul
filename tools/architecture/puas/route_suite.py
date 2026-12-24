"""Run the downtown entrances against the installed stage and baked geometry.

Each Linux engine process has a private user directory. Reports go under
.godot. A revision of the stage during a sweep invalidates the sweep.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import re
import secrets
import shlex
import shutil
import subprocess
import tempfile

from .lifecycle import OPTIONAL_EXTENSIONS
from .plan import ROOT

STAGE = ROOT / "data/puas/richmond/stage.json"
LOTS = ROOT / "assets/puas/downtown"
ROUTES = LOTS / "baked/routes.res"
SCENE = "res://scenes/puas/downtown.tscn"


def engine(data):
    env = {"XDG_DATA_HOME": str(data), "XDG_CONFIG_HOME": str(data / "config")}
    godot = shlex.split(os.environ.get("GODOT") or shutil.which("godot") or "flatpak run org.godotengine.Godot")
    if Path(godot[0]).name == "flatpak" and godot[1:2] == ["run"]:
        godot.insert(2, "--command=env")
        godot += [f"{k}={v}" for k, v in env.items()] + ["/app/bin/godot"]
    return godot, os.environ | env


def build_skyline(output, installed):
    """Use only the local Godot imports and a private user directory."""
    with tempfile.TemporaryDirectory(dir=output) as scratch:
        godot, env = engine(Path(scratch))
        result = subprocess.run(
            godot + ["--path", str(ROOT), "--headless", "--script", "res://tools/architecture/puas/skyline.gd"],
            cwd=ROOT, env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=600)
    pre, header, body = result.stdout.partition("Godot Engine")
    (output / "skyline.txt").write_text(header + body, encoding="utf-8")
    lines = [s for s in pre.splitlines() if not any(path in s for path in OPTIONAL_EXTENSIONS)]
    if (result.returncode or not header or any(s.startswith(("ERROR:", "WARNING:", "SCRIPT ERROR:"))
                                               for s in lines + body.splitlines())):
        raise RuntimeError(f"Skyline generation failed\n{result.stdout}")
    receipt, = [s for s in body.splitlines() if s.startswith("CITY skyline ")]
    counts = json.loads(receipt.removeprefix("CITY skyline "))
    if counts["properties"] != len(installed) or not 0 < counts["far_bytes"] < counts["source_bytes"]:
        raise RuntimeError("Unexpected distant geometry budget or deployment")
    print(receipt, flush=True)
    cache = ROOT / ".godot/puas-skyline"
    return [cache / "index.json", *(cache / (key+".scn") for key in installed)]


def run(key, plan, output, tier, installed, direction=None, profile=False, cycle=False, span=False, skyline=False):
    count = len(installed)
    sealed = plan["access"] == "inaccessible"
    returning = direction == "reentry"
    weather = direction == "conditions"
    mission = direction in ("mission", "reentry")
    name = ("coil_" + direction) if mission else ("main_" + direction if direction else key)
    insertion = "main_1801" if mission else key
    args = ["city-test", "city-start=" + insertion, tier]
    if key == "n18_102":
        args.append("city-patrol")
    if span:
        if sealed:
            raise ValueError("A span walk requires an accessible ground floor")
        args.extend(["city-stream", "city-program", "city-span"])
    elif cycle:
        args.extend(["city-stream", "city-profile", "city-cycle"])
        if skyline:
            args.append("city-lod")
    elif weather:
        args.extend(["city-conditions", "city-rain", "city-stream", "city-contact"])
    elif mission:
        args.append("city-mission")
        if returning:
            args.append("city-reentry")
    elif direction:
        args.append("city-traverse=" + direction)
    elif key == "main_1801":
        if {"main_1785", "main_1799"}.issubset(installed):
            args.append("city-street")
        else:
            print("Juniper or Bell absent, testing Deane without the companion street circuit", flush=True)
        if profile:
            args.append("city-profile")
    with tempfile.TemporaryDirectory(dir=output) as scratch:
        data = Path(scratch)
        folder = data / "godot/app_userdata/Last Haul"
        folder.mkdir(parents=True)
        original = folder / "last_haul_profile.json"
        token = secrets.token_hex(16)
        original.write_text(token, encoding="ascii")
        before = original.stat()
        godot, env = engine(data)
        command = godot + ["--path", str(ROOT), "--headless", "--fixed-fps", "60",
                           "--quit-after", "66000" if direction or skyline else "17000", SCENE, "--", *args]
        result = subprocess.run(command, cwd=ROOT, env=env, stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True, timeout=360)
        pre, header, body = result.stdout.partition("Godot Engine")
        (output / (name + ".txt")).write_text(header + body, encoding="utf-8")
        lines = [s for s in pre.splitlines() if not any(path in s for path in OPTIONAL_EXTENSIONS)]
        errors = [s for s in lines + body.splitlines() if s.startswith(("ERROR:", "WARNING:", "SCRIPT ERROR:"))]
        expected = ["ERROR: Downtown review rejected. Unknown insertion " + key] if sealed else []
        if not header or result.returncode != int(sealed) or errors != expected:
            raise RuntimeError(f"{key} exited {result.returncode}\n{result.stdout}")
        if (original.read_text(encoding="ascii") != token or original.stat().st_ino != before.st_ino
                or original.stat().st_mtime_ns != before.st_mtime_ns):
            raise RuntimeError(f"{key} modified its pre-existing profile")
        if any(p != original and p.name.startswith(("puas_", original.name)) for p in folder.iterdir()):
            raise RuntimeError(f"{key} left a profile or lock")
        ready = [json.loads(s[11:]) for s in body.splitlines() if s.startswith("CITY READY ")]
        passed = [json.loads(s[15:]) for s in body.splitlines() if s.startswith("CITY WALK PASS ")]
        if sealed:
            if ready or passed:
                raise RuntimeError(f"{key} admitted a player")
            print(key, "sealed insertion rejected", flush=True)
            return
        visits = 2 if returning else 1
        if len(ready) != visits or len(passed) != visits:
            raise RuntimeError(f"{key} incomplete route")
        doors = sum(o["state"] in ("operable", "conditional") for o in plan["openings"])
        if any(r["buildings"] != count or r["id"] != insertion for r in ready) or any(s["id"] != key for s in passed):
            raise RuntimeError(f"{name} tested the wrong stage or insertion")
        if mission and any(body.count(marker) < visits for marker in (
                "CITY departure after deletion locked, after second copy available",
                "CITY encounter at ", "signal=calling", " m result=done",
                "CITY assignment puas_downtown/coil_plans Recovered Plans copied   2/2")):
            raise RuntimeError("Missing evidence for the Deane Market departure")
        if returning and any(marker not in body for marker in (
                "CITY reentry first teardown clean",
                "CITY reentry second teardown clean",
                "CITY reentry ticket renewed, replay refused, gear retained, pass recovered, plans=2, gate locked, radio locked",
                "CITY reentry extractions=2 admissions=2 visits=1")):
            raise RuntimeError("Missing evidence for the second admission")
        if span and f"CITY span {key} " not in body:
            raise RuntimeError(f"{key} did not measure both axes")
        if cycle and f"CITY cycle {key} " not in body:
            raise RuntimeError(f"{key} did not stream out and back")
        if skyline:
            marker = "CITY skyline cycle "
            report, = [json.loads(s.removeprefix(marker)) for s in body.splitlines() if s.startswith(marker)]
            first, far, last = report["initial"], report["far"], report["returned"]
            if (not report["groups"] or not first["active"] > far["active"]
                    or last["active"] < first["active"] or last["urgent"] != first["urgent"]):
                raise RuntimeError(f"{key} incomplete exterior detail cycle")
        if "city-profile" in args and key == "main_1801" and body.count("CITY cost ") != 3:
            raise RuntimeError("Missing door timings")
        for i, stats in enumerate(passed, 1):
            if weather:
                level = ("puas-off","puas-low","puas-detail").index(tier)
                coating = [s for s in body.splitlines() if s.startswith("CITY coating ")]
                if (stats["door_transitions"] != 2*doors or stats["voices"] != 2*doors
                        or stats["metres"] < 50 or stats["storage_views"]
                        or body.count("CITY weather ") != 6 or body.count("CITY hearing ") != 3
                        or f'CITY cover rooms={ready[0]["rooms"]} ' not in body):
                    raise RuntimeError("Missing wet-weather or hearing evidence")
                if (len(coating) != 1 or f"tier={level} active={count if level else 0} " not in coating[0]
                        or not coating[0].endswith(f"marked={int(bool(level))}")):
                    raise RuntimeError("Missing wall impact evidence")
            elif direction and not mission:
                if (f"CITY traverse {direction} " not in body or stats["storage_views"]
                        or stats["door_transitions"] or stats["metres"] < (900 if direction == "west" else 250)):
                    raise RuntimeError(f"Incomplete East Main walk to the {direction} cordon")
            elif (stats["storage_views"] != 2*len(plan["searches"]) + int(cycle)
                  or stats["door_transitions"] < 2*doors + 2*int(cycle) or stats["metres"] <= 0):
                raise RuntimeError(f"{key} route coverage disagrees with the plan")
            trial = f"{name}_{i}" if returning else name
            print(trial, stats["checks"], "checks", stats["metres"], "m", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--jobs", type=int, default=1)
    parser.add_argument("--traverse", action="store_true", help="Also walk East Main to both cordons")
    parser.add_argument("--mission", action="store_true", help="Also play the market to Franklin assignment and extract at the radio")
    parser.add_argument("--cycle", action="store_true", help="Stream Deane and Franklin out and back, then reopen searched drawers")
    parser.add_argument("--skyline", action="store_true", help="Build the local distant mesh cache and extend --cycle")
    parser.add_argument("--reentry", action="store_true", help="Repeat the exercise with one reloaded disposable profile")
    parser.add_argument("--span", action="store_true", help="Walk both axes and inspect sealed service doors from inside")
    parser.add_argument("--conditions", action="store_true", help="Visit Deane Market in cold rain and check hearing")
    parser.add_argument("--profile", action="store_true", help="Time path and interaction queries at Deane Market")
    parser.add_argument("--tier", choices=["puas-off","puas-low","puas-detail"], default="puas-detail")
    parser.add_argument("ids", nargs="*")
    args = parser.parse_args()
    if args.skyline:
        args.cycle = True
    if args.conditions and (args.reentry or args.traverse or args.cycle or args.mission or args.profile or args.ids):
        parser.error("Use --conditions on its own with an optional tier")
    if args.reentry and (args.mission or args.traverse or args.cycle or args.profile or args.ids):
        parser.error("Use --reentry for a dedicated pair of Deane Market extractions")
    if args.span and (args.reentry or args.traverse or args.cycle or args.mission or args.profile or not args.ids):
        parser.error("Use --span with explicit building IDs on their own")
    installed = json.loads(STAGE.read_text())["properties"]
    cycle_sites = [key for key in ("main_1801", "main_1787") if key in installed]
    keys = ["main_1801"] if args.conditions else args.ids or (cycle_sites if args.cycle else installed)
    if args.cycle and (args.mission or args.traverse or set(keys) - {"main_1801", "main_1787"}):
        parser.error("Use --cycle for the Deane and Franklin property walks only")
    if (not keys or len(set(keys)) != len(keys)
            or any(not re.fullmatch(r"[a-zA-Z0-9_-]+", k) or k not in installed for k in keys)):
        parser.error("Choose distinct registered property IDs")
    if args.jobs < 1 or (args.traverse and "main_1801" not in installed):
        parser.error("Use positive concurrency and include Deane Market in the stage for --traverse")
    if args.profile and "main_1801" not in keys:
        parser.error("Include main_1801 to profile the office door")
    if (args.mission or args.reentry) and not {"main_1801", "main_1785", "main_1787"}.issubset(installed):
        parser.error("The mission requires Deane Market, Juniper Lunch and Franklin Coil")
    files = [STAGE, ROUTES, LOTS.parent/"streets.scn"]
    if args.cycle or args.span or args.conditions:
        files += list((ROUTES.parent/"supports").glob("*.scn"))
    files += [LOTS/(k+suffix) for k in installed for suffix in (".json", ".assembly.json", ".glb")]
    runs = [("main_1787", "reentry")] if args.reentry else [(key, None) for key in keys]
    if args.conditions:
        runs = [("main_1801", "conditions")]
    if args.traverse:
        runs.extend([("main_1801", "west"), ("main_1801", "east")])
    if args.mission:
        runs.append(("main_1787", "mission"))
    before = [p.stat().st_mtime_ns for p in files]
    output = Path(tempfile.mkdtemp(prefix="city-routes-", dir=ROOT/".godot"))
    print(output, flush=True)
    if args.skyline:
        cache = build_skyline(output, installed)
        files.extend(cache)
        before.extend(p.stat().st_mtime_ns for p in cache)
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        futures = [pool.submit(run, key, json.loads((LOTS/(key+".json")).read_text()),
                               output, args.tier, installed, direction, args.profile, args.cycle, args.span,
                               args.skyline)
                   for key, direction in runs]
        for future in futures:
            future.result()
    if before != [p.stat().st_mtime_ns for p in files]:
        raise RuntimeError("Stage changed during the walk. Repeat on the finished bake.")
    print("CITY SUITE PASS", len(runs), args.tier)


if __name__ == "__main__":
    main()
