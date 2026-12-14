"""The survivor rig, retargeting onto it, and the pose edits that clips need."""

import numpy as np
from scipy.spatial.transform import Rotation as R

from motion import Gltf, Motion, yaw_of

BODY = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"]
LIMB = ["UpLeg", "Leg", "Foot", "ToeBase", "Shoulder", "Arm", "ForeArm", "Hand"]
BONES = BODY + [side + part for side in ("Left", "Right") for part in LIMB]
SIDES = ("Left", "Right")

# Survivor bone -> source bones. Two names are averaged.
STYLE100 = {
    "Hips": "Hips", "Spine": "Chest", "Spine1": ("Chest2", "Chest3"), "Spine2": "Chest4",
    "Neck": "Neck", "Head": "Head",
    **{s + a: s + b for s in SIDES for a, b in {
        "UpLeg": "Hip", "Leg": "Knee", "Foot": "Ankle", "ToeBase": "Toe",
        "Shoulder": "Collar", "Arm": "Shoulder", "ForeArm": "Elbow", "Hand": "Wrist"}.items()},
}


def _ual(names, limbs, left, right):
    out = dict(names)
    for side, suffix in (("Left", left), ("Right", right)):
        out.update({side + a: b + suffix for a, b in limbs.items()})
    return out


UAL1 = _ual(
    {"Hips": "DEF-hips", "Spine": "DEF-spine.001", "Spine1": "DEF-spine.002",
     "Spine2": "DEF-spine.003", "Neck": "DEF-neck", "Head": "DEF-head"},
    {"UpLeg": "DEF-thigh", "Leg": "DEF-shin", "Foot": "DEF-foot", "ToeBase": "DEF-toe",
     "Shoulder": "DEF-shoulder", "Arm": "DEF-upper_arm", "ForeArm": "DEF-forearm",
     "Hand": "DEF-hand"}, ".L", ".R")
UAL2 = _ual(
    {"Hips": "pelvis", "Spine": "spine_01", "Spine1": "spine_02", "Spine2": "spine_03",
     "Neck": "neck_01", "Head": "Head"},
    {"UpLeg": "thigh", "Leg": "calf", "Foot": "foot", "ToeBase": "ball", "Shoulder": "clavicle",
     "Arm": "upperarm", "ForeArm": "lowerarm", "Hand": "hand"}, "_l", "_r")


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def arc(a, b):
    """Shortest rotation taking direction a to b."""
    a, b = unit(np.asarray(a, float)), unit(np.asarray(b, float))
    axis = np.cross(a, b)
    s = np.linalg.norm(axis, axis=-1, keepdims=True)
    ang = np.arctan2(s[..., 0], (a * b).sum(-1))
    return R.from_rotvec(axis / np.maximum(s, 1e-9) * ang[..., None])


def blend(a, b, t):
    t = np.broadcast_to(np.asarray(t, float), (len(a.as_quat()) if a.as_quat().ndim > 1 else 1,))
    d = (a.inv() * b).as_rotvec()
    return a * R.from_rotvec(d * (t[:, None] if d.ndim > 1 else t[0]))


class Rig:
    def __init__(self, path):
        gltf = Gltf(path)
        s = gltf.skeleton
        at = s.index
        self.gltf = gltf
        self.pos = {b: s.rest_pos[at[b]] for b in BONES}
        self.rot = {b: R.from_quat(s.rest_rot[at[b]]) for b in BONES}
        names = {i: n for i, n in enumerate(s.names)}
        self.parent = {b: names[s.parents[at[b]]] for b in BONES}
        self.parent["Hips"] = None
        self.offset = {b: s.offsets[at[b]] for b in BONES}
        self.hip_mid = (self.pos["LeftUpLeg"] + self.pos["RightUpLeg"]) / 2
        self.thigh = np.linalg.norm(self.offset["LeftLeg"])
        self.shin = np.linalg.norm(self.offset["LeftFoot"])
        self.ankle = self.pos["LeftFoot"][1]
        self.leg = self.hip_mid[1]
        self.arm = np.linalg.norm(self.offset["LeftForeArm"])
        self.fore = np.linalg.norm(self.offset["LeftHand"])


class Track:
    """Global bone rotations (as a change from rest) and the hip centre, per frame."""

    def __init__(self, rig, turn, hip, time):
        self.rig = rig
        self.turn = turn  # bone -> Rotation over frames, applied on top of the rest pose
        self.hip = hip  # mid-point of the hip joints
        self.time = np.asarray(time, float)

    def __len__(self):
        return len(self.hip)

    def copy(self):
        return Track(self.rig, dict(self.turn), self.hip.copy(), self.time.copy())

    def positions(self):
        rig = self.rig
        out = {"Hips": self.hip + self.turn["Hips"].apply(rig.pos["Hips"] - rig.hip_mid)}
        for b in BONES[1:]:
            p = rig.parent[b]
            out[b] = out[p] + self.turn[p].apply(rig.pos[b] - rig.pos[p])
        return out

    def take(self, t):
        """Resampled at times t."""
        from motion import slerp_keys

        turn = {b: R.from_quat(slerp_keys(self.time, r.as_quat(), t)) for b, r in self.turn.items()}
        hip = np.stack([np.interp(t, self.time, self.hip[:, k]) for k in range(3)], 1)
        return Track(self.rig, turn, hip, np.asarray(t, float))

    def frame(self, yaw, origin):
        """Moves into a frame with this heading and ground origin (scalars or per frame)."""
        inv = R.from_euler("y", -np.broadcast_to(yaw, len(self)))
        self.turn = {b: inv * r for b, r in self.turn.items()}
        self.hip = inv.apply(self.hip - origin)
        return self

    def mirror(self):
        flip = np.array([1, -1, -1, 1.0])  # reflect in x
        turn = {}
        for b, r in self.turn.items():
            other = b.replace("Left", "#").replace("Right", "Left").replace("#", "Right")
            turn[other] = R.from_quat(r.as_quat() * flip)
        return Track(self.rig, turn, self.hip * [-1, 1, 1], self.time.copy())

    def mix(self, other, t):
        turn = {b: blend(r, other.turn[b], t) for b, r in self.turn.items()}
        t = np.broadcast_to(np.asarray(t, float), len(self))[:, None]
        return Track(self.rig, turn, self.hip * (1 - t) + other.hip * t, self.time.copy())

    # ---------------------------------------------------------------- legs and arms

    def solve_leg(self, side, ankle, pole=None):
        """Moves one ankle. The foot keeps its rotation and the knee keeps its plane."""
        rig = self.rig
        p = self.positions()
        root = p[side + "UpLeg"]
        if pole is None:
            mid = (root + p[side + "Foot"]) / 2
            fwd = self.turn["Hips"].apply([0, 0, 1.0])
            pole = unit(p[side + "Leg"] - mid) + 0.35 * fwd
        knee, end = two_bone(root, ankle, rig.thigh, rig.shin, pole)
        self._aim_pair(side + "UpLeg", side + "Leg", side + "Foot", root, knee, end, np.array([-1.0, 0, 0]))
        return end

    def solve_arm(self, side, wrist, pole=None, hand=None):
        rig = self.rig
        p = self.positions()
        root = p[side + "Arm"]
        if pole is None:
            pole = p[side + "ForeArm"] - (root + p[side + "Hand"]) / 2
        elbow, end = two_bone(root, wrist, rig.arm, rig.fore, pole)
        rest_up = rig.pos[side + "ForeArm"] - rig.pos[side + "Arm"]
        self._aim_pair(side + "Arm", side + "ForeArm", side + "Hand", root, elbow, end,
                       np.cross(unit(rest_up), [0, 0, 1.0]))
        self.turn[side + "Hand"] = hand if hand is not None else self.turn[side + "ForeArm"]
        return end

    def _aim_pair(self, a, b, c, root, mid, end, rest_hinge):
        rig = self.rig
        hinge = np.cross(unit(mid - root), unit(end - mid))
        fallback = self.turn[a].apply(rest_hinge)
        weak = np.linalg.norm(hinge, axis=1, keepdims=True) < 0.03
        hinge = np.where(weak, fallback, hinge)
        for bone, tip, v in ((a, b, mid - root), (b, c, end - mid)):
            rest = frame(rig.pos[tip] - rig.pos[bone], rest_hinge)
            self.turn[bone] = frame(v, hinge) * rest.inv()


def frame(y, x):
    """Rotation whose Y axis follows y, with X as close to x as possible."""
    y = unit(np.asarray(y, float))
    x = np.broadcast_to(x, y.shape)
    x = unit(x - y * (x * y).sum(-1, keepdims=True))
    return R.from_matrix(np.stack([x, y, np.cross(x, y)], -1))


def two_bone(root, target, upper, lower, pole):
    to = target - root
    dist = np.linalg.norm(to, axis=-1, keepdims=True)
    d = to / np.maximum(dist, 1e-6)
    reach = np.clip(dist, abs(upper - lower) + 0.001, upper + lower - 0.0015)
    along = (upper**2 - lower**2 + reach**2) / (2 * reach)
    height = np.sqrt(np.maximum(upper**2 - along**2, 0))
    bend = np.broadcast_to(pole, d.shape)
    bend = unit(bend - d * (bend * d).sum(-1, keepdims=True))
    return root + d * along + bend * height, root + d * reach


def retarget(rig, m: Motion, names):
    """Copies how far each source bone has turned from a shared reference pose."""
    s = m.skeleton
    rest_pos = lambda n: s.rest_pos[s.index[n]]
    one = lambda n: n if isinstance(n, str) else n[0]
    align = {b: R.identity() for b in BONES}
    chains = [("UpLeg", "Leg"), ("Leg", "Foot"), ("Arm", "ForeArm"), ("ForeArm", "Hand")]
    for side in SIDES:
        for a, b in chains:
            src = rest_pos(one(names[side + b])) - rest_pos(one(names[side + a]))
            align[side + a] = arc(rig.pos[side + b] - rig.pos[side + a], src)
        align[side + "Hand"] = align[side + "ForeArm"]
    turn = {}
    for b in BONES:
        n = names[b]
        parts = [n] if isinstance(n, str) else n
        rs = [m.r(x) * R.from_quat(s.rest_rot[s.index[x]]).inv() for x in parts]
        r = rs[0] if len(rs) == 1 else blend(rs[0], rs[1], 0.5)
        turn[b] = r * align[b]
    src_mid = (m.p(names["LeftUpLeg"]) + m.p(names["RightUpLeg"])) / 2
    src_leg = (rest_pos(names["LeftUpLeg"]) - rest_pos(names["LeftFoot"]))[1]
    scale = (rig.leg - rig.ankle) / src_leg
    rest_ankle = rest_pos(names["LeftFoot"])[1]
    floor = np.percentile(np.minimum(m.p(names["LeftFoot"])[:, 1], m.p(names["RightFoot"])[:, 1]), 5)
    hip = src_mid.copy()
    hip[:, 1] -= floor
    hip *= scale
    hip[:, 1] += rig.ankle
    return Track(rig, turn, hip, np.arange(len(hip)) / m.fps), scale
