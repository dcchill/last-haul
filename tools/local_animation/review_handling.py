"""Check arm and finger motion, moving contacts and camera poses in handling.tscn traces."""
import argparse
import json
from pathlib import Path

import numpy as np

from fit_contacts import BASE_GRIPS, BOX_GRIPS, SEATED, contact_gaps, contact_hulls, region
from fit_fingers import chain, gaps, names, planes
from review_fingers import interval


def m4_contacts(cfg, rows, raw):
    phases = np.array([interval(r) for r in rows])
    for mode in ("support", "strip", "insert", "right"):
        hull = planes(cfg[mode]["vertices"])
        indices = range(len(rows)) if mode == "right" else np.flatnonzero(phases == mode)
        relative = []
        attached = True
        hand = 15 if mode == "right" else 0
        for i in indices:
            points = chain(raw[i, hand:hand+15].reshape(5, 3, 10))
            if mode in ("strip", "insert"):
                row = rows[i]
                spare = mode == "insert" and row["f"] < .62
                frame = np.array(row["spare" if spare else "mag"]).reshape(4, 3)
                attached &= row["grasp"] >= .99 and row["spare_visible" if spare else "visible"]
                points = (points - 1000 * frame[3]) @ frame[:3].T
            relative.append(points)
        if relative:
            yield mode, contact_result(mode, relative, [hull], attached)


def contact_result(mode, relative, hulls, attached=True):
    # Test the full chain relative to the part. A good gap on a single
    # frame cannot rule out a hand slipping during the exchange.
    spread = np.max(np.linalg.norm(np.array(relative) - relative[0], axis=2))
    clearance = contact_gaps(relative[0], hulls).min((1, 2))
    # The two lower fingers can roll clear of the base on a short box.
    required = {"right": [0, 2, 3, 4], "action": [0, 1, 2], "seat": [0, 1, 2]}.get(mode, range(5))
    ok = attached and spread < 1 and clearance.min() >= -3 and clearance[required].max() <= 6
    return dict(samples=len(relative), drift_mm=round(float(spread), 4),
                gap_mm=clearance.round(3).tolist(), passed=bool(ok))


def magazine_contacts(item, cfg, rows, raw):
    # The free grip and the final push are rigid in magazine space. During
    # the roll between them only the thumb and index must remain planted.
    phases = {"mag": [], "seat": [], "roll": []}
    for i, row in enumerate(rows):
        if row["weights"][1] != 1 or not row["visible"]:
            continue
        position = row.get("seating", 0)
        phase = "mag" if position == 0 else "seat" if position == 1 else "roll"
        points = chain(raw[i, :15].reshape(5, 3, 10))
        frame = np.array(row["mag"]).reshape(4, 3)
        phases[phase].append((points - 1000 * frame[3]) @ frame[:3].T)
    if not any(phases.values()):
        return
    vertices = region(item, cfg, "mag")
    hulls = contact_hulls(item, "mag", vertices)
    for phase, relative in phases.items():
        if not relative:
            continue
        if phase == "roll":
            gap = np.array([contact_gaps(p, hulls).min((1, 2)) for p in relative])
            yield phase, dict(samples=len(relative), min_gap_mm=round(float(gap.min()), 3),
                              guide_gap_mm=round(float(gap[:, :2].max()), 3),
                              passed=bool(gap.min() >= -3 and gap[:, :2].max() <= 6))
            continue
        result = contact_result(phase, relative, hulls)
        if phase == "mag" and item in BOX_GRIPS:
            height = relative[0][1:, -1, 1] - vertices[:, 1].min()
            result["pad_height_mm"] = height.round(2).tolist()
            if height.min() <= 0 or height[0] < .4 * np.ptp(vertices[:, 1]):
                result["passed"] = False
        if phase == "mag" and item in BASE_GRIPS:
            # Measure normal to the actual plate, including tilted bases.
            x, y, z, slope = BASE_GRIPS[item]
            height = (relative[0][:, -1] - [x, y, z]) @ [0, np.cos(slope), np.sin(slope)]
            result["floorplate_mm"] = height.round(2).tolist()
            if height[:2].max() > 40 or height[3:].max() > 0 or height.min() < -15:
                result["passed"] = False
        yield phase, result


def contacts(item, cfg, rows, raw):
    # Each mask covers the fully constrained part of the gesture. During a
    # release the fingers deliberately leave the mesh at different times.
    hold, _, _, lift, hook = np.array([r["weights"] for r in rows]).T
    ak_reload = item == "rifle_ak47" and (lift == 1).any()
    right_bolt = item in ("rifle_rem700", "rifle_parallax") or ak_reload
    trigger = np.array([r.get("trigger", 0) for r in rows])
    ready = np.array([r.get("slide_ready", 0) for r in rows])
    yield from magazine_contacts(item, cfg, rows, raw)
    masks = {
        "right": (lift == 0) & (trigger == 0),
        "left": (hold == 1) & (ready == 0),
        "action": (lift if right_bolt else hook) == 1,
    }
    for mode, mask in masks.items():
        if not mask.any():
            continue
        hand = 15 if mode == "right" or (mode == "action" and right_bolt) else 0
        target = "reload_action" if ak_reload and mode == "action" else mode
        hulls = contact_hulls(item, target, region(item, cfg, target))
        relative = []
        for i in np.flatnonzero(mask):
            pts = chain(raw[i, hand:hand+15].reshape(5, 3, 10))
            if mode == "action":
                frame = np.array(rows[i]["action"]).reshape(4, 3)
                pts = (pts - 1000 * frame[3]) @ frame[:3].T
            else:
                pts -= 1000 * np.array(cfg[mode])
                if mode == "left" and item == "shotgun_farmhand":
                    pts -= 1000 * (np.array(rows[i]["action"][9:]) - cfg["action"])
            relative.append(pts)
        yield mode, contact_result(mode, relative, hulls)
    if item == "pistol_p9" and (ready > 0).any():
        # Track the four planted fingers independently of the moving thumb.
        pressing = np.array([r["slide_press"] for r in rows]) == 1
        anchored = np.flatnonzero((hold == 1) & (ready > 0))
        points = np.array([chain(raw[i, :15].reshape(5, 3, 10)) for i in anchored])
        if len(points) and pressing[anchored].any():
            spread = np.linalg.norm(points[:, 1:] - points[0, 1:], axis=-1).max()
            pad = points[pressing[anchored], 0, -1]
            # The 6 mm thumb pad bears against the lever face at x = -16 mm.
            error = np.linalg.norm(pad - [-22, -33, 7], axis=-1).max()
            yield "slide_release", dict(samples=len(pad), drift_mm=round(float(spread), 4),
                                        pad_error_mm=round(float(error), 3), passed=bool(spread < 1 and error < 4))
    if "Trigger" in cfg["points"] and (trigger == 1).any():
        hull = planes(cfg["points"]["Trigger"])
        pads = [gaps(chain(raw[i, 15:].reshape(5, 3, 10)), hull)[1].min()
                for i in np.flatnonzero(trigger == 1)]
        yield "trigger", dict(samples=len(pads), gap_mm=[min(pads), max(pads)],
                              passed=bool(min(pads) >= -3 and max(pads) <= 6))


def peak_turn(track, dt):
    """Largest shortest-path rotation, normalized to a 60 Hz interval."""
    norm = np.linalg.norm(track, axis=2, keepdims=True)
    if not np.isfinite(norm).all() or not np.allclose(norm, 1, atol=1e-4):
        raise ValueError("Invalid joint quaternion")
    track = track / norm
    dots = np.sum(track[:-1] * track[1:], axis=2)
    turn = np.rad2deg(2 * np.arccos(np.clip(abs(dots), 0, 1)))
    return float((turn / (60 * dt[:, None])).max())


def wrist_bends(rows, joints, labels, raw):
    """Measure from elbow through wrist to middle knuckle in camera space."""
    model = np.array([r["model"] for r in rows]).reshape(-1, 4, 3)
    indices = [labels.index(f"DEF-f_middle.01.{side}") for side in ("L", "R")]
    knuckles = raw[:, indices, :3] @ model[:, :3] + model[:, 3:]
    forearm = joints[:, 1::2] - joints[:, ::2]
    palm = knuckles - joints[:, 1::2]
    dot = (forearm * palm).sum(-1)
    cross = np.linalg.norm(np.cross(forearm, palm), axis=-1)
    if not np.isfinite(cross).all() or (np.hypot(dot, cross) < 1e-8).any():
        raise ValueError("Invalid wrist or knuckle position")
    return np.rad2deg(np.arctan2(cross, dot)).max(axis=0)


def exposed_swaps(item, cfg, rows):
    """Find loose parts that appear or disappear inside the 80 degree player view."""
    shell = item in ("shotgun_farmhand", "rifle_rem700")
    visible = np.array([r["visible"] for r in rows])
    switches = np.flatnonzero(visible[1:] != visible[:-1]) + 1
    vertices = np.array(cfg["points"]["Mag"]) - cfg["mag"]
    limit = np.tan(np.deg2rad(40)) * np.array([16/9, 1])
    exposed = []
    for i in switches:
        # A shell disappears in the loading port at its queued event.
        if shell and not visible[i]:
            continue
        index = i if visible[i] else i - 1
        points = vertices
        for name in ("mag", "model"):
            frame = np.array(rows[index][name]).reshape(4, 3)
            points = points @ frame[:3] + frame[3]
        inside = np.all(abs(points[:, :2]) < -points[:, 2:] * limit, axis=1)
        if np.any(inside & (points[:, 2] < -.015)):
            exposed.append(int(index))
    return exposed


def check(path, geometry, magazines=False):
    rows = [json.loads(line) for line in path.read_text().splitlines()]
    item, clip = path.parent.name.rsplit("_", 1)
    m4 = item == "rifle_m4_carbine"
    cfg = json.loads((geometry / ("calibrate.json" if m4 else item + ".json")).read_text())
    labels = names("L") + names("R")
    raw = np.array([[r["fingers"][n] for n in labels] for r in rows])
    dt = np.diff([r["t"] for r in rows])
    if not np.allclose(dt, dt[0]) or dt[0] <= 0 or rows[-1]["t"] < rows[0]["duration"] + .23:
        raise ValueError(f"Incomplete clock or recovery in {path}")
    if magazines:
        # Modular barrels and grips need different calibration patches.
        # This explicit report only measures the removable part.
        checks = dict(magazine_contacts(item, cfg, rows, raw))
        required = {"mag", "seat", "roll"} if item in SEATED else {"mag"}
        missing = required - checks.keys()
        issues = sorted(missing | {name for name, result in checks.items() if not result["passed"]})
        return dict(frames=len(rows), contacts=checks, issues=issues)
    rate = peak_turn(raw[:, :, 6:], dt)
    joints = np.array([r["joints"] for r in rows])
    velocity = np.diff(joints, axis=0) / dt[:, None, None]
    speed = np.linalg.norm(velocity, axis=2)
    acceleration = np.linalg.norm(np.diff(velocity, axis=0), axis=2) / dt[1:, None]
    drift = max(max(r["drift"]) for r in rows) * 1000
    checks = dict(m4_contacts(cfg, rows, raw) if m4 else contacts(item, cfg, rows, raw))
    issues = [k for k, v in checks.items() if not v["passed"]]
    required = {"right", "support", "strip", "insert"} if m4 else {"left", "right"}
    if clip == "trigger" and "Trigger" in cfg["points"]:
        required.add("trigger")
    if clip in ("empty", "tactical") and not m4:
        required.add("mag")
        if item in SEATED:
            required.update(("seat", "roll"))
    if item == "pistol_p9" and clip == "empty":
        required.add("slide_release")
    elif clip in ("empty", "clear", "cycle") and item not in ("launcher_rook", "shotgun_farmhand", "rifle_m4_carbine"):
        required.add("action")
    if clip == "tactical" and item == "rifle_rem700":
        required.add("action")
    issues.extend(sorted(required - checks.keys()))
    bend = wrist_bends(rows, joints, labels, raw)
    extra = {"wrist_bend_degrees_lr": bend.round(2).tolist()}
    if clip in ("empty", "tactical") and not m4:
        exposed = exposed_swaps(item, cfg, rows)
        extra["exposed_swap_frames"] = exposed
        if exposed:
            issues.append("part visibility")
    if item in ("rifle_ak47", "rifle_galil") and clip in ("empty", "tactical"):
        progress = np.array([r["t"] / r["duration"] for r in rows])
        tr = np.array([r["mag"] for r in rows]).reshape(-1, 4, 3)
        pivot, start = ([0., .011, -.0385], .556) if item == "rifle_ak47" else ([0., .047, -.042], .551)
        lip = np.array(pivot) @ tr[:, :3] + tr[:, 3]
        bearing = ((progress >= .18) & (progress <= .234)) | ((progress >= start) & (progress <= .62))
        displacement = np.linalg.norm(lip[bearing] - lip[0], axis=1).max() * 1000
        extra["lip_drift_mm"] = round(float(displacement), 5)
        if displacement > 1:
            issues.append("magazine pivot")
    if bend.max() > 90:
        issues.append("wrist bend")
    if "arms" in rows[0]:
        # A forearm can flip without a wrist-position error.
        arm_rate = peak_turn(np.array([r["arms"] for r in rows]), dt)
        extra["arm_degrees_per_60hz"] = round(arm_rate, 2)
        if arm_rate > 45:
            issues.append("arm turn")
    if "cameras" in rows[0]:
        cameras = np.array([r["cameras"] for r in rows]).reshape(len(rows), 4, 4, 3)
        bases = cameras[:, :, :3]
        if (not np.isfinite(cameras).all() or not np.allclose(np.linalg.det(bases), 1, atol=1e-4)
                or not np.allclose(cameras[:, 0], np.eye(4, 3), atol=1e-5)):
            issues.append("camera")
        extra["cameras"] = cameras.shape[1]
    if rate > 45 or drift > 1 or not np.isfinite(raw).all() or not np.isfinite(speed).all():
        issues.append("rig")
    return dict(frames=len(rows), degrees_per_60hz=round(rate, 2), wrist_mm=round(drift, 5),
                max_joint_mps=round(float(speed.max()), 3),
                peak_wrist_mps2=round(float(acceleration[:, [1, 3]].max()), 2),
                peak_elbow_mps2=round(float(acceleration[:, [0, 2]].max()), 2),
                contacts=checks, issues=issues, **extra)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("job", type=Path)
    parser.add_argument("geometry", type=Path)
    parser.add_argument("--encode", action="store_true", help="Make one native-rate MP4 per full render")
    parser.add_argument("--magazines", action="store_true", help="Report only magazine contacts for box reloads")
    args = parser.parse_args()
    paths = sorted(args.job.glob("*/trace.ndjson"))
    if args.magazines:
        fitted = BOX_GRIPS.keys() | BASE_GRIPS.keys()
        paths = [p for p in paths if p.parent.name.rsplit("_", 1)[0] in fitted
                 and p.parent.name.endswith(("_empty", "_tactical"))]
    results = {p.parent.name: check(p, args.geometry, args.magazines) for p in paths}
    if not results:
        parser.error("No handling.tscn traces in this job")
    report = "magazine-report.json" if args.magazines else "handling-report.json"
    (args.job / report).write_text(json.dumps(results, indent=2))
    if args.encode:
        from capture import ff
        for key, stats in results.items():
            folder = args.job / key
            if len(list(folder.glob("*.jpg"))) != stats["frames"]:
                parser.error(f"Need every rendered frame in {folder}")
            with (folder / "trace.ndjson").open() as trace:
                step = json.loads(next(trace))["t"]
                rate = round(1 / (json.loads(next(trace))["t"] - step))
            ff("-framerate", rate, "-i", folder / "%04d.jpg", "-c:v", "libx264",
               "-pix_fmt", "yuv420p", "-crf", 16, "-threads", 4, folder / "review.mp4")
    failed = [k for k, v in results.items() if v["issues"]]
    for key in failed:
        print(key, results[key]["issues"])
    print(len(results), "clips,", sum(v["frames"] for v in results.values()), "samples,",
          len(failed), "flagged. Review crossings and uncovered intervals visually.")
    return int(bool(failed))


if __name__ == "__main__":
    raise SystemExit(main())
