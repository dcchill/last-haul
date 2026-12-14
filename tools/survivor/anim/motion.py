"""Motion sources and the survivor rig as plain numpy arrays. Used by build_clips.py.

Everything is metres, Y up, facing +Z with the character's left at +X, which is how both the
glTF rig and 100STYLE are authored. Quaternions are (x, y, z, w), as in glTF.
"""

import json
import struct
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation as R

UP = np.array([0.0, 1.0, 0.0])


class Skeleton:
    """Bones in parent-first order with rest transforms."""

    def __init__(self, names, parents, offsets, rest_local=None):
        self.names = list(names)
        self.parents = list(parents)
        self.offsets = np.asarray(offsets, float)
        n = len(self.names)
        self.rest_local = rest_local if rest_local is not None else R.identity(n)
        self.index = {name: i for i, name in enumerate(self.names)}
        self.rest_rot, self.rest_pos = self.fk(
            self.rest_local.as_quat()[None], self.offsets[0][None]
        )
        self.rest_rot = self.rest_rot[0]
        self.rest_pos = self.rest_pos[0]

    def fk(self, local_quat, root_pos):
        """Global quaternions and positions for (frames, bones, 4) local rotations."""
        frames, n = local_quat.shape[:2]
        rot = np.zeros((frames, n, 4))
        pos = np.zeros((frames, n, 3))
        for b in range(n):
            p = self.parents[b]
            if p < 0:
                rot[:, b] = local_quat[:, b]
                pos[:, b] = root_pos
            else:
                pr = R.from_quat(rot[:, p])
                rot[:, b] = (pr * R.from_quat(local_quat[:, b])).as_quat()
                pos[:, b] = pos[:, p] + pr.apply(self.offsets[b])
        return rot, pos


class Motion:
    def __init__(self, skeleton, rot, pos, fps):
        self.skeleton = skeleton
        self.rot = rot  # global quaternions
        self.pos = pos  # global positions
        self.fps = fps

    def p(self, name):
        return self.pos[:, self.skeleton.index[name]]

    def r(self, name):
        return R.from_quat(self.rot[:, self.skeleton.index[name]])

    def slice(self, a, b):
        return Motion(self.skeleton, self.rot[a:b], self.pos[a:b], self.fps)


def load_bvh(path, start=0, stop=None):
    names, parents, offsets, channels = [], [], [], []
    stack = []
    ending = False
    lines = Path(path).read_text().splitlines()
    i = 0
    while not lines[i].startswith("MOTION"):
        w = lines[i].split()
        if w[0] in ("ROOT", "JOINT"):
            names.append(w[1])
            parents.append(stack[-1] if stack else -1)
            offsets.append([0, 0, 0])
            channels.append([])
        elif w[0] == "End":
            ending = True
        elif w[0] == "{":
            stack.append(len(names) - 1)
        elif w[0] == "}":
            stack.pop()
            ending = False
        elif w[0] == "OFFSET" and not ending:
            offsets[-1] = [float(v) * 0.01 for v in w[1:]]
        elif w[0] == "CHANNELS":
            channels[-1] = w[2:]
        i += 1
    fps = 1.0 / float(lines[i + 2].split()[-1])
    rows = lines[i + 3 :]
    data = np.array([r.split() for r in rows[start:stop] if r.strip()], float)
    skel = Skeleton(names, parents, offsets)
    local = np.zeros((len(data), len(names), 4))
    root = np.zeros((len(data), 3))
    c = 0
    for b, chans in enumerate(channels):
        order = ""
        angles = []
        for ch in chans:
            if ch.endswith("position"):
                root[:, "XYZ".index(ch[0])] = data[:, c] * 0.01
            else:
                order += ch[0]
                angles.append(data[:, c])
            c += 1
        local[:, b] = R.from_euler(order, np.stack(angles, 1), degrees=True).as_quat()
    rot, pos = skel.fk(local, root)
    return Motion(skel, rot, pos, fps)


class Gltf:
    """The few parts of a glTF file that animation needs."""

    def __init__(self, path):
        path = Path(path)
        raw = path.read_bytes()
        if raw[:4] == b"glTF":
            n = struct.unpack("<I", raw[12:16])[0]
            self.doc = json.loads(raw[20 : 20 + n])
            self.bin = raw[28 + n :]
        else:
            self.doc = json.loads(raw)
            self.bin = (path.parent / self.doc["buffers"][0]["uri"]).read_bytes()
        nodes = self.doc["nodes"]
        self.parent = {c: i for i, n in enumerate(nodes) for c in n.get("children", [])}
        order = []
        roots = [i for i in range(len(nodes)) if i not in self.parent]
        while roots:
            i = roots.pop(0)
            order.append(i)
            roots.extend(nodes[i].get("children", []))
        self.order = order
        at = {node: k for k, node in enumerate(order)}
        self.at = at
        for n in nodes:
            assert np.allclose(n.get("scale", [1, 1, 1]), 1, atol=0.01), n["name"]
        self.skeleton = Skeleton(
            [nodes[i].get("name", str(i)) for i in order],
            [at[self.parent[i]] if i in self.parent else -1 for i in order],
            [nodes[i].get("translation", [0, 0, 0]) for i in order],
            R.from_quat([nodes[i].get("rotation", [0, 0, 0, 1]) for i in order]),
        )

    def accessor(self, i):
        a = self.doc["accessors"][i]
        view = self.doc["bufferViews"][a["bufferView"]]
        size = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        assert a["componentType"] == 5126
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(self.bin, "<f4", a["count"] * size, start).reshape(-1, size)

    def motion(self, name, fps=60.0):
        anim = next(a for a in self.doc["animations"] if a["name"] == name)
        s = self.skeleton
        end = max(self.accessor(x["input"])[-1, 0] for x in anim["samplers"])
        t = np.arange(int(round(end * fps)) + 1) / fps
        local = np.repeat(s.rest_local.as_quat()[None], len(t), 0)
        offs = np.repeat(s.offsets[None], len(t), 0)
        for ch in anim["channels"]:
            b = self.at[ch["target"]["node"]]
            smp = anim["samplers"][ch["sampler"]]
            key = self.accessor(smp["input"])[:, 0]
            val = self.accessor(smp["output"]).astype(float)
            if smp.get("interpolation") == "CUBICSPLINE":
                val = val.reshape(len(key), 3, -1)[:, 1]
            path = ch["target"]["path"]
            if path == "rotation":
                local[:, b] = slerp_keys(key, val, t)
            elif path == "translation":
                offs[:, b] = np.stack([np.interp(t, key, val[:, k]) for k in range(3)], 1)
        rot = np.zeros((len(t), len(s.names), 4))
        pos = np.zeros((len(t), len(s.names), 3))
        for b, p in enumerate(s.parents):
            if p < 0:
                rot[:, b], pos[:, b] = local[:, b], offs[:, b]
            else:
                pr = R.from_quat(rot[:, p])
                rot[:, b] = (pr * R.from_quat(local[:, b])).as_quat()
                pos[:, b] = pos[:, p] + pr.apply(offs[:, b])
        return Motion(s, rot, pos, fps)


def slerp_keys(key, quat, t):
    """Slerp that holds its ends."""
    if len(key) == 1:
        return np.repeat(quat, len(t), 0)
    t = np.clip(t, key[0], key[-1])
    i = np.clip(np.searchsorted(key, t, side="right") - 1, 0, len(key) - 2)
    u = (t - key[i]) / np.maximum(key[i + 1] - key[i], 1e-9)
    a, b = R.from_quat(quat[i]), R.from_quat(quat[i + 1])
    return (a * R.from_rotvec((a.inv() * b).as_rotvec() * u[:, None])).as_quat()


def yaw_of(rotation, axis=(0, 0, 1)):
    """Heading about +Y of a rotated forward axis. Zero faces +Z."""
    f = rotation.apply(axis)
    return np.unwrap(np.arctan2(f[..., 0], f[..., 2]))


def smooth(x, width):
    if width < 2:
        return x
    k = np.hanning(width + 2)[1:-1]
    k /= k.sum()
    pad = [(width // 2, width - 1 - width // 2)] + [(0, 0)] * (x.ndim - 1)
    y = np.pad(x, pad, mode="edge")
    return np.apply_along_axis(lambda v: np.convolve(v, k, "valid"), 0, y)


def contacts(toe, heel, fps, floor):
    """True while a foot bears weight: close to the floor and not travelling over it."""
    low = np.minimum(toe[:, 1], heel[:, 1])
    speed = np.minimum(
        np.linalg.norm(np.gradient(toe, axis=0)[:, [0, 2]], axis=1),
        np.linalg.norm(np.gradient(heel, axis=0)[:, [0, 2]], axis=1),
    ) * fps
    down = (low < floor + 0.045) & (smooth(speed[:, None], 3)[:, 0] < 0.75)
    # Close gaps and drop blips shorter than about three frames.
    for value in (False, True):
        edges = np.flatnonzero(np.diff(np.r_[-1, down.astype(int), -1]))
        for a, b in zip(edges[:-1], edges[1:]):
            if b - a < 4 and 0 < a and b < len(down) and down[a] == value:
                down[a:b] = not value
    return down


def gait_cycles(m, names):
    """Every left-contact to left-contact cycle with its speed, heading change and loop error."""
    hips, toe_l, heel_l, toe_r, heel_r = (m.p(n) for n in names)
    floor = np.percentile(np.minimum(toe_l[:, 1], toe_r[:, 1]), 2)
    left = contacts(toe_l, heel_l, m.fps, floor)
    right = contacts(toe_r, heel_r, m.fps, floor)
    starts = np.flatnonzero(left[1:] & ~left[:-1]) + 1
    yaw = smooth(yaw_of(m.r(names[0]))[:, None], int(m.fps * 0.7))[:, 0]
    out = []
    for a, b in zip(starts[:-1], starts[1:]):
        time = (b - a) / m.fps
        if not 0.4 < time < 2.2 or a < 5 or b + 5 >= len(hips):
            continue
        lift = right[a:b]
        if (np.diff(lift.astype(int)) == 1).sum() + (lift[0] and not lift[-1]) != 1:
            continue
        move = (hips[b] - hips[a])[[0, 2]]
        face = yaw[a:b].mean()
        fwd = move[0] * np.sin(face) + move[1] * np.cos(face)
        side = move[0] * np.cos(face) - move[1] * np.sin(face)
        turn = R.from_euler("y", -(yaw[b] - yaw[a]))
        ra, rb = R.from_quat(m.rot[a]), R.from_quat(m.rot[b])
        loop = (ra.inv() * (turn * rb)).magnitude().mean()
        path = hips[a : b + 1][:, [0, 2]]
        bend = np.linalg.norm(
            path - np.linspace(path[0], path[-1], len(path)), axis=1
        ).max()
        out.append(
            dict(a=a, b=b, time=time, fwd=fwd / time, side=side / time, bend=bend,
                 stride=np.hypot(fwd, side), turn=abs(yaw[b] - yaw[a]), loop=loop,
                 duty_l=left[a:b].mean(), duty_r=right[a:b].mean())
        )
    return out
