"""Hand-keyed moves that no free recording covers. Each is a list of poses solved onto the rig.

A pose names only what it changes from the pose before it. Positions are metres in the body
frame: x to the character's left, y up, z forward, origin at the feet of the capsule. Angles are
(pitch, yaw, roll) in degrees. Positive pitch tips forward.
"""

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial.transform import Rotation as R

from rig import SIDES, Track, blend

STAND = dict(
    hip=(0, 0.89, 0), pelvis=(2, 0, 0), chest=(4, 0, 0), head=(0, 0, 0),
    foot_l=(0.11, 0.11, 0.02), foot_r=(-0.11, 0.11, -0.04), turn_l=(0, 8, 0), turn_r=(0, -8, 0),
    knee_l=(0.15, 0, 1), knee_r=(-0.15, 0, 1), toe_l=0, toe_r=0,
    hand_l=(0.27, 0.83, 0.08), hand_r=(-0.27, 0.83, 0.08),
    elbow_l=(0.3, 0, -1), elbow_r=(-0.3, 0, -1),
    palm_l=(0, 0, 0), palm_r=(0, 0, 0), fix_l=0, fix_r=0,
)


def euler(v):
    v = np.asarray(v, float)
    # Yaw, then pitch, then roll about the spine's own forward axis.
    return R.from_euler("YXZ", np.stack([v[:, 1], v[:, 0], v[:, 2]], 1), degrees=True)


def keyed(rig, keys, length, loop=False, fps=30.0, base=STAND):
    """keys: [(time share, pose)], or with loop=True poses that wrap round."""
    times, poses = [], []
    now = dict(base)
    for t, change in keys:
        now = {**now, **change}
        times.append(t)
        poses.append(now)
    n = max(int(round(length * fps)), 8)
    u = np.linspace(0, 1, n + 1)
    val = {}
    for k in base:
        y = np.array([np.atleast_1d(p[k]) for p in poses], float)
        x = np.array(times, float)
        if loop:
            x = np.r_[x - 1, x, x + 1]
            y = np.r_[y, y, y]
        if len(x) == 1:
            val[k] = np.repeat(y, n + 1, 0)
        else:
            val[k] = PchipInterpolator(x, y)(np.clip(u, x[0], x[-1]))
    return solve(rig, val, u * length)


def solve(rig, val, time):
    pelvis, chest, head = euler(val["pelvis"]), euler(val["chest"]), euler(val["head"])
    turn = {"Hips": pelvis, "Spine": blend(pelvis, chest, 0.35), "Spine1": blend(pelvis, chest, 0.7),
            "Spine2": chest, "Neck": blend(chest, head, 0.45), "Head": head}
    for side, s in zip(SIDES, "lr"):
        foot = euler(val["turn_" + s])
        turn[side + "Foot"] = foot
        turn[side + "ToeBase"] = foot * R.from_euler("x", -val["toe_" + s][:, 0], degrees=True)
        turn[side + "Shoulder"] = chest
        for part in ("UpLeg", "Leg"):
            turn[side + part] = pelvis
        for part in ("Arm", "ForeArm", "Hand"):
            turn[side + part] = chest
    t = Track(rig, turn, val["hip"].copy(), time)
    for side, s in zip(SIDES, "lr"):
        t.solve_leg(side, val["foot_" + s], val["knee_" + s])
        # Let the collarbone follow a raised or reaching arm, as a real shoulder does.
        p = t.positions()
        reach = val["hand_" + s] - p[side + "Arm"]
        local = chest.inv().apply(reach) / (rig.arm + rig.fore)
        lift = np.clip(local[:, 1] + 0.25, 0, 1.2) * 22
        out = np.clip(local[:, 2], -0.4, 1.0) * 14
        sign = 1 if side == "Left" else -1
        turn[side + "Shoulder"] = chest * R.from_euler("zy", np.stack([lift * sign, -out * sign], 1), degrees=True)
        t.solve_arm(side, val["hand_" + s], val["elbow_" + s])
        fix = np.clip(val["fix_" + s][:, 0], 0, 1)
        turn[side + "Hand"] = blend(turn[side + "ForeArm"], euler(val["palm_" + s]), fix)
    return t


def swap(pose):
    """The same pose on the other side of the body."""
    out = {}
    for k, v in pose.items():
        other = k[:-1] + {"l": "r", "r": "l"}[k[-1]] if k[-2:] in ("_l", "_r") else k
        if k.startswith(("foot", "knee", "hand", "elbow")) or k == "hip":
            v = (-v[0], v[1], v[2])
        elif not np.isscalar(v):
            v = (v[0], -v[1], -v[2])
        out[other] = v
    return out


# ------------------------------------------------------------------ prone

PRONE = {
    **STAND, "hip": (0, 0.15, -0.28), "pelvis": (86, 0, 0), "chest": (64, 0, 0), "head": (4, 0, 0),
    "foot_l": (0.2, 0.08, -1.05), "foot_r": (-0.2, 0.08, -1.05), "turn_l": (138, 24, 0),
    "turn_r": (138, -24, 0), "knee_l": (0.7, -0.6, 0.2), "knee_r": (-0.7, -0.6, 0.2),
    "hand_l": (0.12, 0.05, 0.52), "hand_r": (-0.12, 0.05, 0.5),
    "elbow_l": (0.8, -1, -0.2), "elbow_r": (-0.8, -1, -0.2),
}


def prone_idle(rig):
    breath = {"chest": (62.5, 0, 0), "hip": (0, 0.153, -0.28), "head": (3, 2, 0)}
    return keyed(rig, [(0, {}), (0.5, breath)], 4.0, True, base=PRONE)


def prone_crawl(rig):
    """Left knee draws up with the right arm forward, then the other pair."""
    push = {
        "hip": (0.03, 0.15, -0.28), "pelvis": (84, 9, 9), "chest": (66, -9, -6), "head": (4, 0, 0),
        # Left leg drawn up ready to push, right leg straight behind.
        "foot_l": (0.36, 0.08, -0.72), "turn_l": (128, 48, 0), "knee_l": (1, -0.25, 0.5),
        "foot_r": (-0.17, 0.08, -1.1), "turn_r": (142, -16, 0), "knee_r": (-0.5, -1, 0.2),
        "hand_r": (-0.13, 0.05, 0.66), "hand_l": (0.2, 0.05, 0.3),
        "elbow_l": (1, -0.7, -0.1), "elbow_r": (-0.6, -1, 0),
    }
    half = {
        "hip": (0, 0.16, -0.28), "pelvis": (86, 0, 0), "chest": (64, 0, 2), "head": (4, 0, 0),
        "foot_l": (0.24, 0.08, -0.95), "turn_l": (136, 30, 0), "knee_l": (0.8, -0.6, 0.3),
        "foot_r": (-0.27, 0.1, -0.92), "turn_r": (134, -34, 0), "knee_r": (-0.9, -0.4, 0.4),
        "hand_r": (-0.14, 0.05, 0.48), "hand_l": (0.16, 0.1, 0.5),
        "elbow_l": (0.8, -0.8, -0.1), "elbow_r": (-0.8, -0.8, -0.1),
    }
    return keyed(rig, [(0, push), (0.25, half), (0.5, swap({**PRONE, **push})),
                       (0.75, swap({**PRONE, **half}))], 1.0, True, 40.0, PRONE)


def belly_slide(rig):
    stretch = {
        "hip": (0, 0.16, -0.3), "pelvis": (88, 0, 0), "chest": (72, 0, 0), "head": (10, 0, 0),
        "foot_l": (0.17, 0.17, -1.06), "foot_r": (-0.13, 0.12, -1.09),
        "hand_l": (0.2, 0.07, 0.78), "hand_r": (-0.18, 0.06, 0.62),
    }
    shake = {"chest": (70, 1.5, 1.5), "foot_l": (0.18, 0.21, -1.05), "hand_l": (0.21, 0.07, 0.75)}
    return keyed(rig, [(0, stretch), (0.5, shake)], 0.7, True, base=PRONE)


# ------------------------------------------------------------------ dive, stagger

def dive(rig):
    """Drives off the back leg, then stretches out with the arms ahead."""
    drive = {
        "hip": (0, 0.66, 0.02), "pelvis": (38, 0, 0), "chest": (52, 0, 0), "head": (14, 0, 0),
        "foot_r": (-0.12, 0.2, -0.55), "turn_r": (48, -5, 0), "foot_l": (0.12, 0.3, 0.02),
        "turn_l": (25, 5, 0), "hand_l": (0.2, 0.85, 0.5), "hand_r": (-0.2, 0.8, 0.45),
        "elbow_l": (0.8, -0.6, -0.4), "elbow_r": (-0.8, -0.6, -0.4),
    }
    flight = {
        "hip": (0, 0.6, -0.12), "pelvis": (72, 0, 0), "chest": (78, 0, 0), "head": (22, 0, 0),
        "foot_l": (0.16, 0.62, -0.86), "foot_r": (-0.12, 0.46, -0.94), "turn_l": (112, 10, 0),
        "turn_r": (106, -8, 0), "knee_l": (0.3, -1, 0.4), "knee_r": (-0.2, -1, 0.4),
        "hand_l": (0.2, 0.7, 0.92), "hand_r": (-0.2, 0.62, 0.88),
    }
    brace = {
        "hip": (0, 0.36, -0.2), "pelvis": (84, 0, 0), "chest": (74, 0, 0), "head": (12, 0, 0),
        "foot_l": (0.17, 0.46, -0.98), "foot_r": (-0.13, 0.36, -1.02),
        "hand_l": (0.22, 0.3, 0.74), "hand_r": (-0.22, 0.26, 0.7),
    }
    return keyed(rig, [(0, drive), (0.34, flight), (1, brace)], 0.6)


def stagger(rig):
    """Only the hips, spine and arms are used. The feet keep stepping under it."""
    hit = {
        "hip": (0.02, 0.8, -0.06), "pelvis": (-8, 8, 3), "chest": (-17, 16, 7), "head": (12, 0, -5),
        "hand_l": (0.52, 1.08, 0.2), "hand_r": (-0.46, 0.98, 0.3),
        "elbow_l": (0.6, -0.4, -0.8), "elbow_r": (-0.6, -0.5, -0.8),
    }
    catch = {
        "hip": (-0.02, 0.74, 0), "pelvis": (16, -5, -3), "chest": (30, -9, -5), "head": (2, 0, 2),
        "hand_l": (0.4, 0.74, 0.34), "hand_r": (-0.42, 0.8, 0.26),
    }
    rise = {"hip": (0, 0.84, 0), "pelvis": (6, 0, 0), "chest": (12, 0, 0), "head": (0, 0, 0),
            "hand_l": (0.3, 0.82, 0.16), "hand_r": (-0.3, 0.82, 0.16)}
    return keyed(rig, [(0, {}), (0.16, hit), (0.55, catch), (1, rise)], 0.6)


# ------------------------------------------------------------------ traversal

# Vault and climb follow the route: the capsule rises over the first half, then crosses. The
# body frame rises with it, so the ledge comes down to y = 0 at the half-way point.

def vault(rig):
    plant = {
        "hip": (0, 0.8, 0.04), "pelvis": (20, 0, 0), "chest": (34, 6, 0), "head": (6, 0, 0),
        "hand_l": (0.24, 0.72, 0.42), "hand_r": (-0.3, 0.95, 0.3), "foot_r": (-0.12, 0.16, -0.36),
        "turn_r": (34, -6, 0), "foot_l": (0.1, 0.34, 0.16), "turn_l": (8, 6, 0),
        "palm_l": (70, 0, 0), "fix_l": 0.7,
    }
    over = {
        "hip": (-0.1, 0.6, 0.02), "pelvis": (26, -10, -24), "chest": (44, 6, -12), "head": (6, 0, 4),
        "hand_l": (0.3, 0.03, 0.2), "hand_r": (-0.46, 0.72, 0.3),
        "foot_l": (-0.28, 0.22, 0.24), "turn_l": (12, -30, -24), "foot_r": (-0.42, 0.3, -0.12),
        "turn_r": (40, -36, -24), "knee_l": (-0.5, 0.6, 1), "knee_r": (-0.9, 0.4, 0.8),
        "palm_l": (86, 0, 0), "fix_l": 1,
    }
    pass_by = {
        "hip": (-0.07, 0.66, 0.02), "pelvis": (14, -6, -14), "chest": (32, 4, -8), "head": (4, 0, 0),
        "hand_l": (0.3, 0.08, -0.14), "hand_r": (-0.44, 0.84, 0.28),
        "foot_l": (-0.12, 0.12, 0.42), "turn_l": (-6, -12, -8), "foot_r": (-0.26, 0.24, 0.2),
        "turn_r": (8, -18, -12), "knee_l": (-0.1, 0.5, 1), "knee_r": (-0.4, 0.5, 1),
    }
    out = {
        "hip": (0, 0.79, 0), "pelvis": (10, 0, 0), "chest": (20, 0, 0), "head": (2, 0, 0),
        "hand_l": (0.34, 0.66, -0.12), "hand_r": (-0.32, 0.84, 0.26), "foot_l": (0.08, 0.13, 0.3),
        "turn_l": (-8, 4, 0), "foot_r": (-0.12, 0.2, -0.12), "turn_r": (16, -6, 0),
        "knee_l": (0.1, 0, 1), "knee_r": (-0.1, 0, 1), "fix_l": 0,
    }
    return keyed(rig, [(0, plant), (0.48, over), (0.72, pass_by), (1, out)], 1.0)


def climb(rig):
    """Hang, pull until the hands are at the waist, get a foot on top and stand."""
    hang = {
        "hip": (0, 0.84, -0.04), "pelvis": (-4, 0, 0), "chest": (2, 0, 0), "head": (-28, 0, 0),
        "hand_l": (0.22, 1.82, 0.28), "hand_r": (-0.22, 1.82, 0.28),
        "elbow_l": (0.7, -1, -0.1), "elbow_r": (-0.7, -1, -0.1),
        "foot_l": (0.1, 0.2, 0.1), "turn_l": (24, 4, 0), "foot_r": (-0.11, 0.06, -0.1),
        "turn_r": (40, -4, 0), "palm_l": (40, 0, 0), "palm_r": (40, 0, 0), "fix_l": 0.8, "fix_r": 0.8,
    }
    pull = {
        "hip": (0, 0.8, -0.1), "pelvis": (10, 0, 0), "chest": (26, 0, 0), "head": (-10, 0, 0),
        "hand_l": (0.26, 1.02, 0.26), "hand_r": (-0.26, 1.02, 0.26),
        "elbow_l": (0.9, 0.5, -0.6), "elbow_r": (-0.9, 0.5, -0.6),
        "foot_l": (0.12, 0.42, 0.16), "turn_l": (20, 8, 0), "foot_r": (-0.12, 0.08, -0.22),
        "turn_r": (48, -4, 0), "palm_l": (80, 0, 0), "palm_r": (80, 0, 0), "fix_l": 1, "fix_r": 1,
    }
    top = {
        "hip": (0.02, 0.56, -0.08), "pelvis": (38, 4, 3), "chest": (58, 0, 0), "head": (6, 0, 0),
        "hand_l": (0.25, 0.04, 0.36), "hand_r": (-0.27, 0.04, 0.36),
        "elbow_l": (0.9, 0.2, -0.7), "elbow_r": (-0.9, 0.2, -0.7),
        "foot_l": (0.2, 0.12, 0.12), "turn_l": (4, 16, 0), "knee_l": (0.7, 0.2, 1),
        "foot_r": (-0.12, 0.04, -0.46), "turn_r": (62, -6, 0), "knee_r": (-0.1, -0.2, 1),
    }
    push = {
        "hip": (0.03, 0.6, 0.04), "pelvis": (34, 2, 0), "chest": (44, 0, 0), "head": (4, 0, 0),
        "hand_l": (0.28, 0.26, 0.3), "hand_r": (-0.3, 0.2, 0.28), "foot_l": (0.14, 0.11, 0.12),
        "turn_l": (0, 10, 0), "foot_r": (-0.13, 0.24, -0.24), "turn_r": (36, -6, 0), "fix_l": 0.3, "fix_r": 0.3,
    }
    rise = {
        "hip": (0, 0.83, 0), "pelvis": (8, 0, 0), "chest": (16, 0, 0), "head": (0, 0, 0),
        "hand_l": (0.29, 0.8, 0.14), "hand_r": (-0.29, 0.8, 0.16), "foot_l": (0.11, 0.11, -0.06),
        "foot_r": (-0.11, 0.12, 0.16), "turn_r": (-4, -8, 0), "turn_l": (4, 8, 0),
        "knee_l": (0.15, 0, 1), "knee_r": (-0.15, 0, 1), "fix_l": 0, "fix_r": 0,
    }
    return keyed(rig, [(0, hang), (0.28, pull), (0.5, top), (0.7, push), (1, rise)], 1.0)


RUNG = 0.3


def ladder(rig):
    """One cycle climbs two rungs per limb. Held limbs sink at the speed the body rises."""
    travel = 2 * RUNG
    face = 0.36
    u = np.linspace(0, 1, 41)

    def limb(phase, low, hold):
        p = np.mod(u + phase, 1.0)
        held = p < hold
        s = np.clip((p - hold) / (1 - hold), 0, 1)
        e = s * s * (3 - 2 * s)
        start = low + travel * hold
        y = np.where(held, start - travel * p, (start - travel * hold) + travel * hold * e)
        off = np.where(held, 0, np.sin(np.pi * s))
        return y, off

    val = {k: np.repeat(np.atleast_2d(np.asarray(v, float)), 41, 0) for k, v in STAND.items()}
    sway = np.sin(2 * np.pi * u)
    val["hip"] = np.stack([0.025 * sway, np.full(41, 0.88), np.full(41, -0.06)], 1)
    val["pelvis"] = np.stack([np.full(41, 6.0), 3 * sway, 4 * sway], 1)
    val["chest"] = np.stack([np.full(41, 8.0), -4 * sway, -2 * sway], 1)
    val["head"] = np.stack([np.full(41, -14.0), 0 * u, 0 * u], 1)
    for s, sign, hp, fp in (("l", 1, 0.0, 0.5), ("r", -1, 0.5, 0.0)):
        y, off = limb(hp, 1.2, 0.68)
        val["hand_" + s] = np.stack([np.full(41, sign * 0.2), y, face - 0.1 * off], 1)
        val["elbow_" + s] = np.repeat([[sign * 0.6, -1, -0.3]], 41, 0)
        val["palm_" + s] = np.repeat([[-50.0, 0, 0]], 41, 0)
        val["fix_" + s] = np.full((41, 1), 0.5)
        y, off = limb(fp, 0.14, 0.68)
        val["foot_" + s] = np.stack([np.full(41, sign * 0.13), y, face - 0.15 - 0.1 * off], 1)
        val["turn_" + s] = np.stack([6 + 18 * off, np.full(41, sign * 6.0), 0 * u], 1)
        val["knee_" + s] = np.repeat([[sign * 0.5, 0.1, 1]], 41, 0)
    return solve(rig, val, u)
