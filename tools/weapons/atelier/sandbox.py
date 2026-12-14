"""Make a private Godot project and swap only the seven review files inside that copy."""

import argparse
import hashlib
import os
import re
import shutil
import subprocess
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import evidence as ev
from subject import PARTS, SLUG, TARGETS

ITEMS = (ev.BENCH, ev.PILOT)


def prepare(stage):
    ev.capture.check_benchmark()
    stage.mkdir(parents=True, exist_ok=False)
    originals = stage / "originals"
    signatures = {}
    for folder in (
        "assets/weapons",
        "assets/weapons_hd",
        f"tools/weapons/{SLUG}",
        "data/items.json",
        "data/attachments.json",
        "Documentation/AssetProduction/Equipment/inventory.csv",
    ):
        path = ev.ROOT / folder
        for src in path.rglob("*") if path.is_dir() else [path]:
            if src.is_file() and "__pycache__" not in src.parts:
                key = src.relative_to(ev.ROOT).as_posix()
                dst = originals / key
                dst.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(src, dst)
                signatures[key] = ev.capture.digest(dst)
                if ev.capture.digest(src) != signatures[key]:
                    raise ValueError(f"Backup mismatch {key}")
    ev.write(stage / "originals.json", signatures)
    ev.audit_art.OUT = stage
    ev.audit_art.main()
    ev.write(stage / "profile.json", ev.benchmark())
    game = stage / "game"
    for d in (
        "assets",
        "scenes",
        "shaders",
        "data",
        "scripts",
        "tests",
        "addons",
        "rendering",
        ".godot/imported",
        ".godot/editor",
    ):
        shutil.copytree(ev.ROOT / d, game / d)
    for p in (ev.ROOT / "tools").rglob("*"):
        if p.is_file() and (
            p.name == ".gdignore" or p.suffix in (".gd", ".tscn", ".tres", ".uid", ".json", ".gdshader")
        ):
            dest = game / p.relative_to(ev.ROOT)
            dest.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, dest)
    for p in (
        "project.godot",
        "icon.svg",
        "icon.svg.import",
        "tools/weapons/ar15/M4_Carbine.glb",
        "tools/weapons/ar15/M4_Carbine.glb.import",
        ".godot/global_script_class_cache.cfg",
        ".godot/uid_cache.bin",
        ".godot/.gdignore",
    ):
        (game / p).parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(ev.ROOT / p, game / p)
    claim(stage)


def claim(stage):
    """Record identity only after checking the external copy against the working backup."""
    game = ev.external(stage / "game")
    if game.parent != stage or (game / ".git").exists() or (stage / "sandbox.json").exists():
        raise ValueError("Expected a fresh, independent project copy")
    hashes = ev.read(stage / "originals.json")
    for key in TARGETS:
        src = game / key
        if (
            not src.resolve().is_relative_to(game)
            or src.samefile(ev.ROOT / key)
            or ev.capture.digest(src) != hashes[key]
            or ev.capture.digest(stage / "originals" / key) != hashes[key]
        ):
            raise ValueError(f"Unsafe sandbox target {src}")
    ev.write(
        stage / "sandbox.json", {"path": str(game), "project": ev.capture.digest(game / "project.godot")}
    )


class Game:
    def __init__(self, stage, engine):
        self.stage = ev.external(stage)
        self.game = ev.external(stage / "game")
        if self.game.parent != stage or ev.read(stage / "sandbox.json") != {
            "path": str(self.game),
            "project": ev.capture.digest(self.game / "project.godot"),
        }:
            raise ValueError("Create an external copy first")
        self.base = [str(engine.resolve()), "--path", str(self.game)]
        self.check()

    def check(self):
        ev.capture.check_benchmark()
        for suffix in (".glb", ".glb.import"):
            key = "tools/weapons/ar15/M4_Carbine" + suffix
            if ev.capture.digest(self.game / key) != ev.capture.digest(ev.ROOT / key):
                raise ValueError(f"Missing or stale test fixture {key}")
        for name, h in ev.read(ev.capture.REVIEW / "parallax.json").items():
            if ev.capture.digest(self.game / "assets/weapons/parallax" / name) != h:
                raise ValueError(f"Benchmark mismatch in review copy: {name}")
        hashes = self.working_inputs()
        for key in TARGETS:
            if ev.capture.digest(ev.ROOT / key) != hashes[key]:
                raise ValueError(f"Working input changed since backup: {key}")

    def working_inputs(self):
        return ev.read(self.stage / "originals.json")

    def install_copy(self, out):
        for key in TARGETS:
            dst = self.game / key
            src = out / key
            if (
                not dst.resolve().is_relative_to(self.game)
                or dst.stat().st_nlink != 1
                or not src.resolve().is_relative_to(out)
                or dst.samefile(ev.ROOT / key)
            ):
                raise ValueError("Refusing to write outside the disposable copy")
            shutil.copy2(src, dst)
            dst.touch()
        code, log = self.run(out / "import.log", "--headless", "--import", strict=False)
        errors = [line for line in log.splitlines() if "ERROR:" in line]
        # A texture shared by several changed GLBs can be queued repeatedly in one editor scan.
        # Retry only this diagnostic, leave the first log intact and check every cache payload.
        if code or any('Condition "f.is_null()" is true' not in e for e in errors):
            raise RuntimeError(f"Import failed, inspect {out / 'import.log'}")
        if errors:
            self.run(out / "recheck.log", "--headless", "--import")
        self.check()

    def validate_import(self, out, keys=TARGETS):
        for key in keys:
            dst = self.game / key
            if ev.capture.digest(dst) != ev.capture.digest(out / key):
                raise ValueError(f"Importer replaced {key}")
            cfg = Path(str(dst) + ".import").read_text(encoding="utf8")
            cache = self.game / re.search(r'dest_files=\["res://([^"]+)', cfg).group(1)
            suffix = hashlib.md5(("res://" + key).encode()).hexdigest()
            index = (self.game / ".godot/imported" / (dst.name + "-" + suffix + ".md5")).read_text()
            for label, path in [("source", dst), ("dest", cache)]:
                digest = hashlib.md5(path.read_bytes()).hexdigest()
                if f'{label}_md5="{digest}"' not in index:
                    raise ValueError(f"Stale import for {key}")
            required = (
                ["meshes/generate_lods=true"]
                if dst.suffix == ".glb"
                else ["compress/mode=2", "mipmaps/generate=true", '"vram_texture": true']
            )
            if key.lower().endswith("normal.png"):
                required.append("compress/normal_map=1")
            if not all(flag in cfg for flag in required):
                raise ValueError(f"Unexpected importer settings for {key}")

    def run(self, log, *args, env=None, strict=True):
        log.parent.mkdir(parents=True, exist_ok=True)
        print(log, flush=True)
        with log.open("wb") as handle:
            proc = subprocess.run(
                [*self.base, *args],
                cwd=self.game,
                stdout=handle,
                stderr=subprocess.STDOUT,
                timeout=1200,
                env=env,
                check=False,
            )
        text = log.read_text(encoding="utf8", errors="replace")
        if strict and (proc.returncode or "SCRIPT ERROR:" in text or "ERROR:" in text):
            raise RuntimeError(f"Review engine diagnostics in {log}")
        return proc.returncode, text

    def measure(self, out, *ids):
        for flag in ("--interfaces", "--measure"):
            self.run(
                out / (flag[2:] + ".log"),
                "--headless",
                "res://tools/weapons/review.tscn",
                "--",
                out,
                flag,
                *ids,
            )

        def loose(paint):
            parts = out / ("loose-" + (paint or "default"))
            opts = ["--finish=" + paint] if paint else []
            self.run(
                parts / "measure.log",
                "--headless",
                "res://tools/weapons/review.tscn",
                "--",
                parts,
                "--parts",
                "--measure",
                *opts,
                *PARTS,
            )

        with ThreadPoolExecutor(max_workers=2) as workers:
            list(workers.map(loose, ("", "black", "tan", "olive", "worn")))

    def baseline(self):
        if any(ev.capture.digest(self.game / k) != ev.capture.digest(ev.ROOT / k) for k in TARGETS):
            raise ValueError("The sandbox already contains a candidate")
        self.run(self.stage / "import-original.log", "--headless", "--import")
        self.measure(self.stage / "before", *ITEMS)
        self.run(
            self.stage / "benchmark.log",
            "--headless",
            "res://tools/weapons/review.tscn",
            "--",
            self.stage / "benchmark",
            ev.BENCH,
        )
        self.check()

    def inspect(self, out, resume=False):
        if "engine.json" in ev.read(out / "review.json")["evidence"]:
            raise ValueError("This pass is already captured. Keep it intact and use a new pass name")
        if not resume:
            self.install_copy(out)
        self.validate_import(out)
        export = out / "export"
        self.measure(export, *ITEMS)
        shutil.copy2(export / "assemblies.json", out / "measured.json")
        before = ev.read(self.stage / "before/interfaces.json")
        after = ev.read(export / "interfaces.json")
        changes = {k: ev.capture.interface_changes(before[k], after[k]) for k in ITEMS}
        ev.write(out / "interface_changes.json", changes)
        self.run(out / "export.log", "--headless", "res://tools/weapons/review.tscn", "--", export, *ITEMS)
        self.run(out / "compile.log", "--headless", "--script", "res://tests/check_compile.gd")
        env = dict(os.environ, LH_SUITES="weapons,weapon_parts,attachments,parallax,inventory,thermal")
        code, log = self.run(
            out / "tests.log", "--headless", "res://tests/test_runner.tscn", env=env, strict=False
        )
        ev.write(
            out / "engine.json",
            {
                "test_exit": code,
                "diagnostics": [
                    line
                    for line in log.splitlines()
                    if any(k in line for k in ("ERROR:", "WARNING:", "failed", "FAIL", "checks"))
                ],
                "imports": list(TARGETS),
                "assemblies": ev.read(export / "assemblies.json"),
            },
        )
        self.check()


def args_for(description):
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("stage", type=ev.external)
    parser.add_argument("--godot", type=Path, default=ev.ROOT / "Godot_v4.7.2-stable_win64_console.exe")
    return parser


if __name__ == "__main__":
    parser = args_for(__doc__)
    parser.add_argument("command", choices=("prepare", "inspect"))
    parser.add_argument("candidate", nargs="?")
    parser.add_argument("--resume", action="store_true", help="Reuse an unchanged sandbox import")
    args = parser.parse_args()
    if args.command == "prepare":
        prepare(args.stage)
        Game(args.stage, args.godot).baseline()
    else:
        if not args.candidate or not args.candidate.isidentifier():
            parser.error("Choose the pass name created by build.py")
        out = args.stage / args.candidate
        ev.verify(out, ())
        Game(args.stage, args.godot).inspect(out, args.resume)
