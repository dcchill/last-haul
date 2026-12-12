"""Spec -> Studio blueprint -> game export -> navmesh check and renders.

    python .claude/skills/last-haul-buildings/scripts/build.py <spec.json> [--no-renders] [--output NAME]

Godot is $GODOT, else the console executable in the repository root.
"""
import argparse
import json
import math
import os
import re
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
SCRIPTS = Path(__file__).resolve().parent
STUDIO = ROOT / "tools" / "building_studio"
BUILDS = STUDIO / "builds"


def records(parent, key, path):
    children = parent.get(key, [])
    if not isinstance(children, list):
        raise ValueError(f"{path}.{key} must be an array.")
    for index, child in enumerate(children):
        location = f"{path}.{key}[{index}]"
        if not isinstance(child, dict):
            raise ValueError(f"{location} must be an object.")
        yield child, location


def number(value):
    return type(value) in (int, float) and -math.inf < value < math.inf


def coordinates(value, size, path):
    if not isinstance(value, list) or len(value) != size or not all(map(number, value)):
        raise ValueError(f"{path} must contain {size} finite coordinates.")


def numeric_fields(entry, path, keys):
    for key in keys:
        if key in entry and not number(entry[key]):
            raise ValueError(f"{path}.{key} must be a finite number.")


def footprint(entry, path):
    if "polygon" not in entry:
        coordinates(entry.get("rect"), 4, path + ".rect")
        return
    polygon = entry["polygon"]
    if not isinstance(polygon, list) or len(polygon) < 3:
        raise ValueError(f"{path}.polygon must contain at least three points.")
    for index, point in enumerate(polygon):
        coordinates(point, 2, f"{path}.polygon[{index}]")


def validate_spec(document):
    """Check input shapes before GDScript's typed authoring code indexes them."""
    levels = list(records(document, "levels", "spec"))
    if not levels:
        raise ValueError("spec.levels must contain at least one level.")
    if not isinstance(document.get("materials", {}), dict):
        raise ValueError("spec.materials must be an object of material keys.")
    for level, path in levels:
        numeric_fields(level, path, ("height", "elevation", "wall_thickness"))
        for room, room_path in records(level, "rooms", path):
            footprint(room, room_path)
        partitions = level.get("partitions", [])
        if not isinstance(partitions, list):
            raise ValueError(f"{path}.partitions must be an array.")
        for index, segment in enumerate(partitions):
            segment_path = f"{path}.partitions[{index}]"
            if not isinstance(segment, list) or len(segment) != 2:
                raise ValueError(f"{segment_path} must contain two points.")
            for point in segment:
                coordinates(point, 2, segment_path)
        for key in ("doors", "windows", "gaps"):
            for opening, opening_path in records(level, key, path):
                coordinates(opening.get("at"), 2, opening_path + ".at")
                numeric_fields(opening, opening_path, ("width", "height", "sill"))
    for key in ("roofs", "foundations", "structures", "circulation"):
        for entry, path in records(document, key, "spec"):
            for index in (("from", "to") if key == "circulation" else ("level",)):
                if index == "level" and index not in entry:
                    continue
                value = entry.get(index)
                if not number(value) or not 0 <= value < len(levels) or int(value) != value:
                    raise ValueError(f"{path}.{index} must be a level index from 0 to {len(levels) - 1}.")
            if "kind" in entry or key == "structures":
                if not isinstance(entry.get("kind"), str):
                    raise ValueError(f"{path}.kind must be a string.")
            if key in ("structures", "circulation"):
                coordinates(entry.get("at"), 2, path + ".at")
                numeric_fields(entry, path, ("y", "yaw", "pitch", "roll"))
            elif "rect" in entry or "polygon" in entry:
                footprint(entry, path)


def godot():
    found = os.environ.get("GODOT") or next(
        (str(p) for p in ROOT.glob("Godot_v*_console.exe") if p.is_file()), None)
    if not found:
        raise ValueError("Set GODOT to the Godot 4.7.2 console executable.")
    return found


def run(stage, marker, args, timeout=600, allow_failed_check=False):
    command = [godot()]
    if stage not in ("check", "site"):
        command += ["--quit-after", "12000"]
    try:
        process = subprocess.run([*command, *args], capture_output=True, text=True,
                                 encoding="utf-8", errors="replace", timeout=timeout)
    except subprocess.TimeoutExpired as exc:
        raise ValueError(f"{stage} timed out after {timeout} seconds.") from exc
    output = process.stdout + process.stderr
    result = None
    for line in output.splitlines():
        if line.startswith(marker + " "):
            try:
                result = json.loads(line[len(marker) + 1:])
            except json.JSONDecodeError as exc:
                raise ValueError(f"{stage} returned an invalid {marker} result.") from exc
    # Godot can log a script error and still exit 0, so look for it too.
    broken = [line for line in output.splitlines() if any(token in line for token in
              ("ERROR:", "Parse Error", "Unicode parsing error", "instances were leaked"))]
    if not isinstance(result, dict) or broken:
        print(output[-6000:])
        raise ValueError(f"{stage} failed (exit {process.returncode}).")
    print(f"== {stage}")
    print(json.dumps(result, indent=1))
    if allow_failed_check and process.returncode == 1 and result.get("ok") is False:
        return result
    if process.returncode or result.get("ok") is not True:
        raise ValueError(f"{stage} failed (exit {process.returncode}).")
    return result


def check_site(args, pending, window, report, validation):
    integration = "res://tools/building_studio/integration/last_haul/"
    survey = run("survey", "BUILDING_SITE", ["--headless", "--path", str(ROOT),
        integration + "survey_site.tscn", "--", pending.as_posix(),
        "res://scenes/maps/everglades/everglades.tscn", args.site], allow_failed_check=True)
    report["site_survey"] = survey
    validation.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    issues = survey.get("issues", [])
    if not survey["ok"] and not (issues and all(
            issue.get("code") == "excavation_required" and issue.get("samples_without_terrain") == 0
            for issue in issues)):
        raise ValueError(f"Site survey failed. See {validation}.")
    flags = [*window, "--path", str(ROOT), integration + "site_trial.tscn", "--",
             f"--package={pending.as_posix()}", f"--site={args.site}", "--prepare-site"]
    if args.connect:
        flags.append(f"--connect={args.connect}")
    if not args.no_renders:
        flags.append(f"--artifacts={(pending / 'site').as_posix()}")
    trial = run("site", "BUILDING_SITE_TRIAL", flags, allow_failed_check=True)
    trial["shots"] = [Path(path).relative_to(pending).as_posix() for path in trial.get("shots", [])]
    report["site_trial"] = trial
    validation.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    if not trial["ok"]:
        raise ValueError(f"Site trial failed. See {validation}.")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    inputs = parser.add_mutually_exclusive_group(required=True)
    inputs.add_argument("spec", type=Path, nargs="?")
    inputs.add_argument("--blueprint", type=Path, help="Build a saved Studio blueprint directly")
    parser.add_argument("--no-renders", action="store_true")
    parser.add_argument("--site", metavar="X,Y,Z,YAW", help="survey and test a prepared Everglades site before publishing")
    parser.add_argument("--connect", metavar="DOOR_ID", help="test a straight walk to the facing trail at --site")
    parser.add_argument("--output", metavar="NAME", help="new package name under Building Studio's builds directory")
    args = parser.parse_args()
    if args.connect and not args.site:
        raise ValueError("--connect requires --site.")
    spec = (args.spec or args.blueprint).resolve()
    document = json.loads(spec.read_text(encoding="utf-8-sig"))
    ident = document.get("id") if isinstance(document, dict) else None
    if not isinstance(ident, str) or not re.fullmatch(r"[a-z][a-z0-9_.-]*", ident):
        raise ValueError("Spec needs an 'id' starting with a lowercase letter and containing only lowercase letters, digits, _, . or -.")
    if args.spec:
        validate_spec(document)
    name = args.output if args.output is not None else f"{ident}_{time.time_ns() // 1000}"
    reserved = os.path.isreserved(name) if hasattr(os.path, "isreserved") else Path(name).is_reserved()
    if not re.fullmatch(r"[a-z][a-z0-9_.-]*", name) or name.endswith(".") or reserved:
        raise ValueError("Output must be a valid Windows package name starting with a lowercase letter.")
    output = BUILDS / name
    if os.path.lexists(output):
        raise ValueError(f"Package already exists: {output}")
    with tempfile.TemporaryDirectory() as temp:
        blueprint = Path(temp) / "blueprint.json"
        spec_snapshot = Path(temp) / "spec.json"
        spec_snapshot.write_text(json.dumps(document, allow_nan=False), encoding="utf-8")
        if args.spec:
            run("author", "BUILDING_AUTHOR", ["--headless", "--path", str(STUDIO), "--script",
                (SCRIPTS / "author.gd").as_posix(), "--", spec_snapshot.as_posix(), blueprint.as_posix()])
        else:
            blueprint = spec_snapshot
        staging = BUILDS / ".staging"
        staging.mkdir(parents=True, exist_ok=True)
        attempt = Path(tempfile.mkdtemp(prefix=f"{name}_", dir=staging))
        pending = attempt / "package"
        try:
            run("export", "BUILDING_EXPORT", ["--headless", "--path", str(ROOT), "--script",
                "res://tools/building_studio/integration/last_haul/export_building.gd", "--",
                blueprint.as_posix(), pending.as_posix()])
            window = ["--headless"] if args.no_renders else ["--position", "-4000,-4000"]
            checked = run("check", "BUILDING_CHECK", [*window, "--path", str(ROOT),
                "res://.claude/skills/last-haul-buildings/scripts/check.tscn", "--",
                "--review", f"--package={pending.as_posix()}"], allow_failed_check=True)
            validation = pending / "validation.json"
            report = json.loads(validation.read_text(encoding="utf-8"))
            report["gameplay"] = "isolated_checks_passed" if checked["ok"] else "isolated_checks_failed"
            report["isolated_check"] = checked
            validation.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
            if not checked["ok"]:
                raise ValueError(f"Isolated checks failed. See {validation}.")
            if args.site:
                check_site(args, pending, window, report, validation)
            # On the supported Windows filesystem, rename fails if the destination exists.
            pending.rename(output)
        except (OSError, ValueError) as exc:
            raise ValueError(f"{exc}\nBuild staging: {attempt}") from exc
        attempt.rmdir()
    print(f"Package: {output}")
    print("BUILDING_RESULT " + json.dumps({"ok": True, "package": str(output)}))


if __name__ == "__main__":
    sys.stdout.reconfigure(errors="backslashreplace")
    sys.stderr.reconfigure(errors="backslashreplace")
    try:
        main()
    except (OSError, ValueError) as exc:
        print(f"Building failed: {exc}", file=sys.stderr)
        print("BUILDING_RESULT " + json.dumps({"ok": False, "error": str(exc)}))
        sys.exit(1)
