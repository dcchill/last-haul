"""The single source of truth for alignment.

Every output (heightmap, masks, vectors, previews) is produced through one GridSpec,
and the GridSpec is stored in manifest.json, so a separate program can rebuild the
exact same transformation without the original session.

Coordinate conventions (also written to the manifest):

* Work CRS: a projected, metric CRS (the DEM's own if it is one, otherwise UTM).
* Local game coordinates: x = east, z = SOUTH, y = up, metres. With origin "nw" the
  point (0, 0) is the north-west corner of the selected area, so +z grows down the
  image exactly like pixel rows. A Godot node at (x, y, z) therefore lands on the
  matching pixel (col = x / mpp_x, row = z / mpp_z) with no flips or rotations.
  (Godot's own -z is north in this project; add a flip only on the game side.)
* Pixel (col, row) covers local [col*mpp_x, (col+1)*mpp_x) x [row*mpp_z, (row+1)*mpp_z);
  samples are taken at the pixel centre.
"""
from __future__ import annotations

from dataclasses import dataclass
from typing import Tuple

import numpy as np
from pyproj import CRS, Transformer
from rasterio.transform import Affine, from_bounds

WGS84 = CRS.from_epsg(4326)


def utm_crs_for(lon: float, lat: float) -> CRS:
    zone = int((lon + 180.0) // 6.0) + 1
    zone = max(1, min(60, zone))
    return CRS.from_epsg((32600 if lat >= 0 else 32700) + zone)


@dataclass
class GridSpec:
    work_crs: str                 # WKT of the projected CRS
    minx: float                   # extent in the work CRS (metres)
    miny: float
    maxx: float
    maxy: float
    game_w: float                 # playable size, local metres
    game_l: float
    px_w: int                     # raster size shared by heightmap and masks
    px_h: int
    origin: str = "nw"            # "nw" or "center"

    # ---- derived -------------------------------------------------------------
    @property
    def src_w(self) -> float:
        return self.maxx - self.minx

    @property
    def src_h(self) -> float:
        return self.maxy - self.miny

    @property
    def sx(self) -> float:        # local metres per real metre, east-west
        return self.game_w / self.src_w

    @property
    def sz(self) -> float:        # local metres per real metre, north-south
        return self.game_l / self.src_h

    @property
    def mpp_x(self) -> float:
        return self.game_w / self.px_w

    @property
    def mpp_z(self) -> float:
        return self.game_l / self.px_h

    @property
    def offset(self) -> Tuple[float, float]:
        if self.origin == "center":
            return self.game_w / 2.0, self.game_l / 2.0
        return 0.0, 0.0

    @property
    def crs(self) -> CRS:
        return CRS.from_wkt(self.work_crs)

    def _tf(self, a: CRS, b: CRS) -> Transformer:
        return Transformer.from_crs(a, b, always_xy=True)

    # ---- transforms (vectorised; accept scalars or arrays) --------------------
    def proj_to_local(self, e, n):
        ox, oz = self.offset
        e = np.asarray(e, dtype=np.float64)
        n = np.asarray(n, dtype=np.float64)
        return (e - self.minx) * self.sx - ox, (self.maxy - n) * self.sz - oz

    def local_to_proj(self, x, z):
        ox, oz = self.offset
        x = np.asarray(x, dtype=np.float64)
        z = np.asarray(z, dtype=np.float64)
        return self.minx + (x + ox) / self.sx, self.maxy - (z + oz) / self.sz

    def lonlat_to_local(self, lon, lat):
        e, n = self._tf(WGS84, self.crs).transform(np.asarray(lon, float), np.asarray(lat, float))
        return self.proj_to_local(e, n)

    def local_to_lonlat(self, x, z):
        e, n = self.local_to_proj(x, z)
        return self._tf(self.crs, WGS84).transform(e, n)

    def local_to_pixel(self, x, z):
        """Continuous pixel coordinates (col, row); pixel i spans [i, i+1)."""
        ox, oz = self.offset
        return (np.asarray(x, float) + ox) / self.mpp_x, (np.asarray(z, float) + oz) / self.mpp_z

    def pixel_to_local(self, col, row):
        ox, oz = self.offset
        return np.asarray(col, float) * self.mpp_x - ox, np.asarray(row, float) * self.mpp_z - oz

    # ---- rasterio transforms --------------------------------------------------
    @property
    def affine_proj(self) -> Affine:
        """Pixel -> work CRS (what elevation.tif carries)."""
        return from_bounds(self.minx, self.miny, self.maxx, self.maxy, self.px_w, self.px_h)

    @property
    def affine_local(self) -> Affine:
        """Pixel -> local game metres (used to rasterise local-space geometry)."""
        ox, oz = self.offset
        return Affine(self.mpp_x, 0.0, -ox, 0.0, self.mpp_z, -oz)

    # ---- geographic summary ---------------------------------------------------
    def lonlat_bounds(self) -> Tuple[float, float, float, float]:
        xs = np.linspace(self.minx, self.maxx, 25)
        ys = np.linspace(self.miny, self.maxy, 25)
        ex = np.concatenate([xs, xs, np.full(25, self.minx), np.full(25, self.maxx)])
        ny = np.concatenate([np.full(25, self.miny), np.full(25, self.maxy), ys, ys])
        lon, lat = self._tf(self.crs, WGS84).transform(ex, ny)
        return float(np.min(lon)), float(np.min(lat)), float(np.max(lon)), float(np.max(lat))

    def local_bounds(self) -> Tuple[float, float, float, float]:
        ox, oz = self.offset
        return -ox, -oz, self.game_w - ox, self.game_l - oz

    # ---- (de)serialisation ----------------------------------------------------
    def to_dict(self) -> dict:
        return dict(work_crs_wkt=self.work_crs, extent_work_crs=[self.minx, self.miny, self.maxx, self.maxy],
                    game_size_m=[self.game_w, self.game_l], pixels=[self.px_w, self.px_h], origin=self.origin)

    @classmethod
    def from_dict(cls, d: dict) -> "GridSpec":
        e = d["extent_work_crs"]
        return cls(d["work_crs_wkt"], e[0], e[1], e[2], e[3], d["game_size_m"][0], d["game_size_m"][1],
                   d["pixels"][0], d["pixels"][1], d.get("origin", "nw"))

    def transform_geometry(self, geom, from_lonlat: bool = True):
        """Shapely geometry (lon/lat or work CRS) -> local x/z geometry."""
        import shapely

        def f(a):
            if from_lonlat:
                x, z = self.lonlat_to_local(a[:, 0], a[:, 1])
            else:
                x, z = self.proj_to_local(a[:, 0], a[:, 1])
            return np.column_stack([x, z])

        return shapely.transform(geom, f)


def make_grid(work_crs: CRS, extent, game_w=None, game_l=None, resolution: int = 2048,
              px=None, preserve_aspect: bool = True, origin: str = "nw") -> GridSpec:
    """Build a GridSpec from an extent (work CRS metres) and the wanted game size.

    game_w/game_l: wanted playable size in metres. Missing values are derived from the
    other one so the aspect ratio is preserved. Passing both with preserve_aspect=True
    keeps the width and corrects the length, so there is never an unintended stretch;
    with preserve_aspect=False the stretch is applied as asked (and recorded).
    px: explicit (w, h) pixel size, otherwise `resolution` is the longest side.
    """
    minx, miny, maxx, maxy = [float(v) for v in extent]
    sw, sh = maxx - minx, maxy - miny
    if sw <= 0 or sh <= 0:
        raise ValueError("The selected area is empty.")
    aspect = sw / sh
    if game_w is None and game_l is None:
        game_w = sw
        game_l = sh
    elif game_l is None:
        game_l = game_w / aspect
    elif game_w is None:
        game_w = game_l * aspect
    elif preserve_aspect:
        # keep the width, correct the length: uniform scale only
        game_l = game_w / aspect
    if px is not None:
        pw, ph = int(px[0]), int(px[1])
    elif aspect >= 1.0:
        pw, ph = int(resolution), max(2, int(round(resolution / aspect)))
    else:
        pw, ph = max(2, int(round(resolution * aspect))), int(resolution)
    return GridSpec(work_crs.to_wkt(), minx, miny, maxx, maxy, float(game_w), float(game_l), pw, ph, origin)
