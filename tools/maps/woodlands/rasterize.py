"""Roads and streams on the height grid (used by build_dem.py).

features() reads data/terrain/woodlands_features.json; carve() lowers the stream
beds into the heights and returns the road and river masks.
"""
import json
from pathlib import Path

import numpy as np
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parents[3]
# Streams dip this far (metres) below the ground they cross, fading out over REACH.
# Shallow and smooth: the survey's own valleys do the rest.
DIP = 0.8
REACH = 8.0
# The mask stores signed distance over +-RANGE/2 metres, so its edges stay sharp when
# the 4 m grid is sampled with bilinear filtering.
RANGE = 32.0


def features() -> dict:
    return json.loads((ROOT / "data/terrain/woodlands_features.json").read_text())


def _resample(p: np.ndarray, step: float) -> np.ndarray:
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    n = max(int(d[-1] / step), 1)
    t = np.linspace(0, d[-1], n + 1)
    return np.c_[np.interp(t, d, p[:, 0]), np.interp(t, d, p[:, 1])]


def _distance(sd, bed, nx, nz, x0, z0, cell, a, b, half, ba, bb, pad):
    """Folds one segment into the signed-distance grid (and bed height, if given)."""
    lo_i = max(int((min(a[0], b[0]) - pad - x0) / cell), 0)
    hi_i = min(int((max(a[0], b[0]) + pad - x0) / cell) + 1, nx - 1)
    lo_j = max(int((min(a[1], b[1]) - pad - z0) / cell), 0)
    hi_j = min(int((max(a[1], b[1]) + pad - z0) / cell) + 1, nz - 1)
    if hi_i < lo_i or hi_j < lo_j:
        return
    gx = x0 + np.arange(lo_i, hi_i + 1) * cell
    gz = z0 + np.arange(lo_j, hi_j + 1) * cell
    px, pz = np.meshgrid(gx, gz)
    ab = b - a
    t = np.clip(((px - a[0]) * ab[0] + (pz - a[1]) * ab[1]) / max(ab @ ab, 1e-9), 0, 1)
    d = np.hypot(px - (a[0] + t * ab[0]), pz - (a[1] + t * ab[1])) - half
    view = sd[lo_j:hi_j + 1, lo_i:hi_i + 1]
    better = d < view
    view[better] = d[better]
    if bed is not None:
        bv = bed[lo_j:hi_j + 1, lo_i:hi_i + 1]
        bv[better] = (ba + (bb - ba) * t)[better]


def carve(h: np.ndarray, x0: float, z0: float, cell: float):
    """Lowers stream beds into h (metres, in place). Returns (road_sd, river_sd): the
    signed distance in metres to the edge of the road and of the water, negative inside."""
    nz, nx = h.shape
    f = features()
    road_sd = np.full(h.shape, 99, np.float32)
    for line in f["roads"]:
        p = np.array(line["p"], float)
        for a, b in zip(p[:-1], p[1:]):
            _distance(road_sd, None, nx, nz, x0, z0, cell, a, b, line["w"], 0, 0, RANGE / 2)

    river_sd = np.full(h.shape, 99, np.float32)
    for line in f["rivers"]:
        p = _resample(np.array(line["p"], float), 6.0)
        for a, b in zip(p[:-1], p[1:]):
            _distance(river_sd, None, nx, nz, x0, z0, cell, a, b, line["w"], 0, 0, RANGE / 2)
    t = np.clip(np.maximum(river_sd, 0) / REACH, 0, 1)
    dip = DIP * (1 - t * t * (3 - 2 * t))
    dip[road_sd <= 2.0] = 0  # a road crosses: the stream passes under it
    h -= dip
    return road_sd, river_sd


def mask_image(road_sd: np.ndarray, river_sd: np.ndarray, cell: float) -> np.ndarray:
    """RGB8: red is the road, green the stream, both as signed distance to the edge
    (0.5 on it, rising inside, RANGE metres from 0 to 1)."""
    out = np.zeros(road_sd.shape + (3,), np.uint8)
    out[..., 0] = np.round(np.clip(0.5 - road_sd / RANGE, 0, 1) * 255)
    out[..., 1] = np.round(np.clip(0.5 - river_sd / RANGE, 0, 1) * 255)
    return out
