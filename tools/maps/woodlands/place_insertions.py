#!/usr/bin/env python3
"""Prints the four Woodlands insertion transforms, picked from the height grid.

    python tools/maps/woodlands/place_insertions.py
"""
import gzip
import json
import math
from pathlib import Path

import numpy as np

root = Path(__file__).resolve().parents[3] / "data/terrain"
m = json.loads((root / "woodlands.json").read_text())
h = np.frombuffer(gzip.decompress((root / "woodlands_height.gz").read_bytes()), "<u2")
h = h.reshape(m["nz"], m["nx"]) * m["step"]
gz, gx = np.gradient(h, m["spacing"])
slope = np.hypot(gx, gz)


def box_mean(a, r):
    c = np.cumsum(np.cumsum(np.pad(a, ((r + 1, r), (r + 1, r)), mode="edge"), 0), 1)
    n = 2 * r + 1
    return (c[n:, n:] - c[:-n, n:] - c[n:, :-n] + c[:-n, :-n]) / (n * n)


rise = h - box_mean(h, 60)  # height above the surrounding 480 m
# name, x range, z range, steepest allowed, score
SPOTS = [
    ("NorthwestRidge", (-3200, -1500), (-3000, -1400), 0.30, rise),
    ("NortheastSlope", (1500, 3200), (-3000, -1400), 0.30, -np.abs(slope - 0.22)),
    ("SoutheastValley", (1500, 3200), (1200, 3000), 0.18, -rise),
    ("SouthwestUplands", (-3200, -1500), (1200, 3000), 0.22, h),
]
for name, (xa, xb), (za, zb), limit, score in SPOTS:
    i0, i1 = ((np.array([xa, xb]) - m["x0"]) // m["spacing"]).astype(int)
    j0, j1 = ((np.array([za, zb]) - m["z0"]) // m["spacing"]).astype(int)
    s = np.where(slope[j0:j1, i0:i1] <= limit, score[j0:j1, i0:i1], -np.inf)
    j, i = np.unravel_index(np.argmax(s), s.shape)
    i, j = i + i0, j + j0
    x, z = m["x0"] + i * m["spacing"], m["z0"] + j * m["spacing"]
    yaw = math.atan2(x, z)  # facing the cove
    c, sn = math.cos(yaw), math.sin(yaw)
    print(f"{name}: Transform3D({c:.6f}, 0, {sn:.6f}, 0, 1, 0, {-sn:.6f}, 0, {c:.6f}, {x}, {h[j, i]:.4f}, {z})")
