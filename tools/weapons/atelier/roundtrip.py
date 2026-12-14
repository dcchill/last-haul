"""Compare staged GLB triangles with their original regions in the editable Blender scene."""

import argparse
import json
import struct
from urllib.parse import unquote

import bpy
import evidence as ev
import numpy as np
from forms import check_sides
from package import FILES, contract, corners, read_origin, transforms
from subject import WHOLE_GROUP


def decode(path):
    """Reader for this writer's tightly packed, uncompressed, indexed data."""
    blob = path.read_bytes()
    magic, version, total, size, kind = struct.unpack_from("<4sIII4s", blob)
    start = 20 + size
    length, tag = struct.unpack_from("<I4s", blob, start)
    if (magic, version, total, kind, tag) != (
        b"glTF",
        2,
        len(blob),
        b"JSON",
        b"BIN\0",
    ) or length + start + 8 != len(blob):
        raise ValueError(f"Damaged container {path}")
    doc = json.loads(blob[20:start])

    def array(i):
        a = doc["accessors"][i]
        view = doc["bufferViews"][a["bufferView"]]
        cols = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        if view["byteLength"] != 4 * a["count"] * cols:
            raise ValueError("Unexpected attribute layout")
        dtype = {5125: "<u4", 5126: "<f4"}[a["componentType"]]
        return np.frombuffer(
            blob, dtype=dtype, count=cols * a["count"], offset=start + 8 + view["byteOffset"]
        ).reshape((-1, cols))

    return doc, array


def verify_glbs(out, adapter=None):
    if adapter is None:
        ev.verify(out, ())
    bpy.ops.wm.open_mainfile(filepath=str(out / "study.blend"), use_scripts=False, load_ui=False)
    manifest = ev.read(out / "components.json")
    objects = {o.name: o for o in bpy.context.scene.objects}
    if objects.keys() != manifest.keys() or any(o.type != "MESH" or o.modifiers for o in objects.values()):
        raise ValueError("Missing, modified or extra art region")
    for key, obj in objects.items():
        row = manifest[key]
        if any(obj.get(k) != v for k, v in row.items()):
            raise ValueError(f"Region assignment changed {key}")
        check_sides(
            [tuple(v.co) for v in obj.data.vertices],
            row["symmetry"],
            row["side"],
            row["approved_for_symmetry"],
        )
    original = {key: corners(obj) for key, obj in objects.items()}
    metrics = {}
    for stem, mode in (adapter.files if adapter else FILES).items():
        root = out / "assets/weapons"
        path = root / (stem + ".glb")
        game = ev.ROOT / "assets/weapons"
        doc, array = decode(path)
        if contract(path) != contract(game / (stem + ".glb")) or doc.get("cameras"):
            raise ValueError(f"Layout changed in {stem}")
        meta = game / (stem.removesuffix("_split") + ".json")
        nodes = adapter.transforms(stem, doc) if adapter else transforms(doc, read_origin(meta))
        expected = {}
        for key, row in manifest.items():
            if adapter:
                target = adapter.target(stem, row, doc)
                if target:
                    expected.setdefault(target, []).append(key)
                continue
            node = row["node"]
            if mode == "whole" and node.startswith("F_"):
                node = WHOLE_GROUP
            elif mode not in ("whole", "split"):
                if node != mode:
                    continue
                node = row["companion"]
            expected.setdefault((node, row["finish"]), []).append(key)
        for image in doc["images"]:
            dest = (path.parent / unquote(image["uri"])).resolve()
            if not dest.is_relative_to(root) or not dest.is_file():
                raise ValueError(f"Invalid texture {dest}")
        error = 0
        regions = []
        for node, (index, world) in nodes.items():
            for group in doc["meshes"][index]["primitives"]:
                finish = doc["materials"][group["material"]]["name"]
                keys = expected.pop((node, finish))
                regions.extend(keys)
                source = np.concatenate([original[k] for k in keys])
                indices = array(group["indices"]).ravel()
                attrs = group["attributes"]
                data = np.column_stack(
                    [
                        array(attrs[name])
                        for name in ("POSITION", "NORMAL", "TANGENT", "TEXCOORD_0", "TEXCOORD_1")
                    ]
                )[indices].astype(float)
                if source.shape != data.shape or not np.isfinite(data).all():
                    raise ValueError(f"Lost or duplicated geometry in {node}")
                linear = world[:3, :3]
                data[:, :3] = data[:, :3] @ linear.T + world[:3, 3]
                for i, matrix in ((3, np.linalg.inv(linear)), (6, linear.T)):
                    basis = data[:, i : i + 3] @ matrix
                    data[:, i : i + 3] = basis / np.linalg.norm(basis, axis=1, keepdims=True)
                error = max(error, float(np.max(np.abs(data[:, :3] - source[:, :3]))))
                if not np.allclose(data, source, rtol=0, atol=1e-6):
                    raise ValueError(f"GLB corner, side, tangent or UV changed in {node}")
        if expected:
            raise ValueError(f"Lost regions {expected}")
        metrics[stem] = {
            "regions": len(regions),
            "max_position_error": error,
            "left_only": sum(manifest[k]["side"] == "left" for k in regions),
            "right_only": sum(manifest[k]["side"] == "right" for k in regions),
        }
    ev.write(out / "roundtrip.json", metrics)
    print(metrics)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=ev.external)
    verify_glbs(parser.parse_args().folder)
