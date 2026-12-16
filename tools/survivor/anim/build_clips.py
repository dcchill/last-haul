"""Builds assets/survivor/anim/survivor_clips.glb and data/player_clips.json.

    python tools/survivor/anim/build_clips.py <100STYLE folder> <UAL1 gltf> <UAL2 glb>

Sources and licences are in assets/survivor/anim/LICENSE.txt. Needs numpy and scipy.
"""

import csv
import json
import sys
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation as R

sys.path.insert(0, str(Path(__file__).parent))
import gait
from export import write_glb
from motion import Gltf, gait_cycles, load_bvh, yaw_of
from rig import BONES, SIDES, STYLE100, UAL1, UAL2, Rig, Track, blend, retarget

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "assets/survivor/anim/survivor_clips.glb"
TABLE = ROOT / "data/player_clips.json"
FEET = ["Hips", "LeftToe", "LeftAnkle", "RightToe", "RightAnkle"]


class Sources:
    def __init__(self, style, ual1, ual2):
        self.rig = Rig(ROOT / "assets/survivor/buzzcut.glb")
        self.style = Path(style)
        self.ual = {1: (Gltf(ual1), UAL1), 2: (Gltf(ual2), UAL2)}
        with open(self.style / "Frame_Cuts.csv") as f:
            self.cuts = {r["STYLE_NAME"]: r for r in csv.DictReader(f)}
        self._tracks = {}

    def recording(self, name):
        if name not in self._tracks:
            style, move = name.split("_")
            row = self.cuts[style]
            m = load_bvh(self.style / f"{name}.bvh", int(row[move + "_START"]), int(row[move + "_STOP"]))
            self._tracks[name] = (m, retarget(self.rig, m, STYLE100)[0])
        return self._tracks[name]

    def ual_clip(self, pack, name):
        g, names = self.ual[pack]
        return retarget(self.rig, g.motion(name), names)[0]


# Quaternius in-place loops, speed, stride and contact share. Brisk walking
# keeps a walking support phase while the stride opens up.
FORWARD = {
    "stand_walk": ("Walk_Loop", 0.95, 1.28, 0.60),
    "stand_brisk": ("Walk_Loop", 2.0, 1.72, 0.50),
    "stand_run": ("Jog_Fwd_Loop", 3.4, 2.3, 0.36),
    "stand_sprint": ("Sprint_Loop", 5.6, 3.2, 0.25),
}

# Recorded steps: source, travel heading relative to the body (degrees, positive left), wanted
# recorded speed, then the speed, stride (two steps) and ground contact the game uses.
GAITS = {
    "stand_back_walk": ("Neutral_BW", 180, 0.8, 0.85, 1.06, 0.58, 0.6),
    "stand_back_run": ("Rushed_BR", 180, 1.84, 2.9, 1.75, 0.40, 0.8),
    "stand_left_walk": ("Neutral_SW", 90, 0.6, 0.65, 0.76, 0.68, 0),
    "stand_left_run": ("Neutral_SR", 90, 1.45, 1.7, 1.02, 0.46, 0),
    "crouch_fwd": ("Crouched_FR", 0, 1.42, 1.7, 1.2, 0.52, 0.8),
    "crouch_back": ("Crouched_BR", 180, 1.2, 1.45, 1.1, 0.54, 0.8),
    "crouch_left": ("Crouched_SR", 90, 1.45, 1.5, 0.9, 0.54, 0),
    "limp_l_walk": ("LimpLeft_FW", 0, 0.65, 0.95, 0.95, 0.60, 0),
    "limp_l_run": ("LimpLeft_FR", 0, 1.29, 1.9, 1.15, 0.48, 0),
    "limp_r_walk": ("LimpRight_FW", 0, 0.7, 0.95, 0.95, 0.60, 0),
    "limp_r_run": ("LimpRight_FR", 0, 1.35, 1.9, 1.15, 0.48, 0),
}
WIDTH = {"stand_sprint": 0.045, "stand_run": 0.055, "stand_brisk": 0.07, "stand_walk": 0.085, "crouch_fwd": 0.1}

# Average forward lean of the chest in degrees. The recordings lean for a hurried actor, not a
# loaded one with something to look at.
LEAN = {
    "stand_walk": 3, "stand_brisk": 7, "stand_run": 13, "stand_sprint": 21, "stand_back_walk": 2,
    "stand_back_run": 3, "stand_left_walk": 4, "stand_left_run": 6, "crouch_fwd": 30,
    "crouch_back": 24, "crouch_left": 27, "limp_l_walk": 9, "limp_l_run": 13, "limp_r_walk": 9,
    "limp_r_run": 13,
}
CROUCH_HIP = 0.5


def pick_cycle(m, heading, speed):
    """The cleanest recorded cycle near this speed."""
    best = None
    for c in gait_cycles(m, FEET):
        ahead = {0: c["fwd"], 180: -c["fwd"], 90: c["side"]}[heading]
        off = {0: c["side"], 180: c["side"], 90: c["fwd"]}[heading]
        if ahead <= 0:
            continue
        cost = abs(ahead - speed) / speed * 2.2 + abs(off) * 0.6 + c["turn"] * 1.2 + c["loop"] + c["bend"] * 2
        cost += abs(c["duty_l"] - c["duty_r"]) * 1.5
        if best is None or cost < best[0]:
            best = (cost, c)
    return best[1]


def restyle(t, pose, bones, height):
    """Keeps a recording's movement but centres it on another posture."""
    out = t.copy()
    for b in bones:
        mean = R.from_quat(t.turn[b].as_quat()[:-1] * np.sign((t.turn[b].as_quat()[:-1] @ t.turn[b].as_quat()[0]))[:, None]).mean()
        out.turn[b] = pose[b] * mean.inv() * t.turn[b]
    if height is not None:
        out.hip[:, 1] += height - out.hip[:, 1].mean()
    return out


def set_lean(t, degrees):
    """Tips the spine so the chest leans this far on average and the head looks level."""
    up = t.turn["Spine2"].apply([0, 1, 0])
    now = np.degrees(np.arctan2(up[:, 2], up[:, 1])).mean()
    d = degrees - now
    chest = R.from_euler("x", d, degrees=True)
    t.turn["Spine"] = R.from_euler("x", d * 0.35, degrees=True) * t.turn["Spine"]
    t.turn["Spine1"] = R.from_euler("x", d * 0.7, degrees=True) * t.turn["Spine1"]
    t.turn["Spine2"] = chest * t.turn["Spine2"]
    for side in SIDES:
        t.turn[side + "Shoulder"] = chest * t.turn[side + "Shoulder"]
    f = t.turn["Head"].apply([0, 0, 1])
    look = np.degrees(np.arctan2(-f[:, 1], f[:, 2])).mean()
    yaw = np.degrees(np.arctan2(f[:, 0], f[:, 2])).mean()
    level = R.from_euler("x", -look, degrees=True) * R.from_euler("y", -yaw, degrees=True)
    t.turn["Head"] = level * t.turn["Head"]
    t.turn["Neck"] = blend(t.turn["Spine2"], t.turn["Head"], 0.45)
    return t


def pose_of(t, i=0):
    return {b: r[i] for b, r in t.turn.items()}


def forward_gaits(src, info):
    clips = {}
    for name, (loop, speed, stride, duty) in FORWARD.items():
        t = src.ual_clip(1, loop)
        t.hip[:, [0, 2]] -= t.hip[:, [0, 2]].mean(0)
        t = align_authored(t, duty)
        if name == "stand_run":
            # Keep the jog's compression under load within an 8 cm vertical range.
            y = t.hip[:, 1]
            y[:] = 0.85 + (y - y.mean()) * (0.08 / np.ptp(y))
        set_lean(t, LEAN[name])
        if speed > 2.0:
            # Keep the loaded torso facing ahead without changing the arm swing relative to it.
            correction = R.from_euler("y", -0.6 * yaw_of(t.turn["Spine2"]))
            for bone in BONES:
                if bone.startswith(("Spine", "Neck", "Head")) or bone.endswith(("Shoulder", "Arm", "Hand")):
                    t.turn[bone] = correction * t.turn[bone]
        lift = 0.45 if loop == "Walk_Loop" else 0.85
        clips[name] = (t, gait.plant(t, np.array([0, speed]), speed / stride, duty, WIDTH[name], lift=lift))
        info[name] = dict(source="UAL1 " + loop)
    return clips


def build_gaits(src, info):
    clips = forward_gaits(src, info)
    crouch = pose_of(src.ual_clip(1, "Crouch_Idle_Loop"))
    for name, (rec, heading, want, speed, stride, duty, sym) in GAITS.items():
        m, full = src.recording(rec)
        c = pick_cycle(m, heading, want)
        t = gait.cycle(full, c["a"], c["b"], m.fps, np.radians(heading), duty, sym)
        level = None
        if name.startswith("crouch"):
            t = restyle(t, crouch, ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head"], CROUCH_HIP)
        set_lean(t, LEAN[name])
        h = np.radians(heading)
        v = np.array([np.sin(h), np.cos(h)]) * speed
        clips[name] = (t, gait.plant(t, v, speed / stride, duty, WIDTH.get(name), level=level))
        info[name] = dict(source=rec, frames=[int(c["a"]), int(c["b"])], recorded=round(float(np.hypot(c["fwd"], c["side"])), 2))
        if name.endswith("left") or "_left_" in name:
            other = name.replace("left", "right")
            r = gait.shift_half(t.mirror())
            clips[other] = (r, gait.plant(r, v * [-1, 1], speed / stride, duty, level=level))
            info[other] = dict(source=name + " mirrored")
    return clips


def align_authored(t, duty):
    """Starts an in-place authored cycle at the left landing and gives it the usual timing."""
    n = len(t) - 1
    low = {}
    for side in SIDES:
        p = t.positions()
        heel, ball = gait.sole(t.rig, side)
        f = t.turn[side + "Foot"]
        y = np.minimum((p[side + "Foot"] + f.apply(heel))[:, 1], (p[side + "Foot"] + f.apply(ball))[:, 1])[:n]
        down = y < y.min() + 0.035
        # A rolling sole briefly clears the threshold inside sprint contact.
        low[side] = down | (np.roll(down, 1) & np.roll(down, -1))
    d = low["Left"]
    land = [i for i in range(n) if d[i] and not d[i - 1]][0]
    idx = np.r_[np.arange(land, n), np.arange(0, land + 1)]
    t = Track(t.rig, {b: r[idx] for b, r in t.turn.items()}, t.hip[idx], t.time - t.time[0])
    l, r = np.roll(low["Left"], -land), np.roll(low["Right"], -land)
    lift_l = [i for i in range(1, n) if l[i - 1] and not l[i]][0] / n
    land_r = [i for i in range(1, n) if r[i] and not r[i - 1]][0] / n
    lift_r = [i for i in range(1, n) if r[i - 1] and not r[i]][0] / n
    if duty == 0.5:
        # Lift and opposite landing share a key at this pace.
        lift_l, lift_r = land_r, 1.0
    return gait.symmetric(gait.warp(t, land_r, lift_l, lift_r, duty), 1.0)


def hand_axes(rig):
    """For each resting hand: along the palm, and from the little finger toward the thumb."""
    s = rig.gltf.skeleton
    at = lambda side, n: s.rest_pos[s.index[side + "Hand" + n]]
    return {side: [[round(float(x), 4) for x in v] for v in (
        at(side, "Middle1") - at(side, ""), at(side, "Index1") - at(side, "Pinky1"))] for side in SIDES}


def write_table(rig, clips, info):
    """The speed, stride, ground contact and foot spacing of each gait clip."""
    sets = {k: {"fwd": [], "back": [], "side": []} for k in ("stand", "crouch", "limp")}
    rows = [(n, 0, *g[1:]) for n, g in FORWARD.items()]
    rows.extend((n, g[1], g[3], g[4], g[5]) for n, g in GAITS.items())
    for name, heading, speed, stride, duty in rows:
        if name.startswith("limp_r"):
            continue
        kind = "limp" if name.startswith("limp_l") else name.split("_")[0]
        way = {0: "fwd", 180: "back", 90: "side"}[heading]
        t, grounds = clips[name]
        # Both feet pass through the middle of their contact half way through it.
        mid = [grounds[s][int(round((duty * 0.5 + k) * gait.FRAMES)) % gait.FRAMES] for s, k in (("Left", 0), ("Right", 0.5))]
        width = (mid[0][0] - mid[1][0]) / 2
        ahead = (mid[0][2] + mid[1][2]) / 2
        sets[kind][way].append([speed, stride, duty, round(float(width), 3), round(float(ahead), 3)])
    sets["limp"]["back"], sets["limp"]["side"] = sets["stand"]["back"], sets["stand"]["side"]
    # A crawl is one arm and leg pair each way per cycle.
    sets["prone"] = {w: [[0.75, s, 0.6, 0.16, 0]] for w, s in (("fwd", 0.95), ("back", 0.8), ("side", 0.7))}
    doc = {
        "_readme": "Generated by tools/survivor/anim/build_clips.py. gaits: [speed m/s, stride m (two steps), "
                   "ground contact share, foot distance from the centre line m, stance centre ahead of the hips m] "
                   "per direction, matching the clips. hands: the resting palm and thumb directions, in the model's axes. "
                   "Edit the generator, not this file.",
        "gaits": sets, "hands": hand_axes(rig), "sources": info,
    }
    TABLE.write_text(json.dumps(doc, indent="\t") + "\n", newline="\n")


def main():
    src = Sources(*sys.argv[1:4])
    info = {}
    clips = build_gaits(src, info)
    from actions import build_actions

    clips.update(build_actions(src, clips, info))
    if "--raw" in sys.argv:
        for pack, name in (a.split(":") for a in sys.argv[sys.argv.index("--raw") + 1].split(",")):
            clips["raw_" + name.replace("_Loop", "")] = (src.ual_clip(int(pack), name), None)
    write_table(src.rig, clips, info)
    write_glb(OUT, src.rig, clips)
    for name, (t, g) in clips.items():
        print(f"{name:18} {len(t):4} frames {t.time[-1]:.2f}s hip {t.hip[:,1].min():.2f}-{t.hip[:,1].max():.2f}", info.get(name))
    print(OUT, OUT.stat().st_size // 1024, "KB")


if __name__ == "__main__":
    main()
