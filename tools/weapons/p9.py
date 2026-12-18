"""Convert 1Matzh's supplied 9mm_Pistol_Anim.glb into Last Haul's P9 and camera rig.

python tools/weapons/p9.py SOURCE.glb OUTPUT_DIRECTORY
Requires numpy, scipy and Pillow. See assets/weapons/pistol/CREDITS.md.
"""
import hashlib
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter
from scipy.spatial.transform import Rotation

SOURCE = "10db69efab13744b31e18b60c10d805d7d61dee8f105516409c9435f2a04a1e3"
# The bind pose looks along +Z. Register the model at the bore above the trigger.
FLIP = np.diag([-1., 1., -1., 1.])
PIVOT = np.array([-0.0508, 1.31655, 0.53165])
PARTS = {922: "Body", 919: "Action", 920: "Barrel", 921: "Trigger", 924: "Mag", 923: "Round"}
TYPES = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
SHAPES = {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4", 16: "MAT4"}


def frame(position):
    m = np.eye(4)
    m[:3, 3] = position
    return m


class Take:
    def __init__(self, path):
        data = path.read_bytes()
        if hashlib.sha256(data).hexdigest() != SOURCE:
            raise ValueError("This joint map requires the supplied 9mm_Pistol_Anim.glb.")
        n = struct.unpack_from("<I", data, 12)[0]
        self.doc = json.loads(data[20:20+n])
        self.binary = memoryview(data)[28+n:]
        self.nodes = self.doc["nodes"]
        self.parents = {j: i for i, n in enumerate(self.nodes) for j in n.get("children", [])}
        skin = self.doc["skins"][0]
        self.joints = np.array(skin["joints"])
        inverse_bind = self.read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
        self.bind = dict(zip(self.joints, np.linalg.inv(inverse_bind)))

    def view(self, index):
        v = self.doc["bufferViews"][index]
        start = v.get("byteOffset", 0)
        return self.binary[start:start + v["byteLength"]]

    def read(self, index):
        a = self.doc["accessors"][index]
        return np.frombuffer(self.view(a["bufferView"]), TYPES[a["componentType"]],
                             offset=a.get("byteOffset", 0)).reshape(a["count"], -1)

    def motion(self, clip, include):
        # The export is baked at 24 Hz with constant channels stored as endpoint pairs.
        samplers = clip["samplers"]
        tracks = {(c["target"]["node"], c["target"]["path"]): samplers[c["sampler"]]
                  for c in clip["channels"]}
        count = max(self.doc["accessors"][s["input"]]["count"] for s in samplers)

        def keys(i, path):
            v = self.read(tracks[i, path]["output"])
            if len(v) == count:
                return v
            assert len(v) == 2 and np.allclose(v[0], v[1], atol=1e-5)
            return np.broadcast_to(v[0], (count, v.shape[1]))

        cache = {928: np.eye(4)}

        def world(i):
            if i not in cache:
                m = np.tile(np.eye(4), (count, 1, 1))
                r = Rotation.from_quat(keys(i, "rotation")).as_matrix()
                m[:, :3, :3] = r * keys(i, "scale")[:, None, :]
                m[:, :3, 3] = keys(i, "translation")
                cache[i] = world(self.parents[i]) @ m
            return cache[i]

        return {i: world(i) for i in include}


class Export:
    def __init__(self, name):
        self.data = bytearray()
        self.doc = {
            "asset": {"version": "2.0", "generator": "Last Haul P9",
                      "copyright": "1Matzh, Urpo and Blue Spirit. CC BY 4.0. See CREDITS.md."},
            "scene": 0, "scenes": [{"name": name, "nodes": []}], "nodes": [], "meshes": [],
            "accessors": [], "bufferViews": [], "textures": [], "images": [], "materials": [],
        }

    def array(self, values, kind=5126):
        a = np.ascontiguousarray(values, dtype=TYPES[kind])
        index = len(self.doc["accessors"])
        self.doc["bufferViews"].append(dict(buffer=0, byteOffset=len(self.data), byteLength=a.nbytes))
        self.data.extend(a.tobytes())
        self.data.extend(bytes(-len(self.data) % 4))
        entry = dict(bufferView=index, componentType=kind, type=SHAPES[a.shape[1]], count=len(a))
        if kind == 5126 and a.shape[1] in (1, 3):
            entry.update(min=a.min(axis=0).tolist(), max=a.max(axis=0).tolist())
        self.doc["accessors"].append(entry)
        return index

    def material(self, stem, label, glow=False):
        def texture(suffix):
            index = len(self.doc["textures"])
            self.doc["images"].append({"uri": f"{stem}_{suffix}.png"})
            self.doc["textures"].append({"source": index})
            return {"index": index}

        packed = texture("orm")
        mat = dict(name=label, pbrMetallicRoughness=dict(baseColorTexture=texture("albedo"),
                   metallicRoughnessTexture=packed), normalTexture=texture("normal"),
                   occlusionTexture=packed)
        if glow:
            mat.update(emissiveTexture=texture("sights"), emissiveFactor=[0.32]*3)
        self.doc["materials"].append(mat)

    def mesh(self, name, attrs, indices, material=0, **node):
        prim = dict(attributes={k: self.array(a, 5123 if k == "JOINTS_0" else 5126)
                                for k, a in attrs.items()}, material=material,
                    indices=self.array(indices.reshape(-1, 1), 5123))
        self.doc["scenes"][0]["nodes"].append(len(self.doc["nodes"]))
        self.doc["nodes"].append(dict(name=name, mesh=len(self.doc["meshes"]), **node))
        self.doc["meshes"].append(dict(name=name, primitives=[prim]))

    def save(self, path):
        self.doc["buffers"] = [{"byteLength": len(self.data)}]
        js = json.dumps(self.doc, separators=(",", ":")).encode()
        js += b" " * (-len(js) % 4)
        with path.open("wb") as f:
            f.write(struct.pack("<4sIII4s", b"glTF", 2, 28+len(js)+len(self.data), len(js), b"JSON"))
            f.write(js)
            f.write(struct.pack("<I4s", len(self.data), b"BIN\0"))
            f.write(self.data)


def pistol(src, out):
    result = Export("P9")
    result.material("pistol", "P9", True)
    parts = {j: [] for j in PARTS}
    for layer, primitive in enumerate(src.doc["meshes"][4]["primitives"]):
        attr = primitive["attributes"]
        xyz = src.read(attr["POSITION"])
        normals = src.read(attr["NORMAL"]) @ FLIP[:3, :3]
        # The exporter stored a different active UV channel for each surface.
        uv = src.read(attr[f"TEXCOORD_{layer}"]) * ATLAS[layer][0] + ATLAS[layer][1]
        index = src.read(primitive["indices"]).reshape(-1, 3)
        joint = src.joints[src.read(attr["JOINTS_0"])[:, 0]]
        assert np.all(src.read(attr["WEIGHTS_0"])[:, 0] == 1) and not np.ptp(joint[index], axis=1).any()
        for j in PARTS:  # excludes the unused second magazine behind the player
            faces = index[joint[index[:, 0]] == j]
            if len(faces):
                verts, remap = np.unique(faces.ravel(), return_inverse=True)
                parts[j].append((xyz[verts], normals[verts], uv[verts], remap))
    for j, chunks in parts.items():
        origin = PIVOT if j == 922 else src.bind[j][:3, 3]
        offsets = np.cumsum([0]+[len(c[0]) for c in chunks[:-1]])
        indices = np.concatenate([c[3]+off for c, off in zip(chunks, offsets)])
        p, n, uv = [np.vstack(v) for v in list(zip(*chunks))[:3]]
        result.mesh(PARTS[j], dict(POSITION=(p-origin) @ FLIP[:3,:3], NORMAL=n, TEXCOORD_0=uv),
                    indices, translation=(FLIP[:3,:3] @ (origin-PIVOT)).tolist())
    result.save(out / "pistol.glb")


def channels(matrices):
    basis = matrices[:, :3, :3]
    scales = np.linalg.norm(basis, axis=1)
    q = Rotation.from_matrix(basis / scales[:, None, :]).as_quat()
    # Continuous quaternion signs across the branch cut.
    q[1:] *= np.cumprod(np.where((q[:-1]*q[1:]).sum(1) < 0, -1, 1))[:, None]
    return dict(translation=matrices[:, :3, 3], rotation=q, scale=scales)


def rig(src, out):
    result = Export("P9View")
    result.material("p9_arms", "P9 sleeves and gloves")
    arm = src.doc["meshes"][0]["primitives"]
    used = set()
    for prim in arm:
        a = prim["attributes"]
        used.update(src.joints[src.read(a["JOINTS_0"])[src.read(a["WEIGHTS_0"]) > 0]])
    # Keep only deforming joints and the six rigid tracks. Resolve the omitted
    # Rigify controls in world space before expressing each take relative to the pistol.
    bones = sorted(used) + list(PARTS)
    index = {j: i+1 for i, j in enumerate(bones)}
    # Finger bases have an unweighted palm control between them and the wrist.
    # Keep their nearest weighted ancestor so arm stretch stays above the digits.
    parents = {}
    for i in used:
        parent = src.parents[i]
        while parent not in used and parent in src.parents:
            parent = src.parents[parent]
        if parent in used:
            parents[i] = parent
    names = {i: src.nodes[i]["name"].replace(".", "_") for i in used}
    names.update(PARTS)
    names[922] = "Motion"
    doc = result.doc
    doc["nodes"] = [{"name": "Rig", "children": [index[j] for j in bones if j not in parents]}]
    doc["scenes"][0]["nodes"].append(0)
    binds = [np.eye(4)]
    for i in bones:
        node = {"name": names[i]}
        children = [index[j] for j, p in parents.items() if p == i]
        if children:
            node["children"] = children
        rest = np.eye(4)
        if i in used:
            rest = src.bind[i]
            parent = src.bind[parents[i]] if i in parents else np.eye(4)
            local = np.linalg.inv(parent) @ rest
        else:
            local = frame(FLIP[:3,:3] @ (src.bind[i][:3, 3] - PIVOT)) if i != 922 else rest
        node.update({k: v[0].tolist() for k, v in channels(local[None]).items()})
        doc["nodes"].append(node)
        binds.append(np.linalg.inv(rest))
    ibm = result.array(np.transpose(binds, (0, 2, 1)).reshape(-1, 16))
    doc["skins"] = [dict(name="P9", joints=list(range(len(binds))), inverseBindMatrices=ibm)]
    arrays = []
    remap = np.array([index.get(i, 0) for i in src.joints])
    for k, prim in enumerate(arm):
        a = {key: src.read(v) for key,v in prim["attributes"].items()}
        a["JOINTS_0"] = remap[a["JOINTS_0"]]
        a["TEXCOORD_0"] = (a["TEXCOORD_0"]+[k,0])*[0.5,1]
        arrays.append(a)
    indices = [src.read(prim["indices"]) for prim in arm]
    result.mesh("Sleeves", {k: np.vstack([a[k] for a in arrays]) for k in arrays[0]},
                np.vstack([indices[0], indices[1]+len(arrays[0]["POSITION"])]), skin=0)
    doc["animations"] = []
    weapon_origin = frame(PIVOT - src.bind[922][:3,3])
    for clip in src.doc["animations"]:
        if clip["name"] == "Ref_Pose":
            continue
        matrices = src.motion(clip, bones)
        center = matrices[922] @ weapon_origin
        relative = FLIP @ np.linalg.inv(center)
        count = len(center)
        times = result.array(np.arange(count)[:, None] / 24)
        animation = dict(name=clip["name"], samplers=[], channels=[])
        doc["animations"].append(animation)
        for i in bones:
            if i in parents:
                local = np.linalg.inv(matrices[parents[i]]) @ matrices[i]
            elif i == 922:
                local = FLIP @ center @ FLIP
                local[:, :3, 3] -= [0., 1.4, -0.365]
                local[:, :3, :3] /= np.linalg.norm(local[:, :3, :3], axis=1)[:,None,:]
            elif i in PARTS:
                local = relative @ matrices[i] @ FLIP
                if i == 923:
                    # Hidden cartridge in the source is parked behind the camera.
                    # Use visibility at runtime instead of sweeping it through the view.
                    hidden = np.linalg.norm(local[:, :3, 3], axis=1) > .45
                    local[hidden] = (relative @ matrices[924] @ frame(src.nodes[923]["translation"]) @ FLIP)[hidden]
            else:
                local = relative @ matrices[i]
            for key, v in channels(local).items():
                track = dict(node=index[i], path=key)
                if np.max(np.abs(v-doc["nodes"][index[i]][key])) < 1e-6:
                    continue
                animation["channels"].append(dict(sampler=len(animation["samplers"]), target=track))
                animation["samplers"].append(dict(input=times, output=result.array(v)))
    result.save(out / "p9_view.glb")


# Each entry maps the material's UV set into the shared texture atlas.
ATLAS = (([1, .5], [0, 0]), ([.5, .5], [0, .5]), ([.5, .5], [.5, .5]))


def finish(src, albedo, relief, orm):
    # Paint pressure zones in mesh space, across UV seams. Favor the rear
    # serrations, front corners, grip shoulders and magazine floor plate.
    mask = Image.new("L", albedo.size)
    draw = ImageDraw.Draw(mask)
    for layer, primitive in enumerate(src.doc["meshes"][4]["primitives"]):
        a = primitive["attributes"]
        uv = src.read(a[f"TEXCOORD_{layer}"]) * ATLAS[layer][0] + ATLAS[layer][1]
        faces = src.read(primitive["indices"]).reshape(-1, 3)
        xyz = src.read(a["POSITION"])[faces].mean(axis=1) - PIVOT
        _, y, z = xyz.T
        contact = [np.clip((abs(z)-.026)*23, .14, 1),
                   np.clip((-y-.078)*19, .18, 1),
                   np.clip((-y-.018)*14, .18, .85)][layer]
        for face, weight in zip(uv[faces]*albedo.width, contact):
            draw.polygon(list(map(tuple, face)), int(weight*255))
    touch = gaussian_filter(np.asarray(mask, np.float32)/255, 4)
    normal = np.asarray(relief, np.float32)/127.5 - 1
    bend = np.gradient(normal[:,:,0], axis=1) - np.gradient(normal[:,:,1], axis=0)
    dirt = np.clip(-bend * 2, 0, 1)
    rng = np.random.default_rng(907)

    def field(size):
        patches = rng.standard_normal((size, size), dtype=np.float32)
        return np.asarray(Image.fromarray(patches).resize(albedo.size, Image.Resampling.BICUBIC))

    fade = .6*field(43) + .35*field(285) + .23*field(1024)
    rub = touch * np.clip(.59+fade*.55, 0, 1)
    polish = rub * (.16 + np.clip(bend*3, 0, 1))
    color = np.asarray(albedo, np.float32)
    color += (42*polish + 4*fade*touch)[:,:,None]
    color += dirt[:,:,None]*[4, 2, -1]
    packed = np.array(orm)
    packed[:,:,0] = 255 - 52*dirt
    packed[:,:,1] = np.clip(packed[:,:,1]+dirt*27 - 30*polish + 5*fade, 60, 220)
    return Image.fromarray(np.clip(color, 0, 255).astype("uint8")), Image.fromarray(packed)


def textures(src, out):
    def unpack(index, size):
        im = src.doc["images"][index]
        with Image.open(io.BytesIO(src.view(im["bufferView"]))) as image:
            return image.convert("RGB").resize(size, Image.Resampling.LANCZOS)

    # The three authored PBR sets share one draw surface per moving object.
    maps = {}
    for suffix, indices in [("albedo", [9,12,15]), ("normal", [8,11,14]), ("orm", [10,13,16])]:
        atlas = Image.new("RGB", (2048,2048))
        for (scale, offset), index in zip(ATLAS, indices):
            size = tuple(int(2048*s) for s in scale)
            atlas.paste(unpack(index, size), tuple(int(2048*s) for s in offset))
        maps[suffix] = atlas
    maps["albedo"], maps["orm"] = finish(src, maps["albedo"], maps["normal"], maps["orm"])
    for suffix, atlas in maps.items():
        atlas.save(out/f"pistol_{suffix}.png")
    glow = Image.new("RGB", (1024,1024))
    glow.paste(unpack(7,(1024,512)), (0,0))
    glow.save(out/"pistol_sights.png")
    for suffix, left, right in [("albedo",0,4), ("normal",None,3), ("orm",1,5)]:
        atlas = Image.new("RGB", (2048,1024), (128,128,255))
        if left is not None:
            atlas.paste(unpack(left,(1024,1024)), (0,0))
        atlas.paste(unpack(right,(1024,1024)), (1024,0))
        if suffix == "orm":
            rgb = np.array(atlas)
            rgb[:,:,2] = 0
            rgb[:,1024:,1] += 24  # break up the studio gloss on the gloves
            atlas = Image.fromarray(rgb)
        atlas.save(out/f"p9_arms_{suffix}.png")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Usage: python tools/weapons/p9.py SOURCE.glb OUTPUT_DIRECTORY")
    take = Take(Path(sys.argv[1]))
    target = Path(sys.argv[2])
    target.mkdir(parents=True, exist_ok=True)
    pistol(take, target)
    rig(take, target)
    textures(take, target)
