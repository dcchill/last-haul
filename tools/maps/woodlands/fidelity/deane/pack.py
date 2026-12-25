"""Pack decoded tevy static meshes at the surveyed Deane pivots. See README."""

import hashlib
import io
import json
import struct
import sys
from collections import defaultdict
from pathlib import Path

import numpy as np
from PIL import Image

SOURCES = json.loads(Path(__file__).with_name("sources.json").read_text())
# Overall envelope of the old fitted fleet including its bumpers and mirrors.
FLEET = {
    "family-sedan": (2.06, 1.413, 4.57),
    "delivery-van": (2.268, 2.5185, 5.536),
    "pickup-truck": (2.236, 1.947, 5.816),
}


class Source:
    def __init__(self, folder, name):
        self.name = name
        original = (folder / (name + ".glb")).read_bytes()
        assert hashlib.sha256(original).hexdigest() == SOURCES[name]["sha256"]
        raw = (folder / (name + "-plain.glb")).read_bytes()
        size = struct.unpack_from("<I", raw, 12)[0]
        self.doc = json.loads(raw[20 : 20 + size])
        self.data = raw[28 + size :]
        assert all(set(n) <= {"mesh", "name"} for n in self.doc["nodes"])
        assert len(self.doc["nodes"]) == len(self.doc["meshes"])

    def array(self, index):
        a = self.doc["accessors"][index]
        v = self.doc["bufferViews"][a["bufferView"]]
        count = 1 if a["type"] == "SCALAR" else int(a["type"][-1])
        dtype = np.dtype(
            {5126: "<f4", 5123: "<u2", 5125: "<u4", 5121: "u1"}[a["componentType"]]
        )
        return np.ndarray(
            (a["count"], count),
            dtype,
            buffer=self.data,
            offset=a.get("byteOffset", 0) + v.get("byteOffset", 0),
            strides=(v.get("byteStride", dtype.itemsize * count), dtype.itemsize),
        )

    def image(self, index):
        image = self.doc["images"][self.doc["textures"][index]["source"]]
        view = self.doc["bufferViews"][image["bufferView"]]
        start = view.get("byteOffset", 0)
        return Image.open(
            io.BytesIO(self.data[start : start + view["byteLength"]])
        ).convert("RGBA")


class Asset:
    def __init__(self, folder, name, raw):
        self.folder, self.name, self.raw = folder, name, raw
        self.doc = {
            "asset": {
                "version": "2.0",
                "copyright": "CC0 1.0 tevy.dev, adapted for Last Haul",
            },
            "accessors": [],
            "bufferViews": [],
            "materials": [],
            "images": [],
            "textures": [],
            "meshes": [],
            "nodes": [],
        }
        self.buffer = bytearray()
        self.maps = {}

    def push(self, key, value):
        self.doc[key].append(value)
        return len(self.doc[key]) - 1

    def accessor(self, values):
        assert np.isfinite(values).all()
        data = values.tobytes()
        view = self.push(
            "bufferViews",
            {"buffer": 0, "byteOffset": len(self.buffer), "byteLength": len(data)},
        )
        self.buffer.extend(data)
        self.buffer.extend(bytes(-len(data) % 4))
        return self.push(
            "accessors",
            {
                "bufferView": view,
                "componentType": 5126 if values.dtype.kind == "f" else 5125,
                "count": len(values),
                "type": ["", "SCALAR", "VEC2", "VEC3", "VEC4"][values.shape[1]],
                "min": values.min(0).tolist(),
                "max": values.max(0).tolist(),
            },
        )

    def texture(self, source, index, usage):
        key = (source.name, index)
        if key not in self.maps:
            image = source.image(index)
            if not self.raw:
                # Keep the shaft grain and normal at 2K, reduce the overhead
                # transformer atlas, tyre and occlusion data at their screen size.
                limit = 2048 if usage == "pole_shaft" else 1024
                if usage == "tire":
                    limit = 512
                image.thumbnail((limit, limit), Image.Resampling.LANCZOS)
            stem = f"{source.name}_{index}"
            if image.getextrema()[3][0] < 255:
                name = stem + ".png"
                image.save(self.folder / name)
            else:
                name = stem + ".jpg"
                image.convert("RGB").save(self.folder / name, quality=96, subsampling=0)
            self.maps[key] = self.push(
                "textures", {"source": self.push("images", {"uri": name})}
            )
        return {"index": self.maps[key]}

    def material(self, source, original):
        name = original["name"]
        pbr = original["pbrMetallicRoughness"]
        color = pbr.get("baseColorFactor", [1, 1, 1, 1])[:3]
        rough = pbr.get("roughnessFactor", 1)
        metal = pbr.get("metallicFactor", 1)
        role = name
        alpha = 1.0
        if name == "plate":
            color = [0.72, 0.72, 0.7]
        elif name in ("glass", "lens", "lens_red"):
            alpha = 0.32 if name == "glass" else 0.19
            rough = 0.19
            if name == "lens":
                color = [0.17, 0.19, 0.21]
            if name == "glass":
                color = [0.085, 0.118, 0.125]
        elif name.startswith("paint"):
            role = "coachwork"
            color = [1, 1, 1]
            metal, rough = 0.24, 0.43
        elif name in ("light_front", "light_front_body", "projector"):
            color = [0.23, 0.25, 0.26]
        elif name.startswith("lamp_") and source.name == "walk-signal":
            # Keep the two unlit dot masks and discard their powered variants.
            rough = 0.35
        elif name.startswith("wire_") or name == "cable_black":
            role, metal, rough = "conductor", 0.48, 0.56
        elif source.name in FLEET and name != "tire" and not self.raw:
            # Same finish class, different pigment. Retain the individual
            # albedos as linear vertex colours, including lamps and upholstery.
            if metal > 0.65:
                color = [v * 0.53 for v in color]
                role, metal, rough = "brightwork", 0.9, 0.29
            elif rough < 0.36:
                role, metal, rough = "lens_trim", 0.08, 0.24
            else:
                role, metal, rough = "rubber_trim", 0.02, 0.73
        params = {
            "metallicFactor": metal,
            "roughnessFactor": rough,
            "baseColorFactor": [1, 1, 1, alpha],
        }
        mat = {
            "name": role,
            "pbrMetallicRoughness": params,
            "doubleSided": original.get("doubleSided", False),
        }
        if original.get("alphaMode") == "MASK":
            mat.update(alphaMode="MASK", alphaCutoff=0.50)
        if alpha < 1:
            mat["alphaMode"] = "BLEND"
        for owner, target, slot in [
            (original, mat, "normalTexture"),
            (original, mat, "occlusionTexture"),
            (pbr, params, "baseColorTexture"),
            (pbr, params, "metallicRoughnessTexture"),
        ]:
            if slot in owner:
                target[slot] = self.texture(source, owner[slot]["index"], role)
        return mat, color

    def add(self, source, name, through=False):
        groups = defaultdict(list)
        materials = {}
        tris = 0
        for m in source.doc["meshes"]:
            for s in m["primitives"]:
                src = source.doc["materials"][s["material"]]
                slot = src["name"]
                a = s["attributes"]
                pos = source.array(a["POSITION"])
                normals = source.array(a["NORMAL"])
                faces = source.array(s["indices"]).reshape(-1, 3)
                tris += len(faces)
                if source.name == "shopping-trolley-set":
                    if "row" in m["name"] or m["name"].startswith("baskets") != (
                        name == "baskets"
                    ):
                        continue
                    pos = pos + (
                        [-0.8, 0, 0.25] if name == "baskets" else [0.75, 0, -0.0485]
                    )
                if slot == "strand_galv":
                    continue  # no guy across the sidewalk
                if slot == "pole_hw":
                    faces = faces[
                        pos[faces, 2].max(1) < 1.5
                    ]  # matching detached ground anchor
                    if through:
                        y = pos[faces, 1].mean(1)
                        faces = faces[(y >= 9.01) | (y < 6.4)]
                elif through and slot != "pole_shaft":
                    continue
                mat, rgb = self.material(source, src)
                key = json.dumps(mat)
                if self.raw:
                    key += str(len(groups))
                materials[key] = mat
                uv = (
                    source.array(a["TEXCOORD_0"])
                    if "TEXCOORD_0" in a
                    else np.zeros((len(pos), 2))
                )
                if slot == "plate":
                    uv = np.zeros((len(pos), 2))
                    for sign in [-1, 1]:
                        side = pos[:, 2] * sign > 0
                        u = pos[side, 0] * sign
                        y = pos[side, 1]
                        uv[side, 0] = 0.002 + 0.246 * (u - u.min()) / np.ptp(u)
                        uv[side, 1] = 0.252 + 0.1835 * (y.max() - y) / np.ptp(y)
                data = np.column_stack(
                    (pos, normals, uv, np.broadcast_to(rgb, pos.shape))
                ).astype("<f4")
                groups[key].append((data, faces))
        if source.name in FLEET:
            points = np.concatenate(
                [a[:, :3] for parts in groups.values() for a, _ in parts]
            )
            assert abs(points[:, 1].min()) < 0.01, "Wheel transforms were lost"
            center = (points.min(0) + points.max(0)) * 0.5
            center[1] = 0.004
            scale = FLEET[source.name] / np.ptp(points, axis=0)
        primitives = []
        for key, parts in groups.items():
            offsets = np.cumsum([0] + [len(a) for a, _ in parts])
            data = np.concatenate([a for a, _ in parts])
            faces = np.concatenate(
                [f.astype(np.int64) + i for (_, f), i in zip(parts, offsets)]
            )
            if source.name in FLEET:
                data[:, :3] = (data[:, :3] - center) * scale
                data[:, 3:6] /= scale
                if source.name != "family-sedan":
                    data[:, [0, 2, 3, 5]] = data[:, [2, 0, 5, 3]] * [1, -1, 1, -1]
            # Remove zero-area triangles left by quantization, then discard
            # unreferenced vertices. Preserve UV seams and hard normals.
            if not self.raw:
                p, q, r = data[faces, :3].transpose(1, 0, 2)
                faces = faces[np.linalg.norm(np.cross(q - p, r - p), axis=1) > 1e-10]
            indices, remap = np.unique(faces.flatten(), return_inverse=True)
            data = data[indices]
            data[:, 3:6] /= np.maximum(
                np.linalg.norm(data[:, 3:6], axis=1, keepdims=True), 1.0e-8
            )
            attr = {
                "POSITION": self.accessor(data[:, :3]),
                "NORMAL": self.accessor(data[:, 3:6]),
            }
            if data[:, 6:8].any():
                attr["TEXCOORD_0"] = self.accessor(data[:, 6:8])
            if not (data[:, 8:] == 1).all():
                attr["COLOR_0"] = self.accessor(data[:, 8:])
            material = materials[key]
            if material not in self.doc["materials"]:
                self.push("materials", material)
            primitives.append(
                {
                    "attributes": attr,
                    "indices": self.accessor(remap.astype("<u4").reshape(-1, 1)),
                    "material": self.doc["materials"].index(material),
                }
            )
        self.push(
            "nodes",
            {
                "name": name,
                "mesh": self.push("meshes", {"name": name, "primitives": primitives}),
            },
        )
        print(
            name,
            tris,
            sum(self.doc["accessors"][p["indices"]]["count"] for p in primitives) // 3,
            len(primitives),
        )

    def save(self):
        self.doc.update(
            buffers=[{"byteLength": len(self.buffer)}],
            scene=0,
            scenes=[{"nodes": list(range(len(self.doc["nodes"])))}],
        )
        desc = json.dumps(self.doc, separators=(",", ":")).encode()
        desc += b" " * (-len(desc) % 4)
        (self.folder / (self.name + ".glb")).write_bytes(
            struct.pack(
                "<4sIII4s",
                b"glTF",
                2,
                28 + len(desc) + len(self.buffer),
                len(desc),
                b"JSON",
            )
            + desc
            + struct.pack("<I4s", len(self.buffer), b"BIN\0")
            + self.buffer
        )


if __name__ == "__main__":
    out = Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    pack = Asset(out, "deane", "--raw" in sys.argv)
    for slug, node in zip(
        ["walk-signal", "transformer-utility-pole", *FLEET],
        ["crossing", "transformer", "saloon", "panel_van", "crew"],
    ):
        source = Source(Path(sys.argv[1]), slug)
        pack.add(source, node)
        if node == "transformer":
            pack.add(source, "line_post", True)
    source = Source(Path(sys.argv[1]), "shopping-trolley-set")
    pack.add(source, "cart")
    pack.add(source, "baskets")
    pack.save()
