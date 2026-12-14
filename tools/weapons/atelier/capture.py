"""Render the sandbox's actual imported model. Resume only completed, verified capture sets."""

import json
import re
import shutil
import struct
import sys

import evidence as ev
from compare_benchmark import RAID, STUDIO, compare
from compare_lods import catalog
from sandbox import ITEMS, Game, args_for
from subject import TARGETS


def material_evidence(out, items=ITEMS):
    """Verify maps and vertex attributes in the assembly sent back by Godot."""
    data = {}
    for item in items:
        path = out / "export" / (item + ".glb")
        with path.open("rb") as stream:
            magic, version, size, count, kind = struct.unpack("<4sIII4s", stream.read(20))
            if (magic, version, size, kind) != (b"glTF", 2, path.stat().st_size, b"JSON"):
                raise ValueError(f"Unexpected Godot export {item}")
            doc = json.loads(stream.read(count))
        surfaces = [p for m in doc["meshes"] for p in m["primitives"]]
        keys = {"POSITION", "NORMAL", "TANGENT", "TEXCOORD_0"}
        if item == ev.PILOT:
            keys.add("TEXCOORD_1")
        if not surfaces or any(not keys <= p["attributes"].keys() for p in surfaces):
            raise ValueError(f"Missing imported attributes for {item}")
        materials = []
        for index in sorted({p["material"] for p in surfaces}):
            mat = doc["materials"][index]
            pbr = mat["pbrMetallicRoughness"]
            channels = [pbr["baseColorTexture"], mat["normalTexture"], pbr["metallicRoughnessTexture"]]
            if mat["occlusionTexture"]["index"] != channels[2]["index"]:
                raise ValueError(f"Lost packed occlusion for {item}")
            textures = [doc["textures"][t["index"]]["source"] for t in channels]
            if len(set(textures)) != 3 or any("bufferView" not in doc["images"][i] for i in textures):
                raise ValueError(f"Missing imported PBR data for {item}")
            materials.append({"material": mat["name"], "albedo_normal_orm": textures})
        data[item] = {
            "sha256": ev.capture.digest(path),
            "surfaces": len(surfaces),
            "attributes": sorted(keys),
            "materials": materials,
        }
    return data


def raid(game, dest, item, *options):
    log = dest / (item + ".log")
    folder = dest / "raid" / item
    if not log.exists():
        game.run(
            log,
            "--position",
            "-5000,-5000",
            "--disable-vsync",
            "res://tools/weapons/raid_review.tscn",
            "--",
            folder,
            item,
            "roundtrip",
            *options,
        )
    text = log.read_text(encoding="utf8")
    if not all(f"SHOT {name} (1920, 1080) 0" in text for name in RAID):
        raise ValueError(f"Incomplete gameplay capture in {log}, use a fresh pass")
    if "inside true on floor true" not in text or f"RESTORED {item} parts " not in text:
        raise ValueError("Missing Station 07 or item evidence")
    if not all(f"CAMERA {name} verified" in text for name in ev.CAMERAS):
        raise ValueError("Unverified review camera. Capture with the current raid_review.gd")
    if any(o in options for o in ("alternate", "reverse")) and not re.search(
        r"PREVIEW changed slots [1-9]", text
    ):
        raise ValueError("Alternate appearance absent")
    return text


def sweep(game, dest):
    game.run(
        dest / "lod.log",
        "--position",
        "-5000,-5000",
        "--disable-vsync",
        "res://tools/weapons/lod_review.tscn",
        "--",
        dest / "lod",
        *ITEMS,
    )
    catalog(dest / "lod", dest / "distance")


def player(game, dest):
    for item in ITEMS:
        raid(game, dest, item)
    sweep(game, dest)


def pairs(game, out):
    if any(ev.capture.digest(game.game / k) != ev.capture.digest(out / k) for k in TARGETS):
        raise ValueError("Active sandbox differs from this pass")
    review = ev.verify(out, ())
    if "coverage.json" in review["evidence"]:
        return
    ev.write(out / "imported_maps.json", material_evidence(out))
    if not (out / "studio.log").exists():
        ev.capture.run(
            out / "studio.log",
            sys.executable,
            ev.HERE.parent / "inspect_art.py",
            "--",
            out / "export",
            out / "studio",
        )
    player(game, out)
    # Keep the earlier frames local to the pass for a portable, same-camera comparison.
    old = out / "before"
    old.mkdir(exist_ok=True)
    for name in RAID:
        path = game.stage / "baseline/raid" / ev.PILOT / (name + ".jpg")
        shutil.copy2(path, old / path.name)
    summary = {}
    for item in ITEMS:
        log = (out / (item + ".log")).read_text(encoding="utf8")
        summary[item] = {
            "frames": ev.capture.check_views(out, item, log),
            "counters": [
                s
                for s in log.splitlines()
                if s.startswith(("BENCH ", "MAX ", "RENDER ", "RAID ready", "Vulkan "))
            ],
        }
    compare(out / "studio", out / "raid", out / "pairs", ev.PILOT)
    ev.capture.run(
        out / "difference.log",
        sys.executable,
        ev.HERE.parent / "compare_contours.py",
        game.stage / "baseline/lod",
        out / "lod",
        out / "distance/change",
        ev.PILOT,
    )
    ev.write(out / "coverage.json", summary)
    game.check()


def extend(out, paths):
    """Bind new review evidence without changing earlier decisions or their hashes."""
    review = ev.verify(out, ())
    for p in paths:
        name = p.relative_to(out).as_posix()
        review["evidence"][name] = ev.capture.digest(p)
    ev.write(out / "review.json", review)


def confirm(out):
    paths = [
        out / name
        for name in [
            "roundtrip.json",
            "engine.json",
            "measured.json",
            "imported_maps.json",
            "import.log",
            "compile.log",
            "tests.log",
            "coverage.json",
            "interface_changes.json",
            "distance/change.png",
            "distance/change.csv",
            "distance/distance.csv",
        ]
    ]
    paths.extend(out / "before" / (name + ".jpg") for name in RAID)
    paths.extend(
        out / "export" / f"loose-{paint}/parts.json" for paint in ("default", "black", "olive", "tan", "worn")
    )
    if (out / "recheck.log").exists():
        paths.append(out / "recheck.log")
    for item in ITEMS:
        paths.append(out / (item + ".log"))
        paths.extend(out / "lod" / item / name for name in ("comparison.png", "samples.csv"))
        paths.extend(out / "studio" / item / (n + ".png") for n in STUDIO)
        paths.extend(out / "raid" / item / (n + ".jpg") for n in RAID)
    paths.extend(out / "pairs" / ev.PILOT / (n + ".jpg") for n in STUDIO + RAID)
    extend(out, paths)


if __name__ == "__main__":
    parser = args_for(__doc__)
    parser.add_argument("candidate", help="baseline or pass name")
    parser.add_argument("--extra", action="store_true", help="Low rain plus two alternate appearances")
    args = parser.parse_args()
    if not args.candidate.isidentifier():
        parser.error("Invalid pass name")
    game = Game(args.stage, args.godot)
    folder = args.stage / args.candidate
    if args.candidate == "baseline":
        if any(ev.capture.digest(game.game / k) != ev.capture.digest(ev.ROOT / k) for k in TARGETS):
            raise ValueError("Baseline requires a fresh sandbox")
        player(game, folder)
    else:
        pairs(game, folder)
        if "coverage.json" not in ev.read(folder / "review.json")["evidence"]:
            confirm(folder)
        if args.extra and ev.read(folder / "engine.json")["test_exit"] == 0:
            for label, options in [
                ("wet", ("low", "rain")),
                ("alternate", ("alternate", "rain")),
                ("reverse", ("reverse",)),
            ]:
                if f"{label}/{ev.PILOT}.log" in ev.verify(folder, ())["evidence"]:
                    continue
                raid(game, folder / label, ev.PILOT, *options)
                frames = [folder / label / "raid" / ev.PILOT / (n + ".jpg") for n in RAID]
                extend(folder, [*frames, folder / label / (ev.PILOT + ".log")])
            game.check()
