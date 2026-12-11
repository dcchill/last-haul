"""Vector layers in the local game coordinate system.

Input: OSM features (lon/lat). Output: a LayerSet whose geometry is already in local
x/z metres through the shared GridSpec, clipped to the playable area, with terrain
heights sampled from the same heightfield that produced the heightmap.
"""
from __future__ import annotations

from collections import defaultdict
from dataclasses import dataclass, field
from typing import Dict, List, Optional, Sequence

import numpy as np
import shapely
from shapely.geometry import LineString, MultiLineString, MultiPoint, Point, Polygon, box, shape
from shapely.strtree import STRtree

from . import classify as C
from .dem import Heightfield
from .grid import GridSpec


@dataclass
class VectorOptions:
    simplify_tol_m: float = 1.5          # in local (game) metres
    width_scale: float = 1.0             # game width = real width * width_scale (1.0: features are not shrunk)
    road_widths: Dict[str, float] = field(default_factory=lambda: dict(C.DEFAULT_ROAD_WIDTH_M))
    water_widths: Dict[str, float] = field(default_factory=lambda: dict(C.DEFAULT_WATERWAY_WIDTH_M))
    drainage_rise_m: float = 3.0         # flag a stream that climbs more than this while flowing
    bank_offset_m: float = 12.0          # real metres each side for the cross-section check
    keep_clipped_buildings: bool = True


@dataclass
class LayerSet:
    roads: List[dict] = field(default_factory=list)       # categories road / trail / railway
    waterways: List[dict] = field(default_factory=list)
    waterbodies: List[dict] = field(default_factory=list)
    landuse: List[dict] = field(default_factory=list)
    buildings: List[dict] = field(default_factory=list)
    intersections: List[dict] = field(default_factory=list)
    crossings: List[dict] = field(default_factory=list)
    drainage: List[dict] = field(default_factory=list)
    counts: Dict[str, int] = field(default_factory=dict)
    skipped: Dict[str, int] = field(default_factory=dict)


# ----------------------------------------------------------------------------
# Douglas-Peucker that never drops required vertices
# ----------------------------------------------------------------------------
def rdp_keep(pts: np.ndarray, tol: float, must: Optional[np.ndarray] = None) -> np.ndarray:
    """Indices to keep. Endpoints and every `must` vertex always survive."""
    n = len(pts)
    keep = np.zeros(n, bool)
    keep[0] = keep[-1] = True
    if must is not None:
        keep |= must
    if n <= 2:
        return np.flatnonzero(keep)
    stack = []
    idx = np.flatnonzero(keep)
    stack.extend(zip(idx[:-1], idx[1:]))
    while stack:
        a, b = stack.pop()
        if b - a < 2:
            continue
        p = pts[a + 1:b]
        d = pts[b] - pts[a]
        L2 = float(d @ d)
        if L2 == 0.0:
            dist = np.hypot(*(p - pts[a]).T)
        else:
            t = np.clip(((p - pts[a]) @ d) / L2, 0.0, 1.0)
            dist = np.hypot(*(p - (pts[a] + t[:, None] * d)).T)
        i = int(np.argmax(dist))
        if dist[i] > tol:
            m = a + 1 + i
            keep[m] = True
            stack.append((a, m))
            stack.append((m, b))
    return np.flatnonzero(keep)


def _line_parts(g) -> List[np.ndarray]:
    out = []
    if g.is_empty:
        return out
    if g.geom_type == "LineString":
        out.append(np.asarray(g.coords))
    elif hasattr(g, "geoms"):
        for s in g.geoms:
            out.extend(_line_parts(s))
    return [p for p in out if len(p) >= 2]


def _poly_parts(g) -> List[Polygon]:
    if g.is_empty:
        return []
    if g.geom_type == "Polygon":
        return [g]
    if hasattr(g, "geoms"):
        r = []
        for s in g.geoms:
            r.extend(_poly_parts(s))
        return r
    return []


def _vkey(lon, lat):
    return (round(float(lon), 7), round(float(lat), 7))


def _length(pts: np.ndarray) -> float:
    return float(np.hypot(*np.diff(pts, axis=0).T).sum()) if len(pts) > 1 else 0.0


# ----------------------------------------------------------------------------
def build_layers(features: Sequence[dict], grid: GridSpec, hf: Heightfield, want: set, opt: VectorOptions,
                 cancel=None) -> LayerSet:
    """`want` holds requested layer names (roads, trails, railways, waterways, waterbodies, forest,
    grassland, meadow, scrubland, agriculture, developed, buildings, parking)."""
    L = LayerSet()
    xmin, zmin, xmax, zmax = grid.local_bounds()
    bounds = box(xmin, zmin, xmax, zmax)
    cat_to_layer = {"road": "roads", "trail": "trails", "railway": "railways", "waterway": "waterways"}
    skipped: Dict[str, int] = defaultdict(int)

    # ---- pass 1: classify lines, transform, vertex statistics ----------------------------
    lines = []
    stats: Dict[str, Dict[tuple, dict]] = {"ground": defaultdict(lambda: {"deg": 0, "ids": set()}),
                                           "rail": defaultdict(lambda: {"deg": 0, "ids": set()}),
                                           "water": defaultdict(lambda: {"deg": 0, "ids": set()})}
    areas = []
    for f in features:
        if cancel:
            cancel()
        g = shape(f["geometry"])
        tags = f["tags"]
        if g.geom_type in ("LineString", "MultiLineString"):
            info = C.classify_line(tags)
            if info is None:
                skipped["unclassified_lines"] += 1
                continue
            if cat_to_layer[info["category"]] not in want:
                continue
            for part in (g.geoms if g.geom_type == "MultiLineString" else [g]):
                ll = np.asarray(part.coords)
                if len(ll) < 2:
                    continue
                x, z = grid.lonlat_to_local(ll[:, 0], ll[:, 1])
                loc = np.column_stack([x, z])
                keys = [_vkey(a, b) for a, b in ll]
                grp = {"road": "ground", "trail": "ground", "railway": "rail", "waterway": "water"}[info["category"]]
                st = stats[grp]
                for i, k in enumerate(keys):
                    st[k]["deg"] += 1 if i in (0, len(keys) - 1) else 2
                    st[k]["ids"].add(f["id"])
                lines.append((f, info, loc, keys, grp))
        else:
            info = C.classify_area(tags)
            if info is None:
                skipped["unclassified_areas"] += 1
                continue
            areas.append((f, info, g))

    # ---- pass 2: line records -------------------------------------------------------------
    inter_pos: Dict[tuple, dict] = {}
    for f, info, loc, keys, grp in lines:
        if cancel:
            cancel()
        tags = f["tags"]
        st = stats[grp]
        shared = np.array([len(st[k]["ids"]) >= 2 for k in keys])
        must_xy = {(float(loc[i, 0]), float(loc[i, 1])) for i in np.flatnonzero(shared)}
        clipped = shapely.clip_by_rect(LineString(loc), xmin, zmin, xmax, zmax)
        parts = _line_parts(clipped)
        if info["category"] == "waterway":
            key = info["width_key"]
            wreal, wsrc = C.width_for(tags, key, opt.water_widths)
        else:
            wreal, wsrc = C.width_for(tags, info["width_key"], opt.road_widths)
        struct = C.structure_info(tags)
        for pi, pts in enumerate(parts):
            must = np.array([(float(p[0]), float(p[1])) in must_xy for p in pts])
            ki = rdp_keep(pts, opt.simplify_tol_m, must)
            simp = pts[ki]
            rec = {
                "id": f["id"] + (f"#{pi}" if len(parts) > 1 else ""), "osm_id": f["id"],
                "category": info["category"], "cls": info["cls"], "subtype": info["subtype"],
                "name": tags.get("name"), "ref": tags.get("ref"),
                "surface": info.get("surface"), "surface_tag": tags.get("surface"),
                "surface_source": info.get("surface_source"),
                "oneway": tags.get("oneway") in ("yes", "1", "true"), "lanes": tags.get("lanes"),
                "width_m": round(wreal, 3), "width_source": wsrc,
                "width_game_m": round(wreal * opt.width_scale, 3),
                "width_if_scaled_with_terrain_m": round(wreal * 0.5 * (grid.sx + grid.sz), 3),
                "structure": struct, "pts": pts, "simp": simp, "must": must, "keep_idx": ki,
                "length_m": _length(pts), "length_real_m": _length(pts) / (0.5 * (grid.sx + grid.sz)),
                "clipped_at_edge": bool(not np.allclose(pts[0], loc[0]) or not np.allclose(pts[-1], loc[-1])),
                "grp": grp, "source_tags": {k: v for k, v in tags.items()
                                           if k in ("highway", "railway", "waterway", "surface", "bridge", "tunnel",
                                                    "layer", "ford", "width", "lanes", "access", "tracktype",
                                                    "smoothness", "name", "ref", "oneway", "intermittent")},
            }
            y = hf.sample_elevation(pts[:, 0], pts[:, 1])
            rec["elev"] = y
            rec["simp_elev"] = hf.sample_elevation(simp[:, 0], simp[:, 1])
            if info["category"] == "waterway":
                L.waterways.append(rec)
            else:
                L.roads.append(rec)
        if grp == "ground":
            for i in np.flatnonzero(shared):
                k = keys[i]
                if st[k]["deg"] >= 3 and k not in inter_pos:
                    p = loc[i]
                    if xmin < p[0] < xmax and zmin < p[1] < zmax:
                        inter_pos[k] = {"xz": (float(p[0]), float(p[1])), "deg": st[k]["deg"],
                                        "ids": sorted(st[k]["ids"])}
    for n, (k, d) in enumerate(inter_pos.items()):
        x, z = d["xz"]
        e = float(hf.sample_elevation(x, z)[0])
        L.intersections.append({"id": f"i{n}", "x": x, "z": z, "elevation_m": e, "y": float(hf.game_y(e)),
                                "degree": d["deg"], "osm_ways": d["ids"]})

    # ---- areas ---------------------------------------------------------------------------------
    for f, info, g in areas:
        if cancel:
            cancel()
        kind, cls = info["kind"], info["cls"]
        layer = {"building": "buildings", "waterbody": "waterbodies"}.get(kind, cls)
        if layer not in want:
            continue
        g = grid.transform_geometry(g if g.is_valid else shapely.make_valid(g), True)
        if not g.is_valid:
            g = shapely.make_valid(g)
        inside = g.intersection(bounds)
        polys = _poly_parts(inside)
        if not polys:
            continue
        edge = not inside.equals(g) and abs(inside.area - g.area) > 1e-6
        for pi, p in enumerate(polys):
            rec = {"id": f["id"] + (f"#{pi}" if len(polys) > 1 else ""), "osm_id": f["id"], "kind": kind, "cls": cls,
                   "name": f["tags"].get("name"), "geom": p, "clipped_at_edge": bool(edge),
                   "area_m2": float(p.area), "source_tag": info.get("source_tag"),
                   "tags": {k: v for k, v in f["tags"].items() if k in (
                       "building", "name", "building:levels", "height", "amenity", "landuse", "natural", "water",
                       "wetland", "waterway", "surface", "access", "denomination", "religion", "addr:housenumber")}}
            if kind == "building":
                if edge and not opt.keep_clipped_buildings:
                    continue
                _building_fields(rec, p, grid, hf, f)
                L.buildings.append(rec)
            elif kind == "waterbody":
                L.waterbodies.append(rec)
            else:
                L.landuse.append(rec)

    # ---- crossings and drainage checks --------------------------------------------------------
    _crossings(L, hf, bounds)
    _drainage(L, grid, hf, opt)

    L.counts = {
        "roads": sum(r["category"] == "road" for r in L.roads),
        "trails": sum(r["category"] == "trail" for r in L.roads),
        "railways": sum(r["category"] == "railway" for r in L.roads),
        "waterways": len(L.waterways), "waterbodies": len(L.waterbodies), "buildings": len(L.buildings),
        "intersections": len(L.intersections), "crossing_candidates": len(L.crossings),
    }
    for c in ("forest", "grassland", "meadow", "scrubland", "agriculture", "developed", "parking"):
        L.counts[c] = sum(r["cls"] == c for r in L.landuse)
    L.skipped = dict(skipped)
    return L


def _building_fields(rec: dict, p: Polygon, grid: GridSpec, hf: Heightfield, f: dict):
    c = p.centroid
    e = float(hf.sample_elevation(c.x, c.y)[0])
    rect = p.minimum_rotated_rectangle
    dims, ang = (0.0, 0.0), 0.0
    if rect.geom_type == "Polygon":
        r = np.asarray(rect.exterior.coords)[:4]
        e1, e2 = r[1] - r[0], r[2] - r[1]
        l1, l2 = float(np.hypot(*e1)), float(np.hypot(*e2))
        long_v = e1 if l1 >= l2 else e2
        dims = (max(l1, l2), min(l1, l2))
        ang = float(np.degrees(np.arctan2(long_v[1], long_v[0])) % 180.0)
    s = 0.5 * (grid.sx + grid.sz)
    levels = f["tags"].get("building:levels")
    rec.update({"center": (float(c.x), float(c.y)), "elevation_m": e, "y": float(hf.game_y(e)),
                "size_local_m": dims, "size_real_m": (dims[0] / s, dims[1] / s),
                "orientation_deg": ang, "levels": levels, "height_tag": f["tags"].get("height"),
                "class_source": "tag building=" + str(f["tags"].get("building"))})


def _crossings(L: LayerSet, hf: Heightfield, bounds):
    if not L.waterways and not L.waterbodies:
        return
    ways = [r for r in L.waterways]
    wgeo = [LineString(r["pts"]) for r in ways]
    wtree = STRtree(wgeo) if wgeo else None
    bgeo = [r["geom"] for r in L.waterbodies]
    btree = STRtree(bgeo) if bgeo else None
    n = 0
    for r in L.roads:
        rg = LineString(r["pts"])
        s = r["structure"]
        if wtree is not None:
            for j in wtree.query(rg, predicate="intersects"):
                w = ways[int(j)]
                inter = rg.intersection(wgeo[int(j)])
                pts = [inter] if inter.geom_type == "Point" else list(inter.geoms) if inter.geom_type == "MultiPoint" else \
                    [inter.centroid] if not inter.is_empty else []
                for p in pts:
                    if p.geom_type != "Point":
                        continue
                    e = float(hf.sample_elevation(p.x, p.y)[0])
                    ws = w["structure"]
                    if s["bridge"]:
                        status = "road_tagged_bridge"
                    elif ws["culvert"] or ws["tunnel"] or s["tunnel"]:
                        status = "culvert_or_tunnel_tagged"
                    elif s["ford"] or ws["ford"]:
                        status = "ford_tagged"
                    else:
                        status = "unresolved_candidate"
                    L.crossings.append({"id": f"x{n}", "kind": "road_crosses_waterway", "road": r["id"],
                                        "road_category": r["category"], "waterway": w["id"],
                                        "waterway_name": w["name"], "x": float(p.x), "z": float(p.y),
                                        "elevation_m": e, "y": float(hf.game_y(e)), "status": status,
                                        "road_bridge_tagged": s["bridge"], "road_tunnel_tagged": s["tunnel"],
                                        "waterway_tunnel_or_culvert_tagged": bool(ws["culvert"] or ws["tunnel"]),
                                        "is_confirmed_bridge": bool(s["bridge"])})
                    n += 1
        if btree is not None:
            for j in btree.query(rg, predicate="intersects"):
                inter = rg.intersection(bgeo[int(j)])
                if inter.is_empty or inter.length < 1e-6:
                    continue
                m = inter.centroid
                e = float(hf.sample_elevation(m.x, m.y)[0])
                wb = L.waterbodies[int(j)]
                L.crossings.append({"id": f"x{n}", "kind": "road_through_waterbody", "road": r["id"],
                                    "road_category": r["category"], "waterbody": wb["id"], "waterbody_class": wb["cls"],
                                    "x": float(m.x), "z": float(m.y), "elevation_m": e, "y": float(hf.game_y(e)),
                                    "length_local_m": float(inter.length),
                                    "status": "road_tagged_bridge" if s["bridge"] else "unresolved_candidate",
                                    "road_bridge_tagged": s["bridge"], "road_tunnel_tagged": s["tunnel"],
                                    "is_confirmed_bridge": bool(s["bridge"])})
                n += 1


def _drainage(L: LayerSet, grid: GridSpec, hf: Heightfield, opt: VectorOptions):
    off = opt.bank_offset_m * 0.5 * (grid.sx + grid.sz)
    for w in L.waterways:
        pts, e = w["pts"], w["elev"]
        if len(pts) < 3 or w["structure"]["tunnel"] or w["structure"]["culvert"]:
            continue
        runmin = np.minimum.accumulate(e)
        rise = e - runmin
        k = int(np.argmax(rise))
        d = np.gradient(pts, axis=0)
        nrm = np.column_stack([-d[:, 1], d[:, 0]])
        ln = np.hypot(*nrm.T)
        ln[ln == 0] = 1
        nrm /= ln[:, None]
        eL = hf.sample_elevation(*(pts + nrm * off).T)
        eR = hf.sample_elevation(*(pts - nrm * off).T)
        high = e > np.maximum(eL, eR) + 1.5
        frac = float(high.mean())
        flags = []
        if rise[k] > opt.drainage_rise_m:
            flags.append("flows_uphill")
        if frac > 0.3 and len(pts) >= 6:
            flags.append("centreline_above_both_banks")
        w["drainage"] = {"max_uphill_rise_m": float(rise[k]), "rise_at": [float(pts[k, 0]), float(pts[k, 1])],
                         "fraction_above_both_banks": frac, "flags": flags,
                         "start_elevation_m": float(e[0]), "end_elevation_m": float(e[-1])}
        if flags:
            L.drainage.append({"waterway": w["id"], "name": w["name"], **w["drainage"]})
