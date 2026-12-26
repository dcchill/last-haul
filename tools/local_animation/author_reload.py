"""Author the arm, part and digit tracks in an isolated Blender session.

Inputs are static fits from arsenal.tscn. No sampled gameplay motion or
third-party animation is used. All evaluated takes stay in the private job.
"""

import sys
from mathutils import Matrix as M, Vector as V, Quaternion as Q, Euler
import json, math, bpy
from pathlib import Path


def mat(row):
    return M.LocRotScale(V(row[:3]), Q(row[3:]), None)


def space(local):
    out = {}

    def visit(k):
        if k not in out:
            par = data["bones"][k][0]
            out[k] = (visit(par) if par else M.Identity(4)) @ mat(local[k])
        return out[k]

    for k in local:
        visit(k)
    return out


def smooth(a, b, t):
    u = min(1, max(0, (t - a) / (b - a)))
    return u * u * (3 - 2 * u)


def window(a, b, c, d, t):
    return smooth(a, b, t) * (1 - smooth(c, d, t))


def curve(f, rows):
    # Shape-preserving Hermite handles with distinct extrema per axis.
    def slope(i, j):
        if i == 0 or i == len(rows) - 1:
            return 0
        a, b, c = rows[i - 1 : i + 2]
        u = (b[j] - a[j]) / (b[0] - a[0])
        v = (c[j] - b[j]) / (c[0] - b[0])
        return 2 * u * v / (u + v) if u * v > 0 else 0

    if f <= rows[0][0]:
        return rows[0][1:]
    if f >= rows[-1][0]:
        return rows[-1][1:]
    i = next(i for i in range(len(rows) - 1) if rows[i + 1][0] >= f)
    a, b = rows[i : i + 2]
    h = b[0] - a[0]
    u = (f - a[0]) / h
    return [
        a[j]
        + (b[j] - a[j]) * u * u * (3 - 2 * u)
        + h * u * (1 - u) * ((1 - u) * slope(i, j) - u * slope(i + 1, j))
        for j in range(1, len(a))
    ]


Z = (0, 0, 0, 0, 0, 0)


def arc(a, b, t, via):
    m = a.lerp(b, t)
    m.translation += V(via) * (4 * t * (1 - t))
    return m


def limbs(side, wrist, shoulder, pole, roll):
    # Solve length in authoring space. Bake both twist bones, with the hand constrained independently.
    u, e, w = ["DEF-" + n + "." + side for n in ["upper_arm", "forearm", "hand"]]
    a, b, c = [(cam @ rest[k]).translation for k in [u, e, w]]
    l1 = (b - a).length
    l2 = (c - b).length
    wrist = wrist @ palm_to_hand[side]
    v = wrist.translation
    line = (v - shoulder).normalized()
    d = (v - shoulder).length
    start = l1 + l2 - 0.058
    if d > start:
        d = start + 0.056 * (1 - math.exp((start - d) / 0.056))
    shoulder = v - line * d
    mid = (d * d + l1 * l1 - l2 * l2) / (2 * d)
    # Let the elbow follow the palm as it turns over. Restrict its lateral
    # swing so a hand crossing the shoulder line cannot flip the elbow pole.
    knuckle = (rest[w].inverted() @ rest["DEF-f_middle.01." + side]).translation
    aim = (wrist.to_3x3() @ knuckle).normalized()
    normal = line.cross(pole).normalized()
    pole = normal.cross(line) - normal * (0.95 * aim.dot(normal))
    elbow = (
        shoulder
        + line * mid
        + (pole - line * pole.dot(line)).normalized() * math.sqrt(max(0, l1 * l1 - mid * mid))
    )
    upper = (b - a).rotation_difference(elbow - shoulder)
    axis = (v - elbow).normalized()
    # Roll around the fingers to preserve the contact patch.
    # Share excessive flexion with the forearm on close-in controls.
    angle = aim.angle(axis)
    if angle > 0.94:
        slack = angle - 0.94
        bend = slack - 0.22 * (1 - math.exp(-slack / 0.22))
        pivot = v + aim * 0.066
        q = Q(aim.cross(axis).normalized(), bend)
        offset = pivot + q @ (v - pivot) - v
        v = v + offset
        wrist = M.LocRotScale(v, q @ wrist.to_quaternion(), None)
        shoulder += offset
        elbow += offset
    lower = (c - b).rotation_difference(axis)
    hand = wrist.to_quaternion() @ (cam @ rest[w]).to_quaternion().inverted()
    delta = hand @ lower.inverted()
    twist = 2 * math.atan2(axis.dot(V((delta.x, delta.y, delta.z))), delta.w)
    # Use the shortest twist in the calibrated wrist frame.
    twist = (twist + math.pi) % (2 * math.pi) - math.pi
    out = {}
    for k, point, turn in [
        (u, shoulder, upper),
        (u + ".001", shoulder.lerp(elbow, 0.5), upper),
        (e, elbow, Q(axis, 0.3 * twist + roll) @ lower),
        (e + ".001", elbow.lerp(v, 0.5), Q(axis, 0.75 * twist + roll * 0.6) @ lower),
        (w, v, hand),
    ]:
        out[k] = cam.inverted() @ M.LocRotScale(point, turn @ (cam @ rest[k]).to_quaternion(), None)
    return out


def key(obj, m, i):
    obj.rotation_mode = "QUATERNION"
    q = m.to_quaternion()
    if obj.rotation_quaternion.dot(q) < 0:
        q.negate()
    obj.location = m.translation
    obj.rotation_quaternion = q
    for prop in ["location", "rotation_quaternion"]:
        obj.keyframe_insert(prop, frame=i)


def present(f, empty):
    keys = [
        (0, *Z),
        (0.021, 0.005, -0.006, -0.007, -0.03, 0.01, 0.026),
        (0.046, 0.009, -0.007, -0.013, -0.046, 0.032, 0.039),
        (0.094, -0.027, 0.045, 0.005, 0.19, 0.194, -0.325),
        (0.143, -0.036, 0.101, 0.023, 0.371, 0.305, -0.675),
        (0.169, -0.022, 0.109, 0.018, 0.39, 0.293, -0.738),
        (0.181, -0.019, 0.106, 0.016, 0.374, 0.275, -0.761),
        (0.199, -0.018, 0.102, 0.013, 0.347, 0.265, -0.784),
        (0.224, 0.001, 0.087, -0.006, 0.269, 0.211, -0.689),
        (0.287, 0.023, 0.033, -0.038, 0.102, 0.133, -0.369),
        (0.344, 0.017, 0.026, -0.031, 0.096, 0.156, -0.316),
        (0.427, 0.01, 0.048, -0.014, 0.166, 0.18, -0.47),
        (0.496, 0.002, 0.108, 0.02, 0.335, 0.263, -0.819),
        (0.547, -0.008, 0.125, 0.023, 0.376, 0.288, -0.914),
        (0.588, -0.014, 0.12, 0.018, 0.362, 0.292, -0.881),
        (0.62, -0.017, 0.116, 0.016, 0.349, 0.304, -0.866),
        (0.652, -0.018, 0.114, 0.012, 0.341, 0.32, -0.839),
        (0.684, -0.023, 0.095, -0.009, 0.31, 0.341, -0.635),
    ]
    if empty:
        keys.extend(
            [
                (0.749, -0.03, 0.025, 0.03, 0.137, 0.339, 0.121),
                (0.782, -0.026, 0.011, 0.05, 0.088, 0.29, 0.384),
                (0.796, -0.024, 0.011, 0.055, 0.09, 0.267, 0.432),
                (0.823, -0.035, 0.005, 0.074, 0.074, 0.242, 0.461),
                (0.841, -0.044, 0.008, 0.069, 0.089, 0.205, 0.439),
                (0.865, -0.046, 0.017, 0.027, 0.129, 0.144, 0.267),
                (0.886, -0.031, 0.009, -0.006, 0.061, 0.091, 0.109),
                (0.923, 0.006, -0.009, -0.018, -0.043, 0.005, -0.029),
                (0.946, 0.008, -0.008, -0.009, -0.032, -0.01, -0.026),
                (0.979, -0.001, 0.001, 0.001, 0.006, 0.001, 0.004),
                (1, *Z),
            ]
        )
    else:
        keys.extend(
            [
                (0.761, -0.05, 0.048, -0.023, 0.128, 0.185, -0.191),
                (0.806, -0.036, 0.021, -0.019, 0.051, 0.109, -0.093),
                (0.866, 0.005, -0.01, -0.015, -0.036, -0.008, 0.029),
                (0.89, 0.007, -0.009, -0.008, -0.028, -0.013, 0.02),
                (0.958, -0.001, 0.001, 0.002, 0.007, 0.001, -0.005),
                (1, *Z),
            ]
        )
    return curve(f, keys)


def shoulders(f, empty, tick):
    el = curve(
        f,
        [
            (0, 0.2, -1, 0.4, 0),
            (0.096, -0.26, -1, 0.25, -0.048),
            (0.198, -0.56, -1, 0.08, 0.067),
            (0.34, -0.86, -0.72, 0.22, -0.071),
            (0.406, -0.62, -0.71, 0.31, -0.05),
            (0.506, -0.48, -1, 0.39, 0.084),
            (0.635, -0.54, -1, 0.21, 0.017),
            (0.71, -0.78, -1, 0.22, -0.09),
            (0.797, -0.17, -1, 0.46, -0.046),
            (0.867, -0.31, -1, 0.26, 0.051),
            (0.965, 0.2, -1, 0.4, 0),
        ],
    )
    take = window(0.023, 0.163, 0.826 if empty else 0.685, 0.983 if empty else 0.898, f)
    ls = V((-0.17248, -0.21767, 0.04415)) + V((-0.016, 0.069, -0.049)) * take
    rs = V((0.17248, -0.14767, 0.04415)) + V(
        curve(
            f,
            [
                (0, 0, 0, 0),
                (0.136, -0.013, 0.018, 0.013),
                (0.29, 0.012, -0.004, -0.025),
                (0.521, -0.015, 0.022, 0.018),
                (0.649, -0.012, 0.018, -0.016),
                (0.8, -0.023, 0.009, 0.016),
                (0.93, 0.005, -0.003, -0.005),
                (1, 0, 0, 0),
            ],
        )
    )
    t = tick
    # Lead with elbow, keep the wrist on the load. Opposite shoulder receives the arrest later.
    push = curve(t, [(-14, 0), (-7, 0.43), (-4, 0.35), (-1, 0.8), (1, 1), (4, 0.71), (10, 0)])[0]
    brace = curve(t, [(-8, 0), (-2, 0.22), (0, 0.27), (3, 1), (8, 0.12), (13, 0)])[0]
    draw = window(0.006, 0.065, 0.109, 0.185, f)
    down = window(0.166, 0.205, 0.223, 0.32, f)
    cock = window(0.748, 0.79, 0.824, 0.878, f) if empty else 0
    ls += (
        V((-0.007, 0.021, -0.016)) * push
        + V((-0.008, 0.008, -0.014)) * draw
        + V((-0.013, -0.014, 0.015)) * down
        + V((-0.014, 0.005, -0.016)) * cock
    )
    rs += V((0.003, 0.01, 0.004)) * brace + V((0.007, 0.007, -0.009)) * draw + V((0.006, -0.003, 0.007)) * cock
    pole = (
        V(el[:3])
        + V((-0.1, 0.042, -0.067)) * push
        + V((-0.07, 0.032, 0.073)) * down
        + V((-0.135, 0.024, 0.041)) * cock
    )
    return ls, rs, pole, el[3] - 0.06 * push + 0.047 * down - 0.052 * cock, take, brace


I = M.Identity(4)
bu = M.Rotation(math.pi / 2, 4, "X")


def tr(x=0, y=0, z=0):
    return M.Translation(V((x, y, z)))


def pose(x, y, z, a=0, b=0, c=0):
    return tr(x, y, z) @ Euler((a, b, c), "ZXY").to_matrix().to_4x4()


# Presentation offsets at the strongest cant (metres), cant gain and the
# installed box's travel direction. Separate the rear and grip-fed wells.
PROFILES = {
    "lmg_m249_field": (0.014, -0.018, -0.046, 0.61, 0.073),
    "lmg_m249_para": (0.005, -0.012, -0.032, 0.68, 0.073),
    "rifle_ak105": (-0.01, 0.005, -0.005, 0.87, 0),
    "rifle_ak47": (-0.012, 0.004, -0.008, 0.82, 0),
    "rifle_aks74u": (-0.009, 0.003, 0.008, 0.91, 0),
    "rifle_as_val": (-0.017, -0.004, 0.018, 0.88, 0),
    "rifle_galil": (0.003, 0.002, -0.012, 0.93, 0),
    "rifle_vss": (-0.009, 0.007, 0.013, 0.82, 0),
    "rifle_m16_service": (-0.004, 0.005, -0.009, 1.01, 0.085),
    "rifle_mcx": (-0.015, 0.006, 0.009, 0.96, 0.085),
    "rifle_meridian": (-0.019, 0.012, 0.016, 0.98, 0.055),
    "rifle_qbz191": (-0.01, 0.008, 0.002, 0.94, 0.08),
    "rifle_qbz97": (-0.081, -0.01, -0.163, 0.62, 0.067),
    "rifle_slr": (-0.008, 0.003, 0.014, 0.95, 0.093),
    "smg_fmg9": (-0.024, 0.024, -0.047, 0.91, -0.265),
    "smg_ghm9": (-0.024, 0.03, 0.009, 1.02, 0.035),
    "smg_hornet": (-0.002, 0.019, 0.007, 1, 0.025),
    "rifle_l115a3": (-0.022, -0.008, -0.035, 0.72, -0.21),
    "rifle_m200": (-0.006, -0.017, -0.062, 0.56, -0.21),
    "rifle_parallax": (-0.089, -0.002, -0.197, 0.53, -0.21),
}


def bolt_handle(lift, pull):
    pivot = (
        V((0, 0, bolt.translation.z))
        if wid in ("rifle_m200", "rifle_l115a3")
        else V((0, 0, 0)) if wid == "rifle_rem700" else bolt.translation
    )
    turn = 0.42 if wid == "rifle_parallax" else (0.77 if wid == "rifle_rem700" else 0.88)
    return (
        tr(z=pull * (0.061 if wid == "rifle_parallax" else 0.086))
        @ M.Translation(pivot)
        @ pose(0, 0, 0, 0, 0, turn * lift)
        @ M.Translation(-pivot)
        @ bolt
    )


def impact(t):
    return curve(
        t,
        [
            (-8, 0, 0, 0),
            (-2, -0.002, -0.004, -0.002),
            (-1, -0.002, -0.004, -0.002),
            (0, 0.001, 0.001, 0),
            (1.5, 0.016, 0.028, 0.015),
            (2.6, 0.017, 0.035, 0.019),
            (5.7, -0.001, -0.004, 0.005),
            (7.5, -0.002, -0.003, 0),
            (11, 0, 0, 0),
        ],
    )


def magazine(f, t, empty):
    dx, dy, dz, cant, rake = PROFILES[wid]
    ak = gun.get("pose", wid) == "rifle_ak47"
    rock = ak or gun.get("pose", wid) == "rifle_galil"
    heavy = wid.startswith("lmg")
    rear = wid in ("rifle_parallax", "rifle_qbz97")
    latch = gun.get("cycle_sfx") == "bolt"
    dropped = empty and gun.get("reload_pose", wid) in ("rifle_m16_service", "rifle_mcx")
    axis = V((0, 1, rake)).normalized()
    heft = min(1.24, max(0.44, math.sqrt(2.75 / data["mass"])))
    work = window(0.015, 0.147, 0.674, 0.98, f)
    x, y, z, a, b, c = present(f, empty)
    if empty and (ak or latch):
        # Support hand must return before the firing hand crosses to the control.
        turn = window(0.653, 0.762, 0.845, 0.959, f)
        c -= turn * (0.72 if ak else 0.54)
        y += turn * 0.044
        b -= turn * 0.16
    if rear:
        b -= 0.28 * work
        a -= 0.14 * work
    if wid == "rifle_parallax" and empty:
        z -= 0.173 * window(0.651, 0.761, 0.864, 0.983, f)
    if heavy:
        b += 0.09 * work
        a *= 0.78
    if dropped:
        y -= 0.035 * window(0.21, 0.298, 0.363, 0.477, f)
        c += 0.22 * window(0.125, 0.19, 0.235, 0.36, f)
    body = hip @ pose(x + dx * work, y + dy * work, z + dz * work, a, b, c * cant)
    d, p, r = impact(t)
    opposition = curve(f, [(0.16, 0), (0.187, -0.003), (0.208, -0.01), (0.24, 0.004), (0.29, 0)])[0]
    body = body @ M.Translation(axis * heft * (d + opposition)) @ pose(0, 0, 0, p * heft, 0, r * heft)
    # Keep the front edge planted through the rock, including the final
    # angular drive. Straight boxes instead follow the assembly's own axis.
    if rock:
        lip = V((0, 0.011, -0.0385)) if ak else V((0, 0.047, -0.042))
        angle = curve(
            f,
            [
                (0.18, 0),
                (0.212, 0.241),
                (0.235, 0.352),
                (0.31, 0.413),
                (0.488, 0.403),
                (0.553, 0.348),
                (0.589, 0.236),
                (0.62, 0.2),
            ],
        )[0]
        angle *= 1 - smooth(-2.4, 0, t)
        tilt = pose(0, 0, 0, angle)
        box = tilt @ mag
        box.translation = (
            mag @ lip - box.to_3x3() @ lip + V((-0.004, -0.105, 0.022)) * window(0.234, 0.296, 0.458, 0.55, f)
        )
        leave, returning = 0.26, 0.541
    else:
        lift = curve(
            f,
            [
                (0, 0),
                (0.18, 0),
                (0.19, 0.006),
                (0.21, 0.056),
                (0.241, 0.114),
                (0.285, 0.164),
                (0.38, 0.232),
                (0.455, 0.202),
                (0.499, 0.149),
                (0.539, 0.094),
                (0.569, 0.057),
                (0.592, 0.043),
                (0.62, 0.037),
            ],
        )[0]
        if t >= -7:
            u = smooth(-7, -5, t)
            lift = (
                lift * (1 - u)
                + u * curve(t, [(-7, 0.051), (-5, 0.043), (-3, 0.039), (-2, 0.0365), (-1, 0.02), (0, 0)])[0]
            )
        box = M.Translation(-axis * lift * (1.17 if heavy else 1)) @ mag
        leave, returning = 0.248, 0.543
    low = window(leave, 0.343, 0.391, returning, f)
    pocket = pose(-0.139, -0.462 if heavy or latch else -0.43, -0.234, -0.12, -0.17, -0.48)
    scoop = window(0.387, 0.447, 0.46, 0.535, f)
    pocket = (
        tr(-0.022 * scoop, 0.147 * scoop, -0.093 * scoop)
        @ pocket
        @ pose(0, 0, 0, 0.17 * scoop, 0.11 * scoop, -0.27 * scoop)
    )
    box = body.inverted() @ arc(body @ box, pocket, low, (-0.055, 0.018, 0.012))
    seating = 1 - smooth(0.005, 0.085, (box.translation - mag.translation).length)
    grip = carry.lerp(seat, seating)
    if data["seat"] != data["carry"]:
        grip.translation.z -= 0.016 * seating * (1 - seating)
    pickup = smooth(0.018, 0.338 if dropped else 0.161, f)
    left = arc(
        ready,
        (body.inverted() @ pocket if dropped and f < 0.38 else box) @ grip,
        pickup,
        (-0.085, -0.061, -0.044),
    )
    if dropped and f < 0.38:
        free = smooth(0.22, 0.364, f)
        box = tr(*(-axis * 0.115 * smooth(0.18, 0.251, f))) @ mag
        box.translation += body.to_3x3().inverted() @ V((-0.08 * free, -0.72 * free * free, 0.03 * free))
        box = box @ pose(0, 0, 0, 0.65 * free * free)
        seating = 0
    hand_r = right
    action = bolt
    pull = 0
    grasp = smooth(0.264 if dropped else 0.087, 0.334 if dropped else 0.157, f)
    if not dropped:
        grasp *= 1 - window(0.323, 0.359, 0.376, 0.419, f)
        left = tr(-0.034 * (1 - grasp) * window(0.328, 0.348, 0.386, 0.418, f), 0, 0) @ left
    if t > 0:
        depart = tr(-0.057, -0.058, 0.014) @ mag @ seat
        left = arc(mag @ seat, depart, smooth(2.5, 10.5, t), (-0.008, -0.012, 0.002))
    if empty and (ak or latch):
        if ak:
            pull = window(0.742, 0.803, 0.832, 0.965, f)
            action = tr(z=0.075 * window(0.805, 0.832, 0.837, 0.86, f)) @ bolt
            held = tr(z=0.075 * smooth(0.805, 0.832, f)) @ bolt @ mat(data["reload_handle"])
        else:
            pull = window(0.751, 0.796, 0.864, 0.981, f)
            action = bolt_handle(window(0.799, 0.812, 0.848, 0.86, f), window(0.81, 0.83, 0.834, 0.852, f))
            held = action @ lever
        hand_r = arc(right, held, pull, (0.05, 0.019, 0.004))
        left = arc(left, ready, smooth(0.658, 0.747, f), (-0.042, -0.019, -0.025))
        back = smooth(0.675, 0.75, f)
    elif empty:
        travel = gun.get("action_travel", 0.072 if rock else 0.055)
        action = tr(z=travel * window(0.788, 0.831, 0.838, 0.86, f)) @ bolt
        held = tr(z=travel * smooth(0.788, 0.831, f)) @ bolt @ lever
        left = arc(
            left,
            held,
            smooth(0.67, 0.78, f),
            (-0.071, 0.022, -0.038 if rock or wid.startswith("smg") else 0.018),
        )
        left = (
            tr(
                -0.055 * smooth(0.831, 0.874, f),
                0.013 * smooth(0.831, 0.853, f),
                0.016 * smooth(0.848, 0.868, f),
            )
            @ left
        )
        left = arc(left, ready, smooth(0.856, 0.972, f), (-0.025, -0.036, 0.011))
        back = smooth(0.891, 0.971, f)
    else:
        left = arc(left, ready, smooth(0.681, 0.898, f), (-0.06, -0.034, -0.038))
        back = smooth(0.804, 0.905, f)
    hold = 1 - smooth(0.018, 0.083, f) + back
    hook = window(0.718, 0.776, 0.831, 0.867, f) if empty and not (ak or latch) else 0
    return body, left, hand_r, box, action, (hold, grasp, seating, hook, pull, 0)


def sleeve(f, t):
    # Draw the sealed sleeve under the receiver, then move the hand out
    # of the player's field before the sleeve disappears at the event.
    up = window(0, 0.214, 0.655, 0.96, f)
    lift = window(0.19, 0.345, 0.471, 0.667, f)
    d, p, r = impact(t)
    body = hip @ pose(
        -0.061 * up + 0.023 * lift,
        0.144 * up + 0.019 * lift,
        -0.045 * up - 0.048 * lift + 0.5 * d,
        0.14 * up + 0.41 * p,
        0.768 * up - 0.079 * lift,
        -0.34 * up + 0.15 * lift,
    )
    start = body.inverted() @ V((-0.169, -0.657, -0.36))
    rise = smooth(0.208, 0.473, f)
    travel = curve(f, [(0.443, 0), (0.49, 0.086), (0.559, 0.685), (0.595, 0.914), (0.606, 0.929), (0.62, 1)])[0]
    tilt = 1 - smooth(0.344, 0.545, f)
    box = pose(0, 0, 0, 0.178 * tilt, -0.202 * tilt, -0.77 - 0.134 * tilt) @ mag
    box.translation = start.lerp(V((-0.049, -0.16, 0.014)), rise).lerp(V((-0.082, -0.102, 0.716)), travel)
    box.translation.x -= 0.057 * math.sin(math.pi * rise)
    reach = window(0.014, 0.19, 0.632, 0.951, f)
    tuck = smooth(0.32, 0.97, travel)
    palm = box @ carry
    palm = M.LocRotScale(
        palm.translation,
        pose(0, 0, 0, 0, -1.53 * tuck, -0.19 * tuck).to_quaternion() @ palm.to_quaternion(),
        None,
    )
    left = arc(ready, palm, reach, (-0.104, -0.075, 0))
    return (
        body,
        left,
        right,
        box,
        bolt,
        (1 - smooth(0.01, 0.12, f) + smooth(0.816, 0.946, f), smooth(0.12, 0.194, f), 0, 0, 0, 0),
    )


def feed(f, t, empty):
    top = wid == "rifle_rem700"
    first = f <= first_end
    done = f > next_end
    u = min(1, f / first_end if first else (f - first_end) / (next_end - first_end))
    out = max(0, (f - next_end) / (1 - next_end))
    ready_in = smooth(0, 0.56, f / first_end) * (1 - smooth(0.04, 0.96, out))
    d, p, r = impact(t)
    sign = -1 if top else 1
    body = hip @ pose(
        -0.047 if top else -0.022, 0.099, -0.029, 0.31 if top else 0.46, 0.277, 0.734 if top else -0.889
    )
    body = hip.lerp(body, ready_in) @ pose(0, 0.63 * d * sign, -0.39 * d, p * sign, 0, r)
    start = V((-0.017, 0.058, -0.009)) if top else V((-0.011, -0.099, -0.033))
    end = V((0, 0.007, -0.033)) if top else V((0, -0.054, -0.115))
    press = curve(u, [(0.755, 0), (0.868, 0.43), (0.899, 0.46), (1, 1)])[0]
    low = 1 - smooth(0.43, 0.872, u) if first else window(0, 0.38, 0.405, 0.86, u)
    box = pose(0, 0, 0, 0, 0, -1.44 if top else 0) @ mag
    box.translation = end if not first and u < 0.39 else start.lerp(end, press)
    pocket = pose(-0.057, -0.362, -0.308, -0.167, 0.11, -0.31) @ M.LocRotScale(V(), box.to_quaternion(), None)
    box = body.inverted() @ arc(body @ box, pocket, low, (-0.066, 0.015, 0.007))
    roll = (1 - smooth(0, 0.2, u) if not first and u < 0.39 else smooth(0.796, 0.941, u)) if top else 0
    target = pose(-0.029 * roll, 0.007 * roll, 0.022 * roll, 0, 0, -0.96 * roll)
    grip = box.copy()
    grip.translation += target.translation
    grip = M.LocRotScale(grip.translation, target.to_quaternion() @ grip.to_quaternion(), None)
    reach = (smooth(0, 0.475, u) if first else 1) * (1 - smooth(0.048, 0.965, out))
    left = arc(ready, grip @ carry, reach, (-0.068, -0.015, -0.022))
    action = bolt
    hand_r = right
    pull = 0
    if top:
        v = min(1, f / first_end)
        pull = window(0, 0.22, 0.51, 0.84, v) + smooth(0, 0.317, out)
        turn = smooth(0.22, 0.335, v)
        slide = smooth(0.335, 0.505, v)
        if not empty:
            slide *= 1 - smooth(0.317, 0.553, out)
            turn *= 1 - smooth(0.553, 0.7, out)
            pull *= 1 - smooth(0.7, 0.883, out)
        action = bolt_handle(turn, slide)
        hand_r = arc(right, action @ lever, pull, (0.048, 0, 0))
    pinch = max(press, 0 if first else 1 - smooth(0, 0.235, u)) * (1 - out)
    return (
        body,
        left,
        hand_r,
        box,
        action,
        (1 - reach, window(0.149, 0.47 if first else 0.391, 0.796, 1, u), 0, 0, pull, pinch),
    )


def digit(k, weights, t):
    hold, grasp, seating, hook, pull, pinch = weights
    name, order, side = k.split(".")
    lag = {
        "DEF-thumb": 0.004,
        "DEF-f_index": 0,
        "DEF-f_middle": 0.005,
        "DEF-f_ring": 0.012,
        "DEF-f_pinky": 0.016,
    }[name] + (int(order) - 1) * 0.003

    def rot(tag):
        return mat(data["poses"][tag][k]).to_quaternion()

    if side == "R":
        return rot("ready").slerp(rot("right_handle"), smooth(0.19 + lag * 8, 1, pull))

    def close(q):
        return smooth(lag * 8, 0.87 + lag * 5, q)

    open_q = rot("open").slerp(rot("pinch"), pinch)
    roll = seating**2 if name in ("DEF-f_ring", "DEF-f_pinky") else seating
    load = rot("carry").slerp(rot("seat"), roll)
    if data["carry"] != data["seat"] and name in ("DEF-f_ring", "DEF-f_pinky", "DEF-f_middle"):
        load = load.slerp(open_q, 2 * seating * (1 - seating))
    if style != "shell":
        grasp *= 1 - smooth(2.5 + lag * 38, 8 + lag * 66, t)
    q = open_q.slerp(load, close(grasp))
    return q.slerp(rot("handle"), close(hook)).slerp(rot("ready"), close(hold))


def sample(f, empty):
    t = (f - 0.62) * ticks
    if style == "shell":
        t = (f - (first_end if f < first_end + 0.12 else next_end)) * ticks
        body, lh, rh, box, action, weights = feed(f, t, empty)
    elif style == "rocket":
        body, lh, rh, box, action, weights = sleeve(f, t)
    else:
        body, lh, rh, box, action, weights = magazine(f, t, empty)
    ls, rs, pole, roll, take, brace = shoulders(f, empty, t)
    if style == "shell":
        pulse = window(0.06, 0.25, 0.74, 0.98, f)
        ls = V((-0.17248, -0.21767, 0.04415)) + V((-0.018, 0.049, -0.029)) * pulse
        pole = V((0.2 - 0.69 * pulse, -1, 0.4 - 0.22 * pulse))
    if style == "rocket":
        pole = V((-0.7, -0.94, 0.33))
    if weights[4] > 0:
        rs += V((0.031, 0.021, 0.014)) * weights[4]
    out = limbs("L", body @ lh, ls, pole, roll)
    out.update(
        limbs(
            "R",
            body @ rh,
            rs,
            V((0.55 + take * 0.17, -1, 0.12 + take * 0.39 + 0.09 * brace)),
            0.079 * take + 0.035 * brace,
        )
    )
    local = {}
    for k, g in out.items():
        par = data["bones"][k][0]
        local[k] = out[par].inverted() @ g if par else g
    for k in rest:
        if k.startswith(("DEF-f_", "DEF-thumb")):
            v = mat(data["poses"]["ready"][k])
            local[k] = M.LocRotScale(v.translation, digit(k, weights, t), None)
    return local, body, box, action


def author(folder, dst, take):
    global palm_to_hand
    global data, gun, wid, style, rest, hip, cam, mag, bolt, ready, right, seat, carry, lever, ticks, first_end, next_end
    spec = folder / "rig.json"
    data = json.loads(spec.read_text())
    wid = data["id"]
    gun = data["gun"]
    style = gun["reload_style"]
    empty = take == "empty"
    rest = space({k: v[1] for k, v in data["bones"].items()})
    hip, cam, mag, bolt, ready, right, seat, carry, lever = [
        mat(data[k]) for k in ("hip", "camera", "Mag", "Action", "support", "firing", "seat", "carry", "handle")
    ]
    # The resolver stores a palm frame. The deform wrist has a different
    # bind basis. Measure this rotation once per side on the static rig.
    anchors = space(data["poses"]["ready"])
    palm_to_hand = {}
    for side, palm in [("L", ready), ("R", right)]:
        offset = (hip @ palm).inverted() @ cam @ anchors["DEF-hand." + side]
        assert offset.translation.length < 0.0001
        palm_to_hand[side] = offset.to_3x3().to_4x4()
    if style == "shell":
        length = gun["reload_start"] + gun["reload"] + 0.3
        first_end = gun["reload_start"] / length
        next_end = 1 - 0.3 / length
    else:
        length = gun["reload_empty" if empty else "reload"]
    ticks = round(length * 60)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(folder / "assembly.glb"))
    root = next(o for o in bpy.context.scene.objects if not o.parent)
    root.name = "Weapon_" + wid
    for part in ["Mag", "Trigger"]:
        if not bpy.data.objects.get(part):
            node = bpy.data.objects.new(part, None)
            bpy.context.scene.collection.objects.link(node)
            node.parent = root
    bpy.ops.import_scene.gltf(
        filepath=str(Path(__file__).resolve().parents[2] / "assets/survivor/hands/fists.glb")
    )
    arm = bpy.data.objects["Hands"]
    arm.animation_data_clear()
    for bone in arm.pose.bones:
        bone.matrix_basis = I
    arm.matrix_world = bu @ cam @ bu.inverted()
    bx = {k: (bu @ v).inverted() @ arm.data.bones[k].matrix_local for k, v in rest.items()}
    assert max(v.translation.length for v in bx.values()) < 0.0001
    scene = bpy.context.scene
    scene.render.fps = 60
    scene.frame_start = 0
    scene.frame_end = ticks
    scene.render.resolution_x, scene.render.resolution_y = 1280, 720
    bpy.ops.object.camera_add()
    scene.camera = bpy.context.object
    scene.camera.rotation_euler.x = math.pi / 2
    scene.camera.data.sensor_fit = "VERTICAL"
    scene.camera.data.angle = math.radians(80)
    scene.camera.data.clip_start = 0.012
    bpy.ops.object.empty_add()
    mount = bpy.context.object
    mount.location = (0.035, 0, 0.02)
    mount.scale = (1, 0.89, 1)
    root.parent = arm.parent = mount
    for i in range(ticks + 1):
        f = i / ticks
        if style != "shell" and i == round(0.62 * ticks):
            f = 0.62
        local, body, box, action = sample(f, empty)
        for k, v in local.items():
            key(arm.pose.bones[k], bx[k].inverted() @ mat(data["bones"][k][1]).inverted() @ v @ bx[k], i)
        for o, m in [(root, body), (bpy.data.objects["Mag"], box), (bpy.data.objects["Action"], action)]:
            key(o, bu @ m @ bu.inverted(), i)
    marks = (
        [(first_end, "First"), (next_end, "Repeat")]
        if style == "shell"
        else [(0.18, "Release"), (0.55, "Guide"), (0.62, "Seat"), (0.86, "Close")]
    )
    for t, label in marks:
        scene.timeline_markers.new(label, frame=round(t * ticks))
    scene.frame_set(round(ticks * 0.62))
    dst.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(dst / (take + ".blend")))
    export(spec, dst / (take + ".json"))
    print("AUTHORED", wid, take, ticks, flush=True)


if __name__ == "__main__":
    sys.path.insert(0, str(Path(__file__).resolve().parent))
    from export_view_take import export

    source, target, *ids = sys.argv[sys.argv.index("--") + 1 :]
    for folder in sorted(Path(source).glob("*/rig.json")):
        name = folder.parent.name
        if name in ("smg_vektor_m45", "pistol_p9", "rifle_ar15") or (ids and name not in ids):
            continue
        for take in (["empty"] if name == "launcher_rook" else ["empty", "tactical"]):
            author(folder.parent, Path(target) / name, take)
