"""Solve view-hand contact poses from a private contacts.tscn capture, in millimetres."""
import argparse
import json
from pathlib import Path

import numpy as np
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as R

from fit_fingers import chain, gaps, names, planes

# Isolate the handled section of a merged receiver. Values are relative to
# the assembled marker. Never fit the empty space between grip and fore-end.
def region(item, data, mode):
    meshes = data["points"]
    if mode == "reload_action":
        # Only the projecting end is accessible to the AK's right hand.
        tip = (np.array(meshes["Action"]) - data["action"]) * 1000
        return tip[tip[:, 0] > 10]
    body = np.vstack([v for k, v in meshes.items() if k not in ("Action", "Mag", "Trigger")])
    anchor = np.array(data[mode])
    p = (body - anchor) * 1000
    if mode == "mag":
        return (np.array(meshes["Mag"])-anchor)*1000
    if mode == "action":
        v = np.array(meshes["Action"])
        if item == "rifle_mcx":
            v = v[v[:, 2] > .046]
        if item == "pistol_p9":
            v = v[v[:, 2] > .024]
        if item == "rifle_rem700":
            # Fit the exposed knob alone. A hull around the shaft and lever
            # would put the fingers in the empty space above the stock.
            v = v[v[:, 0] > .037]
        return (v-anchor)*1000
    if mode == "right":
        low, high = -77, 31
        front, rear = -27, 38
        if item == "launcher_rook":
            low, high, front, rear = -90, 54, -49, 62
        if item in ("rifle_rem700", "shotgun_farmhand"):
            low, high, front, rear = -28, 51, -8, 72
        if item in ("pistol_p9", "rifle_ak47"):
            # Include the rear tang beneath the slide / dust cover, where
            # the thumb web bears. Exclude the forward trigger guard.
            high = 47
            front = -12 if item == "pistol_p9" else -21
            rear = 34
        return p[(p[:, 1] > low) & (p[:, 1] < high) & (p[:, 2] > front) &
                 (p[:, 2] < rear) & (abs(p[:, 0]) < 26)]
    if item == "shotgun_farmhand":
        return (np.array(meshes["Action"])-anchor)*1000
    if item == "rifle_rem700":
        # Support the broad wooden fore-end behind the narrow front tip.
        return p[(abs(p[:, 2] - 117) < 76) & (abs(p[:, 0]) < 30)]
    if item == "pistol_p9":
        # Cup the firing fingers. Inflate the grip by a finger's thickness.
        q = region(item, data, "right") + (np.array(data["right"])-anchor)*1000
        q[:, 0] *= 1.75
        q[:, 2] -= 11
        return q
    span = 47 if item == "launcher_rook" else 39
    return p[(abs(p[:, 2]) < 78) & (p[:, 1] > -38) & (p[:, 1] < 62) & (abs(p[:, 0]) < span)]


def contact_hulls(item, mode, verts):
    # A single hull bridges the hollow inside the AK curve. Overlap bands
    # so a knuckle near a boundary sees both sections of the actual box.
    if item == "rifle_ak47" and mode == "mag":
        return [planes(verts[(verts[:, 1] > y - 45) & (verts[:, 1] <= y)] / 1000)
                for y in range(15, -140, -30)]
    if item == "rifle_galil" and mode == "mag":
        return [planes(verts[(verts[:, 1] > y - 64) & (verts[:, 1] <= y)] / 1000)
                for y in range(70, -113, -45)]
    return [planes(verts / 1000)]


def contact_gaps(points, hulls):
    return np.minimum.reduce([gaps(points, h) for h in hulls])


def palm_frame(up, across):
    y = np.array(up, float) / np.linalg.norm(up)
    x = np.array(across, float) - y * np.dot(y, across)
    x /= np.linalg.norm(x)
    return R.from_matrix(np.stack([x, y, np.cross(x, y)], axis=1))


def fit_index(item, data, pose, grip):
    """Hold the wrist and other four digits fixed while placing the index pad."""
    # Four assemblies have the guard and trigger merged into the receiver.
    # These points in grip space are estimates from the side view.
    fixed = {"pistol_p9": [2, 23, -42], "rifle_rem700": [2, 24, -51],
             "shotgun_farmhand": [2, 23, -51], "launcher_rook": [2, 24, -46]}
    surface = None
    if "Trigger" in data["points"]:
        verts = (np.array(data["points"]["Trigger"]) - data["right"]) * 1000
        surface = planes(verts / 1000)
        height = np.quantile(verts[:, 1], .38)
        band = verts[np.abs(verts[:, 1]-height) < 7]
        pad = [2, height, band[:, 2].min()-5]
    else:
        pad = fixed[item]

    def finger(x):
        v = grip.copy()
        v[9:12], v[24:27] = x[:3], x[3:]
        return pose(v)

    def residual(x):
        points, _, _ = finger(x)
        p = points[1]
        center = .35 * p[2] + .65 * p[3]
        penalty = []
        if surface is not None:
            clearance = gaps(points, surface)[1]
            penalty = np.r_[np.minimum(clearance, 0).ravel()*3, clearance[2].min()*2]
        return np.r_[center-pad, np.minimum(p[1, 0]-14, 0), np.maximum(p[3, 0]-3, 0),
                     (x[:3] - [.36, .58, .43])*5, x[3:]*6, penalty]

    solve_index = least_squares(residual, [.35, .5, .4, 0, 0, 0],
                                bounds=([0]*3 + [-.55]*3, [1]*3 + [.55]*3))
    points, local, _ = finger(solve_index.x)
    if surface is not None:
        print(item, "index pad gap", round(gaps(points, surface)[1].min(), 2), flush=True)
    return R.from_matrix(local[1]).as_quat()


# Index pad height and front edge (mm in Mag space), local slope (radians).
# Follow the bend where the glove lands, not the line from lip to floorplate.
BOX_GRIPS = {
    "rifle_mcx": (-79, -36, .15), "rifle_m16_service": (-38, -45, .28),
    "rifle_galil": (-37, -53, .34),
    "rifle_slr": (-38, -38, .20),
    "rifle_as_val": (-41, -36, .25), "rifle_vss": (-9, -44, .31),
    "rifle_qbz191": (-36, -40, .43), "rifle_qbz97": (-43, -21, .18),
    "rifle_m200": (-19, -64, .02), "rifle_l115a3": (24, -36, .04),
    "rifle_parallax": (36, -24, -.02),
    "lmg_m249_field": (-38, -99, 0), "lmg_m249_para": (-38, -99, 0),
}

# Floorplate centre in Mag space (mm) and angle around X (radians).
# The lower two fingers curl under the plate. The index and thumb steer.
BASE_GRIPS = {
    "smg_hornet": (0, -144, 0, 0), "smg_vektor_m45": (0, -220, -37, .16),
    "pistol_p9": (3, -45, 1, -.09), "rifle_meridian": (0, -123, 41, -.38),
    "smg_fmg9": (0, -88, 30, 0), "smg_ghm9": (0, -171, 30, -.17),
}

# Short rifle boxes lose usable sidewall during seating.
SEATED = {
    "rifle_vss": (-39, -53, .29), "rifle_m200": (-51, -64, .02),
    "rifle_l115a3": (-27, -36, .04), "rifle_parallax": (-19, -28, -.02),
}


def solve(item, data, mode, *, section=None, vertical=False, seated=False):
    inspecting = mode == "inspect_mag"
    if inspecting:
        mode = "mag"
    handle = mode in ("action", "reload_action")
    right = mode in ("right", "reload_action") or handle and item in ("rifle_rem700", "rifle_parallax")
    tube = item in ("shotgun_farmhand", "rifle_rem700")
    wrap = vertical or (mode == "mag" and not tube and item != "launcher_rook") or (mode == "left" and item == "pistol_p9")
    base = BASE_GRIPS.get(item) if mode == "mag" and not inspecting else None
    ak_mag = item == "rifle_ak47" and mode == "mag"
    box = (SEATED if seated else BOX_GRIPS).get(item) if mode == "mag" else None
    side = "R" if right else "L"
    s = data[side]
    labels = names(side)
    source = np.array([s["joints"][name] for name in labels])
    p = chain(source.reshape(5, 3, -1))
    axis = R.from_quat([s["axes"][name] for name in labels])
    parent = (axis * R.from_quat(source[:, 6:]).inv()).as_matrix().reshape(5, 3, 3, 3)
    delta = axis.inv().apply(np.diff(p, axis=1).reshape(15, 3)).reshape(5, 3, 3)
    rel = axis.inv() * R.from_matrix(np.roll(parent, -1, axis=1).reshape(15, 3, 3))
    rel = rel.as_matrix().reshape(5, 3, 3, 3)
    rest = R.from_quat([data["rig"][n][0] for n in labels])
    curl = (rest.inv() * R.from_quat([data["rig"][n][1] for n in labels])).as_rotvec()
    palm = R.from_quat(s["palm"])
    knuckles = p[:, 0] - np.array(s["pivot"])*1000
    verts = region(item, data, mode) if section is None else section
    # The broad ammo boxes expose their left end to the hand. Rotate the
    # fitting space so the fingers hook that corner, then undo it on output.
    box_frame = R.identity()
    if box and item.startswith("lmg_"):
        box_frame = R.from_euler("y", 90, degrees=True)
        verts = box_frame.inv().apply(verts)
    hulls = contact_hulls(item, mode, verts)
    center = (verts.min(0) + verts.max(0)) * .5
    goal = np.array([.40, .46, .50, .54, .56])
    basis = palm
    offset = np.array(s["pivot_offset"])*1000
    if handle:
        # Oppose the thumb and hook the two leading digits over the exposed
        # end. Keep the remaining fingers on the outside of the receiver.
        sign = 1 if right or item == "rifle_ak47" else -1
        if not right:
            basis = palm_frame([.12, -.05, -1], [0, 1, -.25])
        if item == "rifle_ak47" and not right:
            basis = R.from_rotvec([0, 0, -2.7]) * basis
        offset = center + [sign * 65, 10, 77]
        if item == "pistol_p9":
            offset = np.array([-32., 15., 161.])
        goal = np.array([.42, .47, .5, .51, .54])
    elif right:
        goal = np.array([.50, .08, .60, .65, .70])
        offset += [4, 0, 4]
        if tube:
            offset += [0, 22, 29]
    elif wrap:
        basis = palm_frame([.22, -.12, -1], [0, 1, -.22])
        offset = center + [-46, 7, 68]
        if mode == "mag":
            offset[1] -= 18
        if ak_mag:
            basis = palm_frame([.2, .06, -1], [.05, 1, .18])
            offset = np.array([-45., -95., 54.])
        if base:
            guide = np.array(base[:3])
            tangent = R.from_rotvec([base[3], 0, 0])
            half = np.ptp(verts[:, 0]) * .5
            basis = tangent * palm_frame([.42, .07, -1], [-.66, .78, 0])
            offset = guide + tangent.apply([-57, -23, 64])
        if box:
            index_y, front, slope = box
            tangent = R.from_rotvec([slope, 0, 0])
            guide = np.array([0, index_y, front])
            half = np.abs(verts[:, 0]).max()
            basis = tangent * palm_frame([.21, 0, -1], [.04, 1, 0])
            offset = guide + tangent.apply([-half-32, -28, 86])
        goal = np.array([.49, .48, .55, .60, .65])
    else:
        offset += [-3, 4, 0]
        if mode == "mag":
            offset += [9, 8, -27]
        if item == "launcher_rook":
            offset += [-12, -5, 0]
            if mode == "mag":
                offset = np.array([-52., -99., 45.])
        if item == "shotgun_farmhand" and mode == "left":
            offset += [0, -12, -57]
        if item == "rifle_rem700" and mode == "left":
            offset += [0, -12, 117]
    target = np.repeat(goal, 3)
    def pose(x):
        turn = R.from_rotvec(x[:3])*basis
        change = (turn*palm.inv()).as_matrix()
        local = (rest*R.from_rotvec(curl*x[6:21, None])).as_matrix().reshape(5, 3, 3, 3)
        local[:, 0] = local[:, 0] @ R.from_rotvec(x[21:].reshape(5, 3)).as_matrix()
        mat = change @ parent[:, 0]
        points = [offset+x[3:6]+knuckles @ change.T]
        for j in range(3):
            mat = mat @ local[:, j]
            points.append(points[-1]+(mat @ delta[:, j, :, None])[:, :, 0])
            mat = mat @ rel[:, j]
        return np.stack(points, axis=1), local, turn

    def residual(x):
        out, _, _ = pose(x)
        gap = contact_gaps(out, hulls)
        if not right and not handle:
            gap -= 1.25
        contact = gap[:, 1:].min((1, 2))
        apart = np.linalg.norm(np.diff(out[1:], axis=0), axis=-1)
        bend = (x[6:21]-target).reshape(5, 3)
        extra = []
        if handle and item == "pistol_p9":
            # Oppose the thumb and first two fingertips at the rear serrations.
            # The thumb passes behind the back plate to the far face.
            contact[3:] = 0
            thumb = [[3, 24, 117], [19, 17, 97], [21, 8, 78]]
            extra.extend(((out[0, 1:] - thumb) * .84).ravel())
            extra.extend(((out[1:3, -1] - [[-21, 13, 65], [-21, -1, 69]]) * .64).ravel())
            extra.extend(np.maximum(out[3:, :, 0] + 27, 0).ravel())
            extra.extend(gap[:3, -1, -1] * .85)
        elif handle and item == "rifle_rem700":
            # Cup the ball between the thumb and the first two fingers so
            # the same grip can draw the handle and then push it home.
            contact[3:] = 0
            pads = [[55, -38, 33], [49, -36, 3], [50, -51, 5]]
            extra.extend(((out[:3, -1] - pads) * .84).ravel())
            extra.extend(gap[:3, -1, -1] * .78)
            extra.extend(np.maximum(26 - out[3:, :, 0], 0).ravel())
        elif handle:
            # The handle moves with the wrist. Constrain contacts to its
            # outer edge even if the source mesh includes the full bolt.
            edge = np.argmax(verts[:, 0]*sign)
            contact[3:] = 0
            target_x = verts[edge, 0]
            extra.extend((out[1:3, -1, 0]-target_x)*.55)
            extra.extend((out[1:3, -1, 1]-center[1])*.42)
            extra.extend((out[1:3, -1, 2]-center[2])*.42)
            extra.extend(np.minimum((out[1:, 0, 0]-target_x)*sign-8, 0))
            extra.extend(np.minimum((out[3:, 1:, 0]-target_x)*sign, 0).ravel())
        elif right:
            contact[1] = 0
            # Extended index stays on the outboard side of the guard.
            height = 38 if tube else 27
            extra.extend(((out[1, 1:]-[[29, height, -20], [28, height+5, -43],
                                       [26, height+6, -60]])*.44).ravel())
            extra.extend(np.minimum(out[1, 1:, 0]-24, 0)*2)
            extra.extend(np.maximum(out[2, 1:, 1]-(15 if tube else 1), 0))
            if item in ("pistol_p9", "rifle_ak47"):
                # Wrap behind the tang before the thumb turns forward.
                thumb = [[-4, 26, 41], [-19, 24, 24], [-23, 18, 7]]
                extra.extend(((out[0, 1:] - thumb)*.68).ravel())
                extra.extend((out[2:, -1, 0]+9)*.4)
                extra.extend((out[2:, -1, 1]-[-8, -24, -40])*.42)
                if item == "pistol_p9":
                    # Prevent the little finger curling under the magazine.
                    extra.extend((offset + x[3:6] - [45, -3, 102])*.73)
                    extra.extend((out[0, 1:] - thumb).ravel()*.88)
                    extra.extend(np.maximum(out[0, 1:, 1]-31, 0)*2)
                    extra.extend((out[4, 1:] - [[24, -37, -4], [12, -41, -19],
                                                [-2, -43, -20]]).ravel()*.75)
                    extra.extend((out[2:4, -1, 2]+19)*.58)
        elif base:
            local = (out - guide) @ tangent.as_matrix()
            pads = local[:, -1]
            targets = [[-half-7, 24, 6], [half+6, 26, -12], [half+6, 8, -5],
                       [9, -7, 2], [-5, -8, 14]]
            if item == "pistol_p9":
                # The firing hand ends just above the plate. Flatten the
                # first two fingers so they clear its little finger.
                targets[:3] = [[-half-7, 6, 0], [half+5, 0, -16], [8, -7, -6]]
                extra.extend(np.maximum(out[1:, :, 1] + 45, 0).ravel() * 3)
                extra.extend(np.maximum(out[0, :, 1] + 34, 0) * 2)
            extra.extend(((pads - targets) * [.50, .62, .26]).ravel())
            extra.extend(np.maximum(local[0, :, 0] + half + 4, 0) * 2)
            extra.extend(gap[:, -1, -1] * .9)
            extra.extend(np.maximum(local[3:, :, 1] + 6, 0).ravel())
            extra.append(max(0, np.linalg.norm(offset + x[3:6])-248) * 4)
        elif box:
            # The thumb pad opposes the fingertips. Keep knuckles stacked
            # along the near wall and wrap around the leading edge. A
            # lower finger can fold under a short box during the final push.
            local = (out - guide) @ tangent.as_matrix()
            pads = local[:, -1]
            extra.extend((pads[:, 1] - [3, 0, -21, -40, -58]) * .53)
            extra.extend((local[1:, 0, 0] + half + 17) * .40)
            extra.extend((local[1:, 0, 2] - 9) * .23)
            extra.extend(np.maximum(local[0, :, 0] + half + 4, 0) * 3)
            extra.extend((pads[0] - [-half-7, 3, 32]) * [.65, .19, .22])
            extra.extend((pads[1:, 0] - min(half + 6, 21)) * (.24 if seated else .56))
            extra.extend((pads[1:, 2] - 10) * .24)
            extra.extend(gap[:, -1, -1] * .87)
            extra.extend(gap[1:, 1, 1] * .29)
            extra.extend(np.maximum(out[:, :, 1] - index_y - 9, 0).ravel() * 1.65)
            if not seated:
                extra.extend(np.minimum(out[:, :, 1] - verts[:, 1].min() - 8, 0).ravel())
        elif wrap:
            if item == "pistol_p9" and mode == "left":
                # The thumb pivots at its base while all other fingers keep
                # their contact. Its pad must reach the release on that arc.
                pivot = out[0, 0] + np.asarray(data["left"]) * 1000
                radius = np.linalg.norm(out[0, -1] - out[0, 0])
                extra.append((np.linalg.norm(pivot - [-22, -33, 7]) - radius) * 3)
            if ak_mag:
                extra.extend(x[3:6]*.6)
                extra.extend(x[:3]*22)
                extra.extend(np.maximum(out[:, :, 1] + 18, 0).ravel())
                extra.extend((out[1:, -1, 0] - 11)*.53)
                extra.extend(gap[1:, -1, -1]*.65)
            extra.extend(np.maximum(out[0, :, 0]+10, 0))
            extra.extend((out[1:, -1, 0]-10)*.22)
            extra.extend((out[1:, 0, 0]+27)*.22)
            extra.extend(gap[1:, 1, 1]*.32)
        else:
            if tube and mode == "mag":
                # Seat the thumb and index pads on the round, allowing the
                # rest of the hand to cup it loosely during the approach.
                extra.extend(gap[:2, -1, -1]*.85)
                extra.extend((out[:2, -1, 2]+24)*.28)
            extra.extend(gap[1:, 1, 1]*.38)
            extra.extend(np.maximum(out[0, 1:, 0]+12, 0))
            extra.extend(np.minimum(out[1:, -1, 0]-8, 0)*.4)
        return np.concatenate([np.minimum(gap, 0).ravel()*4, contact,
                               np.minimum(apart-13, 0).ravel()*2,
                               x[:3]*12, x[3:6]*.16, x[21:]*13,
                               bend.ravel()*6, np.diff(bend, axis=1).ravel()*7, extra])

    limit = np.r_[[.65]*3, [37, 38, 40]]
    spread = np.repeat([.5, .28, .24, .22, .22], 3)
    best = None
    for scale in (1, .35, .7):
        initial = np.r_[np.zeros(6), target*scale, np.zeros(15)]
        if base:
            initial[6:9] = [.55, .68, .9]
            initial[21:24] = [-.19, .12, -.34]
        if box:
            # Start with the web outside the near wall. Starting from the
            # relaxed fist can trap the thumb inside a narrow magazine.
            initial[:6] = [.28, -.04, .16, -7, -28, 0]
            initial[6:9] = [.55, .67, .94]
            initial[21:24] = [-.19, .12, -.42]
        if item == "pistol_p9" and mode == "right":
            # Start below the slide with the web behind the tang.
            initial[:6] = [.21, -.16, .09, -5, -14, 37]
            initial[6:21] = np.repeat([.70, .10, .40, .35, .30], 3) * scale
        fit = least_squares(residual, initial,
            bounds=(np.r_[-limit, np.zeros(15), -spread], np.r_[limit, np.ones(15), spread]),
            max_nfev=60)
        if best is None or fit.cost < best.cost:
            best = fit
        out, local, turn = pose(best.x)
        clearance = contact_gaps(out, hulls).min((1, 2))
        check = np.delete(clearance, 1) if right else clearance
        if check.min() > -1 and check.max() < 4:
            break
    print(item, mode, clearance.round(1), 'offset', (offset+best.x[3:6]).round(1), flush=True)
    result = dict(origin=box_frame.apply(offset+best.x[3:6])/1000, palm=(box_frame*turn).as_quat(),
                  digits=R.from_matrix(local.reshape(15, 3, 3)).as_quat(), gap=clearance)
    if mode == "right" and section is None:
        result["trigger"] = fit_index(item, data, pose, best.x)
    if item == "pistol_p9" and mode == "left":
        # Turn only the support thumb at its base, leaving the gripping
        # fingers planted. The frame lever spans z = 0–30 mm on the left.
        joint = turn * palm.inv() * R.from_matrix(parent[0, 0])
        start = joint.inv().apply(out[0, -1] - out[0, 0])
        for key, pad in [("slide_ready", [-25, -23, 10]), ("slide_press", [-22, -33, 7])]:
            end = joint.inv().apply(pad - np.array(data["left"]) * 1000 - out[0, 0])
            rotation, _ = R.align_vectors(end, start)
            result[key] = (rotation * R.from_matrix(local[0, 0])).as_quat()
    return result


def generate(folder):
    lines = ["extends RefCounted", "## Fitted by tools/local_animation/fit_contacts.py in local grip space.",
             "## Each row holds the wrist offset, palm frame and five proximal-to-distal chains.",
             "const POSES := {"]
    def vec(v):
        return ("Quaternion" if len(v) == 4 else "Vector3") + "(" + ", ".join(map(str, v.round(7))) + ")"
    for src in sorted(folder.glob("*.json")):
        if src.name == "calibrate.json":
            # reload.tscn exports the M4 separately for fit_fingers.py.
            continue
        data = json.loads(src.read_text())
        lines.append(f'\t"{src.stem}": {{')
        modes = ["right", "left", "mag", "action"]
        if src.stem in SEATED:
            modes.insert(3, "seat")
        if src.stem == "pistol_p9":
            modes.insert(3, "inspect_mag")
        if src.stem == "rifle_ak47":
            modes.append("reload_action")
        for mode in modes:
            if mode == "action" and src.stem == "shotgun_farmhand":
                continue
            if mode in ("mag", "action") and mode.capitalize() not in data["points"]:
                continue
            profile = solve(src.stem, data, "mag", seated=True) if mode == "seat" else solve(src.stem, data, mode)
            lines.append(f'\t\t"{mode}": [{vec(profile["origin"])}, {vec(profile["palm"])},')
            for digit in np.split(profile["digits"], 5):
                lines.append("\t\t\t" + ", ".join(map(vec, digit)) + ",")
            lines.append("\t\t],")
            if mode == "right":
                lines.append('\t\t"trigger": [' + ", ".join(map(vec, profile["trigger"])) + "],")
            if "slide_press" in profile:
                for key in ("slide_ready", "slide_press"):
                    lines.append(f'\t\t"{key}": {vec(profile[key])},')
        lines.append("\t},")
    lines.append("}")
    (folder.parent/"weapon_grips.gd").write_text("\n".join(lines)+"\n", newline="\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("geometry", type=Path)
    generate(parser.parse_args().geometry)
