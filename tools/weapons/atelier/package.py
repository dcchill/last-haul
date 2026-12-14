"""Write new mesh buffers against a read-only game interface. Never read source vertex buffers."""

import json
import struct
from collections import defaultdict
from pathlib import Path

import bpy
import numpy as np
from evidence import ROOT, write
from mathutils import Matrix, Quaternion, Vector
from subject import FILES, image_uris, route


def contract(path):
    with path.open("rb") as stream:
        magic, version, _, size, kind = struct.unpack("<4sIII4s", stream.read(20))
        if (magic, version, kind) != (b"glTF", 2, b"JSON"):
            raise ValueError(f"Invalid GLB {path}")
        source = json.loads(stream.read(size))
    layout = {k: source[k] for k in ("nodes", "scenes", "scene")}
    layout["meshes"] = [{"name": m["name"], "primitives": []} for m in source["meshes"]]
    layout["materials"] = [{"name": m["name"]} for m in source["materials"]]
    return layout


def transforms(doc, offset, sideways=False):
    result = {}

    def visit(index, parent):
        node = doc["nodes"][index]
        x, y, z, w = node.get("rotation", [0, 0, 0, 1])
        local = Matrix.LocRotScale(
            Vector(node.get("translation", [0, 0, 0])),
            Quaternion((w, x, y, z)).normalized(),
            Vector(node.get("scale", [1, 1, 1])),
        )
        if "matrix" in node or any(s <= 0 for s in node.get("scale", [1, 1, 1])):
            raise ValueError("Expected positive TRS in the game contract")
        world = parent @ local
        if "mesh" in node:
            result[node["name"]] = (node["mesh"], np.array(world))
        for child in node.get("children", []):
            visit(child, world)

    parent = Matrix.Translation(Vector((offset[2], offset[1], -offset[0])))
    if sideways:
        parent = parent @ Matrix.Rotation(np.pi / 2, 4, "Y")
    for i in doc["scenes"][doc["scene"]]["nodes"]:
        visit(i, parent)
    return result


def corners(obj):
    """Evaluate MikkTSpace on a copy. The original editable faces stay in the blend."""
    import bmesh

    mesh = obj.data.copy()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4], ngon_method="EAR_CLIP")
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    mesh.calc_loop_triangles()
    mesh.calc_tangents(uvmap="UVMap")
    if len(mesh.loop_triangles) != obj["triangles"]:
        raise ValueError("Triangle loss during tessellation")
    rows = []
    for loop in mesh.loops:
        p = mesh.vertices[loop.vertex_index].co
        n = loop.normal
        t = loop.tangent
        u, v = mesh.uv_layers[0].data[loop.index].uv
        wear, cavity = mesh.uv_layers[1].data[loop.index].uv
        # Blender Z-up to glTF Y-up. Flip tangent handedness with the V coordinate.
        rows.append(
            [p.x, p.z, -p.y, n.x, n.z, -n.y, t.x, t.z, -t.y, -loop.bitangent_sign, u, 1 - v, wear, 1 - cavity]
        )
    triangles = np.array([list(t.loops) for t in mesh.loop_triangles])
    bpy.data.meshes.remove(mesh)
    arr = np.array(rows)[triangles.flatten()]
    if not np.isfinite(arr).all() or np.min(np.linalg.norm(arr[:, 6:9], axis=1)) < 0.99:
        raise ValueError(f"Invalid corner data for {obj.name}")
    return arr


class Buffer:
    """Index only byte-identical corners per surface. No positional weld or decimation."""

    def __init__(self, doc):
        self.doc = doc
        self.blob = bytearray()
        doc.update(
            asset={"generator": "Last Haul exterior studio", "version": "2.0"}, accessors=[], bufferViews=[]
        )

    def array(self, array, positions=False):
        index = array.ndim == 1
        data = np.ascontiguousarray(array, dtype="<u4" if index else "<f4")
        views, accessors = self.doc["bufferViews"], self.doc["accessors"]
        attrs = {
            "bufferView": len(views),
            "componentType": 5125 if index else 5126,
            "count": len(array),
            "type": "SCALAR" if index else f"VEC{array.shape[1]}",
        }
        if positions:
            attrs.update(min=data.min(0).tolist(), max=data.max(0).tolist())
        views.append(
            {
                "buffer": 0,
                "byteOffset": len(self.blob),
                "byteLength": data.nbytes,
                "target": 34963 if index else 34962,
            }
        )
        self.blob.extend(data.tobytes())
        accessors.append(attrs)
        return len(accessors) - 1

    def surface(self, source, world, material):
        block = source.copy()
        linear, delta = world[:3, :3], world[:3, 3]
        inv = np.linalg.inv(linear)
        block[:, :3] = (source[:, :3] - delta) @ inv.T
        for start, xf in [(3, linear), (6, inv.T)]:
            basis = source[:, start : start + 3] @ xf
            block[:, start : start + 3] = basis / np.linalg.norm(basis, axis=1, keepdims=True)
        # Preserve every triangle in order, including one-off and UV-split details.
        raw = np.ascontiguousarray(block, dtype="<f4")
        _, unique, idx = np.unique(
            raw.view(np.dtype((np.void, raw.strides[0]))).ravel(), return_index=True, return_inverse=True
        )
        packed = raw[unique]
        if packed[idx].tobytes() != raw.tobytes():
            raise ValueError("Non-lossless indexing")
        back = packed[idx, :3] @ linear.T + delta
        error = np.max(np.abs(back - source[:, :3]))
        if error > 1e-6:
            raise ValueError("Export moved a region out of place")
        attrs = {
            key: self.array(packed[:, i:j], i == 0)
            for key, i, j in [
                ("POSITION", 0, 3),
                ("NORMAL", 3, 6),
                ("TANGENT", 6, 10),
                ("TEXCOORD_0", 10, 12),
                ("TEXCOORD_1", 12, 14),
            ]
        }
        return (
            {"attributes": attrs, "indices": self.array(idx), "material": material},
            len(unique),
            float(error),
        )

    def save(self, path):
        self.doc["buffers"] = [{"byteLength": len(self.blob)}]
        payload = json.dumps(self.doc, separators=(",", ":")).encode()
        payload += b" " * (-len(payload) % 4)
        path.parent.mkdir(parents=True, exist_ok=True)
        with path.open("xb") as f:
            f.write(
                struct.pack("<4sIII4s", b"glTF", 2, len(payload) + len(self.blob) + 28, len(payload), b"JSON")
            )
            f.write(payload)
            f.write(struct.pack("<I4s", len(self.blob), b"BIN\0"))
            f.write(self.blob)


def export(art, folder, files=FILES, adapter=None):
    art_data = {obj.name: corners(obj) for obj in art.objects}
    if len(art_data) != len(art.report):
        raise ValueError("Missing or duplicated region")
    results = {}
    for stem, layout in files.items():
        base = Path("assets/weapons")
        path = base / (stem + ".glb")
        meta = base / (stem.removesuffix("_split") + ".json")
        doc = contract(ROOT / path)
        nodes = adapter.transforms(stem, doc) if adapter else transforms(doc, read_origin(ROOT / meta))
        names = [m["name"] for m in doc["materials"]]
        for m in doc["materials"]:
            m.update(
                pbrMetallicRoughness={
                    "baseColorTexture": {"index": 0},
                    "metallicRoughnessTexture": {"index": 1},
                    "metallicFactor": 1.0,
                    "roughnessFactor": 1.0,
                },
                occlusionTexture={"index": 1},
                normalTexture={"index": 2},
            )
        doc["images"] = [{"uri": uri} for uri in (adapter.image_uris(stem) if adapter else image_uris(stem))]
        doc["textures"] = [{"source": i} for i in range(3)]
        groups = defaultdict(list)
        for key, row in art.report.items():
            if adapter:
                target = adapter.target(stem, row, doc)
                if target:
                    groups[target].append(key)
                continue
            node = route(row, layout)
            if node is None:
                continue
            groups[node, row["finish"]].append(key)
        if set(nodes) != {key[0] for key in groups}:
            raise ValueError(
                f"Incomplete node contract for {stem}: {set(nodes) ^ {key[0] for key in groups}}"
            )
        buffer = Buffer(doc)
        count = used = 0
        deviation = 0
        for (node, finish), keys in groups.items():
            index, world = nodes[node]
            src = np.concatenate([art_data[k] for k in keys])
            primitive, n, error = buffer.surface(src, world, names.index(finish))
            doc["meshes"][index]["primitives"].append(primitive)
            count += len(src)
            used += n
            deviation = max(deviation, error)
        buffer.save(folder / path)
        if contract(folder / path) != contract(ROOT / path):
            raise ValueError(f"Game interface changed for {stem}")
        results[stem] = {
            "triangles": count // 3,
            "corners": count,
            "indexed_vertices": used,
            "max_position_error": deviation,
            "surfaces": len(groups),
            "regions": [k for group in groups.values() for k in group],
        }
    write(folder / "exports.json", results)
    return results


def read_origin(path):
    return json.loads(path.read_text(encoding="utf8"))["origin"]
