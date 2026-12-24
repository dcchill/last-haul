"""Bake foot plants for the four Grab3D quadrupeds after mesh reduction."""

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Quaternion

FEET = ("frontToe.L", "frontToe.R", "rearToe.L", "rearToe.R")


def plants(source, name, speed):
    if name not in ("walk", "run"):
        target = np.broadcast_to(np.median(source, axis=0), source.shape).copy()
        target[:, :, 2] = 0.0
        # Deer lift a foreleg to look around. Preserve the high step.
        if name == "look-around":
            lift = np.clip((source[:, 1, 2] - 0.12) / 0.12, 0.0, 1.0)
            target[:, 1] += lift[:, None] * (source[:, 1] - target[:, 1])
        return target, np.ones(source.shape[:2])
    # In Blender the animals move towards -Y. Start at the source foot
    # reversals and offset each stance by the controller's travel.
    walk = name == "walk"
    start = [13, 5, 11, 3] if walk else [9, 7, 4, 6]
    duration = 7 if walk else 1
    frames = len(source)
    t = (np.arange(frames)[:, None] - start) % frames
    ground = t <= duration
    delta = (t - duration / 2) * speed / bpy.context.scene.render.fps
    anchor = source.copy()
    anchor[:, :, 1] -= delta
    anchor = (anchor * ground[..., None]).sum(0) / ground.sum(0)[:, None]
    target = source.copy()
    target[:, :, 0] = np.where(ground, anchor[:, 0], source[:, :, 0])
    target[:, :, 1] = np.where(ground, anchor[:, 1] + delta, source[:, :, 1])
    # Preserve the original flight path, adding clearance near the floor.
    phase = np.maximum(t - duration, 0) / (frames - duration)
    target[:, :, 2] = np.where(
        ground, 0.0, np.maximum(source[:, :, 2], (0.036 + 0.024 * np.sin(phase * np.pi)))
    )
    return target, np.where(ground, 1.0, 0.55)


def rotations(a):
    x, y = np.moveaxis(a, -1, 0)
    sx, sy, cx, cy = np.sin(x), np.sin(y), np.cos(x), np.cos(y)
    zeros = np.zeros_like(sx)
    return np.array([[cy, zeros, sy], [sx * sy, cx, -sx * cy], [-cx * sy, sx, cx * cy]]).transpose(
        2, 3, 0, 1
    )


def solve(chains, points, goals, weight):
    # Fit rotations in world space for each link and a common vertical
    # offset for the body. Keep the source bone lengths and local axes.
    F = len(points)
    links = np.concatenate([np.diff(points[:, group], axis=1) for group in chains], axis=1)
    mask = np.repeat(np.eye(4), [len(g) - 1 for g in chains], axis=1)
    n = links.shape[1]
    width = 2 * n + 1
    # Discourage large changes relative to the parent and to adjacent
    # frames, including across the loop. All frames share one solve.
    d = np.eye(n)
    for i in range(1, n):
        if np.array_equal(mask[:, i], mask[:, i - 1]):
            d[i, i - 1] = -1
    reg = np.zeros((width, width))
    reg[:-1, :-1] = np.kron(d.T @ d, np.diag([0.023**2, 0.065**2]))
    reg[-1, -1] = 0.19**2
    temporal = np.eye(F) - np.roll(np.eye(F), 1, axis=0)
    # Solve the short locomotion cycles together. For longer stationary
    # clips, fit each key independently and smooth in time to bound memory.
    coupled = F <= 16
    penalty = np.kron(np.eye(F) + 1.8 * temporal.T @ temporal, reg) if coupled else reg
    correction = np.zeros((F, width))
    for _ in range(14):
        angles = correction[:, :-1].reshape(F, n, 2)
        rot = rotations(angles)
        warped = (rot @ links[..., None])[..., 0]
        tips = points[:, [g[0] for g in chains]] + mask @ warped
        tips[:, :, 2] += correction[:, -1, None]
        error = goals - tips
        # Differentiate a rotated link about X and its rotated Y axis.
        # These axes allow pitch and lateral correction without a twist.
        jac = np.zeros((F, 4, 3, width))
        drx = np.cross([1, 0, 0], warped)
        dry = np.cross(rot[:, :, :, 1], warped)
        jac[:, :, :, 0:-1:2] = mask[None, :, None, :] * drx.transpose(0, 2, 1)[:, None]
        jac[:, :, :, 1:-1:2] = mask[None, :, None, :] * dry.transpose(0, 2, 1)[:, None]
        jac[:, :, 2, -1] = 1.0
        jac = (jac * weight[:, :, None, None]).reshape(F, 12, width)
        j_t = jac.transpose(0, 2, 1)
        rhs = j_t @ (error * weight[:, :, None]).reshape(F, 12, 1)
        if coupled:
            lhs = penalty.copy().reshape(F, width, F, width)
            lhs[np.arange(F), :, np.arange(F), :] += j_t @ jac
            rhs = rhs.ravel() - penalty @ correction.ravel()
            step = np.linalg.solve(lhs.reshape(F * width, F * width), rhs).reshape(F, width)
        else:
            step = np.linalg.solve(reg + j_t @ jac, rhs - reg @ correction[:, :, None])[:, :, 0]
        correction += step * min(0.72, 0.15 / (np.max(np.abs(step)) + 1e-7))
    if not coupled:
        padded = np.pad(correction, ((1, 1), (0, 0)), mode="edge")
        correction = (padded[2:] + 2 * correction + padded[:-2]) * 0.25
    print("PLANTS max joint correction (radians)", round(np.abs(d @ angles).max(), 3))
    return rotations(correction[:, :-1].reshape(F, n, 2)), correction[:, -1]


def lift_snout(neck, curves, f, data, low, muzzle):
    # The boar originally balanced on its snout at full reach.
    # Pitch the neck until the muzzle clears the planted feet.
    y, z = data[muzzle, 1] - neck.head.y, data[muzzle, 2] - neck.head.z
    gap = data[low, 2].min() + 0.023 - neck.head.z
    if z.min() < gap:
        lo, hi = 0.0, 0.90
        for _ in range(10):
            mid = 0.5 * (lo + hi)
            if (z * np.cos(mid) - y * np.sin(mid)).min() < gap:
                lo = mid
            else:
                hi = mid
        world = neck.matrix.to_quaternion()
        pitch = Quaternion((1, 0, 0), -hi)
        new = neck.rotation_quaternion @ world.inverted() @ pitch @ world
        for k, value in enumerate(new):
            c = curves.find(neck.path_from_id("rotation_quaternion"), index=k)
            c.keyframe_points.insert(f, value).interpolation = "LINEAR"


def bake(arm, mesh, take, offsets, profile):
    assert bpy.context.scene.render.fps == 24
    frames = len(offsets) - int(take.name == "walk")
    curves = take.layers[0].strips[0].channelbag(take.slots[0]).fcurves
    bones = arm.pose.bones
    legs = []
    # Joint counts differ, even between the fore and hind limbs.
    for name in FEET:
        bone = bones[name].parent
        chain = []
        while bone.name not in ("hips", "chest"):
            chain.append(bone)
            bone = bone.parent
        legs.append(chain[::-1])
    data = np.empty((len(mesh.data.vertices), 3), dtype="f")
    mesh.data.vertices.foreach_get("co", data.ravel())
    low = np.flatnonzero(data[:, 2] < 0.025)
    muzzle = np.flatnonzero(data[:, 1] < -0.5)
    toes = np.array([arm.data.bones[b].head_local[:] for b in FEET])
    owner = np.linalg.norm(data[low, None] - toes[None], axis=2).argmin(1)
    pads = [low[owner == i] for i in range(4)]
    points, axes = [], []
    for f in range(frames):
        bpy.context.scene.frame_set(f)
        evaluated = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
        evaluated.data.vertices.foreach_get("co", data.ravel())
        p, rotations = [], []
        chains = []
        for leg, pad in zip(legs, pads):
            chains.append(list(range(len(p), len(p) + len(leg) + 1)))
            for b in leg:
                p.append(b.head[:])
                rotations.append((b.matrix.to_quaternion(), b.rotation_quaternion.copy()))
            p.append((data[pad, 0].mean(), data[pad, 1].mean(), data[pad, 2].min()))
        points.append(p)
        axes.append(rotations)
    points = np.array(points)
    points[:, :, 2] += np.array(offsets[:frames])[:, None]
    goals, weight = plants(
        points[:, [g[-1] for g in chains]], take.name, profile.get(take.name, 0) / profile["scale"]
    )
    desired = goals.copy()
    # The first fit treats the foot as rigid. Measure the weighted skin in
    # Blender and compensate for that approximation on the second fit.
    for iteration in range(2):
        rotation, dz = solve(chains, points, goals, weight)
        for f in range(frames):
            i = 0
            for leg in legs:
                parent = Matrix.Identity(3).to_quaternion()
                for bone in leg:
                    world, local = axes[f][i]
                    move = Matrix(rotation[f, i]).to_quaternion()
                    # Convert relative rotations back to the bone rest basis.
                    new = local @ world.inverted() @ parent.inverted() @ move @ world
                    new.make_compatible(local)
                    for k, value in enumerate(new):
                        c = curves.find(bone.path_from_id("rotation_quaternion"), index=k)
                        c.keyframe_points.insert(f, value).interpolation = "LINEAR"
                        if take.name == "walk" and f == 0:
                            c.keyframe_points.insert(frames, value).interpolation = "LINEAR"
                    parent = move
                    i += 1
        bpy.context.view_layer.update()
        for f in range(frames):
            bpy.context.scene.frame_set(f)
            evaluated = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
            evaluated.data.vertices.foreach_get("co", data.ravel())
            for i, pad in enumerate(pads):
                point = (
                    data[pad, 0].mean(),
                    data[pad, 1].mean(),
                    data[pad, 2].min() + offsets[f] + dz[f],
                )
                goals[f, i] += 0.82 * (desired[f, i] - point)
            if weight[f].max() == 1.0:
                if take.name == "sniff" and iteration == 1:
                    lift_snout(bones["neck1"], curves, f, data, low, muzzle)
                    bpy.context.scene.frame_set(f)
                    evaluated = mesh.evaluated_get(bpy.context.evaluated_depsgraph_get())
                    evaluated.data.vertices.foreach_get("co", data.ravel())
                dz[f] = -data[:, 2].min() - offsets[f]
    # The walk already includes the first pose again at the end.
    return (np.array(offsets) + np.resize(dz, len(offsets))).tolist()


def soften(mesh, key):
    surface = bmesh.new()
    surface.from_mesh(mesh.data)
    surface.verts.ensure_lookup_table()
    layer = surface.verts.layers.deform.active
    count = len(surface.verts)
    weights = np.zeros((count, len(mesh.vertex_groups)))
    for v in surface.verts:
        for index, value in v[layer].items():
            weights[v.index, index] = value
    edges = np.array([(e.verts[0].index, e.verts[1].index) for e in surface.edges])
    i, j = np.concatenate((edges, edges[:, ::-1])).T
    coords = np.array([v.co[:] for v in surface.verts])
    source = weights.copy()

    def transfer(names, receiver, factor):
        to = mesh.vertex_groups[receiver].index
        for name in names:
            index = mesh.vertex_groups[name].index
            portion = weights[:, index] * np.clip(factor, 0, 1)
            weights[:, to] += portion
            weights[:, index] -= portion

    # In the originals a patch at the base of the neck follows the jaw.
    # Move that patch and its shoulder seam to the upper trunk. Thresholds
    # are in metres on the unscaled bind meshes, with -Y facing forward.
    if key == "deer":
        transfer(("jaw", "jaw_01"), "neck_01", (1.45 - coords[:, 2]) / 0.26)
        transfer(
            ("clavicle.L", "clavicle.R", "frontUpr.L", "frontUpr.R"),
            "neck_01",
            (-coords[:, 1] - 0.30) / 0.19,
        )
    if key == "boar":
        transfer(("jaw", "jaw_01", "head"), "neck1", (coords[:, 1] + 0.51) / 0.09)
        transfer(("clavicle.L", "clavicle.R"), "chest", (-coords[:, 1] - 0.18) / 0.17)
    # Diffuse over connected edges with inverse length weighting.
    # Leave the contact pads unchanged and fade in towards the ankle.
    scale = 1.0 / np.maximum(np.linalg.norm(coords[i] - coords[j], axis=1), 0.001) ** 1.5
    scale /= np.maximum(np.bincount(i, weights=scale, minlength=count)[i], 1e-8)
    for _ in range(9):
        mean = np.stack(
            [np.bincount(i, weights=k[j] * scale, minlength=count) for k in weights.T], axis=1
        )
        weights = weights * 0.38 + mean * 0.62
    blend = np.clip((coords[:, 2:3] - 0.07) / 0.08, 0, 1)
    weights = source + blend * (weights - source)
    keep = np.argsort(-weights, axis=1)[:, :4]
    top = np.take_along_axis(weights, keep, axis=1)
    assert (top.sum(axis=1) > 0).all()
    top /= top.sum(axis=1)[:, None]
    for v in surface.verts:
        v[layer].clear()
        for index, value in zip(keep[v.index], top[v.index]):
            if value > 1e-7:
                v[layer][int(index)] = float(value)
    surface.to_mesh(mesh.data)
    surface.free()
