"""Idles and special moves: free clips fitted to the game's timing, and the hand-keyed ones."""

import numpy as np
from scipy.interpolate import PchipInterpolator
from scipy.spatial.transform import Rotation as R

import gait
import keyed
from motion import yaw_of
from rig import SIDES, Track


def cut(t, start, stop, length=None):
    """Part of a clip, in seconds, optionally retimed to a new length."""
    n = max(int(round((length or stop - start) * 30)), 4)
    out = t.take(np.linspace(start, stop, n + 1))
    out.time = np.linspace(0, length or stop - start, n + 1)
    return out


def centre(t, z=0.0):
    t.hip = t.hip.copy()
    t.hip[:, 0] -= t.hip[:, 0].mean()
    t.hip[:, 2] += z - t.hip[:, 2]
    return t


def still_feet(t, width, stagger, splay=9.0):
    """Holds both boots flat and fixed while the body moves over them."""
    grounds = {}
    n = len(t)
    for side, s in zip(SIDES, (1, -1)):
        g = np.repeat([[s * width, 0, stagger * s]], n, 0)
        grounds[side] = g
        foot = R.from_euler("y", np.full(n, s * splay), degrees=True)
        t.turn[side + "Foot"] = foot
        t.turn[side + "ToeBase"] = foot
        t.solve_leg(side, g + [0, t.rig.ankle, 0], np.array([s * 0.18, 0, 1.0]))
    return grounds


def stand_idle(src, lean):
    """Eight quiet seconds of a person standing, closed into a loop."""
    m, full = src.recording("Neutral_ID")
    span = int(8 * m.fps)
    q = np.stack([full.turn[b].as_quat() for b in ("Hips", "Spine2", "LeftArm", "RightArm", "Head")], 1)
    best = None
    for a in range(0, len(full) - span - 1, 6):
        gap = np.arccos(np.clip(np.abs((q[a] * q[a + span]).sum(-1)), 0, 1)).sum()
        yaw = yaw_of(full.turn["Hips"][a : a + span])
        drift = np.ptp(full.hip[a : a + span, 0]) + np.ptp(full.hip[a : a + span, 2]) + np.ptp(yaw)
        if best is None or gap + drift < best[0]:
            best = (gap + drift, a)
    a = best[1]
    t = Track(full.rig, {b: r[a : a + span + 1] for b, r in full.turn.items()},
              full.hip[a : a + span + 1].copy(), full.time[a : a + span + 1] - full.time[a])
    origin = t.hip.mean(0) * [1, 0, 1]
    t.frame(yaw_of(t.turn["Hips"]).mean(), origin)
    gait.close_loop(t)
    t = cut(t, 0, t.time[-1])
    lean(t, 3)
    t.hip[:, 1] += 0.907 - t.hip[:, 1].mean()
    return (t, still_feet(t, 0.115, 0.03)), [a, a + span]


def build_actions(src, gaits, info):
    from build_clips import CROUCH_HIP, set_lean

    rig = src.rig
    out = {}

    def add(name, t, source, grounds=None):
        out[name] = (t, grounds)
        info[name] = dict(source=source)

    (t, g), frames = stand_idle(src, set_lean)
    add("stand_idle", t, "Neutral_ID", g)
    info["stand_idle"]["frames"] = frames
    add("stand_still", *still(t, g))
    c = src.ual_clip(1, "Crouch_Idle_Loop")
    c = cut(c, 0, c.time[-1])
    set_lean(c, 28)
    for side in SIDES:  # the arms hang forward of a leaning chest
        for part, d in (("Arm", -34), ("ForeArm", -50), ("Hand", -50)):
            c.turn[side + part] = R.from_euler("x", d, degrees=True) * c.turn[side + part]
    c.hip[:, [0, 2]] -= c.hip[:, [0, 2]].mean(0)
    c.hip[:, 2] -= 0.06
    c.hip[:, 1] += CROUCH_HIP - c.hip[:, 1].mean()
    g = still_feet(c, 0.13, 0.12, 14)
    add("crouch_idle", c, "UAL1 Crouch_Idle_Loop", g)
    add("crouch_still", *still(c, g))

    add("prone_idle", keyed.prone_idle(rig), "keyed")
    add("prone_crawl", keyed.prone_crawl(rig), "keyed")
    add("prone_still", at(keyed.prone_idle(rig), 0), "keyed")

    # In the air the game moves the body, so only the pose around the hips is kept.
    j = src.ual_clip(1, "Jump_Start")
    up = cut(j, 0.16, 1.0)
    up.hip = np.repeat([[0, 0.9, 0.0]], len(up), 0)
    add("act_jump", up, "UAL1 Jump_Start")
    f = src.ual_clip(1, "Jump_Loop")
    f = cut(f, 0, f.time[-1])
    f.hip = np.repeat([[0, 0.9, 0.0]], len(f), 0)
    add("fall", f, "UAL1 Jump_Loop")
    h = src.ual_clip(1, "Jump_Land")
    h = centre(cut(h, 0.1, 1.15, 1.0))
    g = still_feet(h, 0.13, 0.09, 12)
    add("act_land", h, "UAL1 Jump_Land", g)

    s = src.ual_clip(2, "Slide_Start")
    s = centre(cut(s, 0.12, 0.62, 0.3), -0.1)
    add("act_slide", sit_up(s, set_lean), "UAL2 Slide_Start")
    s = src.ual_clip(2, "Slide_Loop")
    s = centre(cut(s, 0, s.time[-1]), -0.1)
    add("slide", sit_up(s, set_lean), "UAL2 Slide_Loop")
    add("belly", keyed.belly_slide(rig), "keyed")

    add("act_dive", keyed.dive(rig), "keyed")
    add("act_stagger", keyed.stagger(rig), "keyed")
    add("act_vault", keyed.vault(rig), "keyed")
    add("act_climb", keyed.climb(rig), "keyed")
    add("ladder", keyed.ladder(rig), "keyed")
    c = src.ual_clip(2, "ClimbUp_1m_RM")
    p = PchipInterpolator([0, 0.5, 1], [0.06, 0.3, 0.66])(np.linspace(0, 1, 31))
    c = c.take(p)
    c.time = np.linspace(0, 1, 31)
    c.hip[:, 1] -= np.clip(c.time / 0.5, 0, 1) * 1.0 * rig.leg / 0.95
    c.hip[:, 2] = -0.05 * np.sin(np.pi * c.time)
    add("act_step_up", c, "UAL2 ClimbUp_1m_RM")

    # Treading water and swimming, moved to where the game floats the body: feet 1.48 m down,
    # eyes just clear of the surface.
    w = src.ual_clip(1, "Swim_Idle_Loop")
    w = cut(w, 0, w.time[-1])
    w.hip[:, [0, 2]] -= w.hip[:, [0, 2]].mean(0)
    w.hip[:, 1] += 0.86 - w.hip[:, 1].mean()
    add("swim_idle", w, "UAL1 Swim_Idle_Loop")
    w = src.ual_clip(1, "Swim_Fwd_Loop")
    w = cut(w, 0, w.time[-1], 1.0)
    w.hip[:, [0, 2]] -= w.hip[:, [0, 2]].mean(0)
    w.hip[:, 2] -= 0.5
    w.hip[:, 1] += 1.22 - w.hip[:, 1].mean()
    add("swim", w, "UAL1 Swim_Fwd_Loop")
    return out


def at(t, i):
    t = Track(t.rig, {b: R.from_quat(np.repeat(r.as_quat()[i][None], 5, 0)) for b, r in t.turn.items()},
              np.repeat(t.hip[i][None], 5, 0), np.linspace(0, 1, 5))
    return t


def still(t, g):
    """One held frame: the centre of the movement blend, where steps shrink to nothing."""
    return at(t, 0), "first frame of the idle", {k: v[:5] for k, v in g.items()}


def sit_up(t, lean):
    """The source lies nearly flat. The game's slide camera is higher, so raise the chest."""
    up = t.turn["Spine2"].apply([0, 1, 0])
    now = np.degrees(np.arctan2(up[:, 2], up[:, 1]))
    d = np.clip(-30 - now, 0, 45)
    for b, k in (("Spine", 0.35), ("Spine1", 0.7), ("Spine2", 1), ("Neck", 1), ("LeftShoulder", 1),
                 ("RightShoulder", 1), ("LeftArm", 1), ("RightArm", 1), ("LeftForeArm", 0.6),
                 ("RightForeArm", 0.6), ("LeftHand", 0.6), ("RightHand", 0.6)):
        t.turn[b] = R.from_euler("x", d * k, degrees=True) * t.turn[b]
    t.hip[:, 1] = np.maximum(t.hip[:, 1], 0.14)
    return t
