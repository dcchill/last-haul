#!/usr/bin/env python3
"""Turns the two USGS 1 m tiles into the Woodlands height grid and map image.

    python tools/maps/woodlands/build_dem.py

Run build_features.py first. Its traced roads are cleaned into a graded road network
(road_network.py, written to data/terrain/woodlands_roads.json); the ground is flattened
under it, the streams are cut into the heights, and both are baked into
assets/terrain/woodlands_features.png and drawn on the map image.

Reads assets/topo/*.tif (not in git: download "USGS one meter x24y394 / x24y395
TN Eastern 2 16 B16" from the 3DEP National Map). Writes data/terrain/ and
assets/terrain/woodlands_map.png. Needs numpy, scipy and Pillow.
"""
import gzip
import json
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage as ndi

import rasterize
import road_network
import regional_roads

Image.MAX_IMAGE_PIXELS = None
ROOT = Path(__file__).resolve().parents[3]

TIF = "assets/topo/USGS_one_meter_x24y{}_TN_Eastern_2_16_B16_Del2_2016.tif"

# World origin in NAD83 / UTM 17N: Cades Cove. x = E - ORIGIN_E, z = ORIGIN_N - N.
ORIGIN_E, ORIGIN_N = 244500, 3943000
# North-west corner of the stitched tiles, and the 6 px overlap border of each.
WEST, NORTH, BORDER = 240000, 3950000, 6
SPACING = 4
# The southern 3.8 km of the lower tile holds no data at all, so it is cut off.
ROWS_M, COLS_M = 16200, 10000
# World y = elevation - BASE; stored as uint16 steps of STEP metres.
BASE, STEP = 300.0, 0.02


def stitch() -> np.ndarray:
    parts = []
    for tile in (395, 394):  # north, then south
        a = np.array(Image.open(ROOT / TIF.format(tile)), dtype=np.float32)
        parts.append(a[BORDER:BORDER + 10000, BORDER:BORDER + 10000])
    full = np.concatenate(parts, axis=0)[:ROWS_M, :COLS_M]
    full[full < -1000.0] = np.nan
    return full


def downsample(full: np.ndarray) -> np.ndarray:
    """Vertex heights every SPACING metres: the mean of the 1 m cells around each."""
    half = SPACING // 2
    padded = np.pad(full, half, mode="edge")
    nz, nx = ROWS_M // SPACING + 1, COLS_M // SPACING + 1
    total = np.zeros((nz, nx), np.float64)
    count = np.zeros((nz, nx), np.int32)
    for dz in range(SPACING):
        for dx in range(SPACING):
            s = padded[dz::SPACING, dx::SPACING][:nz, :nx]
            ok = ~np.isnan(s)
            total[ok] += s[ok]
            count += ok
    with np.errstate(invalid="ignore"):
        return (total / count).astype(np.float32)


def fill_gaps(h: np.ndarray) -> int:
    """Beyond the survey's south edge, mirrors the surveyed ground back, so the
    hills carry on rather than ending in a cliff. Returns how many were filled."""
    missing = int(np.isnan(h).sum())
    for x in range(h.shape[1]):
        col = h[:, x]
        good = np.flatnonzero(~np.isnan(col))
        last = good[-1]
        rows = np.arange(last + 1, len(col))
        col[rows] = col[np.clip(2 * last - rows, 0, last)]
        holes = np.flatnonzero(np.isnan(col))
        if len(holes):
            good = np.flatnonzero(~np.isnan(col))
            col[holes] = np.interp(holes, good, col[good])
    return missing


def map_image(h: np.ndarray, surveyed: np.ndarray, road_sd: np.ndarray, river_sd: np.ndarray) -> Image.Image:
    k = 4  # 16 m per pixel
    a = h[::k, ::k]
    gz, gx = np.gradient(a, SPACING * k)
    light = np.clip((0.7 * gx + 0.7 * gz + 0.7) / np.sqrt(1 + gx * gx + gz * gz), 0, 1)
    meadow = (np.hypot(gx, gz) < 0.09) & (a + BASE < 620.0)
    col = np.where(meadow[..., None], [0.40, 0.42, 0.27], [0.17, 0.25, 0.18])
    high = np.clip((a + BASE - 700.0) / 800.0, 0, 1)[..., None]
    col = col * (1 - high) + np.array([0.46, 0.45, 0.40]) * high
    col = col * (0.35 + 0.75 * light)[..., None]
    col[~surveyed[::k, ::k]] *= 0.45
    # Roads and streams: the nearest feature within each 16 m pixel.
    for sd, colour, reach in ((river_sd, (0.25, 0.55, 0.85), 1.5), (road_sd, (0.86, 0.80, 0.62), 2.0)):
        near = ndi.minimum_filter(sd, size=k)[::k, ::k] < reach
        col[near] = colour
    return Image.fromarray((np.clip(col, 0, 1) * 255).astype(np.uint8))


def main() -> None:
    h = downsample(stitch())
    surveyed = ~np.isnan(h)
    filled = fill_gaps(h)
    x0, z0 = WEST - ORIGIN_E, ORIGIN_N - NORTH
    net = road_network.build(rasterize.features()["roads"], h, x0, z0, SPACING)
    road_sd, river_sd, main_sd = rasterize.carve(h, net, x0, z0, SPACING)
    road_network.save(net, ROOT / "data/terrain/woodlands_roads.json", BASE)
    q = np.round((h - BASE) / STEP)
    assert q.min() >= 0 and q.max() <= 65535
    out = ROOT / "data/terrain"
    out.mkdir(parents=True, exist_ok=True)
    (out / "woodlands_height.gz").write_bytes(gzip.compress(q.astype("<u2").tobytes(), 6, mtime=0))
    meta = {
        "nx": h.shape[1], "nz": h.shape[0], "spacing": SPACING,
        "x0": WEST - ORIGIN_E, "z0": ORIGIN_N - NORTH,
        "step": STEP, "base_elevation": BASE,
    }
    (out / "woodlands.json").write_text(json.dumps(meta, indent=1) + "\n", newline="\n")
    (ROOT / "assets/terrain").mkdir(parents=True, exist_ok=True)
    Image.fromarray(rasterize.mask_image(road_sd, river_sd, main_sd, SPACING)).save(
        ROOT / "assets/terrain/woodlands_features.png", optimize=True)
    map_image(h, surveyed, road_sd, river_sd).save(ROOT / "assets/terrain/woodlands_map.png", optimize=True)
    print(meta, "filled %.1f%%" % (100 * filled / h.size),
          "y %.1f..%.1f" % (h.min() - BASE, h.max() - BASE))
    # The surveyed valley road correction is applied after the base bake
    # so the raw traced road IDs and all untouched terrain remain stable.
    regional_roads.bake()


if __name__ == "__main__":
    main()
