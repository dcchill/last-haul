"""Assemble a playable private review copy. This command has no live install path."""

import hashlib
import os
import re
import shutil
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import evidence as ev
from sandbox import Game, args_for
from subject import TARGETS

DATA = "assets/weapons/"
DEFAULT = ("", "black", "tan", "olive", "worn")
SCENE = "res://tools/weapons/review.tscn"
TESTS = "weapons,weapon_parts,attachments,parallax,inventory,thermal"


class ReviewGame(Game):
    def working_inputs(self):
        # Only a separate, recorded owner release can change the seven pilot sources.
        original = super().working_inputs()
        receipt = self.stage / "approved-live.json"
        if not receipt.is_file():
            return original
        released = ev.read(receipt)["files"]
        packed = payload(self.stage)
        for key in TARGETS:
            if released[key]["before"] != original[key] or released[key]["after"] != packed[key]:
                raise ValueError("Unexpected pilot release " + key)
            original[key] = packed[key]
        return original


def provision(work, pilot, passes):
    from collection import FAMILIES, Family

    receipts = ev.read(work / "originals.json")
    selected = {k: ev.external(work / name / k) for k, name in passes.items()}
    if set(selected) != set(FAMILIES):
        raise ValueError("Include each active family exactly once")
    inventory = ev.read(work / "bounds/interfaces.json")
    if set(inventory) != {ev.BENCH, ev.PILOT, *(item for info in FAMILIES.values() for item in info[0])}:
        raise ValueError("The roster changed since authoring")
    ev.verify(pilot, ())
    paths = {k: pilot / k for k in TARGETS}
    for key, source in selected.items():
        if not source.is_relative_to(work):
            raise ValueError("Review folder escaped staging")
        ev.verify(source, ())
        family = Family(key)
        for item in family.items:
            ev.verify(source / item, ())
            if ev.read(source / "bounds.json")[item] != inventory[item]:
                raise ValueError("Stale interface " + item)
        report = ev.read(source / "roundtrip.json")
        if set(report) != set(family.files) or any(m["max_position_error"] > 1e-6 for m in report.values()):
            raise ValueError("Export check required for " + key)
        if ev.read(source / "maps.json")["overlaps"]:
            raise ValueError("Atlas overlap in " + key)
        for name in [*family.maps.values(), *(s + ".glb" for s in family.files)]:
            if DATA + name in paths or name.startswith("parallax/"):
                raise ValueError("Competing source " + name)
            paths[DATA + name] = source / DATA / name
    out = work / "collection"
    out.mkdir(exist_ok=False)
    manifest = {}
    for key, path in paths.items():
        if key in receipts and ev.capture.digest(work / "originals" / key) != receipts[key]:
            raise ValueError("Backup mismatch " + key)
        dest = out / key
        dest.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(path, dest)
        manifest[key] = ev.capture.digest(path)
    ev.write(out / "selection.json", {"pilot": str(pilot), "passes": passes, "sources": manifest})
    print("Staged", len(manifest), "source files", flush=True)


def expected_files():
    from collection import FAMILIES, Family

    files = set(TARGETS)
    for key in FAMILIES:
        family = Family(key)
        for name in [*family.maps.values(), *(stem + ".glb" for stem in family.files)]:
            if DATA + name in files or "parallax" in name:
                raise ValueError("Invalid or duplicate target " + name)
            files.add(DATA + name)
    return files


def payload(work):
    out = work / "collection"
    manifest = ev.read(out / "selection.json")["sources"]
    if set(manifest) != expected_files():
        raise ValueError("Incomplete or unexpected collection targets")
    for name, digest in manifest.items():
        path = (out / name).resolve()
        if (
            not path.is_relative_to(out / DATA)
            or path.suffix not in (".glb", ".png")
            or "parallax" in path.parts
            or ev.capture.digest(path) != digest
        ):
            raise ValueError("Invalid candidate path or content " + name)
    return manifest


def imported(game, out):
    code, log = game.run(out, "--headless", "--import", strict=False)
    errors = [s for s in log.splitlines() if "ERROR:" in s]
    if code or any('Condition "f.is_null()" is true' not in s for s in errors):
        raise RuntimeError("Inspect " + str(out))
    if errors:
        game.run(out.with_suffix(".retry.log"), "--headless", "--import")


def review_files(game):
    # Keep the app's name and save directory separate even if launched through the editor.
    (game.game / "override.cfg").write_text(
        '[application]\nconfig/name="Last Haul Atelier"\nconfig/use_custom_user_dir=true\n'
        'config/custom_user_dir_name="Last Haul Atelier"\n',
        encoding="utf8",
    )
    folder = game.game / "tools/weapons"
    shutil.copy2(ev.HERE / "walkthrough.gd", folder / "walkthrough.gd")
    # A new user directory also resets the camera. Pin the same field of view on
    # both sides of the comparison without copying a profile or writing its settings.
    camera = game.stage / "camera.json"
    if camera.exists():
        fov = float(ev.read(camera)["fov"])
        if not 45 <= fov <= 120:
            raise ValueError("Invalid review camera")
        anchor = "\tGraphics.apply(get_tree())"
        for source in (ev.HERE / "walkthrough.gd", ev.HERE.parent / "raid_review.gd"):
            script = source.read_text(encoding="utf8")
            if script.count(anchor) != 1:
                raise ValueError("Review the revised camera setup")
            script = script.replace(anchor, f'\tGame.settings["fov"] = {fov}\n' + anchor)
            (folder / source.name).write_text(script, encoding="utf8")
    scene = (
        (folder / "raid_review.tscn").read_text(encoding="utf8").replace("raid_review.gd", "walkthrough.gd")
    )
    (folder / "walkthrough.tscn").write_text(scene, encoding="utf8")
    engine = Path(game.base[0]).with_name(Path(game.base[0]).name.replace("_console", ""))
    if not engine.is_file():
        raise FileNotFoundError(engine)
    for name, args in [
        ("Review collection", "res://tools/weapons/walkthrough.tscn"),
        ("Review collection Low", "res://tools/weapons/walkthrough.tscn -- low"),
        ("Play staging", ""),
    ]:
        (game.stage / (name + ".cmd")).write_text(
            '@echo off\nstart "" "' + str(engine) + '" --path "%~dp0game" ' + args + "\n", encoding="utf8"
        )


def restore_texture_settings(game):
    """Godot may enqueue a shared atlas several times while importing the GLBs."""
    changed = []
    for key, signature in ev.read(game.stage / "originals.json").items():
        if not key.startswith(DATA) or not key.endswith(".png.import"):
            continue
        source = game.stage / "originals" / key
        dest = (game.game / key).resolve()
        if ev.capture.digest(dest) == signature:
            continue
        if (
            ev.capture.digest(source) != signature
            or not dest.is_relative_to(game.game / DATA)
            or dest.stat().st_nlink != 1
            or dest.with_suffix("").stat().st_nlink != 1
            or "parallax" in dest.parts
        ):
            raise ValueError("Unexpected settings change " + key)
        shutil.copy2(source, dest)
        dest.touch()
        dest.with_suffix("").touch()
        changed.append(key)
    if changed:
        ev.write(game.stage / "current/restored-settings.json", changed)
        imported(game, game.stage / "current/import-restored.log")


def install(game, previous=None):
    work = game.stage
    files = payload(work)
    originals = ev.read(work / "originals.json")
    prior = {}
    if previous:
        if previous.parent != work or previous.name == "collection":
            raise ValueError("Prior package must be retained next to the new one")
        prior = ev.read(previous / "selection.json")["sources"]
        if set(prior) != set(files) or any(
            ev.capture.digest(previous / key) != sig for key, sig in prior.items()
        ):
            raise ValueError("Prior package changed")
    changes = []
    for key, digest in files.items():
        dest = (game.game / key).resolve()
        if not dest.is_relative_to(game.game / DATA) or "parallax" in dest.parts:
            raise ValueError("Outside review scope")
        if dest.exists():
            current = ev.capture.digest(dest)
            if dest.stat().st_nlink != 1 or current not in (originals.get(key), prior.get(key), digest):
                raise ValueError("Unexpected sandbox change " + key)
            if current == digest:
                continue
        elif not key.startswith(DATA + "galil/quarry_"):
            raise FileNotFoundError(dest)
        changes.append(key)
    review_files(game)
    out = work / "current"
    # Import the textures first. Importing multiple GLBs with missing shared
    # textures in one scan can regenerate texture UIDs in the editor.
    for key in changes:
        if not key.endswith(".png"):
            continue
        dest = game.game / key
        if not dest.exists():
            # Carry the exact project texture import settings onto the additional atlas.
            old = key.replace("galil/quarry_", "galil/galil_")
            cfg = (game.game / (old + ".import")).read_text(encoding="utf8")
            cfg = re.sub("(?m)^uid=.*\n", "", cfg).replace("galil_", "quarry_")
            cfg = re.sub(r"(?<=\.png-)[0-9a-f]{32}", hashlib.md5(("res://" + key).encode()).hexdigest(), cfg)
            Path(str(dest) + ".import").write_text(cfg, encoding="utf8")
        shutil.copy2(work / "collection" / key, dest)
        dest.touch()
    imported(game, out / "textures.log")
    restore_texture_settings(game)
    for key in changes:
        if key.endswith(".glb"):
            dest = game.game / key
            shutil.copy2(work / "collection" / key, dest)
            dest.touch()
    imported(game, out / "import.log")
    restore_texture_settings(game)
    bake(game)


def bake(game):
    work = game.stage
    files = payload(work)
    out = work / "current"
    game.validate_import(work / "collection", files)
    icons = set()
    for item, info in ev.read(game.game / "data/items.json")["items"].items():
        if info.get("category") == "weapon" and item != ev.BENCH:
            icons.add(item)
            icons.update(info["weapon"].get("factory", {}).values())
    for item, data in ev.read(game.game / "data/attachments.json")["items"].items():
        p = data.get("part", {})
        if p and DATA + (p.get("set") or p["platform"]) + "/" + p["model"] + ".glb" in files:
            icons.add(item)
    game.run(
        out / "icons.log",
        "--position",
        "-5000,-5000",
        "res://tools/icons/bake_item_icons.tscn",
        "--",
        ",".join(sorted(icons)),
    )
    imported(game, out / "import-icons.log")
    ev.write(
        out / "icons.json",
        {
            k: ev.capture.digest(game.game / k)
            for k in ["assets/ui/items/" + d + i + ".png" for i in sorted(icons) for d in ("", "large/")]
        },
    )
    game.check()


def headless(game, root):
    for arg in ("--interfaces", "--measure"):
        game.run(root / (arg + ".log"), "--headless", SCENE, "--", root / "metrics", arg)
    for paint in DEFAULT:
        out = root / (paint or "default")
        game.run(
            out / "scan.log",
            "--headless",
            SCENE,
            "--",
            out,
            "--parts",
            "--measure",
            *(["--finish=" + paint] if paint else []),
        )


def test(game, root):
    game.run(root / "compile.log", "--headless", "--script", "res://tests/check_compile.gd")
    code, log = game.run(
        root / "tests.log",
        "--headless",
        "res://tests/test_runner.tscn",
        env=dict(os.environ, LH_SUITES=TESTS),
        strict=False,
    )
    if code or "SCRIPT ERROR:" in log:
        raise RuntimeError("Inspect gameplay regressions in " + str(root))


def verify(game):
    root = game.stage / "current"
    old = game.stage / "original-art"
    game.validate_import(game.stage / "collection", payload(game.stage))
    for log in [root / "--interfaces.log", root / "--measure.log", root / "tests.log"]:
        if "invalid UID:" in log.read_text(encoding="utf8", errors="replace"):
            raise ValueError("Reimport the affected scenes first " + str(log))
    now = ev.read(root / "metrics/interfaces.json")
    then = ev.read(old / "metrics/interfaces.json")
    comparison = {}
    for item, baseline in then.items():
        result = ev.capture.interface_changes(baseline, now[item])
        if any(now[item][k] != baseline[k] for k in ("nodes", "mounts", "gameplay")):
            raise ValueError("Interface mismatch " + item)
        for k, s in [("bounds_max", 1), ("bounds_min", -1)]:
            if any(s * (a - b) > 1e-5 for a, b in zip(now[item][k], baseline[k], strict=True)):
                raise ValueError(f"Escaped envelope {item} {k}: {result}")
        comparison[item] = result
    ev.write(root / "bounds-changes.json", comparison)
    meshes = ev.read(root / "metrics/assemblies.json")
    prior = ev.read(old / "metrics/assemblies.json")
    for k, m in meshes.items():
        if (m["geometry"] == prior[k]["geometry"]) != (k == ev.BENCH):
            raise ValueError("Unexpected geometry fingerprint " + k)
        if (
            m["normal_mapped"] != m["surfaces"]
            or m["with_tangents"] != m["surfaces"]
            or m["missing_material"]
        ):
            raise ValueError("Material loss " + k)
    variants = {}
    for color in DEFAULT:
        rel = (color or "default") + "/parts.json"
        after = ev.read(root / rel)
        before = ev.read(old / rel)
        if after.keys() != before.keys() or len(after) != 90:
            raise ValueError("Part catalogue changed")
        variants[color or "default"] = [k for k, v in after.items() if v["geometry"] != before[k]["geometry"]]
        for k, v in after.items():
            if v["missing_material"] or v["normal_mapped"] < min(before[k]["normal_mapped"], v["surfaces"]):
                raise ValueError(f"Lost material {color} {k}")
    ev.write(root / "changed-parts.json", variants)
    game.check()


def capture_game(game, root, items, options=()):
    from capture import raid

    failed = []
    for item in items:
        try:
            raid(game, root, item, *options)
        except (RuntimeError, ValueError) as error:
            failed.append(str(error))
    if failed:
        raise RuntimeError(str(failed))


def reimport_studio(game, root, items):
    """Render each completed assembly while Godot exports the next one."""
    from compare_benchmark import STUDIO

    hashes = payload(game.stage)
    game.validate_import(game.stage / "collection", hashes)
    export = root / "export"
    cache = export / "rendered.json"
    complete = ev.read(cache) if cache.exists() else {}
    source = ev.capture.digest(game.stage / "collection/selection.json")
    renderer = ev.HERE.parent / "inspect_art.py"

    def render(item):
        model = export / (item + ".glb")
        ev.capture.run(
            root / ("studio-" + item + ".log"), sys.executable, renderer, "--", model, root / "studio"
        )
        complete[item] = {
            "source": source,
            "glb": ev.capture.digest(model),
            "views": {view: ev.capture.digest(root / "studio" / item / (view + ".png")) for view in STUDIO},
        }
        ev.write(cache, complete)

    assemblies = {}
    with ThreadPoolExecutor(max_workers=1) as queue:
        tasks = []
        for item in items:
            model = export / (item + ".glb")
            meta = export / (item + ".json")
            if (
                item in complete
                and complete[item]["source"] == source
                and model.exists()
                and meta.exists()
                and (
                    complete[item]["glb"] == ev.capture.digest(model)
                    and all(
                        (root / "studio" / item / (view + ".png")).is_file()
                        and complete[item]["views"][view]
                        == ev.capture.digest(root / "studio" / item / (view + ".png"))
                        for view in STUDIO
                    )
                )
            ):
                assemblies.update(ev.read(meta))
                continue
            game.run(root / ("export-" + item + ".log"), "--headless", SCENE, "--", export, item)
            record = ev.read(export / "assemblies.json")
            if set(record) != {item}:
                raise ValueError("Wrong assembly " + item)
            ev.write(meta, record)
            assemblies.update(record)
            tasks.append(queue.submit(render, item))
        for task in tasks:
            task.result()
    ev.write(export / "assemblies.json", assemblies)


if __name__ == "__main__":
    p = args_for(__doc__)
    p.add_argument(
        "command",
        choices=[
            "pack",
            "install",
            "bake",
            "audit",
            "capture",
            "sweep",
            "studio",
            "preview",
            "baseline",
            "verify",
        ],
    )
    p.add_argument("--pilot", type=ev.external)
    p.add_argument("--passes", type=Path)
    p.add_argument("--previous", type=ev.external)
    args = p.parse_args()
    w = args.stage
    g = ReviewGame(w, args.godot)
    root = w / "current"
    items = list(ev.read(w / "bounds/interfaces.json"))
    if args.command == "pack":
        provision(w, args.pilot, ev.read(args.passes))
    elif args.command == "install":
        install(g, args.previous)
    elif args.command == "bake":
        bake(g)
    elif args.command == "audit":
        headless(g, root)
        test(g, root)
        verify(g)
    elif args.command == "verify":
        verify(g)
    elif args.command == "baseline":
        review_files(g)
        headless(g, w / "original-art")
        capture_game(g, w / "original-art", items)
    elif args.command == "capture":
        capture_game(g, root, items)
    elif args.command == "sweep":
        g.run(
            root / "lod.log",
            "--position",
            "-5000,-5000",
            "--disable-vsync",
            "res://tools/weapons/lod_review.tscn",
            "--",
            root / "lod",
            *items,
        )
    elif args.command == "studio":
        reimport_studio(g, root, items)
    elif args.command == "preview":
        g.run(
            root / "preview.log",
            "--position",
            "-5000,-5000",
            "--resolution",
            "1920x1080",
            "--disable-vsync",
            "res://tools/weapons/walkthrough.tscn",
            "--",
            "low",
            "check",
            root / "preview",
        )
