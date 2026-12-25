"""Fit the supplied tactical gloves to the two bare Blender exports. See assets/survivor."""
import hashlib
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.sparse import coo_matrix, diags
from scipy.sparse.csgraph import connected_components, laplacian
from scipy.sparse.linalg import spsolve

from anim.motion import Gltf

ROOT = Path(__file__).resolve().parents[2] / "assets/survivor"
SOURCE = "1e8ff354019103cf80314585dcda33a8266781691d320279b4b5093878f926e0"
DTYPES = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}

# Centre lines measured in the supplied pair, mirrored into one hand frame.
# Each row runs from base through two bends to the tip (thumbward, distal, dorsal).
DIGITS = {
    "Index": [(127, 402, 115), (136, 575, 102), (139, 685, 80), (141, 782, 50)],
    "Middle": [(7, 403, 121), (11, 577, 101), (19, 703, 64), (34, 810, 23)],
    "Ring": [(-99, 399, 73), (-94, 568, 48), (-81, 688, 10), (-66, 787, -24)],
    "Pinky": [(-198, 386, 0), (-202, 529, -23), (-195, 605, -52), (-183, 699, -78)],
    "Thumb": [(142, 125, -32), (222, 315, -18), (259, 441, -23), (302, 572, -16)],
}
# Tip offsets from the distal joint in each target's rest pose, in millimetres.
TIPS = {
    "buzzcut": [(-4,-23,1), (-5,-24,0), (-3,-24,-1), (-2,-20,-4), (-3,-22,9)],
    "fists": [(8,-23,8), (12,-24,5), (14,-23,2), (8,-17,0), (2,-24,21)],
}


class Model(Gltf):
    """Keep the original skins, embedded maps and animation buffers verbatim."""
    def __init__(self, path, require_bare=True):
        super().__init__(path)
        self.views = []
        for view in self.doc["bufferViews"]:
            start = view.get("byteOffset", 0)
            self.views.append(self.bin[start:start+view["byteLength"]])
        self.primitives = self.doc["meshes"][0]["primitives"]
        if require_bare and len(self.primitives) != 1:
            raise ValueError(f"Expected the bare, single-surface exporter output in {path}")

    def read(self, i):
        a = self.doc["accessors"][i]
        return np.frombuffer(self.views[a["bufferView"]], DTYPES[a["componentType"]]).reshape(a["count"], -1)

    def put(self, data, i=None, kind=5126, bounds=False):
        if i is None:
            i = len(self.doc["accessors"])
            self.doc["accessors"].append(dict(bufferView=len(self.views), componentType=kind,
                type=["SCALAR", "VEC2", "VEC3", "VEC4"][data.shape[1]-1]))
            self.doc["bufferViews"].append({"buffer": 0})
            self.views.append(None)
        a = self.doc["accessors"][i]
        arr = np.ascontiguousarray(data, dtype=DTYPES[a["componentType"]])
        a["count"] = len(arr)
        if bounds or "min" in a:
            a.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
        self.views[a["bufferView"]] = arr.tobytes()
        return i

    def save(self, path):
        binary = bytearray()
        for view, data in zip(self.doc["bufferViews"], self.views):
            view.update(byteOffset=len(binary), byteLength=len(data))
            binary.extend(data)
            binary.extend(bytes(-len(binary) % 4))
        self.doc["buffers"][0]["byteLength"] = len(binary)
        meta = json.dumps(self.doc, separators=(",", ":")).encode()
        meta += b" " * (-len(meta) % 4)
        path.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 28+len(meta)+len(binary), len(meta), b"JSON")
                         + meta + struct.pack("<I4s", len(binary), b"BIN\0") + binary)


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def ramp(x, lo, hi):
    t = np.clip((x-lo)/(hi-lo), 0, 1)
    return t*t*(3-2*t)


def refine_forearms(model):
    """Reduce the prominent elbow-side bulge on the first-person skin."""
    mesh = model.doc["meshes"][0]
    extras = mesh.setdefault("extras", {})
    if extras.get("forearm_fit") == 1:
        return
    skin = model.doc["skins"][0]
    names = [model.doc["nodes"][i]["name"] for i in skin["joints"]]
    bind = model.read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    joints = np.linalg.inv(bind)[:, :3, 3]
    attrs = model.primitives[0]["attributes"]
    points = model.read(attrs["POSITION"]).astype(float)
    normals = model.read(attrs["NORMAL"]).astype(float)
    for sign, side in ((1, "L"), (-1, "R")):
        elbow = joints[names.index("DEF-forearm." + side)]
        wrist = joints[names.index("DEF-hand." + side)]
        length = np.linalg.norm(wrist-elbow)
        axis = (wrist-elbow)/length
        t = (points-elbow) @ axis / length
        # Ease across the elbow and return to the original wrist and cuff.
        start = np.clip((t+0.35)/0.35, 0, 1)
        end = np.clip((t-0.25)/0.55, 0, 1)
        a = ramp(t, -0.35, 0)
        b = 1-ramp(t, 0.25, 0.8)
        select = (sign*points[:, 0] > 0) & (a*b > 0)
        scale = 1-0.18*a*b
        slope = -0.18*(6*start*(1-start)/0.35*b-a*6*end*(1-end)/0.55)/length
        radial = points-elbow-t[:, None]*length*axis
        # Transform normals by the inverse transpose of the radial taper.
        axial = normals @ axis
        transverse = normals-axial[:, None]*axis
        transverse /= scale[:, None]
        corrected = transverse + (axial-slope*np.sum(transverse*radial, axis=1))[:, None]*axis
        normals[select] = unit(corrected[select])
        points[select] += (scale[select, None]-1)*radial[select]
    model.put(points, attrs["POSITION"], bounds=True)
    model.put(normals, attrs["NORMAL"])
    extras["forearm_fit"] = 1


def graph(faces, count):
    edges = coo_matrix((np.ones(faces.size), (faces.ravel(), np.roll(faces, 1, axis=1).ravel())),
                       shape=(count, count))
    return edges + edges.T


def digit_regions(p, faces):
    # Follow actual connectivity past each web. Spatial nearest neighbours
    # would share influences across the narrow gaps between adjacent fingers.
    for cut, digits in [(490, range(4)), (375, [4])]:
        tips = faces[(p[faces, 1] > cut).all(1)]
        _, labels = connected_components(graph(tips, len(p)), directed=False)
        for i in digits:
            chain = np.array(list(DIGITS.values())[i])
            tip = np.linalg.norm(p-chain[-1], axis=1).argmin()
            yield i, chain, labels == labels[tip]


def fit_side(points, faces, side, rig, names, joints, skin):
    fp = rig == "fists"
    suffix = ".L" if side == 1 else ".R"
    prefix = "Left" if side == 1 else "Right"
    wrist = names.index("DEF-hand"+suffix if fp else prefix+"Hand")
    fore = names.index("DEF-forearm"+suffix+".001" if fp else prefix+"ForeArm")
    chains = []
    for digit in DIGITS:
        stem = "thumb" if digit == "Thumb" else "f_"+digit.lower()
        chains.append([names.index(f"DEF-{stem}.0{k}{suffix}" if fp else f"{prefix}Hand{digit}{k}")
                       for k in (1, 2, 3)])

    origin = joints[wrist]
    arm = unit(origin-joints[fore])
    forward = unit(joints[np.array(chains)[:4, 0]].mean(0)-origin)
    across = joints[chains[0][0]]-joints[chains[3][0]]
    back = side*unit(np.cross(across, forward))
    across = side*np.cross(forward, back)
    # Carry the skin just inside the cuff and taper the cut edge under the strap.
    offset = skin-origin
    h = offset @ arm
    radial = offset-h[:, None]*arm
    near = (np.linalg.norm(radial, axis=1) < 110) & (h > -50) & (h < 240)
    skin[near] -= radial[near]*(0.42*ramp(h[near], -36, -4))[:, None]

    x, y, z = points.T
    scale = 0.18 if fp else 0.21
    palm = ramp(y, 0, 400)
    base = (origin + (y*0.218)[:, None]*forward
            + ((x+32*palm)*scale)[:, None]*across + ((z-52*palm)*0.178)[:, None]*back)
    cuff = (origin + (y*0.235)[:, None]*arm + ((x+12)*scale)[:, None]*across
            + (z*(0.15 if fp else 0.17))[:, None]*back)
    base += (cuff-base) * (1-ramp(y, 0, 205))[:, None]

    # Extend the fitted centre-line displacement smoothly through the webbing
    # and knuckle pads while retaining the source folds and their UV seams.
    edges = graph(faces, len(points)).tocoo()
    edges.data /= np.maximum(np.linalg.norm(points[edges.row]-points[edges.col], axis=1), 0.1)
    # Each row must sum to zero so a uniform shift stays uniform, including
    # at extraordinary vertices and very short edges on the fingertips.
    lap, degree = laplacian(edges, return_diag=True)
    lap = diags(1/degree) @ lap
    locked = (y < 95) | ((y < 244) & (x < 70))
    delta = np.zeros_like(base)
    weights = np.zeros((len(points), len(names)))
    weights[:, fore] = 1-ramp(y, -15, 135)
    weights[:, wrist] = 1-weights[:, fore]
    for i, line, mask in digit_regions(points, faces):
        bones = chains[i]
        tip = joints[bones[-1]] + np.array(TIPS[rig][i])*[side, 1, 1]
        target = np.vstack([joints[bones], tip])
        t = y[mask]
        dest = np.column_stack([np.interp(t, line[:, 1], axis) for axis in target.T])
        dx = x[mask]-np.interp(t, line[:, 1], line[:, 0])
        dz = z[mask]-np.interp(t, line[:, 1], line[:, 2])
        dest += (dx*scale)[:, None]*across + (dz*0.183)[:, None]*back
        delta[mask] = dest-base[mask]
        locked |= mask
        bend = [ramp(t, b-52, b+52) for b in line[1:3, 1]]
        weights[mask, wrist] = 0
        weights[np.ix_(mask, bones)] = np.column_stack((1-bend[0], bend[0]-bend[1], bend[1]))

    # Solve on welded vertices. Separate buckle parts stay fixed to the cuff.
    stiffness = diags(np.where(locked, 0.3, 0.0001))
    delta = spsolve(lap.T @ lap + stiffness, stiffness @ delta)
    thumb = (x > 175) & (z < 40) & (y > 165) & (y < 365)
    weights[thumb, wrist] = 0
    flex = ramp(y[thumb], 248, 378)
    weights[thumb, chains[-1][0]] = 1-flex
    weights[thumb, chains[-1][1]] = flex
    influence = diags(np.where(locked | thumb, 1., 0.00001))
    active = np.flatnonzero(weights.sum(0))
    weights = spsolve((lap+influence).tocsc(), influence @ weights[:, active])
    top = np.argsort(-weights, axis=1)[:, :4]
    weights = np.take_along_axis(weights, top, axis=1)
    weights /= weights.sum(1, keepdims=True)
    return base+delta, active[top], weights, near & (h > 0)


def build(glove, path):
    model = Model(path)
    rig = path.stem
    binding = model.doc["skins"][0]
    names = [model.doc["nodes"][i]["name"] for i in binding["joints"]]
    matrices = model.read(binding["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    joints = np.linalg.inv(matrices)[:, :3, 3]*1000
    body = model.primitives[0]
    attrs = body["attributes"]
    skin = model.read(attrs["POSITION"]).astype(float)*1000
    remove = np.zeros(len(skin), bool)
    source = glove.read(0).astype(float)
    faces = glove.read(3).reshape(-1, 3)
    positions = np.zeros_like(source)
    normals = np.zeros_like(source)
    bones = np.zeros((len(source), 4), int)
    weights = np.zeros_like(bones, float)
    for side in (1, -1):
        select = side*source[:, 2] < 0
        unique, inv = np.unique(source[select], axis=0, return_inverse=True)
        inv = inv.ravel()
        remap = np.full(len(source), -1)
        remap[select] = inv
        f = remap[faces[select[faces[:, 0]]]]
        assert f.min() >= 0
        x, y, z = unique.T
        local = np.column_stack((0.417-z-(0.82453 if side == 1 else 0), 0.31-y,
                                 0.055731-x if side == 1 else x))*1000
        p, j, w, cut = fit_side(local, f, side, rig, names, joints, skin)
        remove |= cut
        a, b, c = p[f].transpose(1, 0, 2)
        n = np.zeros_like(p)
        for k in range(3):
            np.add.at(n, f[:, k], np.cross(b-a, c-a))
        positions[select], normals[select] = p[inv], unit(n)[inv]
        bones[select], weights[select] = j[inv], w[inv]

    triangles = model.read(body["indices"]).reshape(-1, 3)
    keep = triangles[~remove[triangles].all(1)]
    used, indices = np.unique(keep, return_inverse=True)
    for name, index in attrs.items():
        model.put((skin/1000 if name == "POSITION" else model.read(index))[used], index)
    model.put(indices.reshape(-1, 1), body["indices"])
    assert np.allclose(weights.sum(1), 1) and np.allclose(np.linalg.norm(normals, axis=1), 1)
    material = len(model.doc["materials"])
    texture = len(model.doc["textures"])
    uri = "../" if rig == "fists" else ""
    for name in ("gloves.jpg", "gloves_orm.png"):
        model.doc["textures"].append({"source": len(model.doc["images"])})
        model.doc["images"].append({"uri": uri+name})
    model.doc["materials"].append({"name": "TacticalGloves", "pbrMetallicRoughness": {
        "baseColorTexture": {"index": texture}, "metallicFactor": 0,
        "metallicRoughnessTexture": {"index": texture+1}}})
    model.primitives.append({"material": material, "indices": model.put(faces.reshape(-1, 1), kind=5123),
        "attributes": {"POSITION": model.put(positions/1000, bounds=True), "NORMAL": model.put(normals),
                       "TEXCOORD_0": model.put(glove.read(2)), "JOINTS_0": model.put(bones, kind=5121),
                       "WEIGHTS_0": model.put(weights)}})
    if rig == "fists":
        refine_forearms(model)
    print(rig, len(keep), "retained triangles +", len(faces), "glove triangles")
    return model


def main(source):
    if hashlib.sha256(source.read_bytes()).hexdigest() != SOURCE:
        raise ValueError("The digit landmarks require the supplied glove.glb")
    glove = Model(source)
    paths = [ROOT/"buzzcut.glb", ROOT/"hands/fists.glb"]
    models = [build(glove, path) for path in paths]
    image = Image.open(io.BytesIO(glove.views[glove.doc["images"][0]["bufferView"]]))
    image = image.resize((2048, 2048), Image.Resampling.LANCZOS)
    image.save(ROOT/"gloves.jpg", quality=94)
    # Smooth dark rubber guards and palm grips, rougher faded cloth.
    gray = np.asarray(image.convert("L").resize((1024, 1024)), float)
    orm = np.zeros((*gray.shape, 3), np.uint8)
    orm[:, :, 0] = 255
    orm[:, :, 1] = 142+78*ramp(gray, 30, 106)
    Image.fromarray(orm).save(ROOT/"gloves_orm.png")
    for model, path in zip(models, paths):
        model.save(path)


if __name__ == "__main__":
    if sys.argv[1] == "--refine-forearms":
        path = ROOT / "hands/fists.glb"
        model = Model(path, require_bare=False)
        refine_forearms(model)
        model.save(path)
    else:
        main(Path(sys.argv[1]))

