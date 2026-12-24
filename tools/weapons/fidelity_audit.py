"""Audit weapon sources from the repository root. Requires NumPy and Pillow.

Run after import. Optional --measure-dir and --before-dir each take a directory
containing both review.tscn --measure reports (assemblies.json, parts.json),
either in the same folder or under --measure and --parts respectively.
--reviews imports manual observations keyed by id and variant (default if absent).
Re-running preserves these columns. A static or geometry check never grants a pass.

Source counts cover whole GLBs, including hidden meshes. Runtime counts describe
the visible assembled or loose item. Density is the square root of summed UV
triangle area in base-color pixels divided by mapped surface area in square
metres. Reused islands contribute once per face, so this measures sampling scale,
not atlas efficiency. Zero-area UVs can be intentional e.g. palette swatches.
Area percentages use the original triangle centroids. UV2 mask coverage tests
the old wear threshold (x > .14) and potential cavity coverage (y > .2). These
are diagnostics only. Materials with native AO often bypassed UV2 altogether.
map_layout records glTF bindings. MR means the file lacks a native AO binding,
even when the equipment shader reads the packed red channel as occlusion.
SRM identifies the recovered original SLR sheets, whose red channel carries
the scalar dielectric specular response under the equipment shader.
map_files lists images in material order, with C, N, MR, ORM and SRM for base
color, tangent-space normal, metallic-roughness, standard packed response and
the recovered SLR specular/roughness/metallic response respectively.
"""
import argparse
import csv
import io
import json
import math
import re
import struct
from collections import Counter
from functools import cache
from pathlib import Path
from urllib.parse import unquote

import numpy as np
from PIL import Image

BASE = Path("assets/weapons")
HD = Path("assets/weapons_hd")
DOC = Path("Documentation/AssetProduction/Equipment/Fidelity")
REVIEW = ("status", "evidence", "baseline", "changes", "compatibility", "issues")
RUNTIME = ("visible_triangles", "surfaces", "with_tangents", "with_lod", "normal_mapped",
           "missing_material", "geometry_comparison")


def read(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


SLR_SOURCE_MAPS = frozenset(f"{sheet.lower()}_orm.jpg" for sheet in
                            read(Path(__file__).with_name("armory") / "slr_source_materials.json")["sheets"])


def source_specular_map(path):
    return path.parent.resolve() == (BASE / "slr").resolve() and path.name in SLR_SOURCE_MAPS


def bindings():
    """Mirror WeaponModels' special art routing, separate from modular fit rules."""
    attachment = read("data/attachments.json")
    items = read("data/items.json")["items"] | read("data/armory.json")["items"] | attachment["items"]
    paint = Path("scripts/gunsmith/order.gd").read_text(encoding="utf-8")
    paints = json.loads(re.search(r"^const PAINT := (.+)$", paint, re.M)[1])
    for key, item in sorted(items.items()):
        if "weapon" in item:
            w = item["weapon"]
            model = w["model"]
            folder = BASE / model
            meta = folder / "receiver.json"
            if meta.exists():
                path = meta.with_suffix(".glb")
                modules = read(meta)
                for role in ("integrated", "fixed"):
                    for module in modules.get(role, {}):
                        yield key, role, "module", folder / f"{module}.glb", "", ""
            else:
                host = attachment["hosts"].get(f"{model}/{model}", {})
                path = folder / (host.get("glb", model) + ".glb")
                read(folder / f"{model}.json")
                if "glb" in host:
                    yield key, "unsplit", "fallback", folder / f"{model}.glb", "", ""
                scoped = path.with_name(path.stem + "_scoped.glb")
                if scoped.exists():
                    yield key, "scoped", "host", scoped, "", ""
            if key == "rifle_m4_carbine":
                path = BASE / "m4/cransh.scn"
                yield key, "front_sight", "module", folder / "flip_front.glb", "", ""
            if key == "rifle_galil":
                yield key, "ace", "host", folder / "receiver_ace.glb", "", ""
            if key == "rifle_ak47":
                for name in ("zenit_ak47", "zenit_ak47_scoped"):
                    yield key, name, "host", BASE / f"attachments/ak47/{name}.glb", "", ""
                yield key, "hd", "host", HD / "ak47/ak47.glb", "", ""
            if key == "pistol_p9":
                yield key, "motion", "rig", folder / "p9_view.glb", "", ""
            factory = " ".join(w.get("factory", {}).values())
            yield key, "default", "weapon", path, factory, " ".join(filter(None, paints))
        elif "part" in item:
            part = item["part"]
            model = part["model"]
            folder = BASE / part.get("set", part["platform"])
            path = folder / f"{model}.glb"
            meta = read(path.with_suffix(".json"))
            if "companion" in meta:
                yield key, "companion", "module", folder / (meta["companion"]["model"] + ".glb"), "", ""
            if key in ("part_galil_barrel_long", "part_galil_grip_factory", "part_galil_muzzle_factory"):
                yield key, "ace", "module", folder / f"{model}_ace.glb", "", ""
            if key == "part_scope_1_4x":
                # The Galil uses its own version of this shared platform optic.
                yield key, "on_galil", "module", BASE / f"galil/{model}.glb", "", ""
            if key == "part_ar_muzzle_factory":
                yield key, "on_barrel_20", "module", folder / "muzzle_factory_long.glb", "", ""
            if key == "part_ak_muzzle_factory":
                yield key, "on_zenit", "module", BASE / "attachments/ak47/zenit_muzzle_factory.glb", "", ""
            if key in ("part_handguard_m4", "part_stock_m4"):
                path = BASE / "ar15/checkpoint.glb"
            if key in ("part_handguard_m4", "part_stock_m4", "part_ar_grip_factory"):
                yield key, "on_m4", "module", BASE / "m4/cransh.scn", "", ""
            finishes = part.get("finishes", [])
            for name in finishes:
                mat = BASE / f"attachments/shared_materials/{name}.tres"
                if not mat.is_file():
                    raise FileNotFoundError(mat)
            yield key, "default", "part", path, "", " ".join(finishes)


def settings(path):
    return Path(str(path) + ".import").read_text(encoding="utf-8")


@cache
def texture(path):
    with Image.open(path) as image:
        width, height = image.size
    cfg = settings(path)
    compression = {"0": "lossless", "1": "lossy", "2": "VRAM", "3": "uncompressed", "4": "Basis"}
    mode = compression[re.search(r"^compress/mode=(\d+)", cfg, re.M)[1]]
    if "process/normal_map_invert_y=true" in cfg:
        raise ValueError(f"{path}: verify normal direction, importer inverts green")
    mips = "mipmaps/generate=true" in cfg
    return width * height, f"{width}x{height} {mode} " + ("mips" if mips else "no mips")


def image_path(path, image):
    if "uri" in image:
        return (path.parent / unquote(image["uri"])).resolve()
    # Godot's extract-to-file mode strips the last extension in a bufferView label.
    suffix = {"image/png": ".png", "image/jpeg": ".jpg"}[image["mimeType"]]
    return path.parent / (path.stem + "_" + Path(image["name"]).stem + suffix)


def accessor(doc, data, index):
    a = doc["accessors"][index]
    view = doc["bufferViews"][a["bufferView"]]
    if view["buffer"] != 0 or "sparse" in a or a.get("normalized"):
        raise ValueError("Unsupported geometry accessor")
    dtype = np.dtype({5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]])
    n = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    offset = view.get("byteOffset", 0) + a.get("byteOffset", 0)
    stride = view.get("byteStride", n * dtype.itemsize)
    values = np.ndarray((a["count"], n), dtype, data, offset, (stride, dtype.itemsize))
    if not np.isfinite(values).all():
        raise ValueError(f"Non-finite attribute in accessor {index}")
    return values


@cache
def inspect(path):
    if path.suffix == ".scn":
        return {"import": "Godot binary, see runtime metrics", "map_layout": "native scene"}
    cfg = settings(path)
    with path.open("rb") as f:
        magic, version, length, size, kind = struct.unpack("<4sIII4s", f.read(20))
        if (magic, version, length, kind) != (b"glTF", 2, path.stat().st_size, b"JSON"):
            raise ValueError(f"Invalid glTF header: {path}")
        doc = json.loads(f.read(size))
        size, kind = struct.unpack("<I4s", f.read(8))
        data = f.read(size)
        if kind != b"BIN\0" or len(data) != size:
            raise ValueError(f"Invalid glTF buffer: {path}")
    images = [image_path(path, i) for i in doc.get("images", [])]
    maps = [texture(i) for i in images]
    layouts, base_pixels, map_files = Counter(), [], []
    for mat in doc["materials"]:
        pbr = mat.get("pbrMetallicRoughness", {})
        paint = pbr.get("baseColorTexture")
        response = pbr.get("metallicRoughnessTexture")
        ao = mat.get("occlusionTexture")
        if ao and (not response or response["index"] != ao["index"]):
            raise ValueError(f"{path}: separate AO needs custom handling")
        pixels = maps[doc["textures"][paint["index"]]["source"]][0] if paint else 0
        base_pixels.append(pixels)
        layout = "color" if paint else "factors"
        if "normalTexture" in mat:
            layout += "+normal"
        response_role = "ORM" if ao else "MR"
        if response:
            response_path = images[doc["textures"][response["index"]]["source"]]
            if source_specular_map(response_path):
                if ao:
                    raise ValueError(f"{path}: original SLR response must not bind red as AO")
                response_role = "SRM"
            layout += "+" + response_role
        names = []
        for label, binding in (("C", paint), ("N", mat.get("normalTexture")), (response_role, response)):
            if binding:
                index = doc["textures"][binding["index"]]["source"]
                names.append(f"{label}={images[index].name}")
        map_files.append(" ".join(names) or "-")
        layouts[layout] += 1
    # All non-unit scale transforms in this set are uniform. Flag future
    # non-uniform transforms rather than reporting a misleading area density.
    scales = {}
    for node in doc["nodes"]:
        scale = np.abs(node.get("scale", [1, 1, 1]))
        if "matrix" in node or not np.allclose(scale, scale[0]) or (
                "children" in node and not np.isclose(scale[0], 1)):
            raise ValueError(f"{path}: inspect non-uniform or parent scale")
        if "mesh" in node:
            scales[node["mesh"]] = float(scale[0])
    counts = Counter()
    mapped = pixels = area_sum = collapsed = edge = cavity = 0.0
    for index, mesh in enumerate(doc["meshes"]):
        for primitive in mesh["primitives"]:
            if primitive.get("mode", 4) != 4:
                raise ValueError(f"{path}: expected triangle geometry")
            attrs = primitive["attributes"]
            pos, normals, uv = [accessor(doc, data, attrs[k]) for k in ("POSITION", "NORMAL", "TEXCOORD_0")]
            idx = (accessor(doc, data, primitive["indices"]) if "indices" in primitive
                   else np.arange(len(pos))).reshape(-1, 3)
            counts["source_primitives"] += 1
            counts["source_triangles"] += len(idx)
            counts["uv2_primitives"] += "TEXCOORD_1" in attrs
            counts["source_tangents"] += "TANGENT" in attrs
            counts["nonunit_normals"] += int(np.sum(abs(np.linalg.norm(normals, axis=1) - 1) > .01))
            a, b, c = pos[idx.T].astype(float)
            area = np.linalg.norm(np.cross(b - a, c - a), axis=1) * scales[index] ** 2
            area_sum += area.sum()
            if "TEXCOORD_1" in attrs:
                masks = accessor(doc, data, attrs["TEXCOORD_1"])[idx].mean(axis=1)
                edge += area[masks[:, 0] > .14].sum()
                cavity += area[masks[:, 1] > .20].sum()
            counts["degenerate_faces"] += int(np.sum(area < 1e-14))
            base = base_pixels[primitive["material"]]
            if base:
                a, b, c = uv[idx.T].astype(float)
                u, v = b - a, c - a
                coverage = np.abs(u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0])
                counts["collapsed_uv_faces"] += int(np.sum((coverage < 1e-14) & (area >= 1e-14)))
                collapsed += area[coverage < 1e-14].sum()
                pixels += base * coverage.sum()
                mapped += area.sum()
    if counts["source_tangents"] < counts["source_primitives"] and "meshes/ensure_tangents=true" not in cfg:
        raise ValueError(f"{path}: tangent generation disabled")
    return {
        "import": "LOD requested" if "meshes/generate_lods=true" in cfg else "no LOD requested",
        "materials": " / ".join(m["name"] for m in doc["materials"]),
        "map_layout": " ".join(f"{n}x{key}" for key, n in layouts.items()),
        "map_files": " / ".join(map_files),
        "maps": " / ".join(sorted({desc for _, desc in maps})),
        "texels_per_m": round(math.sqrt(pixels / mapped)) if mapped else "",
        "collapsed_uv_area_pct": round(100 * collapsed / mapped, 3) if mapped else "",
        "uv2_edge_area_pct": round(100 * edge / area_sum, 2) if counts["uv2_primitives"] else "",
        "uv2_cavity_area_pct": round(100 * cavity / area_sum, 2) if counts["uv2_primitives"] else "",
        **counts,
    }


def measurements(folder, expected, optional=()):
    if (folder / "assemblies.json").is_file() or (folder / "parts.json").is_file():
        data = read(folder / "assemblies.json") | read(folder / "parts.json")
    else:
        data = read(folder / "--measure/assemblies.json") | read(folder / "--parts/parts.json")
    mismatch = (set(data) ^ expected).difference(optional)
    if mismatch:
        raise ValueError(f"Incomplete or mismatched runtime reports: {sorted(mismatch)}")
    return data


def rows(file):
    with file.open(encoding="utf-8-sig", newline="") as f:
        for row in csv.DictReader(f):
            yield row


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--measure-dir", type=Path)
    parser.add_argument("--before-dir", type=Path)
    parser.add_argument("--reviews", type=Path)
    parser.add_argument("--output", type=Path, default=DOC / "catalog.csv")
    parser.add_argument("--check", action="store_true", help="check for drift without writing")
    args = parser.parse_args()
    if args.before_dir and not args.measure_dir:
        parser.error("--before-dir requires --measure-dir")
    records = list(bindings())
    ids = {key for key, variant, *_ in records if variant == "default"}
    files = {p for root in (BASE, HD) for p in root.rglob("*") if p.suffix in (".glb", ".scn")}
    bound = {row[3] for row in records}
    if bound - files:
        raise FileNotFoundError(sorted(bound - files))
    for path in sorted(files - bound):
        label = path.relative_to(BASE if BASE in path.parents else HD.parent)
        records.append(("", label.as_posix(), "unbound", path, "", ""))
    recovery = DOC / "recovery.csv"
    sources = {row["source"]: row["status"] for row in rows(recovery)} if recovery.exists() else {}
    old = {(r["id"], r["variant"]): r for r in rows(args.output)} if args.output.exists() else {}
    reviews = {(r["id"], r.get("variant") or "default"): r for r in rows(args.reviews)} if args.reviews else {}
    actual = measurements(args.measure_dir, ids) if args.measure_dir else {}
    guns = read("data/items.json")["items"] | read("data/armory.json")["items"]
    split = {w["factory"][slot] for v in guns.values() if (w := v.get("weapon"))
             for slot in w.get("separated_factory", [])}
    before = measurements(args.before_dir, ids, split) if args.before_dir else {}
    result = []
    for key, variant, kind, path, factory, finishes in records:
        identity = key, variant
        previous = old.get(identity, {})
        default = variant == "default"
        row = {"id": key, "variant": variant, "kind": kind, "status": "blocked",
               "evidence": f"gallery.html#{key}" if default else "",
               "baseline": "", "changes": "", "compatibility": "",
               "issues": "No live binding" if not key else "Visual review pending",
               "source": path.as_posix(), "source_status": sources.get(path.as_posix(), "unverified"),
               "factory_parts": factory, "finish_options": finishes, **inspect(path)}
        if previous.get("source") == row["source"]:
            row.update({k: previous[k] for k in REVIEW + RUNTIME if k in previous})
        if actual and default:
            m = actual[key]
            row.update({k: m[k] for k in RUNTIME[1:-1]})
            row["visible_triangles"] = m["triangles"]
            row["geometry_comparison"] = "not compared"
            if key in before:
                same = bool(m.get("geometry")) and m["geometry"] == before[key].get("geometry")
                row["geometry_comparison"] = "identical" if same else "check fingerprints"
            elif before and key in split:
                row["geometry_comparison"] = "new loose item"
        review = reviews.pop(identity, {})
        row.update({k: review[k] for k in REVIEW if k in review})
        if row["status"] not in ("pass", "fail", "blocked"):
            raise ValueError(f"{identity}: unknown visual review status")
        if row["status"] == "pass" and not all(row[k] for k in ("evidence", "baseline", "changes", "compatibility")):
            raise ValueError(f"{identity}: pass needs documented review and compatibility evidence")
        result.append(row)
    if reviews:
        raise ValueError(f"Review has unknown IDs or variants: {list(reviews)}")
    output = io.StringIO()
    columns = list(dict.fromkeys(k for row in result for k in row if k not in RUNTIME)) + list(RUNTIME)
    writer = csv.DictWriter(output, fieldnames=columns, lineterminator="\n")
    writer.writeheader()
    writer.writerows(result)
    if args.check:
        if args.output.read_text(encoding="utf-8") != output.getvalue():
            raise SystemExit("Catalog differs from source audit")
    else:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(output.getvalue(), encoding="utf-8", newline="")
    print(f"{len(ids)} IDs, {len(files)} source files, {len(files-bound)} unbound")
    print("Visual reviews by variant", dict(Counter(row["status"] for row in result)))


if __name__ == "__main__":
    main()
