"""Run at the project root. Compare live GLBs, Godot measurements, fit builds and UI pixels.

Generate only after a bake and review. With --check and no --measure, check the published
capture inputs and outputs without requiring the external capture drive.
"""
import argparse
import csv
import hashlib
import io
import json
import re
import struct
import sys
from collections import Counter, defaultdict
from functools import cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import fidelity_audit as audit

DOC = audit.DOC.parent / "Attachments"
ART = Path("assets/ui/items")
SHARED = audit.BASE / "attachments/shared_materials"
PIPELINE = [
    "tools/icons/bake_item_icons.gd", "scripts/ui/item_icons.gd",
    "scripts/field_os/preview.gd", "scripts/art/item_studio.gd",
    "scripts/art/item_models.gd", "scripts/art/weapon_models.gd",
    "scripts/art/equipment_surface.gd", "shaders/equipment.gdshader",
    "assets/loot/wear/patina.png", "assets/loot/wear/patina.png.import",
]


def packed(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False)


@cache
def sha(path):
    data = path.read_bytes()
    if path.suffix in {".gd", ".gdshader", ".tres", ".json", ".import"}:
        data = data.replace(b"\r\n", b"\n")
    return hashlib.sha256(data).hexdigest()


def digest(files):
    pairs = [(p.as_posix(), sha(p)) for p in sorted(set(files))]
    return hashlib.sha256(packed(pairs).encode()).hexdigest()


def report(file, rows, check):
    stream = io.StringIO()
    writer = csv.DictWriter(stream, list(dict.fromkeys(k for row in rows for k in row)), lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    if check:
        if stream.getvalue() != file.read_text(encoding="utf-8"):
            raise ValueError(f"Stale {file}. Review changed inputs and regenerate affected captures.")
    else:
        file.write_text(stream.getvalue(), encoding="utf-8", newline="\n")


@cache
def mesh_health(path):
    if path.suffix == ".scn":
        return {}, [path]
    with path.open("rb") as f:
        f.seek(12)
        size, _ = struct.unpack("<II", f.read(8))
        gltf = json.loads(f.read(size))
        f.seek(8, 1)
        blob = f.read()
    deps = [path, Path(str(path) + ".import")]
    for item in gltf.get("images", []):
        tex = audit.image_path(path, item).resolve().relative_to(Path.cwd())
        deps.extend([tex, Path(str(tex) + ".import")])
    duplicates = reversed_faces = 0
    for mesh in gltf["meshes"]:
        for prim in mesh["primitives"]:
            attrs = prim["attributes"]
            pos = audit.accessor(gltf, blob, attrs["POSITION"])
            for attribute in attrs.values():
                spec = gltf["accessors"][attribute]
                if spec.get("normalized") and spec["componentType"] in (5121, 5123):
                    # Integer vertex colors have a finite range by construction.
                    if spec["count"] != len(pos):
                        raise ValueError(f"Mismatched vertex colors in {path}")
                    continue
                if len(audit.accessor(gltf, blob, attribute)) != len(pos):
                    raise ValueError(f"Mismatched attributes in {path}")
            idx = (audit.accessor(gltf, blob, prim["indices"]) if "indices" in prim
                   else np.arange(len(pos))).reshape(-1, 3)
            if not len(idx) or idx.max() >= len(pos):
                raise ValueError(f"Invalid triangles in {path}")
            # Compare positions even across UV splits. Opposed sheets may be intentional.
            _, keys = np.unique(pos, axis=0, return_inverse=True)
            ids = np.sort(keys.reshape(-1)[idx], axis=1)
            duplicates += len(ids) - len(np.unique(ids, axis=0))
            a, b, c = pos[idx.T]
            normals = audit.accessor(gltf, blob, attrs["NORMAL"])[idx].mean(axis=1)
            reversed_faces += int((np.sum(np.cross(b-a, c-a)*normals, axis=1) < -1e-12).sum())
    transforms = [{k: node[k] for k in ("name", "translation", "rotation", "scale") if k in node}
                  for node in gltf["nodes"]]
    return dict(meshes=len(gltf["meshes"]), transforms=packed(transforms),
                coincident_triangles=duplicates, winding_flags=reversed_faces), deps


def diagnosis(key):
    if key in ("part_m249_grip", "part_m249_para_grip"):
        return "ORIGINAL_REBUILD", "D01 D07", "major", "Stepped grip and smeared side detail in supplied art. New editable overmould, separate heel and contact wear."
    if key == "part_vzor4":
        return "RESTORE_ORIGINAL", "D02 D04 D05 D08", "major", "Missing glass group and half-size finish. Restored housing, transparent islands and 2K maps."
    if key == "part_l115a3_scope":
        return "RESTORE_ORIGINAL", "D02 D04 D08", "major", "Runtime tube cut removed part of the housing. Separate four glass islands and preserve housing."
    if key in ("part_m200_scope", "part_mag_m200", "part_m200_bipod"):
        return "TARGETED_REPAIR", "D02", "moderate", "Receiver ratio erased relief. Independent exterior budget after intact comparison. Lens faces protected."
    if key == "part_prism_3x":
        return "TARGETED_REPAIR", "D04", "moderate", "Removed a detached 36-face chip from the archived export. See pairs."
    if key in ("part_scope_nv", "part_scope_thermal_exp"):
        return "TARGETED_REPAIR", "D04 D11", "moderate", "Rejoined separated collar ribs in the existing export. See pairs."
    if key.startswith(("part_l115a3_", "part_slr_")) or key in ("part_mag_l115a3", "part_mag_slr"):
        return "RESTORE_ORIGINAL", "D02", "moderate", "Receiver-wide simplification affected accessory edges. Re-export intact selected islands."
    if key in ("part_flash_hider", "part_supp_military", "part_suppressor", "part_grip_folding", "part_afg_jrc3"):
        return "RETAIN", "D06", "moderate", "Retain mesh. Correct displaced presentation on affected hosts. See fit.csv."
    if key == "part_flip_sights":
        return "RETAIN", "D04", "moderate", "Hide duplicate front element only when the companion occupies that position."
    if key == "part_rail_covers":
        return "RETAIN", "D06 D09", "moderate", "Raised and shortened the Vektor mounted cover to clear the sloped body. Revised inspection angle."
    if key in ("part_bipod", "part_reflex_open", "part_ak_zenit_npn2"):
        return "RETAIN", "D09", "minor", "Studio angle obscured part of the silhouette. Revised thumbnail and live inspection pose."
    if key == "part_magnifier_3x":
        return "RETAIN", "D06 D08 D11", "major", "Rebuilt missing M249 visual support. Correct paired sight picture. See ads.md."
    if key in ("part_m249_magnifier", "part_m249_para_magnifier", "part_magnifier_3x"):
        return "RETAIN", "D08 D11", "major", "Retain mesh. Correct paired sight picture. See ads.md."
    return "RETAIN", "", "", "Existing art. Inspect flagged surfaces and fitted views before release."


def validate_image(path, expected):
    with Image.open(path) as im:
        if im.mode != "RGBA" or im.size != expected:
            raise ValueError(f"Wrong format or resolution {path}")
        used = im.getchannel("A").getbbox()
        if not used or min(used[0], used[1], im.width-used[2], im.height-used[3]) < 1:
            raise ValueError(f"Empty or clipped {path}")
        return packed(used)


def sheets(icons):
    font = ImageFont.load_default(size=12)
    for start in range(0, len(icons), 72):
        group = icons[start:start+72]
        board = Image.new("RGB", (8*180, ((len(group)+7)//8)*137), "#1b2023")
        draw = ImageDraw.Draw(board)
        for i, row in enumerate(group):
            x, y = i % 8 * 180, i // 8 * 137
            draw.rectangle((x+3, y+3, x+176, y+101), fill="#3e484e")
            with Image.open(row["icon"]) as im:
                board.paste(im, (x+42, y+4), im)
            draw.text((x+6, y+103), row["id"].removeprefix("part_"), font=font, fill="#f0f3ee")
            draw.text((x+6, y+119), f"{start+i+1:03d}  {row['finish'] or 'factory'}", font=font, fill="#e3bd82")
        board.save(DOC / group[0]["sheet"], lossless=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--measure", type=Path, help="review.tscn reports. Each finish in its own subdirectory.")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if not args.check and not args.measure:
        parser.error("Fresh --measure reports required to publish")
    items = audit.read("data/attachments.json")["items"] | audit.read("data/armory.json")["items"]
    parts = {k: item for k, item in items.items() if "part" in item}
    prior = {(r["id"], r["variant"]): r for r in audit.rows(DOC / "before.csv")}
    recovery = {r["source"]: r for r in audit.rows(audit.DOC / "recovery.csv")}
    migration = Path("scripts/inventory/item_stack.gd").read_text(encoding="utf-8")
    alias = re.findall(r'"([^"]+)":\s*"([^"]+)"', migration.split("const REPLACED_PARTS := {")[1].split("}")[0])
    hosts, counts = defaultdict(set), Counter()
    for row in audit.rows(DOC / "fit.csv"):
        if row["visual"] == "FAIL" or row["screen"] not in ("clear", "integrated"):
            raise ValueError(row)
        hosts[row["part"]].add(row["weapon"])
        counts[row["part"], row["finish"]] += 1
    appearances = [(k, f) for k in sorted(parts) for f in [""] + parts[k]["part"].get("finishes", [])]
    ui = {(r["item"], r["finish"]): r for r in audit.rows(DOC / "compatibility/inventory.csv")}
    if set(appearances) != set(counts) or set(ui) != set(appearances):
        raise ValueError("Registry, fit review and rendered inventory pages disagree")
    saved = {} if args.measure else {(r["id"], r["finish"]): r for r in audit.rows(DOC / "icons.csv")}
    metrics = {}
    for finish in sorted({f for k, f in appearances}):
        if args.measure:
            metrics[finish] = audit.read(args.measure / finish / "parts.json")
        else:
            metrics[finish] = {k: json.loads(r["imported"]) for (k, f), r in saved.items() if f == finish}
    if set(metrics[""]) != set(parts):
        raise ValueError("Missing or extra runtime part")
    catalog, deps = [], defaultdict(list)
    for key, variant, kind, path, _, _ in audit.bindings():
        if key not in parts:
            continue
        definition = parts[key]
        part = definition["part"]
        sidecar = path.with_suffix(".json")
        canonical = audit.BASE / part.get("set", part["platform"]) / (part["model"] + ".json")
        if not sidecar.is_file():
            sidecar = canonical
        before = prior.get((key, variant), {})
        origin = recovery[path.as_posix()]
        health, files = mesh_health(path)
        deps[key].extend(files + [canonical, sidecar])
        action, codes, severity, note = diagnosis(key)
        current = metrics[""][key] if variant == "default" else {}
        catalog.append(dict(
            id=key, name=definition["name"], slot=part["slot"], variant=variant, kind=kind,
            aliases=" ".join(a for a, b in alias if b == key), disposition=action, baseline_codes=codes,
            severity=severity, observation=note, status="BLOCKED", outstanding="Individual fit and visual sign-off",
            source=path.as_posix(), sha256=sha(path), metadata=sidecar.as_posix(),
            sockets_and_pivot=packed(audit.read(sidecar)), properties=packed(definition),
            hosts=" ".join(sorted(hosts[key])), review="pairs/README.md" if key in ("part_prism_3x", "part_scope_nv", "part_scope_thermal_exp")
            else f"proofs/{key}.webp" if action != "RETAIN" else f"before/{key}_quarter.webp",
            prior_source_triangles=before.get("source_triangles", ""), prior_visible_triangles=before.get("visible_triangles", ""),
            prior_observation=before.get("baseline", ""), prior_limit=before.get("issues", ""),
            provenance=origin["status"], download=origin["download"], member=origin["archive_member"],
            source_evidence=origin["evidence"], original_sha256=origin["original_sha256"], rights=origin["rights"],
            editable="tools/weapons/attachments/field_grips.py" if action == "ORIGINAL_REBUILD" else "",
            **audit.inspect(path), **health, **current))
    shared = digest(map(Path, PIPELINE))
    review_path = DOC / "icons-reviewed.csv"
    approvals = {(r["id"], r["finish"], r["sha256"]): r["decision"] for r in audit.rows(review_path)} if review_path.exists() else {}
    icons, seen = [], set()
    for i, (key, finish) in enumerate(appearances):
        runtime = metrics[finish][key]
        if (runtime["warnings"] or runtime["missing_material"] or not runtime["surfaces"]
                or runtime["surfaces"] != runtime["with_tangents"]
                or not np.allclose(runtime["bounds"], metrics[""][key]["bounds"], atol=1e-5)
                or runtime["triangles"] != sum(level[0] for level in runtime["lod_triangles"])
                or any(min(level) < 1 or level != sorted(level, reverse=True) for level in runtime["lod_triangles"])
                or runtime["triangles"] != metrics[""][key]["triangles"]):
            raise ValueError((key, finish, runtime))
        extra = [SHARED / (finish + ext) for ext in (".tres", ".png", ".png.import")] if finish else []
        inputs = packed([shared, digest(deps[key] + extra), parts[key], finish])
        name = key + ("__" + finish if finish else "") + ".png"
        path = ART / "large" / name
        grid = ART / name
        grid_size = tuple(40 * parts[key].get(k, 1) - 4 for k in ("w", "h"))
        if sha(path) in seen:
            raise ValueError(f"Duplicate icon {name}")
        seen.add(sha(path))
        cell = ui[key, finish]
        if cell["resource"] != "res://" + path.as_posix() or not (DOC / "compatibility" / cell["file"]).is_file():
            raise ValueError(f"Incorrect UI path for {name}")
        icons.append(dict(id=key, finish=finish, index=i+1, sheet=f"icons-{i//72+1}.webp", icon=path.as_posix(),
                          footprint="" if finish else grid.as_posix(), frame=validate_image(path, (96, 96)),
                          grid_frame="" if finish else validate_image(grid, grid_size), fit_builds=counts[key, finish],
                          ui_page=cell["file"], column=cell["column"], row=cell["row"], sha256=sha(path),
                          grid_sha256="" if finish else sha(grid), inputs_sha256=hashlib.sha256(inputs.encode()).hexdigest(),
                          imported=packed(runtime), checks="PASS", sheet_visual=approvals.get((key, finish, sha(path)), "BLOCKED")))
    if set(deps) != set(parts):
        raise ValueError("Missing asset binding")
    if not args.check:
        sheets(icons)
    for name in {r["sheet"] for r in icons}:
        if not (DOC / name).exists():
            raise FileNotFoundError(name)
    report(DOC / "catalog.csv", catalog, args.check)
    report(DOC / "icons.csv", icons, args.check)
    print(len(catalog), "bindings", len(icons), "appearances", len(parts), "footprints")
    print(Counter(r["disposition"] for r in catalog if r["variant"] == "default"))


if __name__ == "__main__":
    main()
