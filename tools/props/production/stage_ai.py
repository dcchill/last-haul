"""Checkpoint the installed ComfyUI/TRELLIS pipeline's reference and blockout work."""
import argparse
import hashlib
from pathlib import Path
import subprocess
import sys

from production import HERE, ROOT, project_path, read, write

EVIDENCE = HERE / "ai_evidence.json"
LIMIT = read(HERE / "art_profile.json")["acceptance"]["max_regeneration_attempts"]


def digest(file):
    with file.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def newest_first(files):
    return sorted(files, key=lambda file: file.stat().st_mtime_ns, reverse=True)


def capture_existing(workspace, name, state):
    """Find complete outputs even if the prior invocation stopped after a subprocess."""
    assets = workspace / "Assets"
    refs = assets / "References" / name
    selections = read(refs / "selection.json", {})
    concept_reports = sorted(refs.glob("concepts_*/*.json"))
    graphs = []
    for path in concept_reports:
        info = read(path)
        graph = info["graph"]
        image = path.with_suffix(".png")
        if image.is_file():
            graphs.append({
                "image": image.relative_to(workspace).as_posix(),
                "seed": graph["5"]["inputs"]["seed"],
                "prompt": graph["2"]["inputs"]["text"],
                "checkpoint": graph["1"]["inputs"]["ckpt_name"],
                "prompt_id": info["prompt_id"],
                "conditioning": graph["4"]["inputs"].get("image"),
            })
    state["concepts"] = graphs
    if not selections:
        return None, None
    chosen = refs / selections["file"]
    if not chosen.is_file() or digest(chosen) != selections["sha256"]:
        raise ValueError("Selected image is missing or its bytes changed. Select the correct reference again.")
    state["selection"] = {key: selections[key] for key in ("sha256", "reviewer", "note")}
    state["selection"]["file"] = chosen.relative_to(workspace).as_posix()
    runs = list((assets / "Generated" / name).glob("trellis_*/generation.json"))
    state["generation_attempts"] = max(len(runs), state.get("attempts", {}).get("mesh", 0))
    for path in newest_first(runs):
        info = read(path)
        source = path.with_name("source.glb")
        if source.is_file() and info["reference"]["sha256"] == selections["sha256"]:
            state["source"] = {
                "file": source.relative_to(workspace).as_posix(),
                "sha256": digest(source),
                "tool": "TRELLIS.2 through the installed native ComfyUI graph",
                "graph": path.with_name("graph.json").relative_to(workspace).as_posix(),
                "triangles_target": info["source_triangle_target"],
                "texture_px": info["source_texture_px"],
            }
            for settings in newest_first((assets / "Processing" / name).glob("candidate_*/settings.json")):
                report_file = settings.with_name("report.json")
                if not report_file.is_file() or read(settings)["source_sha256"] != state["source"]["sha256"]:
                    continue
                report = read(report_file)
                if any(not (settings.parent / file).is_file() for file in report["exports"]):
                    continue
                state["blender"] = {
                    "report": report_file.relative_to(workspace).as_posix(),
                    "source_file": report_file.with_name(name + ".blend").relative_to(workspace).as_posix(),
                    "triangles": report["triangles_lod0"], "texture_maps": report["textures"],
                    "errors": report["errors"], "warnings": report["warnings"],
                }
                engine_file = settings.with_name("godot_report.json")
                engine = read(engine_file, {})
                hashes = engine.get("files_sha256", {})
                if hashes.keys() == set(report["exports"]) and all(
                    digest(settings.parent / file) == checksum for file, checksum in hashes.items()
                ):
                    state["godot"] = {"report": engine_file.relative_to(workspace).as_posix(),
                                      "engine": engine["engine"], "errors": engine["errors"]}
                return source, report_file
            return source, None
    return None, None


def run(args):
    workspace = args.workspace.resolve()
    pipeline = workspace / "pipeline.py"
    spec = read(HERE / "pilot.json")[args.id]
    concept = spec["concept"]
    name = concept["name"]
    all_state = read(EVIDENCE, {})
    state = all_state.setdefault(args.id, {"attempts": {}, "failures": []})
    state["usage"] = "reference and blockout only"
    state.setdefault("attempts", {})
    state.setdefault("failures", [])
    log_path = ROOT / ".godot/prop-production/ai" / (args.id + ".log")
    log_path.parent.mkdir(parents=True, exist_ok=True)

    def call(stage, *arguments):
        attempts = state["attempts"].get(stage, 0)
        if attempts >= LIMIT:
            state["stage"] = "quarantined"
            write(EVIDENCE, all_state)
            raise RuntimeError(f"{args.id} reached {LIMIT} attempts for {stage}: {project_path(log_path)}")
        state["attempts"][stage] = attempts + 1
        state["stage"] = stage
        write(EVIDENCE, all_state)
        with log_path.open("ab") as log:
            result = subprocess.run([sys.executable, str(pipeline), "--url", args.url, *map(str, arguments)],
                                    cwd=workspace, stdout=log, stderr=subprocess.STDOUT, check=False)
        if result.returncode != 0:
            state["failures"].append({"stage": stage, "attempt": attempts + 1,
                                      "exit_code": result.returncode, "log": project_path(log_path)})
            state["stage"] = "quarantined" if attempts + 1 == LIMIT else "retry_pending"
            write(EVIDENCE, all_state)
            raise RuntimeError(f"{stage} exited with {result.returncode}: {project_path(log_path)}")

    if not pipeline.is_file():
        raise FileNotFoundError(pipeline)
    refs = workspace / "Assets/References" / name
    if not (refs / "brief.json").exists():
        call("brief", "init", name, concept["category"], concept["brief"],
             "--size", *concept["size_m"], "--seed", concept["seed"])
    for key in ("godot", "blender", "source", "selection"):
        state.pop(key, None)
    source, processed = capture_existing(workspace, name, state)
    if args.image:
        call("select", "select", name, args.image.resolve(), "--reviewer", args.reviewer, "--note", args.note)
        state.pop("choose_new_concept", None)
        state.pop("source", None)
        state.pop("blender", None)
        state.pop("godot", None)
        source, processed = capture_existing(workspace, name, state)
    if args.new_concepts or not state["concepts"] and "selection" not in state:
        offset = len(state["concepts"])
        call("concept", "concepts", name, "--count", 2, "--offset", offset,
             "--reference", ROOT / concept["reference"], "--direction", concept["direction"])
        capture_existing(workspace, name, state)
        state["choose_new_concept"] = True
    if "selection" not in state or state.get("choose_new_concept"):
        state["stage"] = "awaiting_concept_selection"
    else:
        if source is None:
            if state.get("generation_attempts", 0) >= LIMIT:
                state["stage"] = "quarantined"
                write(EVIDENCE, all_state)
                raise RuntimeError(f"{args.id} reached {LIMIT} mesh generation attempts")
            state["attempts"]["mesh"] = state.get("generation_attempts", 0)
            call("mesh", "generate", name, "--source-detail", "draft")
            source, processed = capture_existing(workspace, name, state)
        if source is None:
            raise RuntimeError("Generation finished without a readable source checkpoint.")
        if not processed:
            call("process", "process", name, source)
            _, processed = capture_existing(workspace, name, state)
        if not processed:
            raise RuntimeError("Processing finished without a complete candidate.")
        if args.godot and "godot" not in state:
            call("godot", "validate", name, processed.parent, "--godot", args.godot.resolve())
            capture_existing(workspace, name, state)
        issues = state["blender"]["errors"] or state.get("godot", {}).get("errors", [])
        state["stage"] = "blockout_failed_checks" if issues else "blockout_review"
    write(EVIDENCE, all_state)
    print(f'{args.id}: {state["stage"]}')


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("id", choices=[asset_id for asset_id, spec in read(HERE / "pilot.json").items() if "concept" in spec])
    parser.add_argument("--workspace", required=True, type=Path, help="Installed AI_Asset_Pipeline directory")
    parser.add_argument("--url", default="http://127.0.0.1:8188")
    choice = parser.add_mutually_exclusive_group()
    choice.add_argument("--new-concepts", action="store_true")
    choice.add_argument("--image", type=Path, help="Select a visually reviewed concept")
    parser.add_argument("--reviewer")
    parser.add_argument("--note")
    parser.add_argument("--godot", type=Path, help="Run the companion workspace's Godot import probe")
    options = parser.parse_args()
    if options.image and not (options.reviewer and options.note):
        parser.error("Provide --reviewer and --note with --image.")
    try:
        run(options)
    except (RuntimeError, ValueError, OSError) as error:
        parser.exit(1, f"{error}\n")
