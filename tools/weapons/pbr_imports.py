"""Stage targeted Godot texture imports, with an explicit apply step.

Use --normal-maps to plan correction of color-compressed normal-only textures
from pbr_audit.py. Use --high-quality PATH for individually reviewed color/data
maps. --stage runs Godot on a disposable project containing only those textures.
--apply promotes the staged importer outputs after the visual review.
"""

import argparse
import hashlib
import json
import re
import shlex
import shutil
import subprocess
from pathlib import Path


def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream, "sha256").hexdigest()


def source_path(value):
    path = Path(value.removeprefix("res://"))
    if path.is_absolute() or ".." in path.parts or path.parts[:2] not in (
        ("assets", "weapons"), ("assets", "weapons_hd"), ("assets", "survivor")
    ):
        raise ValueError(f"Invalid equipment texture path: {value}")
    return path


def plan(audit, normal_maps, high_quality):
    changes = {}
    if normal_maps:
        for key, row in audit.items():
            if row["roles"] == ["normal"] and row.get("metrics", {}).get("format") == 17:
                changes[key] = ("compress/normal_map=0", "compress/normal_map=1")
    for key in high_quality:
        if key not in audit or "normal" in audit[key]["roles"]:
            raise ValueError(f"Expected an audited color/data texture: {key}")
        changes[key] = ("compress/high_quality=false", "compress/high_quality=true")
    result = {}
    for key, (old, new) in sorted(changes.items()):
        path = source_path(key)
        config = Path(str(path) + ".import")
        text = config.read_text()
        if new in text:
            continue
        if old not in text or "compress/mode=2" not in text:
            raise ValueError(f"Unexpected import settings: {key}")
        result[path.as_posix()] = {"source_hash": digest(path), "before_hash": digest(config),
                                  "from": old, "to": new}
    return result


def stage(job, changes, command):
    if job.exists():
        raise FileExistsError(f"Use a fresh stage directory: {job}")
    job.mkdir(parents=True)
    (job / "project.godot").write_text('config_version=5\n[application]\nconfig/name="Weapon import review"\n'
                                       '[rendering]\nrenderer/rendering_method="forward_plus"\n')
    for name, change in changes.items():
        source = Path(name)
        dest = job / source
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, dest)
        config = Path(str(source) + ".import")
        (job / config).write_text(config.read_text().replace(change["from"], change["to"]))
    with (job / "import.log").open("w") as log:
        subprocess.run(command + ["--headless", "--path", str(job.resolve()), "--editor", "--import"],
                       stdout=log, stderr=subprocess.STDOUT, check=True)
    (job / "plan.json").write_text(json.dumps(changes, indent=2) + "\n")


def apply(job, selected):
    changes = json.loads((job / "plan.json").read_text())
    if selected:
        names = {source_path(name).as_posix() for name in selected}
        if not names <= changes.keys():
            raise ValueError(f"Paths were not staged: {sorted(names - changes.keys())}")
        changes = {name: change for name, change in changes.items() if name in names}
    outputs = []
    for name, change in changes.items():
        source = source_path(name)
        config = Path(str(source) + ".import")
        candidate = job / config
        if digest(source) != change["source_hash"]:
            raise ValueError(f"Source changed since staging: {source}")
        already_applied = digest(config) == digest(candidate)
        if not already_applied and digest(config) != change["before_hash"]:
            raise ValueError(f"Source or import settings changed since staging: {source}")
        text = candidate.read_text()
        if change["to"] not in text or re.search(r"^uid=.*$", text, re.M)[0] != re.search(r"^uid=.*$", config.read_text(), re.M)[0]:
            raise ValueError(f"Import settings or UID differ: {candidate}")
        files = re.findall(r'^path\.\w+="res://(\.godot/imported/[^"/]+\.ctex)"$', text, re.M)
        if not files:
            raise ValueError(f"No staged texture output: {candidate}")
        artifacts = [Path(file) for file in files]
        md5 = Path(re.sub(r"\.\w+\.ctex$", ".md5", str(artifacts[0])))
        for path in [*artifacts, md5]:
            if not (job / path).is_file():
                raise FileNotFoundError(job / path)
        if already_applied and all(path.is_file() and digest(path) == digest(job / path) for path in [*artifacts, md5]):
            continue
        outputs.append((config, artifacts, md5))
    # Validate the complete named batch before updating any project file.
    for config, artifacts, md5 in outputs:
        backup = job / "before" / config
        backup.parent.mkdir(parents=True, exist_ok=True)
        if not backup.exists():
            shutil.copy2(config, backup)
        for path in [*artifacts, md5]:
            path.parent.mkdir(parents=True, exist_ok=True)
            old_artifact = job / "before" / path
            if path.is_file() and not old_artifact.exists():
                old_artifact.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(path, old_artifact)
            shutil.copy2(job / path, path)
        shutil.copy2(job / config, config)
    print(f"Applied {len(outputs)} targeted Godot texture imports")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--audit", type=Path)
    parser.add_argument("--job", type=Path, required=True)
    parser.add_argument("--godot", default="godot")
    parser.add_argument("--normal-maps", action="store_true")
    parser.add_argument("--high-quality", action="append", default=[])
    parser.add_argument("--only", action="append", default=[], help="Apply only these reviewed staged paths")
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument("--stage", action="store_true")
    mode.add_argument("--apply", action="store_true")
    args = parser.parse_args()
    if args.apply:
        apply(args.job, args.only)
        return
    if not args.audit:
        parser.error("--audit is required to plan or stage a change")
    changes = plan(json.loads(args.audit.read_text()), args.normal_maps, args.high_quality)
    for path, change in changes.items():
        print(path, change["from"], "->", change["to"])
    print(f"{len(changes)} planned imports")
    if args.stage and changes:
        stage(args.job, changes, shlex.split(args.godot))


if __name__ == "__main__":
    main()
