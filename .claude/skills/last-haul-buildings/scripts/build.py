"""Spec -> Studio blueprint -> game export -> navmesh check and renders.

    python .claude/skills/last-haul-buildings/scripts/build.py <spec.json> [--no-renders]

Godot is $GODOT, else the console executable in the repository root.
"""
import json
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
SCRIPTS = Path(__file__).resolve().parent
STUDIO = ROOT / "tools" / "building_studio"


def godot():
    found = os.environ.get("GODOT") or next(
        (str(p) for p in ROOT.glob("Godot_v*_console.exe") if p.is_file()), None)
    if not found:
        sys.exit("Set GODOT to the Godot 4.7.2 console executable.")
    return found


def run(stage, marker, args, timeout=600):
    # A script error leaves Godot running; the frame limit makes sure it always exits.
    process = subprocess.run([godot(), "--quit-after", "2000", *args], capture_output=True, text=True,
                             encoding="utf-8", errors="replace", timeout=timeout)
    output = process.stdout + process.stderr
    result = None
    for line in output.splitlines():
        if line.startswith(marker + " "):
            result = json.loads(line[len(marker) + 1:])
    # Godot can log a script error and still exit 0, so look for it too.
    broken = [line for line in output.splitlines() if "SCRIPT ERROR" in line or "Parse Error" in line]
    if result is None or broken:
        print(output[-6000:])
        sys.exit(f"{stage} failed (exit {process.returncode}).")
    print(f"== {stage}")
    print(json.dumps(result, indent=1))
    if not result["ok"]:
        sys.exit(f"{stage} failed.")
    return result


def main():
    args = [a for a in sys.argv[1:] if a != "--no-renders"]
    if len(args) != 1:
        sys.exit(__doc__)
    spec = Path(args[0]).resolve()
    ident = json.loads(spec.read_text(encoding="utf-8"))["id"]
    with tempfile.TemporaryDirectory() as temp:
        blueprint = Path(temp) / "blueprint.json"
        run("author", "BUILDING_AUTHOR", ["--headless", "--path", str(STUDIO), "--script",
            (SCRIPTS / "author.gd").as_posix(), "--", spec.as_posix(), blueprint.as_posix()])
        output = STUDIO / "builds" / f"{ident}_{time.time_ns() // 1000}"
        run("export", "BUILDING_EXPORT", ["--headless", "--path", str(ROOT), "--script", "res://tools/building_studio/integration/last_haul/export_building.gd",
            "--", blueprint.as_posix(), output.as_posix()])
    window = ["--headless"] if "--no-renders" in sys.argv else ["--position", "-4000,-4000"]
    run("check", "BUILDING_CHECK", [*window, "--path", str(ROOT),
        "res://.claude/skills/last-haul-buildings/scripts/check.tscn", "--",
        f"--package={output.as_posix()}"])
    print(f"Package: {output}")


if __name__ == "__main__":
    main()
