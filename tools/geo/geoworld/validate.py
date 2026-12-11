"""Automatic verification of a finished package. Reads the files back from disk."""
from __future__ import annotations

import json
from pathlib import Path
from typing import Callable, List, Optional, Sequence

import numpy as np
import rasterio
import shapely
from PIL import Image
from pyproj import Transformer
from shapely.geometry import shape

from . import dem as D
from .grid import GridSpec, WGS84
from .raster import decode_height16, load_png16


class Report:
    def __init__(self):
        self.checks: List[dict] = []

    def add(self, name: str, ok: bool, detail: str = "", severity: str = "error"):
        self.checks.append({"name": name, "passed": bool(ok), "severity": severity, "detail": detail})

    def info(self, name: str, detail: str):
        self.checks.append({"name": name, "passed": True, "severity": "info", "detail": detail})

    def warn(self, name: str, detail: str):
        self.checks.append({"name": name, "passed": True, "severity": "warning", "detail": detail})

    @property
    def passed(self) -> bool:
        return all(c["passed"] for c in self.checks if c["severity"] == "error")

    def to_dict(self) -> dict:
        return {"passed": self.passed,
                "errors": [c for c in self.checks if not c["passed"]],
                "warnings": [c for c in self.checks if c["severity"] == "warning"],
                "checks": self.checks}


def _corr(a, b) -> float:
    a, b = np.asarray(a, float), np.asarray(b, float)
    if a.std() < 1e-9 or b.std() < 1e-9:
        return float("nan")
    return float(np.corrcoef(a, b)[0, 1])


def validate_package(out: Path, grid: GridSpec, settings, layers, want: set, enc: dict, elev: np.ndarray,
                     hashes_before: dict, source_paths: Sequence[str], missing: List[str],
                     manifest_path: Path, cancel: Optional[Callable[[], None]] = None) -> dict:
    R = Report()
    rng = np.random.default_rng(12345)
    out = Path(out)

    # ---- 1. files readable and dimensions match --------------------------------------------
    h16 = None
    try:
        h16 = load_png16(out / "terrain" / "heightmap_16bit.png")
        with Image.open(out / "terrain" / "heightmap_16bit.png") as im:
            mode = im.mode
        R.add("heightmap_is_16bit", mode in ("I;16", "I") and h16.dtype == np.uint16,
              f"PNG mode {mode}, dtype {h16.dtype}")
        R.add("heightmap_dimensions", h16.shape == (grid.px_h, grid.px_w), f"{h16.shape[::-1]} vs {grid.px_w}x{grid.px_h}")
    except Exception as e:
        R.add("heightmap_readable", False, str(e))
    mask_shapes = {}
    for p in sorted((out / "masks").glob("*.png")):
        try:
            with Image.open(p) as im:
                im.load()
                mask_shapes[p.name] = (im.height, im.width)
                if im.mode != "L":
                    R.add(f"mask_mode:{p.name}", False, f"mode {im.mode}, expected L")
        except Exception as e:
            R.add(f"mask_readable:{p.name}", False, str(e))
    bad = {k: v for k, v in mask_shapes.items() if v != (grid.px_h, grid.px_w)}
    R.add("masks_match_heightmap_size", not bad, f"{len(mask_shapes)} masks; mismatched: {bad}" if bad else
          f"{len(mask_shapes)} masks, all {grid.px_w}x{grid.px_h}")
    try:
        with rasterio.open(out / "terrain" / "elevation.tif") as ds:
            same = (ds.width, ds.height) == (grid.px_w, grid.px_h) and ds.transform.almost_equals(grid.affine_proj, 1e-6)
            R.add("elevation_tif_alignment", same, f"{ds.width}x{ds.height}, transform {ds.transform}")
            R.add("elevation_tif_crs", ds.crs is not None and ds.crs == grid.crs, str(ds.crs)[:60])
            tif = ds.read(1)
        ok = ~np.isnan(elev)
        valid = tif > -99990
        R.add("elevation_tif_values", float(np.abs(tif[valid] - elev[valid]).max()) < 1e-3 if valid.any() else False,
              "float32 GeoTIFF equals the processed DEM")
    except Exception as e:
        R.add("elevation_tif_readable", False, str(e))
    for p in (out / "terrain" / "hillshade.png", *[out / "previews" / n for n in
                                                    ("combined_map.png", "infrastructure.png", "vegetation.png", "hydrology.png")]):
        try:
            with Image.open(p) as im:
                im.load()
        except Exception as e:
            R.add(f"readable:{p.name}", False, str(e))
    for p in list((out / "vectors").glob("*.geojson")) + list((out / "geometry").glob("*.json")):
        try:
            json.loads(p.read_text(encoding="utf-8"))
        except Exception as e:
            R.add(f"readable:{p.name}", False, str(e))

    # ---- 2. manifest round trip ----------------------------------------------------------------
    try:
        m = json.loads(manifest_path.read_text(encoding="utf-8"))
        g2 = GridSpec.from_dict(m["grid"])
        same = (g2.work_crs == grid.work_crs and np.allclose([g2.minx, g2.miny, g2.maxx, g2.maxy],
                [grid.minx, grid.miny, grid.maxx, grid.maxy]) and (g2.px_w, g2.px_h) == (grid.px_w, grid.px_h)
                and np.isclose(g2.game_w, grid.game_w) and np.isclose(g2.game_l, grid.game_l) and g2.origin == grid.origin)
        R.add("manifest_reproduces_grid", same, "GridSpec rebuilt from manifest.json equals the one used")
    except Exception as e:
        R.add("manifest_reproduces_grid", False, str(e))

    # ---- 3. transformation reversibility ---------------------------------------------------------
    xmin, zmin, xmax, zmax = grid.local_bounds()
    x = np.concatenate([[xmin, xmax, xmin, xmax], rng.uniform(xmin, xmax, 500)])
    z = np.concatenate([[zmin, zmin, zmax, zmax], rng.uniform(zmin, zmax, 500)])
    lon, lat = grid.local_to_lonlat(x, z)
    x2, z2 = grid.lonlat_to_local(lon, lat)
    err = float(np.max(np.hypot(x - x2, z - z2)))
    R.add("transform_reversible", err < 1e-3, f"local -> lon/lat -> local, max error {err:.2e} m")
    c, r = grid.local_to_pixel(x, z)
    x3, z3 = grid.pixel_to_local(c, r)
    R.add("pixel_transform_reversible", float(np.max(np.hypot(x - x3, z - z3))) < 1e-6, "local <-> pixel")
    nw = grid.local_to_proj(xmin, zmin)
    se = grid.local_to_proj(xmax, zmax)
    R.add("corners_not_mirrored", abs(nw[0] - grid.minx) < 1e-6 and abs(nw[1] - grid.maxy) < 1e-6 and
          abs(se[0] - grid.maxx) < 1e-6 and abs(se[1] - grid.miny) < 1e-6,
          "local NW corner = projected (min E, max N); SE corner = (max E, min N); +z points south")

    # ---- 4. no stretching ------------------------------------------------------------------------
    ratio = grid.sx / grid.sz
    if abs(ratio - 1) < 1e-3:
        R.add("uniform_horizontal_scale", True, f"x and z scale are both {grid.sx:.6f} game m per real m")
    else:
        R.warn("non_uniform_scale", f"x scale {grid.sx:.6f} vs z scale {grid.sz:.6f}: the area is stretched "
               f"({ratio:.3f}:1) because aspect preservation was turned off")
    pix_real = (grid.src_w / grid.px_w, grid.src_h / grid.px_h)
    pa = pix_real[0] / pix_real[1]
    R.add("square_source_pixels", abs(pa - 1) < 0.01, f"each pixel covers {pix_real[0]:.3f} x {pix_real[1]:.3f} real metres")

    # ---- 5. elevation precision and terrain alignment against the source ----------------------
    if h16 is not None:
        dec = decode_height16(h16, enc["min_m"], enc["max_m"])
        filled = elev
        step = (enc["max_m"] - enc["min_m"]) / 65535.0
        e_out = float(np.max(np.abs(np.clip(filled, enc["min_m"], enc["max_m"]) - dec)))
        R.add("elevation_precision", e_out <= step / 2 + 1e-4,
              f"max 16-bit round-trip error {e_out:.5f} m (step {step:.5f} m)")
        if enc.get("auto_range", True):
            R.add("height_range_used", int(h16.max()) >= 65534 and int(h16.min()) <= 1,
                  f"values span {int(h16.min())}..{int(h16.max())} of 65535")
        # sample the original source files at pixel centres and compare
        n = 400
        col = rng.uniform(1, grid.px_w - 1, n)
        row = rng.uniform(1, grid.px_h - 1, n)
        xs, zs = grid.pixel_to_local(col, row)
        E, N = grid.local_to_proj(xs, zs)
        src_vals = np.full(n, np.nan)
        for p in source_paths:
            with rasterio.open(p) as ds:
                tr = Transformer.from_crs(grid.crs, ds.crs, always_xy=True)
                sx_, sy_ = tr.transform(E, N)
                todo = np.flatnonzero(np.isnan(src_vals))
                if not len(todo):
                    break
                pts = list(zip(np.asarray(sx_)[todo], np.asarray(sy_)[todo]))
                vals = np.array([v[0] for v in ds.sample(pts, masked=False)], dtype=float)
                nd = ds.nodata
                bad = (vals < D.INVALID_BELOW) | (np.isnan(vals)) | ((nd is not None) & (vals == nd))
                inb = (np.asarray(sx_)[todo] >= ds.bounds.left) & (np.asarray(sx_)[todo] <= ds.bounds.right) & \
                      (np.asarray(sy_)[todo] >= ds.bounds.bottom) & (np.asarray(sy_)[todo] <= ds.bounds.top)
                good = ~bad & inb
                src_vals[todo[good]] = vals[good]
        ok = ~np.isnan(src_vals)
        if ok.sum() >= 30:
            ci, ri = np.clip(col[ok].astype(int), 0, grid.px_w - 1), np.clip(row[ok].astype(int), 0, grid.px_h - 1)
            mine = dec[ri, ci]
            r0 = _corr(mine, src_vals[ok])
            if np.isnan(r0):
                R.warn("terrain_matches_source", "terrain is flat; correlation test skipped")
            else:
                alts = {
                    "mirrored east-west": dec[ri, grid.px_w - 1 - ci],
                    "mirrored north-south": dec[grid.px_h - 1 - ri, ci],
                }
                if grid.px_w == grid.px_h:
                    alts["transposed"] = dec[ci, ri]
                    alts["rotated 180"] = dec[grid.px_h - 1 - ri, grid.px_w - 1 - ci]
                worst = max((_corr(v, src_vals[ok]) for v in alts.values()), default=-1)
                worst = -1 if np.isnan(worst) else worst
                mad = float(np.mean(np.abs(mine - src_vals[ok])))
                span = max(enc["max_m"] - enc["min_m"], 1.0)
                R.add("terrain_matches_source", r0 > 0.995 and r0 > worst + 0.02 and mad < 0.02 * span + 3.0,
                      f"correlation with source samples r={r0:.5f} (best flipped/rotated alternative r={worst:.3f}), "
                      f"mean |diff| {mad:.2f} m of {span:.0f} m relief, {int(ok.sum())} points")
        else:
            R.warn("terrain_matches_source", "too few valid source samples to test")

    # ---- 6. vector validity + alignment -------------------------------------------------------
    eps = 1e-6
    out_of_bounds = 0
    invalid_geoms = 0
    total_v = 0
    for r in list(layers.roads) + list(layers.waterways):
        pts = r["pts"]
        total_v += len(pts)
        if not np.isfinite(pts).all() or len(pts) < 2:
            invalid_geoms += 1
        out_of_bounds += int(((pts[:, 0] < xmin - eps) | (pts[:, 0] > xmax + eps) | (pts[:, 1] < zmin - eps) |
                              (pts[:, 1] > zmax + eps)).sum())
    for r in list(layers.buildings) + list(layers.waterbodies) + list(layers.landuse):
        g = r["geom"]
        total_v += shapely.get_num_coordinates(g)
        if not g.is_valid or g.is_empty:
            invalid_geoms += 1
        b = g.bounds
        out_of_bounds += int(b[0] < xmin - eps or b[2] > xmax + eps or b[1] < zmin - eps or b[3] > zmax + eps)
    R.add("vectors_inside_map", out_of_bounds == 0, f"{total_v} vertices checked, {out_of_bounds} outside the playable area")
    R.add("vector_geometry_valid", invalid_geoms == 0, f"{invalid_geoms} invalid or degenerate geometries")

    def geojson_matches(geojson: str, jsonfile: str, listkey: str):
        pg, pj = out / "vectors" / geojson, out / "geometry" / jsonfile
        if not pg.exists() or not pj.exists():
            return
        fg = json.loads(pg.read_text(encoding="utf-8"))["features"]
        jl = {i["id"]: i for i in json.loads(pj.read_text(encoding="utf-8"))[listkey]}
        worst = 0.0
        n = 0
        for f in fg[:200]:
            rec = jl.get(f["properties"]["id"])
            if not rec or "points_original" not in rec:
                continue
            co = np.asarray(f["geometry"]["coordinates"])
            lx, lz = grid.lonlat_to_local(co[:, 0], co[:, 1])
            p = np.asarray(rec["points_original"])
            if len(p) != len(co):
                worst = 1e9
                continue
            worst = max(worst, float(np.max(np.hypot(lx - p[:, 0], lz - p[:, 2]))))
            n += 1
        if n:
            R.add(f"geojson_matches_local:{geojson}", worst < 0.01, f"{n} features, max offset {worst:.5f} m")

    geojson_matches("roads.geojson", "roads.json", "roads")
    geojson_matches("waterways.geojson", "waterways.json", "waterways")

    # roads / water land on their masks; heights on the lines match the heightmap
    def on_mask(recs, mask_name, label, frac_needed=0.95):
        p = out / "masks" / mask_name
        if not recs or not p.exists():
            return
        m = np.array(Image.open(p))
        hit = tot = 0
        for r in recs:
            pts = r["pts"]
            c, rw = grid.local_to_pixel(pts[:, 0], pts[:, 1])
            ci = np.clip(c.astype(int), 0, grid.px_w - 1)
            ri = np.clip(rw.astype(int), 0, grid.px_h - 1)
            tot += len(pts)
            hit += int((m[ri, ci] > 0).sum())
        f = hit / max(tot, 1)
        R.add(f"{label}_on_mask", f >= frac_needed, f"{f * 100:.1f}% of {tot} vertices fall on {mask_name}")

    on_mask([r for r in layers.roads if r["category"] == "road"], "roads.png", "roads")
    on_mask([r for r in layers.waterways if not (r["structure"]["tunnel"] or r["structure"]["culvert"])],
            "water.png", "waterways")
    if layers.buildings and (out / "masks" / "buildings.png").exists():
        m = np.array(Image.open(out / "masks" / "buildings.png"))
        pts = np.array([r["geom"].representative_point().coords[0] for r in layers.buildings])
        c, rw = grid.local_to_pixel(pts[:, 0], pts[:, 1])
        v = m[np.clip(rw.astype(int), 0, grid.px_h - 1), np.clip(c.astype(int), 0, grid.px_w - 1)] > 0
        R.add("buildings_on_mask", v.mean() >= 0.9, f"{v.mean() * 100:.1f}% of {len(pts)} footprints present on buildings.png")

    # ---- 7. data honesty -------------------------------------------------------------------------
    for note in missing:
        R.warn("missing_dataset", note)
    if layers.drainage:
        R.warn("drainage_inconsistencies", f"{len(layers.drainage)} waterway(s) climb or sit above both banks in the DEM")
    # ---- 8. source files untouched -----------------------------------------------------------------
    changed = []
    for p, before in hashes_before.items():
        if D.sha256_file(p) != before:
            changed.append(p)
    R.add("source_files_unchanged", not changed, "SHA-256 identical before and after" if not changed else f"CHANGED: {changed}")
    return R.to_dict()
