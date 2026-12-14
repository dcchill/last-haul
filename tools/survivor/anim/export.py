"""Writes clips as an armature-only GLB that Godot imports with AnimationPlayer."""

import json
import struct

import numpy as np
from scipy.spatial.transform import Rotation as R

from rig import BONES, SIDES

GROUND = ["LeftGround", "RightGround"]


def local_tracks(rig, t):
    pos = t.positions()
    glob = {b: t.turn[b] * rig.rot[b] for b in BONES}
    rot = {}
    for b in BONES:
        p = rig.parent[b]
        q = (glob[p].inv() * glob[b] if p else glob[b]).as_quat()
        sign = np.sign((q[1:] * q[:-1]).sum(1))
        sign[sign == 0] = 1
        q[1:] *= np.cumprod(sign)[:, None]
        rot[b] = q
    return rot, pos["Hips"]


def write_glb(path, rig, clips):
    """clips: name -> (track, {side: ground positions} or None). Rotation and hip tracks only."""
    nodes, blob, views, accs = [], bytearray(), [], []

    def add(arr, kind):
        arr = np.ascontiguousarray(arr, "<f4")
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": arr.nbytes})
        acc = {"bufferView": len(views) - 1, "componentType": 5126, "count": len(arr), "type": kind}
        if kind == "SCALAR":
            acc["min"], acc["max"] = [float(arr.min())], [float(arr.max())]
        blob.extend(arr.tobytes())
        accs.append(acc)
        return len(accs) - 1

    at = {b: i for i, b in enumerate(BONES + GROUND)}
    for b in BONES:
        p = rig.parent[b]
        local = rig.rot[p].inv() * rig.rot[b] if p else rig.rot[b]
        off = rig.rot[p].inv().apply(rig.pos[b] - rig.pos[p]) if p else rig.pos[b]
        nodes.append({"name": b, "translation": [float(v) for v in off],
                      "rotation": [float(v) for v in local.as_quat()]})
    for b in GROUND:
        x = rig.pos[b.replace("Ground", "Foot")]
        nodes.append({"name": b, "translation": [float(x[0]), 0.0, float(x[2])]})
    for b in BONES[1:]:
        nodes[at[rig.parent[b]]].setdefault("children", []).append(at[b])
    root = len(nodes)
    nodes.append({"name": "Armature", "children": [at["Hips"], at[GROUND[0]], at[GROUND[1]], root + 1]})
    # A one-triangle skin is what makes importers treat the nodes as a skeleton.
    nodes.append({"name": "Marker", "mesh": 0, "skin": 0})
    order = BONES + GROUND
    inv = []
    for b in order:
        m = np.eye(4)
        if b in GROUND:
            x = rig.pos[b.replace("Ground", "Foot")]
            m[:3, 3] = [x[0], 0, x[2]]
        else:
            m[:3, :3] = rig.rot[b].as_matrix()
            m[:3, 3] = rig.pos[b]
        inv.append(np.linalg.inv(m).T.reshape(16))
    ibm = add(np.array(inv), "MAT4")
    tri = add(np.array([[0, 0, 0], [0.001, 0, 0], [0, 0.001, 0]]), "VEC3")
    accs[tri]["min"], accs[tri]["max"] = [0, 0, 0], [0.001, 0.001, 0]
    weights = add(np.array([[1, 0, 0, 0]] * 3), "VEC4")
    joints = np.zeros((3, 4), "<u2")
    while len(blob) % 4:
        blob.append(0)
    views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": joints.nbytes})
    blob.extend(joints.tobytes())
    accs.append({"bufferView": len(views) - 1, "componentType": 5123, "count": 3, "type": "VEC4"})
    joint_acc = len(accs) - 1
    anims = []
    for name, (t, grounds) in clips.items():
        rot, hips = local_tracks(rig, t)
        time = add(t.time, "SCALAR")
        samplers, channels = [], []

        def track(node, path, arr, kind):
            samplers.append({"input": time, "output": add(arr, kind), "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": {"node": node, "path": path}})

        for b in BONES:
            track(at[b], "rotation", rot[b], "VEC4")
        track(at["Hips"], "translation", hips, "VEC3")
        if grounds is None:
            pos = t.positions()
            grounds = {s: pos[s + "Foot"] * [1, 0, 1] for s in SIDES}
        for b in GROUND:
            track(at[b], "translation", grounds[b.replace("Ground", "")], "VEC3")
        anims.append({"name": name, "samplers": samplers, "channels": channels})
    doc = {
        "asset": {"version": "2.0", "generator": "tools/survivor/anim/build_clips.py"},
        "scene": 0, "scenes": [{"nodes": [root]}], "nodes": nodes,
        "meshes": [{"primitives": [{"attributes": {"POSITION": tri, "JOINTS_0": joint_acc, "WEIGHTS_0": weights}}]}],
        "skins": [{"joints": [at[b] for b in order], "inverseBindMatrices": ibm, "skeleton": root}],
        "animations": anims, "bufferViews": views, "accessors": accs,
        "buffers": [{"byteLength": len(blob)}],
    }
    js = json.dumps(doc, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    blob.extend(b"\0" * (-len(blob) % 4))
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(
        struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob))
        + struct.pack("<II", len(js), 0x4E4F534A) + js
        + struct.pack("<II", len(blob), 0x004E4942) + bytes(blob)
    )
