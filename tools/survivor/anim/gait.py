"""Turns a recorded step cycle into a looping clip with exact, level foot contact.

Every cycle lasts one unit of time and starts as the left foot lands. The right foot lands at
0.5. Because all cycles agree on that, the game can blend between them without crossing legs.
"""

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial.transform import Rotation as R

from motion import contacts, smooth, yaw_of
from rig import SIDES, Track, arc, blend

FRAMES = 40
# Points on the boot sole in the rest pose, relative to the ankle.
HEEL_BACK = 0.055


def smoothstep(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def sole(rig, side):
    ankle, ball = rig.pos[side + "Foot"], rig.pos[side + "ToeBase"]
    heel = np.array([ankle[0], 0, ankle[2] - HEEL_BACK]) - ankle
    return heel, np.array([ball[0], 0, ball[2]]) - ankle


def to_body_frame(t: Track, facing):
    """Removes travel and turning. `facing` is the body's heading relative to its travel."""
    a, b = t.hip[0], t.hip[-1]
    travel = np.arctan2(b[0] - a[0], b[2] - a[2])
    yaw = yaw_of(t.turn["Hips"])
    u = np.linspace(0, 1, len(t))
    drift = (yaw[-1] - yaw[0]) * (u - 0.5)
    path = a + (b - a) * u[:, None]
    path[:, 1] = 0
    t.frame(travel - facing + drift, path)
    t.hip[:, [0, 2]] -= t.hip[:, [0, 2]].mean(0)
    return t


def close_loop(t: Track):
    """Spreads the difference between the last and first frame over the cycle."""
    u = np.linspace(0, 1, len(t)) - 0.5
    for b, r in t.turn.items():
        gap = (r[-1] * r[0].inv()).as_rotvec()
        t.turn[b] = R.from_rotvec(-gap * u[:, None]) * r
    t.hip = t.hip - (t.hip[-1] - t.hip[0]) * u[:, None]
    return t


def events(t: Track, fps):
    """Landing and lifting times of each foot as shares of the cycle."""
    p = t.positions()
    out = {}
    for side in SIDES:
        heel, ball = sole(t.rig, side)
        f = t.turn[side + "Foot"]
        h = p[side + "Foot"] + f.apply(heel)
        b = p[side + "Foot"] + f.apply(ball)
        out[side] = (h, b)
    return out


def warp(t: Track, land_r, lift_l, lift_r, duty):
    """Retimes the cycle so each foot lands and lifts at its standard moment."""
    pts = {0.0: 0.0, 1.0: 1.0, 0.5: land_r}
    pts[duty] = lift_l
    other = duty + 0.5
    if other > 1.0:
        pts[other - 1.0] = lift_r if lift_r < 0.5 else lift_r - 1.0
    else:
        pts[other] = lift_r if lift_r > 0.4 else lift_r + 1.0
    xs = np.array(sorted(pts))
    ys = np.maximum.accumulate(np.array([pts[x] for x in xs]))
    ok = np.r_[True, np.diff(ys) > 0.01]
    xs, ys = xs[ok], ys[ok]
    # Wrap the ends so the speed of time also matches across the seam.
    x3 = np.r_[xs[:-1] - 1, xs[:-1], xs + 1]
    y3 = np.r_[ys[:-1] - 1, ys[:-1], ys + 1]
    u = np.linspace(0, 1, FRAMES + 1)
    v = np.mod(PchipInterpolator(x3, y3)(u), 1.0)
    v[-1] = v[0]
    span = t.time[-1] - t.time[0]
    out = t.take(t.time[0] + v * span)
    out.time = u
    return out


def shift_half(t: Track):
    n = len(t) - 1
    i = np.r_[np.arange(n // 2, n), np.arange(0, n // 2 + 1)]
    return Track(t.rig, {b: r[i] for b, r in t.turn.items()}, t.hip[i], t.time.copy())


def symmetric(t: Track, amount):
    """Averages each step with the mirrored opposite step."""
    return t.mix(shift_half(t.mirror()), 0.5 * amount)


def plant(t: Track, speed, rate, duty, width=None, lift=1.0, reach=0.997, level=None):
    """Gives both feet exact contact for a body moving at `speed` (left, forward) m/s.

    Returns the ground track of each foot: where its flat sole rests under the body.
    """
    rig = t.rig
    n = len(t) - 1
    u = t.time
    p = t.positions()
    back = -np.array([speed[0], 0, speed[1]]) / rate  # ground travel per cycle, seen from the body
    grounds, ankles = {}, {}
    for k, side in enumerate(SIDES):
        heel, ball = sole(rig, side)
        phase = np.mod(u - 0.5 * k, 1.0)
        phase[-1] = phase[0]
        down = phase <= duty + 1e-6
        foot = t.turn[side + "Foot"]
        ankle = p[side + "Foot"]
        mid = np.argmin(np.abs(phase - duty * 0.45))
        yaw = yaw_of(foot)
        flat = R.from_euler("y", yaw[mid])
        # Roll about the heel while the toe is up, and about the ball while the heel is up.
        hw, bw = foot.apply(heel), foot.apply(ball)
        w = smoothstep(-0.025, 0.025, hw[:, 1] - bw[:, 1])[:, None]
        point = hw * (1 - w) + bw * w
        rest = flat.apply(heel) * (1 - w) + flat.apply(ball) * w
        rest[:, 1] = 0
        offset = rest - point  # ankle position relative to the flat foot's ground point
        along = back * (phase - duty * 0.5)[:, None]
        centre = (ankle - offset - along)[down][:, [0, 2]]
        centre = np.median(centre, 0)
        if width is not None:
            centre[0] = (1 if side == "Left" else -1) * width
        g = np.array([centre[0], 0, centre[1]]) + along
        fix = g + offset - ankle
        # Carry the correction through the swing so nothing jumps at lift or landing.
        idx = np.arange(n)
        ph = phase[:n]
        order = idx[np.argsort(ph)]
        d = fix[order]
        dn = ph[order] <= duty + 1e-6
        last, first = d[dn][-1], d[dn][0]
        s = (ph[order] - duty) / (1 - duty)
        m = smoothstep(0, 1, s)[:, None]
        swing = last * (1 - m) + first * m
        full = np.where(dn[:, None], d, swing)
        out = np.zeros((n + 1, 3))
        out[order] = full
        out[n] = out[0]
        ankle = ankle + out
        # Where the flat foot would be during the swing: from lift to the next landing.
        gs = np.where(dn[:, None], g[order], 0)
        a, b = g[order][dn][-1], g[order][dn][0]
        gs = np.where(dn[:, None], gs, a * (1 - m) + b * m)
        gg = np.zeros((n + 1, 3))
        gg[order] = gs
        gg[n] = gg[0]
        # No part of the sole may dip below the floor in the swing.
        low = np.minimum((ankle + hw)[:, 1], (ankle + bw)[:, 1])
        # Scale clearance above the lower end of the sole, preserving foot roll.
        ankle[:, 1] += (lift - 1.0) * np.maximum(low, 0) * (~down)
        low = np.minimum((ankle + hw)[:, 1], (ankle + bw)[:, 1])
        ankle[:, 1] += np.maximum(0.012 * (~down) * smoothstep(0, 0.2, (phase - duty) / (1 - duty)) * smoothstep(0, 0.2, (1 - phase) / (1 - duty)) - low, 0)
        grounds[side], ankles[side] = gg, ankle
        # Toes stay flat while the heel rises over them, then follow the boot.
        bend = smoothstep(0.0, 0.05, hw[:, 1] - bw[:, 1]) * np.where(down, 1.0, 1 - smoothstep(0, 0.35, (phase - duty) / (1 - duty)))
        level_toe = R.from_euler("y", yaw)
        t.turn[side + "ToeBase"] = blend(foot, level_toe, bend * 0.85)
    if level is not None:
        t.hip[:, 1] += level - t.hip[:, 1].mean()
    # Sink the hips just enough that no leg is asked to overstretch.
    for _ in range(3):
        need = np.zeros(n + 1)
        p = t.positions()
        for side in SIDES:
            root = p[side + "UpLeg"]
            flat2 = ((root - ankles[side])[:, [0, 2]] ** 2).sum(1)
            top = ankles[side][:, 1] + np.sqrt(np.maximum(((rig.thigh + rig.shin) * reach) ** 2 - flat2, 0.01))
            need = np.maximum(need, root[:, 1] - top)
        if need.max() < 0.001:
            break
        ring = np.r_[need[:n], need[:n], need[:n]]
        ring = np.maximum(smooth(np.maximum.reduce([np.roll(ring, k) for k in range(-3, 4)])[:, None], 7)[:, 0], 0)
        soft = ring[n : 2 * n]
        t.hip[:, 1] -= np.r_[soft, soft[0]]
    for side in SIDES:
        t.solve_leg(side, ankles[side])
    return grounds


def cycle(track_full: Track, a, b, fps, facing, duty, sym):
    """One recorded cycle, levelled, looped and retimed."""
    piece = Track(track_full.rig, {k: r[a : b + 1] for k, r in track_full.turn.items()},
                  track_full.hip[a : b + 1].copy(), track_full.time[a : b + 1] - track_full.time[a])
    ev = {}
    pos = piece.positions()
    for side in SIDES:
        heel, ball = sole(piece.rig, side)
        f = piece.turn[side + "Foot"]
        h, q = pos[side + "Foot"] + f.apply(heel), pos[side + "Foot"] + f.apply(ball)
        floor = np.percentile(np.minimum(h[:, 1], q[:, 1]), 3)
        ev[side] = contacts(q, h, fps, floor)
    n = b - a
    left, right = ev["Left"], ev["Right"]
    up = np.flatnonzero(left[1:] < left[:-1]) + 1
    lift_l = (up[0] if len(up) else n * duty) / n
    land = np.flatnonzero(right[1:] > right[:-1]) + 1
    land_r = (land[0] if len(land) else n * 0.5) / n
    off = np.flatnonzero(right[1:] < right[:-1]) + 1
    lift_r = (off[0] if len(off) else n * (duty + 0.5)) / n
    to_body_frame(piece, facing)
    close_loop(piece)
    out = warp(piece, land_r, lift_l, lift_r, duty)
    return symmetric(out, sym) if sym > 0 else out
