"""Command line: the same pipeline the GUI drives.

    python -m geoworld                      open the GUI
    python -m geoworld inspect --dem a.tif [b.tif ...]
    python -m geoworld generate --dem a.tif b.tif --name cades_cove --width 3000 --resolution 2048
"""
from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

from . import dem as D
from . import pipeline as P


def _floats(s: str, n: int):
    v = tuple(float(x) for x in s.replace(";", ",").split(","))
    if len(v) != n:
        raise argparse.ArgumentTypeError(f"expected {n} comma-separated numbers")
    return v


def build_parser() -> argparse.ArgumentParser:
    ap = argparse.ArgumentParser(prog="geoworld", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd")
    sub.add_parser("gui", help="open the graphical interface (default)")
    i = sub.add_parser("inspect", help="print what is known about elevation files")
    i.add_argument("--dem", nargs="+", required=True)
    g = sub.add_parser("generate", help="build a complete map package")
    g.add_argument("--dem", nargs="+", required=True, help="GeoTIFF elevation files (adjacent tiles are merged)")
    g.add_argument("--name", required=True, help="package folder name")
    g.add_argument("--out", default=str(P.TOOL_ROOT / "generated_maps"))
    g.add_argument("--cache", default=str(P.TOOL_ROOT / "cache"))
    g.add_argument("--crop-lonlat", type=lambda s: _floats(s, 4), metavar="MINLON,MINLAT,MAXLON,MAXLAT")
    g.add_argument("--crop-work", type=lambda s: _floats(s, 4), metavar="MINE,MINN,MAXE,MAXN",
                   help="crop in the projected CRS shown by 'inspect'")
    g.add_argument("--width", type=float, help="playable width in metres (length follows the aspect ratio)")
    g.add_argument("--length", type=float, help="playable length in metres")
    g.add_argument("--stretch", action="store_true", help="allow non-uniform scaling when both width and length are given")
    g.add_argument("--resolution", default="2048", help="1024, 2048, 4096, 8192 or WxH")
    g.add_argument("--origin", choices=("nw", "center"), default="nw")
    g.add_argument("--vertical-scale", type=float, default=1.0)
    g.add_argument("--vertical-follows-horizontal", action="store_true",
                   help="scale heights by the same factor as the horizontal compression")
    g.add_argument("--absolute-heights", action="store_true", help="game y = real elevation instead of min = 0")
    g.add_argument("--height-range", type=lambda s: _floats(s, 2), metavar="LO,HI", help="fixed 16-bit encoding range (m)")
    g.add_argument("--smooth", type=float, default=0.0, help="Gaussian smoothing in real metres")
    g.add_argument("--raw32", action="store_true", help="also write a raw float32 heightmap")
    g.add_argument("--features", default=",".join(P.ALL_FEATURES), help="comma list; default: all")
    g.add_argument("--feather", type=float, default=0.0, help="mask boundary feathering (game metres)")
    g.add_argument("--simplify", type=float, default=1.5, help="road simplification tolerance (game metres)")
    g.add_argument("--width-scale", type=float, default=1.0,
                   help="game width = real width x this (1.0 keeps real widths even when the map is compressed)")
    g.add_argument("--osm-file", help="import OSM data from .osm.pbf / .osm / Overpass .json instead of downloading")
    g.add_argument("--providers", default="geofabrik,osm_api", help="order: geofabrik,osm_api,overpass")
    g.add_argument("--allow-overpass", action="store_true")
    g.add_argument("--offline", action="store_true", help="use only cached/downloaded data")
    g.add_argument("--timeout", type=float, default=30.0)
    g.add_argument("--retries", type=int, default=4)
    return ap


def main(argv=None) -> int:
    ap = build_parser()
    a = ap.parse_args(argv)
    if a.cmd in (None, "gui"):
        from .gui import run_gui
        return run_gui()
    if a.cmd == "inspect":
        info = D.inspect_many(a.dem)
        info = {k: v for k, v in info.items() if k != "work_crs" and "wkt" not in k}
        info["files"] = [{k: v for k, v in f.items() if "wkt" not in k} for f in info["files"]]
        print(json.dumps(info, indent=1, default=str))
        return 0
    res = a.resolution.lower()
    px = None
    resolution = 2048
    if "x" in res:
        w, h = res.split("x")
        px = (int(w), int(h))
    else:
        resolution = int(res)
    s = P.Settings(
        name=a.name, sources=a.dem, out_root=Path(a.out), cache_dir=Path(a.cache), crop_lonlat=a.crop_lonlat,
        crop_work=a.crop_work, map_width_m=a.width, map_length_m=a.length,
        preserve_aspect=not a.stretch, resolution=resolution, px=px, origin=a.origin,
        vertical_scale=a.vertical_scale, vertical_follows_horizontal=a.vertical_follows_horizontal,
        normalization="absolute" if a.absolute_heights else "min_zero", height_range=a.height_range,
        smooth_m=a.smooth, export_raw32=a.raw32, features=[f.strip() for f in a.features.split(",") if f.strip()],
        feather_m=a.feather, simplify_tol_m=a.simplify, width_scale=a.width_scale, manual_osm=a.osm_file,
        provider_order=[p.strip() for p in a.providers.split(",") if p.strip()],
        allow_overpass=a.allow_overpass, offline=a.offline, timeout=a.timeout, retries=a.retries)
    last = [""]

    def prog(f, stage, msg):
        line = f"{stage}: {msg}" if msg else stage
        if line != last[0]:
            last[0] = line

    job = P.Job(progress=prog, log=lambda l: print(l, flush=True))
    try:
        r = P.generate(s, job)
    except D.NeedsGeoreference as e:
        print(f"{e}: this image has no geographic metadata. Use the GUI or georeference it first.", file=sys.stderr)
        return 2
    except Exception as e:  # message already logged with traceback
        print(f"FAILED: {e}", file=sys.stderr)
        return 1
    print(("VALIDATION PASSED" if r["passed"] else "VALIDATION FAILED") + f": {r['out_dir']}")
    return 0 if r["passed"] else 3
