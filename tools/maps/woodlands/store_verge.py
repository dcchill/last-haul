"""Prepare CC0 Poly Haven models for the Cove store. See assets/terrain/cove/CREDITS.md.

Run python store_verge.py CACHE with numpy, pillow, scipy and meshoptimizer.
The input cache holds the 1k glTF, buffer, textures and separate alpha masks.
The game imports the compact metre-scale meshes and VRAM textures directly.
"""

import hashlib
import json
import struct
import subprocess
import sys
from pathlib import Path

import meshoptimizer
import numpy as np
from PIL import Image
from scipy import sparse
from scipy.spatial.transform import Rotation

TARGET = Path(__file__).resolve().parents[3] / "assets/terrain/cove/store_verge"
ASSETS = {
    "fir_tree_01": ("fir", [0, 1]),
    "fern_02": ("fern", [0, 1, 2, 3]),
    "grass_medium_02": ("grass", [0, 2, 3, 4]),
    "shrub_02": ("shrub", [0, 1, 2, 3]),
    "nettle_plant": ("nettle", [0, 4, 5]),
}


def source(cache, key):
    root = cache / key
    manifest = cache / (key + ".json")
    if not manifest.exists():
        subprocess.run(
            [
                "curl",
                "-A",
                "LastHaul/1.0 local production",
                "-fsSL",
                "https://api.polyhaven.com/files/" + key,
                "-o",
                manifest,
            ],
            check=True,
        )
    files = json.loads(manifest.read_text())
    gltf = files["gltf"]["1k"]["gltf"]
    mask = files["twig_alpha" if key == "fir_tree_01" else "Alpha"]["1k"]["png"]
    for name, info in {key + ".gltf": gltf, "alpha.png": mask, **gltf["include"]}.items():
        path = root / name
        if not path.exists():
            path.parent.mkdir(exist_ok=True, parents=True)
            subprocess.run(
                ["curl", "-A", "LastHaul/1.0 local production", "-fsSL", info["url"], "-o", path],
                check=True,
            )
        if hashlib.md5(path.read_bytes()).hexdigest() != info["md5"]:
            raise ValueError(f"Unexpected file contents {path}")
    return json.loads((root / (key + ".gltf")).read_text()), (root / (key + ".bin")).read_bytes()


def read(doc, data, i):
    a = doc["accessors"][i]
    v = doc["bufferViews"][a["bufferView"]]
    width = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
    dtype = {5123: np.uint16, 5125: np.uint32, 5126: np.float32}[a["componentType"]]
    return np.ndarray(
        (a["count"], width),
        dtype=dtype,
        buffer=data,
        offset=v.get("byteOffset", 0) + a.get("byteOffset", 0),
    )


def normalize(x):
    return x / np.maximum(1e-8, np.linalg.norm(x, axis=-1, keepdims=True))


def sprays(v, uv, faces):
    """Fit the source's photographed needle sprays to each modelled terminal twig.

    The raw models contain millions of individual needles. Separate these from
    the tapered stems by component topology. Use each stem's own bark UV to
    find its base and tip, keeping natural growth direction and asymmetry.
    """
    a, b, c = faces.T
    edges = sparse.coo_matrix((np.ones(a.size * 2), (np.r_[a, b], np.r_[b, c])), shape=(len(v), len(v)))
    _, group = sparse.csgraph.connected_components(edges, directed=False)
    sizes = np.bincount(group)
    mask = sizes[group] > 6
    order = np.flatnonzero(mask)[np.argsort(group[mask], kind="stable")]
    stems = np.split(order, np.cumsum(sizes[sizes > 6])[:-1])
    starts = np.array([v[s[uv[s, 1].argmax()]] for s in stems])
    ends = np.array([v[s[uv[s, 1].argmin()]] for s in stems])
    direction = ends - starts
    length = np.linalg.norm(direction, axis=1, keepdims=True)
    axis = normalize(direction)
    lateral = normalize(np.cross(axis, [0.0, 1.0, 0.0]))
    up = np.cross(axis, lateral)
    rng = np.random.default_rng(634)
    roll = rng.uniform(-0.58, 0.58, size=(len(stems), 1))
    across = np.cos(roll) * lateral + np.sin(roll) * up
    normal = normalize(np.cross(axis, across))
    width = np.clip(0.44 * length, 0.09, 0.27)
    base = starts - 0.06 * direction
    tip = ends + 0.14 * direction
    # Two offset faces on alternate axes keep each spray legible from below.
    verts, normals = [], []
    for span, n in [(across, normal), (normal, across)]:
        offset = span * width
        verts.extend([base - offset, base + offset, tip + offset, tip - offset])
        normals.extend([normalize(n * 0.34 + [0, 0.69, 0] + axis * 0.48)] * 4)
    pos = np.stack(verts, axis=1).reshape(-1, 3)
    norm = np.stack(normals, axis=1).reshape(-1, 3)
    # Rectangles on fir_tree_01_twig, separating the three and five tip scans.
    panels = [[0.309, 0.795, 0.634, 0.403], [0.65, 0.846, 0.949, 0.433]]
    coords = np.tile(
        [pair for x, y, u, w in panels for pair in ((x, y), (u, y), (u, w), (x, w))], (len(stems), 1)
    )
    indices = np.arange(len(stems) * 2)[:, None] * 4 + np.array([0, 1, 2, 0, 2, 3])
    return pos, norm, coords, indices.reshape(-1, 3)


def simplify(v, n, uv, indices, target):
    faces = np.ascontiguousarray(indices.ravel(), dtype=np.uint32)
    dst = np.empty_like(faces)
    count = meshoptimizer.simplify(
        dst,
        faces,
        np.ascontiguousarray(v, dtype=np.float32),
        target_index_count=target * 3,
        target_error=0.01,
    )
    keep, inverse = np.unique(dst[:count], return_inverse=True)
    return v[keep], n[keep], uv[keep], inverse.reshape(-1, 3)


def export(cache):
    asset = {
        "asset": {"version": "2.0"},
        "scenes": [{"nodes": []}],
        "scene": 0,
        "nodes": [],
        "meshes": [],
        "accessors": [],
        "bufferViews": [],
        "materials": [],
    }
    data = bytearray()
    names = []

    def write(array, vertex=True):
        a = np.ascontiguousarray(array, dtype="<f4" if vertex else "<u4")
        accessor = {
            "bufferView": len(asset["bufferViews"]),
            "componentType": 5126 if vertex else 5125,
            "count": len(a),
            "type": "VEC" + str(a.shape[1]) if vertex else "SCALAR",
        }
        if vertex:
            accessor.update(min=a.min(axis=0).tolist(), max=a.max(axis=0).tolist())
        asset["accessors"].append(accessor)
        asset["bufferViews"].append({"buffer": 0, "byteOffset": len(data), "byteLength": a.nbytes})
        data.extend(a.tobytes())
        return len(asset["accessors"]) - 1

    for key, (family, selection) in ASSETS.items():
        doc, raw = source(cache, key)
        triangles = 0
        for variant, index in enumerate(selection):
            node = doc["nodes"][index]
            rot = Rotation.from_quat(node.get("rotation", [0, 0, 0, 1]))
            primitives = []
            for part in doc["meshes"][node["mesh"]]["primitives"]:
                attr = part["attributes"]
                v = rot.apply(read(doc, raw, attr["POSITION"]))
                n = rot.apply(read(doc, raw, attr["NORMAL"]))
                uv = read(doc, raw, attr["TEXCOORD_0"])
                ids = read(doc, raw, part["indices"]).reshape(-1, 3)
                mat = doc["materials"][part["material"]]
                name = mat["name"]
                if name.endswith("_dead_branches"):
                    name = "fir_tree_01_bark"  # source uses identical maps for dead wood
                if name not in names:
                    names.append(name)
                    asset["materials"].append({"name": name})
                    pbr = mat["pbrMetallicRoughness"]
                    for slot, binding in [
                        ("color", pbr["baseColorTexture"]),
                        ("normal", mat["normalTexture"]),
                        ("arm", pbr["metallicRoughnessTexture"]),
                    ]:
                        image = doc["images"][doc["textures"][binding["index"]]["source"]]
                        path = cache / key / image["uri"]
                        path_out = TARGET / (name + "_" + slot)
                        if slot == "color" and "alphaMode" in mat:
                            rgb = Image.open(path)
                            rgb.putalpha(Image.open(cache / key / "alpha.png").convert("L"))
                            rgb.save(path_out.with_suffix(".png"))
                        else:
                            path_out.with_suffix(".jpg").write_bytes(path.read_bytes())
                if name.endswith("_twig"):
                    v, n, uv, ids = sprays(v, uv, ids)
                else:
                    tex = mat["pbrMetallicRoughness"]["baseColorTexture"]
                    xf = tex.get("extensions", {}).get("KHR_texture_transform", {})
                    uv = uv * xf.get("scale", [1, 1]) + xf.get("offset", [0, 0])
                    # Preserve shape and UV seams with real grass blades and curved leaves.
                    targets = {"fir": 5200, "nettle": 720, "fern": 1100, "grass": 370, "shrub": 2800}
                    v, n, uv, ids = simplify(v, n, uv, ids, targets[family])
                triangles += len(ids)
                primitives.append(
                    {
                        "material": names.index(name),
                        "indices": write(ids.ravel(), False),
                        "attributes": {
                            "POSITION": write(v),
                            "NORMAL": write(n),
                            "TEXCOORD_0": write(uv),
                        },
                    }
                )
            label = family + str(variant)
            asset["scenes"][0]["nodes"].append(len(asset["nodes"]))
            asset["nodes"].append({"name": label, "mesh": len(asset["meshes"])})
            asset["meshes"].append({"name": label, "primitives": primitives})
        print(key, triangles)
    asset["buffers"] = [{"byteLength": len(data)}]
    header = json.dumps(asset, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    with (TARGET / "plants.glb").open("wb") as f:
        f.write(struct.pack("<4sIII4s", b"glTF", 2, 28 + len(header) + len(data), len(header), b"JSON"))
        f.write(header)
        f.write(struct.pack("<I4s", len(data), b"BIN\0"))
        f.write(data)


if __name__ == "__main__":
    TARGET.mkdir(exist_ok=True, parents=True)
    cache = Path(sys.argv[1])
    cache.mkdir(exist_ok=True, parents=True)
    export(cache)
