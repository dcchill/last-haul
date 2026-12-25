"""Verify selected CC0 originals, cache the decode and stage a fresh Godot kit."""

import argparse
import hashlib
import json
import shutil
import subprocess
import sys
from pathlib import Path
from urllib.request import urlopen

import numpy
import PIL

HERE = Path(__file__).resolve().parent


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def build(work, raw):
    folder = work / "raw"
    folder.mkdir(parents=True, exist_ok=True)
    sources = json.loads((HERE / "sources.json").read_text())
    shutil.copyfile(HERE / "decode.mjs", work / "decode.mjs")
    node = subprocess.check_output(["node", "-v"], text=True).strip()
    key = node + digest(work / "package-lock.json") + digest(work / "decode.mjs")
    for name, record in sources.items():
        path = folder / (name + ".glb")
        if not path.exists():
            with urlopen(record["url"], timeout=60) as request:
                content = request.read(64 * 1024 * 1024)
            if hashlib.sha256(content).hexdigest() != record["sha256"]:
                raise ValueError("Unexpected download for " + name)
            path.write_bytes(content)
        if digest(path) != record["sha256"]:
            raise ValueError("Unexpected original for " + name)
        plain = folder / (name + "-plain.glb")
        stamp = folder / (name + ".stamp")
        revision = key + record["sha256"]
        if not (
            plain.exists()
            and stamp.exists()
            and stamp.read_text() == revision + digest(plain)
        ):
            subprocess.run(["node", "decode.mjs", str(path)], cwd=work, check=True)
            stamp.write_text(revision + digest(plain))
    key += digest(HERE / "sources.json") + digest(HERE / "pack.py")
    key += str((raw, sys.version_info[:3], numpy.__version__, PIL.__version__))
    target = work / hashlib.sha256(key.encode()).hexdigest()[:16]
    out = target / "assets/terrain/cove/deane"
    manifest = target / "output.json"
    if not manifest.exists():
        subprocess.run(
            [
                sys.executable,
                str(HERE / "pack.py"),
                str(folder),
                str(out),
                *(["--raw"] if raw else []),
            ],
            check=True,
        )
        manifest.write_text(
            json.dumps(
                {p.name: digest(p) for p in out.iterdir() if p.suffix != ".import"},
                indent=2,
            )
        )
    for name, expected in json.loads(manifest.read_text()).items():
        if digest(out / name) != expected:
            raise ValueError("Staged file has changed " + name)
    print(out)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("workspace", type=Path)
    parser.add_argument("--raw", action="store_true")
    args = parser.parse_args()
    build(args.workspace.resolve(), args.raw)
