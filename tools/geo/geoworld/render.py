"""Top-down map rendering shared by the preview PNGs and the GUI viewer."""
from __future__ import annotations

from typing import Dict, Optional, Tuple

import numpy as np
from PIL import Image, ImageDraw

from .grid import GridSpec
from .vectors import LayerSet

COLORS = {
    "forest": (34, 85, 40, 140), "grassland": (140, 190, 80, 120), "meadow": (190, 210, 90, 120),
    "scrubland": (120, 140, 70, 130), "agriculture": (215, 195, 110, 120), "developed": (170, 150, 150, 120),
    "waterbodies": (40, 110, 215, 190), "waterways": (30, 100, 230, 255),
    "roads": (255, 245, 120, 255), "trails": (255, 130, 60, 255), "railways": (60, 60, 60, 255),
    "buildings": (235, 60, 60, 255), "boundary": (255, 0, 255, 255),
}
ROAD_COLOR = {"paved_road": (255, 240, 130, 255), "unpaved_road": (225, 170, 90, 255),
              "service_road": (250, 250, 250, 255), "track": (190, 120, 60, 255)}
LANDUSE_ORDER = ("agriculture", "developed", "grassland", "meadow", "scrubland", "forest")

ALL_LAYERS = ("hillshade", "forest", "grassland", "meadow", "scrubland", "agriculture", "developed",
              "waterbodies", "waterways", "roads", "trails", "railways", "buildings", "boundary")


def hillshade_rgb(hs: np.ndarray, elev: Optional[np.ndarray] = None) -> np.ndarray:
    base = np.clip(hs, 0, 1)
    g = (60 + 170 * base).astype(np.uint8)
    rgb = np.stack([g, g, g], axis=-1)
    if elev is not None:
        lo, hi = float(elev.min()), float(elev.max())
        t = ((elev - lo) / max(hi - lo, 1e-9))[..., None]
        tint = np.concatenate([70 + 120 * t, 105 + 90 * t, 70 + 60 * t], axis=-1)
        rgb = np.clip(rgb * 0.6 + tint * 0.4 * (0.5 + base[..., None]), 0, 255).astype(np.uint8)
    return rgb


class Scene:
    """A view: local-space rectangle -> output image size."""

    def __init__(self, grid: GridSpec, rect: Tuple[float, float, float, float], size: Tuple[int, int]):
        self.x0, self.z0, self.x1, self.z1 = rect
        self.w, self.h = size
        self.sx = self.w / (self.x1 - self.x0)
        self.sz = self.h / (self.z1 - self.z0)

    def xy(self, pts: np.ndarray):
        return list(map(tuple, np.column_stack([(pts[:, 0] - self.x0) * self.sx, (pts[:, 1] - self.z0) * self.sz])))


def render_view(grid: GridSpec, hs_rgb: Optional[np.ndarray], layers: Optional[LayerSet], show: Dict[str, bool],
                rect: Tuple[float, float, float, float], size: Tuple[int, int]) -> Image.Image:
    """Compose a view of local rect `rect` at `size` pixels with the layers toggled in `show`."""
    sc = Scene(grid, rect, size)
    im = Image.new("RGB", size, (20, 20, 24))
    if hs_rgb is not None and show.get("hillshade", True):
        ph, pw = hs_rgb.shape[:2]
        # visible part of the view inside the map, in hillshade-image pixels
        xmin, zmin, xmax, zmax = grid.local_bounds()
        vx0, vz0 = max(rect[0], xmin), max(rect[1], zmin)
        vx1, vz1 = min(rect[2], xmax), min(rect[3], zmax)
        if vx1 > vx0 and vz1 > vz0:
            c0, r0 = grid.local_to_pixel(vx0, vz0)
            c1, r1 = grid.local_to_pixel(vx1, vz1)
            box_ = (float(c0 * pw / grid.px_w), float(r0 * ph / grid.px_h),
                    float(c1 * pw / grid.px_w), float(r1 * ph / grid.px_h))
            dx0, dz0 = int(round((vx0 - rect[0]) * sc.sx)), int(round((vz0 - rect[1]) * sc.sz))
            dx1, dz1 = int(round((vx1 - rect[0]) * sc.sx)), int(round((vz1 - rect[1]) * sc.sz))
            if dx1 > dx0 and dz1 > dz0:
                piece = Image.fromarray(hs_rgb).resize((dx1 - dx0, dz1 - dz0), Image.BILINEAR, box=box_)
                im.paste(piece, (dx0, dz0))
    im = im.convert("RGBA")
    if layers is not None:
        ov = Image.new("RGBA", size, (0, 0, 0, 0))
        d = ImageDraw.Draw(ov, "RGBA")
        view = (rect[0], rect[1], rect[2], rect[3])

        def vis(b):
            return not (b[2] < view[0] or b[0] > view[2] or b[3] < view[1] or b[1] > view[3])

        for cls in LANDUSE_ORDER:
            if show.get(cls, True):
                for r in layers.landuse:
                    if r["cls"] == cls and vis(r["geom"].bounds):
                        _poly(d, sc, r["geom"], COLORS[cls], None)
        if show.get("waterbodies", True):
            for r in layers.waterbodies:
                if vis(r["geom"].bounds):
                    _poly(d, sc, r["geom"], COLORS["waterbodies"], (20, 70, 170, 255))
        if show.get("waterways", True):
            for r in layers.waterways:
                _line(d, sc, r["pts"], COLORS["waterways"], max(1, r["width_game_m"] * sc.sx), view)
        for cat, key in (("railway", "railways"), ("trail", "trails"), ("road", "roads")):
            if show.get(key, True):
                for r in layers.roads:
                    if r["category"] == cat:
                        col = ROAD_COLOR.get(r["cls"], COLORS[key]) if cat == "road" else COLORS[key]
                        w = max(1.0, r["width_game_m"] * sc.sx) if cat == "road" else max(1.0, 1.0 * min(sc.sx, 2))
                        _line(d, sc, r["pts"], col, w, view)
        if show.get("buildings", True):
            for r in layers.buildings:
                if vis(r["geom"].bounds):
                    _poly(d, sc, r["geom"], COLORS["buildings"], (120, 20, 20, 255), min_px=2)
        im = Image.alpha_composite(im, ov)
    if show.get("boundary", True):
        d = ImageDraw.Draw(im)
        xmin, zmin, xmax, zmax = grid.local_bounds()
        d.rectangle([(xmin - sc.x0) * sc.sx, (zmin - sc.z0) * sc.sz, (xmax - sc.x0) * sc.sx - 1,
                     (zmax - sc.z0) * sc.sz - 1], outline=COLORS["boundary"], width=2)
    return im.convert("RGB")


def _poly(d, sc, g, fill, outline, min_px=0):
    polys = [g] if g.geom_type == "Polygon" else list(getattr(g, "geoms", []))
    for p in polys:
        if p.geom_type != "Polygon" or p.is_empty:
            continue
        pts = sc.xy(np.asarray(p.exterior.coords))
        if len(pts) < 3:
            continue
        d.polygon(pts, fill=fill, outline=outline)
        for hole in p.interiors:
            d.polygon(sc.xy(np.asarray(hole.coords)), fill=(0, 0, 0, 0))
        if min_px and (max(x for x, _ in pts) - min(x for x, _ in pts)) < min_px:
            x, y = pts[0]
            d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=fill)


def _line(d, sc, pts, color, width, view):
    if len(pts) < 2:
        return
    if pts[:, 0].max() < view[0] or pts[:, 0].min() > view[2] or pts[:, 1].max() < view[1] or pts[:, 1].min() > view[3]:
        return
    d.line(sc.xy(pts), fill=color, width=int(round(width)), joint="curve")


def save_previews(out_dir, grid: GridSpec, hs_rgb: np.ndarray, layers: LayerSet, max_px: int = 2048):
    """combined_map / infrastructure / vegetation / hydrology previews."""
    from pathlib import Path
    out = Path(out_dir)
    xmin, zmin, xmax, zmax = grid.local_bounds()
    aspect = grid.game_w / grid.game_l
    size = (max_px, max(2, int(round(max_px / aspect)))) if aspect >= 1 else (max(2, int(round(max_px * aspect))), max_px)
    rect = (xmin, zmin, xmax, zmax)
    none = {k: False for k in ALL_LAYERS}
    sets = {
        "combined_map.png": {k: True for k in ALL_LAYERS},
        "infrastructure.png": dict(none, hillshade=True, roads=True, trails=True, railways=True, buildings=True),
        "vegetation.png": dict(none, hillshade=True, forest=True, grassland=True, meadow=True, scrubland=True,
                               agriculture=True, developed=True),
        "hydrology.png": dict(none, hillshade=True, waterbodies=True, waterways=True),
    }
    out.mkdir(parents=True, exist_ok=True)
    for name, show in sets.items():
        render_view(grid, hs_rgb, layers, dict(show, boundary=True), rect, size).save(out / name)
