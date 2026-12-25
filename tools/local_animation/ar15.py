"""Prepare the owner's FPS AR15 glTF for private review with Godot 4.7.

Run from the project root. Only the calibrated source revision is supported.
The staging project, textures, baked scene and motion all stay in .animation-local.
"""
import argparse
import hashlib
import io
import json
from pathlib import Path
import struct
import subprocess

import numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation, Slerp

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / ".animation-local/fps-ar15"
STAGE = OUT / "import"
BASE = "FPS_AR15_rifle_animation_set"
# Bind mapping and event frames are specific to this exact export.
HASHES = {
    "gltf": "6e0923cd1c861e7649b0f44c5a29784c27581320066a057c71e455f6be3a386e",
    "bin": "739c778446c13b3e364a7babd3db67b2c65a62130568e0018d211e78411d67d5",
}
# Source body X down, Y forward, Z right. The initial camera looks along -X.
BODY = np.array([[0, 0, 1, 0], [-1, 0, 0, 0], [0, -1, 0, 0], [0, 0, 0, 1]])
VIEW = np.array([[0, 0, -1, 0], [0, 1, 0, 0], [1, 0, 0, 0], [0, 0, 0, 1]])
SCALE = .22
ORIGIN = np.array([0, -.0115, .113])
# Vertex objects are beneath these animated pivots. Round follows Mag.
PIVOTS = {"Mag": 248, "Action": 223, "Bolt": 227, "Trigger": 215, "Cover": 219, "Round": 250}
MESHES = {
    "Body": list(range(233, 242)), "Optic": [244, 245, 246],
    "Trigger": [218], "Cover": [222], "Action": [226], "Bolt": [230],
    "Mag": [256], "Round": [253],
}
# Thumb has three phalanges. The other chains start after the metacarpal.
FINGERS = [27, 36, 47, 56, 65, 112, 121, 132, 141, 150]


def source(folder, suffix):
    data = (folder / (BASE + "." + suffix)).read_bytes()
    if hashlib.sha256(data).hexdigest() != HASHES[suffix]:
        raise ValueError("Uncalibrated source " + suffix)
    return data


class Take:
    def __init__(self, folder):
        self.folder = folder
        self.doc = json.loads(source(folder, "gltf"))
        self.buffer = source(folder, "bin")
        self.nodes = self.doc["nodes"]
        self.parents = {j: i for i, n in enumerate(self.nodes) for j in n.get("children", [])}

    def read(self, index):
        a = self.doc["accessors"][index]
        view = self.doc["bufferViews"][a["bufferView"]]
        dtype = np.dtype({5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]])
        cols = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "VEC2": 2}[a["type"]]
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = view.get("byteStride", cols * dtype.itemsize)
        return np.ndarray((a["count"], cols), dtype, self.buffer, start, (stride, dtype.itemsize))

    def pose(self, anim):
        tracks = {(c["target"]["node"], c["target"]["path"]): anim["samplers"][c["sampler"]]
                  for c in anim["channels"]}
        times = self.read(tracks[214, "translation"]["input"]).ravel()
        frames = round(60 * np.ptp(times)) + 1
        # Some tracks omit stationary keys. Preserve their own timestamps.
        time = np.linspace(float(times[0]), float(times[-1]), frames)
        cache = {}

        def value(i, key, default):
            track = tracks.get((i, key))
            if track is None:
                return np.array(self.nodes[i].get(key, default))
            x = self.read(track["input"]).ravel()
            y = self.read(track["output"])
            if len(x) == 1:
                return y[0]
            if key == "rotation":
                return Slerp(x, Rotation.from_quat(y))(np.clip(time, x[0], x[-1])).as_quat()
            return np.array([np.interp(time, x, z) for z in y.T]).T

        def frame(i):
            if i not in cache:
                f = np.tile(np.eye(4), (frames, 1, 1))
                f[:, :3, 3] = value(i, "translation", [0, 0, 0])
                rot = Rotation.from_quat(value(i, "rotation", [0, 0, 0, 1]))
                f[:, :3, :3] = rot.as_matrix() * value(i, "scale", [1, 1, 1])[..., None, :]
                cache[i] = frame(self.parents[i]) @ f if i in self.parents else f
            return cache[i]

        return frame


def rigid(matrix, scale):
    m = matrix.copy()
    m[:, :3, :3] /= np.linalg.norm(m[:, :3, :3], axis=1)[:, None, :]
    m[:, :3, 3] *= scale
    return m


def relative(frame, index):
    return rigid(BODY @ np.linalg.inv(frame(214)) @ frame(index), SCALE * .1)


def part(frame, name):
    pose = relative(frame, PIVOTS[name])
    pose[:, :3, 3] += ORIGIN
    return pose


def motion(take, idle):
    counts = {}
    with (STAGE / "poses.bin").open("wb") as stream:
        for clip in take.doc["animations"]:
            frame = take.pose(clip)
            gun = rigid(VIEW @ frame(214) @ BODY.T, SCALE)
            gun[:, :3, 3] -= gun[:, :3, :3] @ ORIGIN
            counts[clip["name"]] = len(gun)
            rows = []
            matrices = [gun]
            for name in PIVOTS:
                pivot = part(frame, name)
                # Bake the static orientation into the model, leaving translation
                # sockets and ordinary weapon-space rotations in the game.
                pivot[:, :3, :3] @= part(idle, name)[0, :3, :3].T
                matrices.append(pivot)
            for matrix in matrices:
                rows.extend([matrix[:, :3, 3], Rotation.from_matrix(matrix[:, :3, :3]).as_quat()])
            for side, wrist in enumerate([26, 111]):
                rows.append(relative(frame, wrist)[:, :3, 3] + ORIGIN)
                for joint in FINGERS[side*5:side*5+5]:
                    for i in range(joint, joint + 3):
                        link = relative(frame, i)
                        rows.append(link[:, :3, 3] + ORIGIN)
                    # The final helper joints are off-axis skin correctives.
                    # Use the distal phalanx's own local Y for the fingertip.
                    rows.append(rows[-1] + link[:, :3, 1] * .017)
            data = np.column_stack(rows).astype("<f4")
            assert np.isfinite(data).all() and data.shape == (len(gun), 175)
            stream.write(data.tobytes())
    (STAGE / "frames.json").write_text(json.dumps(counts))


def model(take, idle):
    """Build one rigid assembly, preserving tangents, UVs and handle pivots."""
    out = {"asset": {"version": "2.0"}, "scenes": [{"nodes": [0]}], "scene": 0,
           "nodes": [{"name": "FourSix", "children": []}], "meshes": [], "accessors": [],
           "materials": [], "textures": [], "images": [], "bufferViews": []}
    buf = bytearray()
    mats = {}

    def add(key, item):
        out[key].append(item)
        return len(out[key]) - 1

    def view(raw):
        start = len(buf)
        buf.extend(raw)
        buf.extend(bytes(-len(buf) % 4))
        return add("bufferViews", {"buffer": 0, "byteOffset": start, "byteLength": len(raw)})

    def accessor(data, source_id):
        old = take.doc["accessors"][source_id]
        data = data.astype(take.read(source_id).dtype)
        return add("accessors", dict(bufferView=view(data.tobytes()), type=old["type"],
                   componentType=old["componentType"], count=len(data),
                   min=data.min(0).tolist(), max=data.max(0).tolist()))

    def image(slot):
        tex = take.doc["textures"][slot["index"]]
        path = take.folder / take.doc["images"][tex["source"]]["uri"]
        img = Image.open(path).convert("RGB")
        img.thumbnail((2048, 2048), Image.Resampling.LANCZOS)
        return img

    def texture(img):
        data = io.BytesIO()
        img.save(data, format="PNG", compress_level=1)
        index = add("images", {"bufferView": view(data.getvalue()), "mimeType": "image/png"})
        return {"index": add("textures", {"source": index})}

    def material(index):
        if index not in mats:
            src = take.doc["materials"][index]
            pbr = src["pbrMetallicRoughness"].copy()
            mat = {"name": src["name"], "pbrMetallicRoughness": pbr}
            if index == 18:
                mat.update(name="SightGlass", alphaMode="BLEND", doubleSided=True)
                pbr.update(baseColorFactor=[.1, .22, .24, .12], roughnessFactor=.18)
            else:
                if "baseColorTexture" in pbr:
                    pbr["baseColorTexture"] = texture(image(pbr["baseColorTexture"]))
                mat["normalTexture"] = texture(image(src["normalTexture"]))
                orm = image(pbr["metallicRoughnessTexture"])
                ao = image(src["occlusionTexture"]).getchannel("R").resize(orm.size)
                orm = Image.merge("RGB", (ao, orm.getchannel("G"), orm.getchannel("B")))
                mat["occlusionTexture"] = pbr["metallicRoughnessTexture"] = texture(orm)
            mats[index] = add("materials", mat)
        return mats[index]

    for name, objects in MESHES.items():
        origin = part(idle, name)[0, :3, 3] if name in PIVOTS else np.zeros(3)
        node = {"name": name, "translation": origin.tolist(), "children": []}
        out["nodes"][0]["children"].append(add("nodes", node))
        for index in objects:
            mesh = take.doc["meshes"][take.nodes[index]["mesh"]]
            primitive = mesh["primitives"][0]
            transform = BODY @ np.linalg.inv(idle(214)[0]) @ idle(index)[0]
            basis = transform[:3, :3]
            rot = basis / np.linalg.norm(basis, axis=0)
            attrs = {}
            for attr, key in primitive["attributes"].items():
                data = take.read(key).copy()
                if attr == "POSITION":
                    data = (data @ basis.T + transform[:3, 3]) * (.1 * SCALE) + ORIGIN - origin
                elif attr in ("NORMAL", "TANGENT"):
                    data[:, :3] = data[:, :3] @ rot.T
                attrs[attr] = accessor(data, key)
            indices = primitive["indices"]
            obj = dict(attributes=attrs, indices=accessor(take.read(indices), indices),
                       material=material(primitive["material"]))
            mesh_id = add("meshes", {"primitives": [obj]})
            node["children"].append(add("nodes", {"name": "Surface%d" % index, "mesh": mesh_id}))
    out["buffers"] = [{"byteLength": len(buf)}]
    doc = json.dumps(out).encode()
    doc += b" " * (-len(doc) % 4)
    with (STAGE / "assembly.glb").open("wb") as stream:
        stream.write(struct.pack("<4sIII4s", b"glTF", 2, 28+len(doc)+len(buf), len(doc), b"JSON"))
        stream.write(doc)
        stream.write(struct.pack("<I4s", len(buf), b"BIN\0"))
        stream.write(buf)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--godot", default="godot")
    args = parser.parse_args()
    take = Take(args.folder)
    idle = take.pose(next(a for a in take.doc["animations"] if a["name"] == "Fire"))
    STAGE.mkdir(parents=True, exist_ok=True)
    (STAGE / "project.godot").write_text('config_version=5\n[application]\nconfig/name="AR15 staging"\n')
    motion(take, idle)
    model(take, idle)
    (STAGE / "assembly.glb.import").write_text(
        '[remap]\nimporter="scene"\ntype="PackedScene"\n[params]\ngltf/embedded_image_handling=2\n')
    subprocess.run([args.godot, "--headless", "--path", STAGE, "--import"], check=True)
    subprocess.run([args.godot, "--headless", "--path", ROOT, "--script",
                    "res://tools/local_animation/ar15_bake.gd"], check=True)


if __name__ == "__main__":
    main()
