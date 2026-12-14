"""Inspect the original USGS files and stitch their non-overlapping cores on disk.

python tools/maps/whiteout/survey.py <directory of TIFFs> <external working directory>
Requires NumPy, SciPy and Pillow. No resampling or repairs on the master grid.
"""
import argparse
from hashlib import file_digest
import json
from pathlib import Path

import numpy as np
from PIL import Image

from screen import coarse, candidates

ROOT = Path(__file__).resolve().parents[3]
DOCS = ROOT / "Documentation/Whiteout"
EAST, NORTH = 429720, 4414240
X, Z = EAST - 420000, 4420000 - NORTH
BASE, SCALE = 2840, 0.92
BINS = (0, 8, 15, 25, 35, 42, 46, 60, 90)
Image.MAX_IMAGE_PIXELS = 101_000_000


def metadata(img, tx, ty):
    tags = img.tag_v2
    keys = tags[34735][4:]
    epsg = {k: v for k, loc, n, v in zip(*[keys[i::4] for i in range(4)])
            if loc == 0 and n == 1}
    origin = tags[33922]
    if not (img.mode == "F" and img.size == (10012, 10012)
            and tags[33550][:2] == (1, 1) and epsg[3072] == 26913
            and epsg[3076] == 9001 and epsg[1025] == 1
            and origin[:3] == (0, 0, 0)
            and abs(origin[3] - (tx*10000-6)) < 0.001
            and abs(origin[4] - (ty*10000+6)) < 0.001):
        raise ValueError(f"Unexpected pixel grid, CRS or tie point in {img.filename}")
    return {"nw_pixel_edge": list(origin[3:5]), "no_data": float(tags[42113])}


def assemble(source, cache):
    cache.mkdir(parents=True, exist_ok=True)
    out = np.lib.format.open_memmap(cache / "survey.npy", mode="w+", dtype="<f4",
                                    shape=(20000, 20000))
    tiles, edges = {}, {}
    for ty in (442, 441):
        for tx in (42, 43):
            path = source / f"USGS_1M_13_x{tx}y{ty}_CO_DRCOG_2020_B20.tif"
            with path.open("rb") as fp:
                digest = file_digest(fp, "sha256").hexdigest()
            with Image.open(path) as im:
                record = metadata(im, tx, ty)
                record["sha256"] = digest
                print(path.name, flush=True)
                i, j = (442-ty)*10000, (tx-42)*10000
                for k in range(0, 10000, 250):
                    a = np.array(im.crop((6, k+6, 10006, k+256)))
                    a[a == record["no_data"]] = np.nan
                    out[i+k:i+k+250, j:j+10000] = a
                edges[tx, ty, "x"] = np.array(im.crop((0, 6, 12, 10006) if tx == 43
                                                       else (10000, 6, 10012, 10006)))
                edges[tx, ty, "z"] = np.array(im.crop((6, 0, 10006, 12) if ty == 441
                                                       else (6, 10000, 10006, 10012)))
                tiles[path.name] = record
            out.flush()
    seams = {}
    for tx in (42, 43):
        seams[f"x{tx}_NS"] = float(abs(edges[tx, 441, "z"] - edges[tx, 442, "z"]).max())
    for ty in (441, 442):
        seams[f"y{ty}_EW"] = float(abs(edges[42, ty, "x"] - edges[43, ty, "x"]).max())
    return out, tiles, seams


def statistics(a):
    """One-metre central differences with a halo across strip boundaries."""
    count = np.zeros(len(BINS)-1, dtype=np.int64)
    missing, low, high, jump = 0, np.inf, -np.inf, 0
    for i in range(0, len(a), 128):
        start, stop = max(i-1, 0), min(i+128, len(a))
        band = a[start:stop+1]
        inner = slice(i-start, stop-start)
        d = band[inner]
        missing += d.size - np.count_nonzero(np.isfinite(d))
        low, high = min(low, np.nanmin(d)), max(high, np.nanmax(d))
        dz, dx = np.gradient(band)
        slopes = np.degrees(np.arctan(np.hypot(dz[inner], dx[inner])))
        count += np.histogram(slopes, bins=BINS)[0]
        jump = max(jump, *(np.nanmax(abs(np.diff(band, axis=axis))) for axis in (0, 1)))
    return {"min_m": round(float(low), 3), "max_m": round(float(high), 3),
            "range_m": round(float(high-low), 3), "nodata_cells": int(missing),
            "max_adjacent_change_m": round(float(jump), 3),
            "slope_bins_degrees": BINS, "slope_counts": count.tolist(),
            "slope_percent": (100*count/count.sum()).round(3).tolist()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("cache", type=Path)
    args = parser.parse_args()
    a, tiles, seams = assemble(args.source, args.cache)
    for name, tile in tiles.items():
        x, z = round(tile["nw_pixel_edge"][0])-419994, 4420006-round(tile["nw_pixel_edge"][1])
        tile["core"] = statistics(a[z:z+10000, x:x+10000])
        print(name, tile["core"], flush=True)
    crop = a[Z-600:Z+600, X-600:X+600]
    if not np.all(np.isfinite(crop)):
        raise ValueError("Invalid cells in the playable crop")
    coarse_dem = coarse(a)
    np.save(args.cache / "coarse.npy", coarse_dem)
    ranking = [dict(score=round(s, 3), easting=x, northing=y, relief=round(r, 1),
                    upper=round(h, 1), lower=round(l, 1), steep_pct=round(f*100, 2))
               for s, x, y, r, h, l, f in candidates(coarse_dem)]
    result = dict(epsg=26913, resolution_m=1, survey_bounds=[420000,4400000,440000,4420000],
                  tiles=tiles, overlap_max_error_m=seams, shortlist=ranking,
                  centre=[EAST, NORTH], bounds=[EAST-600,NORTH-600,EAST+600,NORTH+600],
                  base_m=BASE, vertical_scale=SCALE, crop=statistics(crop))
    (DOCS / "survey.json").write_text(json.dumps(result, indent=2)+"\n", encoding="utf8")
    print(result["crop"], result["overlap_max_error_m"])


if __name__ == "__main__":
    main()
