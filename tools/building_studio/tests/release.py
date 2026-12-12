"""Run from any directory with Python 3 and GODOT set to the console executable."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import sys

STUDIO = Path(__file__).resolve().parents[1]
ROOT = STUDIO.parents[1]
SCRIPTS = ROOT / ".claude/skills/last-haul-buildings/scripts"
SUITES = {"run_tests": "RESULT", "test_geometry": "GEOMETRY_RESULT",
          "test_circulation": "CIRCULATION_RESULT", "test_foundations": "FOUNDATION_RESULT",
          "test_roofs": "ROOF_RESULT", "test_structures": "STRUCTURE_RESULT",
          "test_review": "REVIEW_RESULT"}
SITES = {"bait_shop": ("12,0.08,112,90", "door_4"), "ranger_house": ("32,0.08,104,180", "door_1")}


def check(name, command, marker=None):
    print(f"Running {name}", flush=True)
    proc = subprocess.run(command, cwd=ROOT, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          encoding="utf-8", errors="replace", timeout=1800 if marker == "BUILDING_RESULT" else 180)
    log = proc.stdout
    if proc.returncode or any(token in log for token in
                              ("ERROR:", "Parse Error", "Unicode parsing error", "instances were leaked")):
        raise RuntimeError(log[-4000:])
    if marker:
        lines = [line[len(marker)+1:] for line in log.splitlines() if line.startswith(marker+" ")]
        if len(lines) != 1:
            raise RuntimeError(f"Expected one {marker} record.\n{log[-1500:]}")
        result = json.loads(lines[0])
        if marker == "BUILDING_RESULT":
            if result.get("ok") is not True or not result.get("package"):
                raise RuntimeError(str(result))
            check(name+" walkthrough", [os.environ["GODOT"], "--headless",
                  "res://.claude/skills/last-haul-buildings/scripts/check.tscn", "--",
                  "--walkthrough", "--package="+Path(result["package"]).as_posix()], "BUILDING_CHECK")
        elif marker == "BUILDING_CHECK":
            if result.get("ok") is not True or result.get("failures") != []:
                raise RuntimeError(str(result))
        elif result.get("failures") != [] or (marker not in ("REVIEW_RESULT", "FURNISHINGS_RESULT")
                                              and result.get("checks", 0) <= 0):
            raise RuntimeError(str(result))
        print(lines[0], flush=True)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--sites", action="store_true", help="Include prepared Everglades trials")
    parser.add_argument("--renders", action="store_true", help="Capture game views for visual review")
    parser.add_argument("--acceptance", action="store_true", help="Also build the eight architectural candidates")
    args = parser.parse_args()
    godot = os.environ.get("GODOT") or next((str(f) for f in ROOT.glob("Godot_v*_console.exe")), None)
    if not godot:
        parser.error("Set GODOT to the Godot 4.7.2 console executable.")
    os.environ.update(GODOT=godot, LAST_HAUL_ROOT=str(ROOT))
    commands = [(suite, [godot, "--headless", "--path", STUDIO, "--script", f"res://tests/{suite}.gd",
                         "--", f"--game-root={ROOT}"], marker) for suite, marker in SUITES.items()]
    commands += [("furnishings", [godot, "--headless", "--script",
                  "res://tools/building_studio/integration/last_haul/test_furnishings.gd"], "FURNISHINGS_RESULT"),
                 ("generator", [sys.executable, "-B", SCRIPTS/"test_build.py"], None)]
    for spec, (position, door) in SITES.items():
        flags = [] if args.renders else ["--no-renders"]
        if args.sites:
            flags.extend(["--site="+position, "--connect", door])
        commands.append((spec, [sys.executable, "-B", SCRIPTS/"build.py",
                         STUDIO/"library/specs"/(spec+".json"), *flags], "BUILDING_RESULT"))
    if args.acceptance:
        fixtures = sorted((STUDIO/"library/acceptance").glob("*.json"))
        if len(fixtures) != 8:
            parser.error("Expected all eight acceptance specs")
        for path in fixtures:
            flags = [] if args.renders else ["--no-renders"]
            commands.append((path.stem, [sys.executable, "-B", SCRIPTS/"build.py", path, *flags], "BUILDING_RESULT"))
    failures = []
    for name, command, marker in commands:
        try:
            check(name, command, marker)
        except (OSError, RuntimeError, ValueError, subprocess.TimeoutExpired) as exc:
            failures.append(name)
            print(f"{name} failed: {exc}", flush=True)
    print("RELEASE_RESULT", json.dumps({"failures": failures, "stages": len(commands)}))
    return int(bool(failures))


if __name__ == "__main__":
    sys.exit(main())
