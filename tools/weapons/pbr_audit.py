"""Cached audit of actual imported weapon and hand textures. Run at repo root.

Examples:
    python tools/weapons/pbr_audit.py --output /tmp/weapon-maps.json --godot godot
    python tools/weapons/pbr_audit.py --output /tmp/weapon-maps.json \
        --godot 'flatpak run org.godotengine.Godot'
"""

import argparse
import hashlib
import json
import re
import shlex
import struct
import subprocess
from collections import defaultdict
from pathlib import Path

from fidelity_audit import bindings, image_path, source_specular_map


def gltf(path):
    with path.open("rb") as stream:
        magic, version, _, length, kind = struct.unpack("<4sIII4s", stream.read(20))
        if magic != b"glTF" or version != 2 or kind != b"JSON":
            raise ValueError(f"Invalid GLB: {path}")
        return json.loads(stream.read(length))


def fingerprint(files):
    digest = hashlib.sha256()
    for path in files:
        with path.open("rb") as stream:
            digest.update(hashlib.file_digest(stream, "sha256").digest())
    return digest.hexdigest()


def manifest():
    owners = defaultdict(set)
    for item, variant, _, path, *_ in bindings():
        if path.suffix == ".glb":
            owners[path].add(f"{item}/{variant}")
    owners[Path("assets/survivor/hands/fists.glb")].add("first_person_hands")
    owners[Path("assets/survivor/buzzcut.glb")].add("third_person_survivor")
    textures = {}
    for path, identities in sorted(owners.items()):
        doc = gltf(path)
        images = [image_path(path, img).resolve().relative_to(Path.cwd()) for img in doc.get("images", [])]
        for material in doc.get("materials", []):
            pbr = material.get("pbrMetallicRoughness", {})
            slots = {"color": pbr.get("baseColorTexture"), "normal": material.get("normalTexture"),
                     "metallic_roughness": pbr.get("metallicRoughnessTexture"),
                     "occlusion": material.get("occlusionTexture"), "emission": material.get("emissiveTexture")}
            for role, binding in slots.items():
                if not binding:
                    continue
                texture = images[doc["textures"][binding["index"]]["source"]]
                entry = textures.setdefault(f"res://{texture.as_posix()}", {"owners": set(), "roles": set()})
                entry["owners"].update(identities)
                entry["roles"].add(role)
                if role == "metallic_roughness" and source_specular_map(texture):
                    entry["roles"].add("dielectric_specular")
    return textures


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    args.output.parent.mkdir(parents=True, exist_ok=True)
    previous = json.loads(args.output.read_text()) if args.output.exists() else {}
    command = shlex.split(args.godot)
    version = subprocess.check_output(command + ["--version"], text=True).strip()
    script = Path("tools/weapons/pbr_texture_check.gd")
    project = Path("project.godot")
    common = fingerprint([script, project]) + version
    result = {}
    dirty = []
    for key, entry in manifest().items():
        path = Path(key.removeprefix("res://"))
        config = Path(str(path) + ".import")
        entry = {k: sorted(v) for k, v in entry.items()}
        if not path.is_file() or not config.is_file():
            result[key] = {**entry, "status": "missing_source_or_import"}
            continue
        # The imported resource can change independently of its source pixels,
        # for example after a targeted editor reimport or renderer migration.
        artifacts = [Path(name) for name in re.findall(r'^path(?:\.\w+)?="res://(.+?)"$', config.read_text(), re.M)]
        present = [artifact for artifact in artifacts if artifact.is_file()]
        missing_artifacts = sorted(str(artifact) for artifact in artifacts if not artifact.is_file())
        signature = common + fingerprint([path, config, *present]) + json.dumps(missing_artifacts)
        if previous.get(key, {}).get("signature") == signature and "metrics" in previous[key]:
            result[key] = {**entry, "signature": signature, "metrics": previous[key]["metrics"]}
        else:
            result[key] = {**entry, "signature": signature}
            dirty.append(key)

    if dirty:
        capture = subprocess.run(command + ["--path", ".", "--resolution", "320x240", "--audio-driver", "Dummy",
                                            "--script", "res://" + script.as_posix(), "--", *dirty],
                                 capture_output=True, text=True)
        log = args.output.with_suffix(".log")
        log.write_text(capture.stdout + capture.stderr)
        for line in capture.stdout.splitlines():
            if line.startswith('{"'):
                sample = json.loads(line)
                result[sample.pop("path")]["metrics"] = sample
    missing = [key for key, value in result.items() if "metrics" not in value]
    args.output.write_text(json.dumps(result, indent=2, sort_keys=True) + "\n")
    print(f"{len(result)} texture dependencies, {len(dirty)} sampled, {len(missing)} missing or unverified")
    if missing:
        raise SystemExit(1)


if __name__ == "__main__":
    main()
