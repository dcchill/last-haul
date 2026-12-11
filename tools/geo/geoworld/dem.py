"""Elevation input: inspect, merge, resample onto the GridSpec, clean up.

Source files are only ever opened read-only; hashes are taken before and after.
"""
from __future__ import annotations

import hashlib
import json
import os
from pathlib import Path
from typing import Callable, List, Optional, Sequence, Tuple

import numpy as np
import rasterio
from pyproj import CRS
from rasterio.enums import Resampling
from rasterio.transform import from_bounds
from rasterio.warp import reproject, transform_bounds
from scipy import ndimage as ndi

from .grid import GridSpec, WGS84, utm_crs_for

GEOREF_EXT = {".tif", ".tiff", ".img", ".vrt", ".asc", ".hgt", ".dem", ".bil"}
INVALID_BELOW = -500.0   # metres; anything lower is a no-data sentinel (e.g. -999999, -32768)


class NeedsGeoreference(Exception):
    """A PNG/RAW heightmap has no geographic metadata: the caller must supply bounds."""


def sha256_file(path, progress: Optional[Callable[[float], None]] = None) -> str:
    h = hashlib.sha256()
    size = max(1, os.path.getsize(path))
    done = 0
    with open(path, "rb") as f:
        while True:
            b = f.read(8 << 20)
            if not b:
                break
            h.update(b)
            done += len(b)
            if progress:
                progress(done / size)
    return h.hexdigest()


def file_fingerprint(path) -> dict:
    st = os.stat(path)
    return {"path": str(Path(path).resolve()), "bytes": st.st_size, "mtime_ns": st.st_mtime_ns}


# ----------------------------------------------------------------------------
# Inspect
# ----------------------------------------------------------------------------
def inspect_dem(path) -> dict:
    """Metadata of one elevation raster. Raises NeedsGeoreference for plain images."""
    p = Path(path)
    if p.suffix.lower() in (".png", ".raw", ".r16", ".r32"):
        raise NeedsGeoreference(str(p))
    with rasterio.open(p) as ds:
        if ds.crs is None:
            raise NeedsGeoreference(str(p))
        crs = CRS.from_user_input(ds.crs)
        t = ds.transform
        rotated = abs(t.b) > 1e-12 or abs(t.d) > 1e-12
        # statistics from a decimated read (never the full raster)
        scale = max(1, int(max(ds.width, ds.height) / 1200))
        a = ds.read(1, out_shape=(max(1, ds.height // scale), max(1, ds.width // scale)),
                    resampling=Resampling.nearest, masked=True).astype("float64")
        a = np.ma.masked_less(a, INVALID_BELOW)
        valid = float(1.0 - a.mask.mean()) if a.size and np.ma.is_masked(a) else 1.0
        lonlat = transform_bounds(ds.crs, WGS84, *ds.bounds, densify_pts=21)
        res = (abs(t.a), abs(t.e))
        unit = crs.axis_info[0].unit_name if crs.axis_info else "unknown"
        return {
            "path": str(p.resolve()), "name": p.name,
            "crs_wkt": crs.to_wkt(), "crs_name": crs.name,
            "crs_epsg": crs.to_epsg(), "crs_units": unit,
            "is_projected_metric": bool(crs.is_projected and unit in ("metre", "meter", "metres", "meters")),
            "bounds": list(ds.bounds), "bounds_lonlat": list(lonlat),
            "width": ds.width, "height": ds.height, "resolution": list(res),
            "extent_m": [ds.width * res[0], ds.height * res[1]] if crs.is_projected else None,
            "dtype": ds.dtypes[0], "nodata_tag": ds.nodata,
            "valid_fraction_estimate": round(valid, 4),
            "elevation_min": float(a.min()) if a.count() else None,
            "elevation_max": float(a.max()) if a.count() else None,
            "orientation": "rotated" if rotated else ("north-up" if t.e < 0 else "south-up (flipped)"),
            "bytes": p.stat().st_size,
        }


def inspect_many(paths: Sequence) -> dict:
    infos = [inspect_dem(p) for p in paths]
    first_crs = CRS.from_wkt(infos[0]["crs_wkt"])
    lons = [i["bounds_lonlat"] for i in infos]
    ll = [min(b[0] for b in lons), min(b[1] for b in lons), max(b[2] for b in lons), max(b[3] for b in lons)]
    if first_crs.is_projected and infos[0]["is_projected_metric"]:
        work = first_crs
    else:
        work = utm_crs_for((ll[0] + ll[2]) / 2, (ll[1] + ll[3]) / 2)
    bs = [transform_bounds(CRS.from_wkt(i["crs_wkt"]), work, *i["bounds"], densify_pts=21) for i in infos]
    ext = (min(b[0] for b in bs), min(b[1] for b in bs), max(b[2] for b in bs), max(b[3] for b in bs))
    mins = [i["elevation_min"] for i in infos if i["elevation_min"] is not None]
    maxs = [i["elevation_max"] for i in infos if i["elevation_max"] is not None]
    return {
        "files": infos, "work_crs": work, "work_crs_wkt": work.to_wkt(), "work_crs_name": work.name,
        "extent_work_crs": ext, "bounds_lonlat": ll,
        "extent_m": [ext[2] - ext[0], ext[3] - ext[1]],
        "elevation_min": min(mins) if mins else None, "elevation_max": max(maxs) if maxs else None,
        "finest_resolution_m": min(min(i["resolution"]) * (1.0 if i["is_projected_metric"] else 111320.0) for i in infos),
        "tiles_overlap_or_touch": _tiles_connected(bs),
    }


def _tiles_connected(bs) -> bool:
    if len(bs) < 2:
        return True
    for i, a in enumerate(bs):
        if not any(i != j and a[0] <= b[2] + 1 and b[0] <= a[2] + 1 and a[1] <= b[3] + 1 and b[1] <= a[3] + 1
                   for j, b in enumerate(bs)):
            return False
    return True


# ----------------------------------------------------------------------------
# Resample onto a grid
# ----------------------------------------------------------------------------
def resample_dem(paths: Sequence, work_crs: CRS, extent, width: int, height: int,
                 cancel: Optional[Callable[[], None]] = None) -> np.ndarray:
    """Merge + resample every source onto (extent, width, height); NaN = no data.

    Down-sampling averages all contributing source cells (valid ones only), which keeps
    ridges and channels honest instead of aliasing them like nearest-neighbour would.
    """
    dst_tf = from_bounds(*extent, width, height)
    out = np.full((height, width), np.nan, dtype=np.float32)
    dst_px = (extent[2] - extent[0]) / width
    for p in paths:
        if cancel:
            cancel()
        with rasterio.open(p) as ds:
            src_px = abs(ds.transform.a) * (1.0 if not ds.crs or ds.crs.is_projected else 111320.0)
            method = Resampling.average if dst_px > src_px * 1.5 else Resampling.bilinear
            nd = ds.nodata
            tmp = np.full((height, width), np.nan, dtype=np.float32)
            reproject(source=rasterio.band(ds, 1), destination=tmp, src_transform=ds.transform,
                      src_crs=ds.crs, src_nodata=nd, dst_transform=dst_tf, dst_crs=work_crs,
                      dst_nodata=np.nan, resampling=method, num_threads=4, init_dest_nodata=True)
        tmp[tmp < INVALID_BELOW] = np.nan
        fill = np.isnan(out) & ~np.isnan(tmp)
        out[fill] = tmp[fill]
    return out


def fill_nodata(a: np.ndarray) -> Tuple[np.ndarray, np.ndarray]:
    """Fill holes with the nearest valid value. Returns (filled, hole_mask)."""
    hole = np.isnan(a)
    if not hole.any():
        return a, hole
    if hole.all():
        raise ValueError("The selected area contains no elevation data at all.")
    idx = ndi.distance_transform_edt(hole, return_distances=False, return_indices=True)
    return a[tuple(idx)], hole


def smooth(a: np.ndarray, sigma_m: float, mpp: float) -> np.ndarray:
    if sigma_m <= 0:
        return a
    return ndi.gaussian_filter(a, sigma=sigma_m / mpp, mode="nearest").astype(np.float32)


# ----------------------------------------------------------------------------
# Heightfield: sampling the finished DEM at local coordinates
# ----------------------------------------------------------------------------
class Heightfield:
    """True elevations (metres) on the grid, bilinear sampling at local x/z."""

    def __init__(self, grid: GridSpec, elev: np.ndarray, y_offset: float, vscale: float):
        self.grid, self.elev, self.y_offset, self.vscale = grid, elev, y_offset, vscale

    def sample_elevation(self, x, z) -> np.ndarray:
        col, row = self.grid.local_to_pixel(x, z)
        out = ndi.map_coordinates(self.elev, [np.atleast_1d(row) - 0.5, np.atleast_1d(col) - 0.5],
                                  order=1, mode="nearest")
        return out

    def game_y(self, elevation) -> np.ndarray:
        return (np.asarray(elevation) - self.y_offset) * self.vscale

    def sample_y(self, x, z) -> np.ndarray:
        return self.game_y(self.sample_elevation(x, z))


# ----------------------------------------------------------------------------
# Plain (non-georeferenced) heightmaps
# ----------------------------------------------------------------------------
def georeference_heightmap(path, bounds_lonlat, elev_range, out_dir, orientation="north-up",
                           raw_size: Optional[Tuple[int, int]] = None, raw_dtype="uint16") -> Path:
    """Wrap a PNG/RAW heightmap in a GeoTIFF using caller-supplied bounds + elevation range.

    Nothing is guessed: bounds (min_lon, min_lat, max_lon, max_lat), the elevation the
    darkest/brightest values stand for, and the orientation must come from the user.
    """
    from PIL import Image
    p = Path(path)
    if p.suffix.lower() == ".png":
        im = Image.open(p)
        arr = np.array(im)
        if arr.ndim == 3:
            arr = arr[..., 0]
        maxv = 65535.0 if arr.dtype == np.uint16 or im.mode.startswith("I") else 255.0
        arr = arr.astype(np.float64)
    else:
        if raw_size is None:
            raise ValueError("RAW heightmaps need their pixel size (width,height).")
        arr = np.fromfile(p, dtype=raw_dtype).reshape(raw_size[1], raw_size[0]).astype(np.float64)
        maxv = float(np.iinfo(np.dtype(raw_dtype)).max) if raw_dtype.startswith(("u", "i")) else float(arr.max() or 1)
    lo, hi = elev_range
    elev = (lo + arr / maxv * (hi - lo)).astype(np.float32)
    if orientation.startswith("south"):
        elev = elev[::-1]
    h, w = elev.shape
    out = Path(out_dir) / f"{p.stem}_georef.tif"
    out.parent.mkdir(parents=True, exist_ok=True)
    with rasterio.open(out, "w", driver="GTiff", width=w, height=h, count=1, dtype="float32",
                       crs="EPSG:4326", transform=from_bounds(*bounds_lonlat, w, h), nodata=-99999.0,
                       compress="deflate") as dst:
        dst.write(elev, 1)
        dst.update_tags(source_file=p.name, note="georeferenced from user-supplied bounds")
    return out
