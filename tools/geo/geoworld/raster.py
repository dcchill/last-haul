"""Heightmap export, hillshade, aligned masks and the vegetation suitability model."""
from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from typing import Dict, Optional, Tuple

import numpy as np
import rasterio
from PIL import Image
from rasterio.features import rasterize
from scipy import ndimage as ndi

from .grid import GridSpec
from .vectors import LayerSet


# ----------------------------------------------------------------------------
# Terrain files
# ----------------------------------------------------------------------------
def encode_height16(elev: np.ndarray, lo: float, hi: float) -> np.ndarray:
    span = max(hi - lo, 1e-9)
    # Float32 can round onto a half-step before rint, pushing high-relief
    # surveys outside the encoder's half-step error bound.
    values = np.subtract(elev, lo, dtype=np.float64)
    values *= 65535.0 / span
    np.rint(values, out=values)
    return np.clip(values, 0, 65535, out=values).astype(np.uint16)


def decode_height16(v: np.ndarray, lo: float, hi: float) -> np.ndarray:
    return lo + v.astype(np.float64) / 65535.0 * (hi - lo)


def save_png16(path: Path, arr: np.ndarray):
    Image.fromarray(arr.astype(np.uint16)).save(path)          # PIL writes mode I;16 as 16-bit greyscale


def load_png16(path: Path) -> np.ndarray:
    a = np.array(Image.open(path))
    if a.dtype != np.uint16:
        a = a.astype(np.uint16)
    return a


def save_elevation_tif(path: Path, grid: GridSpec, elev: np.ndarray, nodata_mask: Optional[np.ndarray]):
    with rasterio.open(path, "w", driver="GTiff", width=grid.px_w, height=grid.px_h, count=1, dtype="float32",
                       crs=grid.crs, transform=grid.affine_proj, nodata=-99999.0, compress="deflate",
                       predictor=3, tiled=True, blockxsize=256, blockysize=256) as dst:
        out = elev.astype(np.float32)
        if nodata_mask is not None and nodata_mask.any():
            out = np.where(nodata_mask, np.float32(-99999.0), out)
        dst.write(out, 1)
        dst.update_tags(description="True elevation in metres on the Last Haul geo grid; see manifest.json")


def hillshade(game_y: np.ndarray, mpp_x: float, mpp_z: float, azimuth=315.0, altitude=45.0, zexag=1.0) -> np.ndarray:
    # x = east, rows run south (+z), so d(height)/d(north) = -gz.
    gz, gx = np.gradient(game_y * zexag, mpp_z, mpp_x)
    az, alt = np.radians(azimuth), np.radians(altitude)      # azimuth clockwise from north
    light = (np.sin(az) * np.cos(alt), np.cos(az) * np.cos(alt), np.sin(alt))   # east, north, up
    nx, ny, nz = -gx, gz, np.ones_like(gx)                   # surface normal (east, north, up)
    hs = (nx * light[0] + ny * light[1] + nz * light[2]) / np.sqrt(nx * nx + ny * ny + nz * nz)
    return np.clip(hs, 0.0, 1.0)


def slope_degrees(game_y: np.ndarray, mpp_x: float, mpp_z: float) -> np.ndarray:
    gz, gx = np.gradient(game_y, mpp_z, mpp_x)
    return np.degrees(np.arctan(np.hypot(gx, gz)))


# ----------------------------------------------------------------------------
# Masks
# ----------------------------------------------------------------------------
def _burn(shapes, grid: GridSpec, all_touched: bool) -> np.ndarray:
    shapes = [(g, 255) for g in shapes if g is not None and not g.is_empty]
    if not shapes:
        return np.zeros((grid.px_h, grid.px_w), np.uint8)
    return rasterize(shapes, out_shape=(grid.px_h, grid.px_w), transform=grid.affine_local, fill=0,
                     all_touched=all_touched, dtype="uint8")


def _line_mask(recs, grid: GridSpec, half_widths) -> np.ndarray:
    """Buffered footprint, plus the centre line drawn at >= 1 px so thin trails never vanish."""
    from shapely.geometry import LineString
    buf, lin = [], []
    for r, hw in zip(recs, half_widths):
        ls = LineString(r["pts"])
        lin.append(ls)
        buf.append(ls.buffer(max(hw, 1e-3), cap_style=2, join_style=1))
    return np.maximum(_burn(buf, grid, False), _burn(lin, grid, True))


def feather(mask: np.ndarray, grid: GridSpec, feather_m: float) -> np.ndarray:
    if feather_m <= 0:
        return mask
    s = feather_m / 0.5 / (grid.mpp_x + grid.mpp_z) * 1.0
    return np.clip(ndi.gaussian_filter(mask.astype(np.float32), sigma=max(s, 0.3)), 0, 255).astype(np.uint8)


@dataclass
class MaskOptions:
    feather_m: float = 0.0
    water_buffer_m: float = 0.0          # vegetation exclusion around water (local metres)
    road_clearance_m: float = 1.0
    building_clearance_m: float = 2.0
    slope_soft_deg: float = 30.0
    slope_max_deg: float = 50.0
    max_veg_elevation_m: Optional[float] = None
    min_landuse_coverage: float = 0.02   # below this the land-use data is treated as missing


def build_masks(layers: LayerSet, grid: GridSpec, game_y: np.ndarray, elev: np.ndarray, want: set,
                opt: MaskOptions, cancel=None) -> Tuple[Dict[str, np.ndarray], dict]:
    """Returns ({name: uint8 mask}, info). Names match the output files (without .png)."""
    masks: Dict[str, np.ndarray] = {}
    info: dict = {"not_generated": {}, "notes": []}

    def landuse(cls):
        return [r["geom"] for r in layers.landuse if r["cls"] == cls]

    for cls in ("forest", "grassland", "meadow", "scrubland", "agriculture", "developed"):
        if cancel:
            cancel()
        if cls not in want:
            info["not_generated"][cls] = "not requested"
            continue
        g = landuse(cls)
        if cls == "developed":
            g = g + landuse("parking")
        masks[cls] = feather(_burn(g, grid, False), grid, opt.feather_m)

    # water: polygons + waterway centre lines buffered by their width
    water_parts = []
    if "waterbodies" in want:
        water_parts.append(_burn([r["geom"] for r in layers.waterbodies], grid, False))
    ww = [r for r in layers.waterways if not (r["structure"]["tunnel"] or r["structure"]["culvert"])]
    if "waterways" in want:
        water_parts.append(_line_mask(ww, grid, [r["width_game_m"] / 2 for r in ww]))
    if water_parts:
        masks["water"] = feather(np.maximum.reduce(water_parts), grid, opt.feather_m)
    else:
        info["not_generated"]["water"] = "not requested"

    ground = [r for r in layers.roads if r["category"] == "road"]
    trails = [r for r in layers.roads if r["category"] == "trail"]
    rails = [r for r in layers.roads if r["category"] == "railway"]
    if "roads" in want:
        masks["roads"] = feather(_line_mask(ground, grid, [r["width_game_m"] / 2 for r in ground]), grid, opt.feather_m)
    else:
        info["not_generated"]["roads"] = "not requested"
    if "buildings" in want:
        masks["buildings"] = feather(_burn([r["geom"] for r in layers.buildings], grid, True), grid, opt.feather_m)
    else:
        info["not_generated"]["buildings"] = "not requested"

    # ---- hard vegetation exclusion (derived, but only from real features + terrain limits) ----
    excl = np.zeros((grid.px_h, grid.px_w), bool)
    if "water" in masks:
        w = masks["water"] > 127
        if opt.water_buffer_m > 0:
            w = ndi.binary_dilation(w, iterations=max(1, int(round(opt.water_buffer_m / grid.mpp_x))))
        excl |= w
    clear = lambda recs: _line_mask(recs, grid, [r["width_game_m"] / 2 + opt.road_clearance_m for r in recs])
    for recs, key in ((ground, "roads"), (trails, "trails"), (rails, "railways")):
        if recs and key in want:
            excl |= clear(recs) > 127
    if "buildings" in want and layers.buildings:
        excl |= _burn([r["geom"].buffer(opt.building_clearance_m) for r in layers.buildings], grid, True) > 127
    slope = slope_degrees(game_y, grid.mpp_x, grid.mpp_z)
    steep = slope > opt.slope_max_deg
    excl |= steep
    masks["vegetation_exclusion"] = (excl * 255).astype(np.uint8)
    if "trails" in want and trails:
        masks["trails"] = feather(_line_mask(trails, grid, [r["width_game_m"] / 2 for r in trails]), grid, opt.feather_m)

    # ---- inferred suitability (kept apart from the real land-use masks) ----
    veg_classes = [masks[c] for c in ("forest", "grassland", "meadow", "scrubland", "agriculture") if c in masks]
    cover = np.maximum.reduce(veg_classes) / 255.0 if veg_classes else None
    covered_frac = float((cover > 0.5).mean()) if cover is not None else 0.0
    slope_f = np.clip((opt.slope_max_deg - slope) / max(opt.slope_max_deg - opt.slope_soft_deg, 1e-6), 0.0, 1.0)
    suit = slope_f.astype(np.float32)
    if opt.max_veg_elevation_m is not None:
        suit *= np.clip((opt.max_veg_elevation_m - elev) / 100.0, 0.0, 1.0)
    if cover is not None and covered_frac >= opt.min_landuse_coverage:
        suit *= (0.25 + 0.75 * cover).astype(np.float32)
        info["suitability_basis"] = "terrain slope + elevation + land-use coverage (unmapped land counts 0.25)"
    else:
        info["suitability_basis"] = "terrain slope + elevation only: land-use polygons are missing or too sparse"
        info["notes"].append("Land-use coverage below threshold; suitability is NOT based on land-use data.")
    suit *= (1.0 - excl)
    masks["vegetation_suitability"] = np.rint(np.clip(suit, 0, 1) * 255).astype(np.uint8)
    info["landuse_covered_fraction"] = covered_frac
    info["slope_stats_deg"] = {"mean": float(slope.mean()), "p95": float(np.percentile(slope, 95)),
                               "max": float(slope.max())}
    return masks, info


def save_mask(path: Path, m: np.ndarray):
    Image.fromarray(m, mode="L").save(path, optimize=True)
