"""The processing pipeline: sources -> aligned package. Used by both the CLI and the GUI."""
from __future__ import annotations

import datetime as dt
import json
import shutil
import threading
import time
import traceback
from dataclasses import asdict, dataclass, field
from pathlib import Path
from typing import Callable, Dict, List, Optional, Sequence, Tuple

import numpy as np
import rasterio
from PIL import Image
from pyproj import CRS, Transformer
from rasterio.warp import transform_bounds

from . import dem as D
from . import exports, osm, raster, render, validate
from .grid import GridSpec, WGS84, make_grid
from .net import Cancelled
from .vectors import LayerSet, VectorOptions, build_layers

TOOL_ROOT = Path(__file__).resolve().parents[1]
VERSION = "1.0"

ALL_FEATURES = ("roads", "trails", "railways", "waterways", "waterbodies", "forest", "grassland", "meadow",
                "scrubland", "agriculture", "developed", "buildings", "parking")
RESOLUTIONS = (1024, 2048, 4096, 8192)


@dataclass
class Settings:
    name: str = "map"
    sources: List[str] = field(default_factory=list)
    out_root: Path = TOOL_ROOT / "generated_maps"
    cache_dir: Path = TOOL_ROOT / "cache"
    # area
    crop_work: Optional[Tuple[float, float, float, float]] = None      # (minE, minN, maxE, maxN) in work CRS
    crop_lonlat: Optional[Tuple[float, float, float, float]] = None    # (min_lon, min_lat, max_lon, max_lat)
    # size
    map_width_m: Optional[float] = None
    map_length_m: Optional[float] = None
    preserve_aspect: bool = True
    resolution: int = 2048
    px: Optional[Tuple[int, int]] = None
    origin: str = "nw"
    # terrain
    vertical_scale: float = 1.0
    vertical_follows_horizontal: bool = False
    normalization: str = "min_zero"               # min_zero | absolute
    height_range: Optional[Tuple[float, float]] = None
    smooth_m: float = 0.0
    export_raw32: bool = False
    # features
    features: Sequence[str] = ALL_FEATURES
    feather_m: float = 0.0
    simplify_tol_m: float = 1.5
    width_scale: float = 1.0
    road_widths: Dict[str, float] = field(default_factory=dict)
    water_widths: Dict[str, float] = field(default_factory=dict)
    water_buffer_m: float = 0.0
    road_clearance_m: float = 1.0
    building_clearance_m: float = 2.0
    slope_max_deg: float = 50.0
    max_veg_elevation_m: Optional[float] = None
    # acquisition
    provider_order: Sequence[str] = ("geofabrik", "osm_api", "overpass")
    allow_overpass: bool = False
    manual_osm: Optional[str] = None
    offline: bool = False
    timeout: float = 30.0
    retries: int = 4
    preview_px: int = 2048

    def to_json(self) -> dict:
        d = asdict(self)
        for k in ("out_root", "cache_dir"):
            d[k] = str(d[k])
        d["features"] = list(self.features)
        d["provider_order"] = list(self.provider_order)
        return d


class Job:
    """Progress, logging and cancellation shared by the GUI and CLI."""

    def __init__(self, progress: Optional[Callable[[float, str, str], None]] = None,
                 log: Optional[Callable[[str], None]] = None):
        self.cancel_event = threading.Event()
        self._progress, self._log = progress, log
        self.lines: List[str] = []
        self.stage = ""
        self.t0 = time.time()

    def check(self):
        if self.cancel_event.is_set():
            raise Cancelled("Cancelled by user.")

    def log(self, msg: str):
        line = f"[{dt.datetime.now().strftime('%H:%M:%S')}] {msg}"
        self.lines.append(line)
        if self._log:
            self._log(line)

    def progress(self, frac: float, msg: str = "", stage: Optional[str] = None):
        if stage:
            self.stage = stage
        if self._progress:
            self._progress(max(0.0, min(1.0, frac)), self.stage, msg)

    def stage_progress(self, lo: float, hi: float):
        return lambda f, msg="": self.progress(lo + (hi - lo) * f, msg)


# ----------------------------------------------------------------------------
# Stage helpers
# ----------------------------------------------------------------------------
def inspect_sources(paths: Sequence[str]) -> dict:
    return D.inspect_many(list(paths))


def resolve_extent(info: dict, s: Settings) -> Tuple[float, float, float, float]:
    work: CRS = info["work_crs"]
    full = info["extent_work_crs"]
    if s.crop_work:
        ext = tuple(s.crop_work)
    elif s.crop_lonlat:
        ext = transform_bounds(WGS84, work, *s.crop_lonlat, densify_pts=21)
    else:
        ext = full
    ext = (max(ext[0], full[0]), max(ext[1], full[1]), min(ext[2], full[2]), min(ext[3], full[3]))
    if ext[2] - ext[0] < 10 or ext[3] - ext[1] < 10:
        raise ValueError("The chosen area is outside the elevation data or smaller than 10 m.")
    return ext


def build_grid(info: dict, s: Settings) -> GridSpec:
    ext = resolve_extent(info, s)
    return make_grid(info["work_crs"], ext, s.map_width_m, s.map_length_m, s.resolution, s.px,
                     s.preserve_aspect, s.origin)


def terrain_preview(paths: Sequence[str], info: dict, max_px: int = 1400, cache_dir: Optional[Path] = None):
    """Quick hillshade-able elevation grid of the whole source area for the GUI (cached)."""
    work, ext = info["work_crs"], info["extent_work_crs"]
    aspect = (ext[2] - ext[0]) / (ext[3] - ext[1])
    w, h = (max_px, max(2, int(max_px / aspect))) if aspect >= 1 else (max(2, int(max_px * aspect)), max_px)
    key = "|".join(f"{Path(p).name}:{Path(p).stat().st_size}:{Path(p).stat().st_mtime_ns}" for p in paths) + f"|{w}x{h}"
    import hashlib
    f = (cache_dir / "previews" / (hashlib.sha1(key.encode()).hexdigest()[:16] + ".npy")) if cache_dir else None
    if f is not None and f.exists():
        return np.load(f), (w, h)
    a = D.resample_dem(paths, work, ext, w, h)
    if f is not None:
        f.parent.mkdir(parents=True, exist_ok=True)
        np.save(f, a)
    return a, (w, h)


def _missing_notes(layers: LayerSet, want: set, acq_sources: List[dict]) -> List[str]:
    notes = []
    labels = {"roads": "roads", "trails": "hiking trails", "railways": "railways", "waterways": "rivers/streams",
              "waterbodies": "lakes/ponds/wetlands", "forest": "forest polygons", "grassland": "grassland polygons",
              "meadow": "meadow polygons", "scrubland": "scrubland polygons", "agriculture": "agricultural polygons",
              "developed": "developed-land polygons", "buildings": "building footprints", "parking": "parking areas"}
    for k in ALL_FEATURES:
        if k in want and layers.counts.get(k, 0) == 0:
            notes.append(f"No {labels[k]} were found in the source data for this area. Nothing was invented; "
                         f"the matching output is empty or absent.")
    if any(s.get("provider") == "osm_api" for s in acq_sources):
        notes.append("Data came from the live OSM API tile reads; coverage is whatever volunteers have mapped.")
    notes.append("OpenStreetMap is volunteer-mapped: land-use polygons, building footprints and surface/width tags "
                 "are frequently incomplete. Treat every layer as incomplete unless verified.")
    return notes


# ----------------------------------------------------------------------------
# Full generation
# ----------------------------------------------------------------------------
def generate(s: Settings, job: Optional[Job] = None, acquisition=None) -> dict:
    """Run everything. Returns {"out_dir", "manifest", "validation", "passed"}.

    `acquisition` lets the GUI hand over features it already fetched for the preview.
    """
    job = job or Job()
    want = set(s.features)
    out = Path(s.out_root) / s.name
    out.mkdir(parents=True, exist_ok=True)
    for sub in ("terrain", "vectors", "geometry", "masks", "previews", "reports"):
        d = out / sub
        d.mkdir(exist_ok=True)
        if sub != "reports":
            for old in d.glob("*"):
                if old.is_file():
                    old.unlink()
    log_path = out / "reports" / "processing.log"
    t_start = time.time()

    def finish_log():
        log_path.write_text("\n".join(job.lines) + "\n", encoding="utf-8")

    try:
        # ---- 1 inspect + hash sources ----------------------------------------------------------
        job.progress(0.0, "Reading elevation files", "Source")
        paths = []
        for p in s.sources:
            p = Path(p)
            if p.suffix.lower() in (".png", ".raw", ".r16", ".r32"):
                raise D.NeedsGeoreference(str(p))
            paths.append(str(p))
        if not paths:
            raise ValueError("No elevation files were selected.")
        info = inspect_sources(paths)
        job.log(f"{len(paths)} elevation file(s); work CRS {info['work_crs_name']}; finest resolution "
                f"{info['finest_resolution_m']:.2f} m; tiles connected: {info['tiles_overlap_or_touch']}")
        if not info["tiles_overlap_or_touch"]:
            job.log("WARNING: some tiles do not touch each other; gaps will be filled from the nearest data.")
        hashes_before = {}
        for i, p in enumerate(paths):
            job.check()
            job.progress(0.01 + 0.04 * i / len(paths), f"Fingerprinting {Path(p).name}")
            hashes_before[p] = D.sha256_file(p)
        grid = build_grid(info, s)
        lb = grid.lonlat_bounds()
        job.log(f"Area {grid.src_w:.0f} x {grid.src_h:.0f} m -> game {grid.game_w:.1f} x {grid.game_l:.1f} m, "
                f"{grid.px_w}x{grid.px_h} px ({grid.mpp_x:.3f} x {grid.mpp_z:.3f} m/px); "
                f"scale x{grid.sx:.5f}/z{grid.sz:.5f}")

        # ---- 2 terrain ------------------------------------------------------------------------------
        job.progress(0.05, "Merging and resampling elevation", "Terrain")
        elev = D.resample_dem(paths, info["work_crs"], (grid.minx, grid.miny, grid.maxx, grid.maxy), grid.px_w,
                              grid.px_h, cancel=job.check)
        valid_before = float(np.mean(~np.isnan(elev)))
        elev, hole = D.fill_nodata(elev)
        if hole.any():
            job.log(f"WARNING: {hole.mean() * 100:.2f}% of the area has no elevation data; filled from nearest values "
                    f"(see terrain/nodata_mask.png).")
            raster.save_mask(out / "terrain" / "nodata_mask.png", (hole * 255).astype(np.uint8))
        if s.smooth_m > 0:
            elev = D.smooth(elev, s.smooth_m, 0.5 * (grid.mpp_x / grid.sx + grid.mpp_z / grid.sz))
        elev = elev.astype(np.float32)
        emin, emax = float(elev.min()), float(elev.max())
        lo, hi = s.height_range if s.height_range else (emin, emax)
        if hi <= lo:
            raise ValueError("The elevation range is empty (completely flat area?).")
        enc = {"type": "png16", "min_m": lo, "max_m": hi, "auto_range": s.height_range is None,
               "formula": "elevation_m = min_m + value / 65535 * (max_m - min_m)",
               "step_m": (hi - lo) / 65535.0}
        vscale = (0.5 * (grid.sx + grid.sz)) if s.vertical_follows_horizontal else s.vertical_scale
        y_off = emin if s.normalization == "min_zero" else 0.0
        hf = D.Heightfield(grid, elev, y_off, vscale)
        job.progress(0.20, "Writing heightmap", "Terrain")
        raster.save_png16(out / "terrain" / "heightmap_16bit.png", raster.encode_height16(elev, lo, hi))
        raster.save_elevation_tif(out / "terrain" / "elevation.tif", grid, elev, hole)
        game_y = hf.game_y(elev)
        hs = raster.hillshade(game_y, grid.mpp_x, grid.mpp_z)
        hs_rgb = render.hillshade_rgb(hs)
        Image.fromarray((hs * 255).astype(np.uint8), mode="L").save(out / "terrain" / "hillshade.png")
        if s.export_raw32:
            elev.astype("<f4").tofile(out / "terrain" / "heightmap_float32.raw")
        job.check()

        # ---- 3 geographic data ----------------------------------------------------------------------
        job.progress(0.30, "Acquiring geographic data", "Geographic data")
        osm_layers = sorted(want)
        if acquisition is None and osm_layers:
            acq_set = osm.AcquireSettings(Path(s.cache_dir), tuple(s.provider_order), s.allow_overpass, s.timeout,
                                          s.retries, Path(s.manual_osm) if s.manual_osm else None, s.offline)
            ac = osm.Acquirer(acq_set, job.log, job.stage_progress(0.30, 0.55), job.check)
            acquisition = ac.acquire(lb, osm_layers)
        feats = acquisition.features if acquisition else []
        job.log(f"{len(feats)} OpenStreetMap features from {acquisition.provider if acquisition else 'none'}")
        for n in (acquisition.notes if acquisition else []):
            job.log(n)

        # ---- 4 vectors --------------------------------------------------------------------------------
        job.progress(0.58, "Projecting and classifying features", "Geographic data")
        vopt = VectorOptions(simplify_tol_m=s.simplify_tol_m, width_scale=s.width_scale)
        vopt.road_widths.update(s.road_widths)
        vopt.water_widths.update(s.water_widths)
        layers = build_layers(feats, grid, hf, want, vopt, cancel=job.check)
        job.log("Layer counts: " + ", ".join(f"{k}={v}" for k, v in layers.counts.items() if v))
        job.progress(0.68, "Writing vector files", "Exports")
        written = exports.export_vectors(out, grid, layers, hf, want)

        # ---- 5 masks ----------------------------------------------------------------------------------
        job.progress(0.72, "Rasterising masks", "Masks")
        mopt = raster.MaskOptions(feather_m=s.feather_m, water_buffer_m=s.water_buffer_m,
                                  road_clearance_m=s.road_clearance_m, building_clearance_m=s.building_clearance_m,
                                  slope_max_deg=s.slope_max_deg, max_veg_elevation_m=s.max_veg_elevation_m)
        masks, minfo = raster.build_masks(layers, grid, game_y, elev, want, mopt, cancel=job.check)
        for name, m in masks.items():
            raster.save_mask(out / "masks" / f"{name}.png", m)
        for n in minfo["notes"]:
            job.log("NOTE: " + n)
        job.progress(0.88, "Rendering previews", "Previews")
        render.save_previews(out / "previews", grid, hs_rgb, layers, s.preview_px)

        # ---- 6 manifest + validation ---------------------------------------------------------------------
        job.progress(0.92, "Writing manifest", "Validation")
        missing = _missing_notes(layers, want, acquisition.sources if acquisition else [])
        sources = _sources_doc(info, hashes_before, acquisition, missing)
        (out / "reports" / "sources.json").write_text(json.dumps(sources, indent=1), encoding="utf-8")
        manifest = _manifest(s, grid, info, enc, hf, emin, emax, vscale, y_off, layers, written, masks, minfo,
                             sources, missing, valid_before, hole)
        mp = out / "manifest.json"
        mp.write_text(json.dumps(manifest, indent=1), encoding="utf-8")
        job.progress(0.94, "Validating alignment", "Validation")
        result = validate.validate_package(out, grid, s, layers, want, enc, elev, hashes_before, paths,
                                           [n for n in missing if n.startswith("No ")], mp, job.check)
        (out / "reports" / "validation.json").write_text(json.dumps(result, indent=1), encoding="utf-8")
        manifest["validation"] = {"passed": result["passed"], "error_count": len(result["errors"]),
                                  "warning_count": len(result["warnings"]), "report": "reports/validation.json"}
        mp.write_text(json.dumps(manifest, indent=1), encoding="utf-8")
        for c in result["checks"]:
            if c["severity"] != "info":
                job.log(f"{'PASS' if c['passed'] else 'FAIL'} [{c['severity']}] {c['name']}: {c['detail']}")
        if result["passed"]:
            job.log(f"Alignment validated. Package written to {out} in {time.time() - t_start:.0f} s.")
        else:
            job.log("VALIDATION FAILED - the package must not be used until the failures above are resolved.")
        job.progress(1.0, "Done" if result["passed"] else "Validation FAILED", "Done")
        finish_log()
        return {"out_dir": str(out), "manifest": manifest, "validation": result, "passed": result["passed"],
                "layers": layers, "grid": grid}
    except Cancelled:
        job.log("Cancelled.")
        finish_log()
        raise
    except Exception:
        job.log("ERROR:\n" + traceback.format_exc())
        finish_log()
        raise


# ----------------------------------------------------------------------------
def _sources_doc(info: dict, hashes: dict, acq, missing: List[str]) -> dict:
    elev = []
    for fi in info["files"]:
        name = fi["name"]
        usgs = "usgs" in name.lower()
        elev.append({"file": name, "path": fi["path"], "sha256": hashes.get(fi["path"]), "bytes": fi["bytes"],
                     "crs": fi["crs_name"], "bounds_native": fi["bounds"], "resolution_native": fi["resolution"],
                     "license": "USGS 3DEP data: public domain (US Government work); credit USGS"
                                if usgs else "Unknown: confirm the licence of this elevation file with its provider",
                     "attribution": "U.S. Geological Survey, 3D Elevation Program" if usgs else None,
                     "acquired": "user-supplied file (original preserved, never modified)"})
    return {"generated_utc": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
            "tool": f"Last Haul GeoWorld {VERSION}", "elevation": elev,
            "openstreetmap": acq.sources if acq else [], "notes": missing}


def _manifest(s: Settings, grid: GridSpec, info: dict, enc: dict, hf: D.Heightfield, emin, emax, vscale, y_off,
              layers: LayerSet, written: dict, masks: dict, minfo: dict, sources: dict, missing: List[str],
              valid_fraction: float, hole) -> dict:
    lb = grid.lonlat_bounds()
    work = grid.crs
    return {
        "schema": "lasthaul-geo-manifest/1", "tool": f"Last Haul GeoWorld {VERSION}", "name": s.name,
        "generated_utc": sources["generated_utc"],
        "source": {
            "bounds_lonlat_full_extent": info["bounds_lonlat"], "bounds_lonlat_selected_area": list(lb),
            "geographic_crs": "EPSG:4326 (WGS84 lon/lat)",
            "source_crs": [f["crs_name"] for f in info["files"]],
            "projected_crs": {"name": work.name, "epsg": work.to_epsg(), "wkt": work.to_wkt()},
            "original_terrain": [{"file": f["name"], "pixels": [f["width"], f["height"]],
                                  "resolution_m": f["resolution"], "orientation": f["orientation"]}
                                 for f in info["files"]],
            "full_extent_work_crs": list(info["extent_work_crs"]),
            "selected_extent_work_crs": [grid.minx, grid.miny, grid.maxx, grid.maxy],
            "selected_size_real_m": [grid.src_w, grid.src_h],
            "nodata_fraction_before_fill": round(float(hole.mean()), 6),
        },
        "grid": grid.to_dict(),
        "output": {
            "heightmap_pixels": [grid.px_w, grid.px_h], "meters_per_pixel": [grid.mpp_x, grid.mpp_z],
            "game_size_m": [grid.game_w, grid.game_l], "mask_pixels": [grid.px_w, grid.px_h],
        },
        "scaling": {
            "horizontal": {"x_game_per_real": grid.sx, "z_game_per_real": grid.sz,
                           "compression_x": 1.0 / grid.sx, "compression_z": 1.0 / grid.sz,
                           "aspect_preserved": bool(abs(grid.sx / grid.sz - 1) < 1e-3)},
            "vertical": {"scale": vscale, "mode": "follows_horizontal" if s.vertical_follows_horizontal else "explicit",
                         "normalization": s.normalization, "y_offset_elevation_m": y_off,
                         "game_height_range_m": [float((emin - y_off) * vscale), float((emax - y_off) * vscale)]},
        },
        "elevation": {"min_m": emin, "max_m": emax, "range_m": emax - emin, "encoding": enc,
                      "heightmap_file": "terrain/heightmap_16bit.png", "float_file": "terrain/elevation.tif",
                      "smoothing_m": s.smooth_m,
                      "decode": "game_y = (enc.min_m + png/65535*(enc.max_m-enc.min_m) - y_offset_elevation_m) * vertical_scale"},
        "coordinate_system": exports.coordinate_doc(grid, hf),
        "transform": {
            "description": "local = ((E - minx) * sx - ox, (maxy - N) * sz - oz) with E,N in the projected CRS; "
                           "inverse and lon/lat conversions use the same projected CRS via pyproj (always_xy).",
            "sx": grid.sx, "sz": grid.sz, "offset_ox_oz": list(grid.offset), "origin_mode": grid.origin,
            "pixel_to_local_affine": list(grid.affine_local)[:6], "pixel_to_projected_affine": list(grid.affine_proj)[:6],
        },
        "layers": {"requested": sorted(s.features), "counts": layers.counts, "files": written,
                   "masks": sorted(f"masks/{k}.png" for k in masks), "masks_not_generated": minfo["not_generated"],
                   "vegetation": {"suitability_basis": minfo.get("suitability_basis"),
                                  "landuse_covered_fraction": minfo.get("landuse_covered_fraction"),
                                  "slope_stats_deg": minfo.get("slope_stats_deg"),
                                  "note": "vegetation_suitability.png is inferred from terrain and (when present) "
                                          "land-use; the land-use masks themselves are real mapped coverage only."},
            "thin_features_note": "Line features narrower than a pixel are burned at 1 px so they never disappear.",
        },
        "sources": {"elevation": sources["elevation"], "openstreetmap": sources["openstreetmap"],
                    "report": "reports/sources.json"},
        "licensing": {"openstreetmap": osm.ODBL, "elevation": [e["license"] for e in sources["elevation"]]},
        "missing_or_incomplete": missing,
        "generation_settings": s.to_json(),
        "validation": {"passed": None, "note": "filled in after validation"},
    }
