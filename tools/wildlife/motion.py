"""Validate the exported wildlife skins at their actual animation key times.

Run with Python and NumPy. This reads the Blender GLBs before Godot import.
No runtime blending, terrain or interpolation between keys is simulated.
Stance estimates are diagnostics for reviewing the clips in motion.
"""

import json
import struct
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
TYPES = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
SIZES = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
FEET = ("frontToe.L", "frontToe.R", "rearToe.L", "rearToe.R")


def load(path):
    raw = path.read_bytes()
    magic, version, size, length, kind = struct.unpack_from("<4sIII4s", raw)
    assert (magic, version, size, kind) == (b"glTF", 2, len(raw), b"JSON")
    doc = json.loads(raw[20 : 20 + length])

    def read(index):
        entry = doc["accessors"][index]
        view = doc["bufferViews"][entry["bufferView"]]
        offset = 28 + length + view.get("byteOffset", 0) + entry.get("byteOffset", 0)
        dt = np.dtype(TYPES[entry["componentType"]])
        width = SIZES[entry["type"]]
        a = np.ndarray(
            (entry["count"], width),
            dt,
            raw,
            offset,
            (view.get("byteStride", dt.itemsize * width), dt.itemsize),
        )
        assert np.isfinite(a).all(), f"Nonfinite accessor {index}"
        return a / np.iinfo(dt).max if entry.get("normalized") else a

    return doc, read


def poses(doc, read, take):
    # These exports use one regular time grid per take. Static channels can
    # have just the two end keys. Refuse mixed time grids instead of silently
    # treating unequal samples as synchronous.
    times = max((read(s["input"])[:, 0] for s in take["samplers"]), key=len)
    assert times[0] == 0 and np.all(np.diff(times) > 0)
    tracks = {}
    for ch in take["channels"]:
        target = ch["target"]
        s = take["samplers"][ch["sampler"]]
        values = read(s["output"])
        grid = read(s["input"])[:, 0]
        assert len(values) == len(grid)
        if not np.array_equal(grid, times):
            assert len(grid) == 2 and s.get("interpolation") == "STEP"
            assert np.array_equal(grid, times[[0, -1]])
            values = values[(times == times[-1]).astype(int)]
        tracks[target["node"], target["path"]] = values

    world = {}

    def visit(joint, parent):
        matrix = np.zeros((len(times), 4, 4))
        rotation = tracks[joint, "rotation"]
        assert np.allclose(np.linalg.norm(rotation, axis=1), 1, atol=1e-4)
        x, y, z, w = rotation.T
        matrix[:, 0, :3] = np.column_stack(
            (1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w))
        )
        matrix[:, 1, :3] = np.column_stack(
            (2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w))
        )
        matrix[:, 2, :3] = np.column_stack(
            (2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y))
        )
        matrix[:, :3, :3] *= tracks[joint, "scale"][:, None, :]
        matrix[:, :3, 3] = tracks[joint, "translation"]
        matrix[:, 3, 3] = 1
        world[joint] = parent @ matrix
        for child in doc["nodes"][joint].get("children", []):
            visit(child, world[joint])

    joints = doc["skins"][0]["joints"]
    assert doc["nodes"][joints[0]]["name"] == "root"
    visit(joints[0], np.eye(4))
    return times, np.stack([world[j] for j in joints], axis=1)


def stance(times, steps, speed):
    # Estimate net horizontal movement of the same paw vertices in intervals
    # grounded at both ends. Paw roll and skidding both affect the result.
    paw = np.stack(steps)  # key, foot, [min y, mean x, mean z]
    on_floor = paw[:, :, 0] < 0.025
    delta = np.diff(paw[:, :, 1:], axis=0)
    delta[:, :, 1] += np.diff(times)[:, None] * speed
    planted = on_floor[:-1] & on_floor[1:]
    assert planted.any(axis=0).all(), "Missing support phase"
    slips = np.linalg.norm(delta[planted], axis=1)
    mean = f"{slips.mean() * 1000:.1f}mm"
    assert slips.mean() < 0.01, f"Mean stance travel {mean}"
    return f"contact keys {on_floor.sum(0).tolist()}, mean travel {mean} ({slips.size} pairs)"


def review(path, profile):
    doc, read = load(path)
    (mesh,) = doc["meshes"]
    (part,) = mesh["primitives"]
    (skin,) = doc["skins"]
    bind = read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
    names = [doc["nodes"][j]["name"] for j in skin["joints"]]
    assert len(bind) == len(names) == len(set(names))
    assert set(FEET + ("neck2", "head", "hips", "chest")).issubset(names)
    attrs = {key: read(idx) for key, idx in part["attributes"].items()}
    xyz, weights, joints = (attrs[k] for k in ("POSITION", "WEIGHTS_0", "JOINTS_0"))
    idx = read(part["indices"])
    assert idx.max() < len(xyz) and len(idx) % 3 == 0
    # Compare each triangle edge to its bind length. Exclude sub-4 mm
    # edges where the relative change is dominated by tiny features.
    edges = np.column_stack((idx.ravel(), idx.reshape(-1, 3)[:, [1, 2, 0]].ravel()))
    rest = np.linalg.norm(xyz[edges[:, 0]] - xyz[edges[:, 1]], axis=1)
    edges = edges[rest > 0.004]
    rest = rest[rest > 0.004] * profile["scale"]
    assert np.all(weights >= 0) and np.allclose(weights.sum(1), 1, atol=1e-5)
    assert joints.max() < len(names)
    for key in ("NORMAL", "TEXCOORD_0", "COLOR_0", "WEIGHTS_0", "JOINTS_0"):
        assert len(attrs[key]) == len(xyz)
    takes = {a["name"]: a for a in doc["animations"]}
    assert {"walk", "run", "idle", profile["forage"]}.issubset(takes)
    # Match low vertices to the nearest toe in bind space. This also works
    # when the stance is asymmetric about the long axis of the model.
    toes = np.linalg.inv(bind)[[names.index(b) for b in FEET], :3, 3]
    low = np.flatnonzero(xyz[:, 1] < 0.025)
    owner = np.linalg.norm(xyz[low, None] - toes[None], axis=2).argmin(1)
    pads = [low[owner == n] for n in range(4)]
    assert all(pad.size for pad in pads)
    print(f"{path.name} {len(idx) // 3} tris, {len(xyz)} vertices, {len(names)} joints")
    print("  bind size XYZ m", np.round(np.ptp(xyz, axis=0) * profile["scale"], 3))

    vertices = np.column_stack((xyz, np.ones(len(xyz), dtype=np.float32)))
    for name, take in takes.items():
        times, world = poses(doc, read, take)
        heights, steps, strain = [], [], []
        for matrices in (world @ bind).astype(np.float32):
            # One frame at a time keeps memory independent of clip length.
            pos = np.zeros_like(xyz)
            for slot in range(weights.shape[1]):
                m = matrices[joints[:, slot], :3]
                pos += np.einsum("vij,vj->vi", m, vertices) * weights[:, slot, None]
            pos *= profile["scale"]
            assert np.isfinite(pos).all()
            heights.append(pos[:, 1].min())
            if name not in ("jump", "death"):
                steps.append([(pos[p, 1].min(), pos[p, 0].mean(), pos[p, 2].mean()) for p in pads])
            if name in ("walk", "run"):
                strain.append(np.linalg.norm(pos[edges[:, 0]] - pos[edges[:, 1]], axis=1) / rest)
        assert min(heights) > -0.001, f"{name} below ground"
        if name not in ("run", "jump"):
            assert max(heights) < 0.001, f"{name} above ground"
        detail = ""
        if steps and not strain:
            clearance = np.array(steps)[:, :, 0]
            # The deer lifts its right foreleg deliberately while scanning.
            supported = np.delete(clearance, 1, axis=1) if name == "look-around" else clearance
            assert supported.max() < 0.025, f"{name} has a lifted supporting foot"
            detail = f"max supporting foot clearance {supported.max() * 1000:.1f}mm"
        if strain:
            assert np.allclose(world[0], world[-1], atol=1e-4), f"{name} seam"
            assert len(times) == (17 if name == "walk" else 11)
            detail = stance(times, steps, profile[name])
            detail += f", edge ratio p99 {np.percentile(strain, 99):.2f} max {np.max(strain):.2f}"
        print(
            f"  {name:<12} {len(times):3d} keys {times[-1]:5.3f}s, "
            f"low point {min(heights) * 1000:6.1f}..{max(heights) * 1000:6.1f}mm  {detail}"
        )


if __name__ == "__main__":
    config = json.loads((ROOT / "data/wildlife.json").read_text(encoding="utf8"))
    for spec in config["species"].values():
        review(ROOT / "assets/wildlife" / (spec["model"] + ".glb"), spec)
