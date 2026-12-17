"""Bake the trial library without editing the survivor or the production AnimationTree assets."""
from hashlib import sha256
import json
from pathlib import Path
import sys

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/survivor/anim"))
from export import local_tracks
from gait import close_loop, smoothstep, sole
from motion import Gltf
from rig import BONES, SIDES, UAL1, Rig, retarget, two_bone, unit
from scipy.spatial.transform import Rotation as R

source = Path(sys.argv[1])
rig_file = ROOT / "assets/survivor/buzzcut.glb"
rig = Rig(rig_file)
ual = Gltf(source)
base = ROOT / "assets/survivor/anim/survivor_clips.glb"
library = Gltf(base)
job = ROOT / ".animation-local/third-person-bake"
job.mkdir(parents=True, exist_ok=True)
clips = {}
manifest = {"skeleton": "PlayerAnimator / buzzcut A pose, metres, +Z before runtime flip",
            "sources": {"UAL1": {"path": source.name, "pack": "Quaternius Universal Animation Library Standard",
                                  "license": "CC0-1.0", "action": "Fixing_Kneeling / Interact"},
                        "survivor": {"path": str(base.relative_to(ROOT)), "license": "assets/survivor/anim/LICENSE.txt",
                                     "provenance": "data/player_clips.json"}},
            "files": {p.name: sha256(p.read_bytes()).hexdigest() for p in
                      [source, source.parent / ual.doc["buffers"][0]["uri"], rig_file, base]},
            "fps": 60, "motion": "in place", "events": "presentation only", "clips": {}}


def record(name, t, origin, edits, loop=False):
    rotations, hips = local_tracks(rig, t)
    assert np.isfinite(hips).all() and np.all(np.diff(t.time) > 0)
    assert all(np.isfinite(q).all() for q in rotations.values())
    if loop:
        assert np.linalg.norm(hips[0] - hips[-1]) < 1e-5
        assert all(abs(q[0] @ q[-1]) > 0.99999 for q in rotations.values())
    clips[name] = {"time": t.time.tolist(), "rotation": {b: q.tolist() for b, q in rotations.items()},
                   "hips": hips.tolist(), "loop": loop}
    license_id = "CC0-1.0" if origin.startswith("UAL1") else "survivor"
    manifest["clips"][name] = {"source": origin, "license": license_id, "edits": edits, "duration": float(t.time[-1]),
                               "stride": 0, "loop": loop, "validation": "candidate, review required"}


def source_clip(name):
    return retarget(rig, ual.motion(name), UAL1)[0]


def runtime_clip(name):
    # Identical target topology, so alignment is identity. Recover the actual hips,
    # bypassing the source-foot normalization used for unrelated skeletons.
    m = library.motion(name)
    t = retarget(rig, m, {b: b for b in BONES})[0]
    t.hip = (m.p("LeftUpLeg") + m.p("RightUpLeg")) * 0.5
    # The legacy generator used a reversed hinge convention for locomotion.
    # Untwist about each rest segment without moving any sampled joint centre.
    before = t.positions()
    for side in SIDES:
        for start, end in [("UpLeg", "Leg"), ("Leg", "Foot")]:
            bone = side + start
            axis = unit(rig.pos[side + end] - rig.pos[bone])
            if t.turn[bone].apply([1, 0, 0])[:, 0].mean() < -.45:
                t.turn[bone] = t.turn[bone] * R.from_rotvec(axis * np.pi)
    assert all(np.max(abs(p - before[b])) < 1e-6 for b, p in t.positions().items())
    return t


def grounded(t):
    p = t.positions()
    samples = []
    for side in SIDES:
        foot = side + "Foot"
        for point in sole(rig, side):
            samples.append((p[foot] + t.turn[foot].apply(point))[:, 1])
        samples.append(p[side + "Leg"][:, 1] - 0.065)
    t.hip[:, 1] -= np.min(samples, axis=0)
    return t


def support_leg(t, side, ankle):
    # This library is still +Z forward. The thigh-to-shin cross product points
    # along +X in flexion. Reversing that sign twists the skin half a turn.
    a, b, c = [side + name for name in ("UpLeg", "Leg", "Foot")]
    p = t.positions()
    pole = unit(p[b] - (p[a] + p[c]) * .5) + np.array([0., 0., .42])
    knee, end = two_bone(p[a], ankle, rig.thigh, rig.shin, pole)
    t._aim_pair(a, b, c, p[a], knee, end, np.array([1., 0., 0.]))
    for bone in (a, b):
        assert np.all(t.turn[bone].apply([1, 0, 0])[:, 0] > .1), (bone, "axial twist")


# The outer frames of Fixing_Kneeling contain the descent and recovery.
work = source_clip("Fixing_Kneeling")
kneel = work.take(np.arange(68, 243) / 60)
kneel.time -= kneel.time[0]
raw, origin = local_tracks(rig, kneel)
(job / "reference.json").write_text(json.dumps({"rotation": {b: q.tolist() for b, q in raw.items()},
                                              "hips": origin.tolist()}))
# Limit the source's deep mechanic fold for a rigid pack. Preserve measured wrist paths
# and bend planes as the loaded chest rises. Boot soles and knee define support.
hands = kneel.positions()
up = kneel.turn["Spine2"].apply([0, 1, 0])
correction = np.maximum(np.arctan2(up[:, 2], up[:, 1]) - np.deg2rad(38), 0)
for bone, weight in [("Spine", 0), ("Spine1", .22), ("Spine2", 1), ("Neck", .7),
                     ("Head", .4), ("LeftShoulder", 1), ("RightShoulder", 1)]:
    kneel.turn[bone] = R.from_euler("x", -weight * correction) * kneel.turn[bone]
for side in SIDES:
    wrist = hands[side + "Hand"].copy()
    wrist[:, 0] *= .76
    wrist[:, 2] += .145
    wrist[:, 1] -= .065
    kneel.solve_arm(side, wrist, hand=kneel.turn[side + "Hand"])
    foot = hands[side + "Foot"].copy()
    if side == "Right":
        # Fold the rear boot under, resting on the ball instead of the instep.
        kneel.turn["RightFoot"] = R.from_euler("x", np.full(len(kneel), 1.24))
        kneel.turn["RightToeBase"] = R.from_euler("x", np.full(len(kneel), .25))
        foot[:, 2] -= .028
    foot[:, 1] = -np.minimum.reduce([kneel.turn[side + "Foot"].apply(point)[:, 1]
                                     for point in sole(rig, side)])
    support_leg(kneel, side, foot)
record("search_low", grounded(close_loop(kneel)), "UAL1 Fixing_Kneeling",
       "Retarget frames 68-242, limit pack pitch, solve arms and boots, fit supporting knee, close seam", True)
high = source_clip("Interact")
record("search_high", grounded(close_loop(high)), "UAL1 Interact",
       "Retarget standing reach and correct ground and seam", True)
# Normalize the source set before blending it with the corrected pivot and search actions.
for action in library.doc["animations"]:
    name = action["name"]
    if name.startswith(("stand_", "crouch_", "limp_")):
        t = runtime_clip(name)
        record(name, close_loop(t), "survivor_clips.glb / " + name, "Correct thigh and shin roll in place", True)
        manifest["clips"][name].update(stride="data/player_clips.json", phase=[0, .5] if not name.endswith(("idle", "still")) else [])
# The two half-steps use the existing planted walk and the same neutral reference.
# The controller chooses time by speed. No root velocity is extracted.
walk = runtime_clip("stand_walk")
idle = runtime_clip("stand_idle")
for name, begin in [("start", True), ("stop", False)]:
    u = np.linspace(0, 1, 19)
    ref = walk.take(u * 0.5 + (0 if begin else 0.5))
    weight = smoothstep(0, 1, u)
    step = idle.take(0.3 * u).mix(ref, weight if begin else 1 - weight)
    record(name, grounded(step), "stand_idle + stand_walk", "Blend the measured half-cycle to or from rest")
# A pivot is a pair of short steps, not root yaw baked on top of controller yaw.
# Reuse the measured lateral action and solve the ankles over a compact support polygon.
for side, key in [("left", "l"), ("right", "r")]:
    lateral = runtime_clip("stand_" + side + "_walk")
    for angle, frames in [(45, 12), (90, 16), (180, 24)]:
        u = np.linspace(0, 1, frames + 1)
        t = lateral.take(u if angle == 180 else u * .5)
        t.time = u * frames / 60
        t.hip[:, [0, 2]] *= .55
        t.hip[:, 1] -= .025 * np.sin(np.pi * u)
        for leg in SIDES:
            pos = t.positions()[leg + "Foot"].copy()
            pos[:, [0, 2]] = 0.45 * pos[:, [0, 2]] + 0.55 * rig.pos[leg + "Foot"][[0, 2]]
            support_leg(t, leg, pos)
        record("pivot_%s%d" % (key, angle), grounded(t), "stand_" + side + "_walk",
               "Shorten lateral support, lower hips and solve leg chains, phase 0 to " +
               ("1" if angle == 180 else "0.5"))
(job / "tracks.json").write_text(json.dumps(clips))
(ROOT / "Documentation/ThirdPerson/motions.json").write_text(json.dumps(manifest, indent=2) + "\n")
print(len(clips), "motions", manifest["files"])
