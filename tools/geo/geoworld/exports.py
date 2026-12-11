"""GeoJSON (lon/lat) and local-geometry JSON (game x/y/z) writers."""
from __future__ import annotations

import json
from pathlib import Path
from typing import Dict, List

import numpy as np
import shapely
from shapely.geometry import mapping

from .dem import Heightfield
from .grid import GridSpec
from .vectors import LayerSet

SCHEMA = "lasthaul-geo/1"


def coordinate_doc(grid: GridSpec, hf: Heightfield) -> dict:
    return {
        "units": "metres",
        "x": "east", "y": "up (game height)", "z": "south (image rows grow with +z)",
        "origin": {"mode": grid.origin, "meaning": "(0,0) at the north-west corner of the playable area"
                   if grid.origin == "nw" else "(0,0) at the centre of the playable area"},
        "godot": "Place a node at Vector3(x, y, z). Godot's own -Z is north in Last Haul, so a map whose north "
                 "must face -Z needs the data mirrored on z (z' = -z) on the game side; nothing is mirrored here.",
        "y_formula": "y = (elevation_m - y_offset_elevation_m) * vertical_scale",
        "y_offset_elevation_m": hf.y_offset, "vertical_scale": hf.vscale,
        "pixel_convention": "pixel (col,row) covers local [col*mpp_x,(col+1)*mpp_x) x [row*mpp_z,(row+1)*mpp_z); "
                            "heights/masks are sampled at pixel centres",
        "local_bounds": list(grid.local_bounds()),
    }


def _r(a, n=3):
    return np.round(np.asarray(a, dtype=float), n).tolist()


def _pts3(hf: Heightfield, pts, elev):
    y = hf.game_y(elev)
    return _r(np.column_stack([pts[:, 0], y, pts[:, 1]]))


def _to_lonlat_geom(grid: GridSpec, g):
    def f(a):
        lon, lat = grid.local_to_lonlat(a[:, 0], a[:, 1])
        return np.column_stack([lon, lat])
    return shapely.transform(g, f)


def _write(path: Path, doc):
    path.write_text(json.dumps(doc, indent=1), encoding="utf-8")


def _geojson(path: Path, grid: GridSpec, feats: List[dict], name: str, empty_note: str):
    doc = {"type": "FeatureCollection", "name": name,
           "properties": {"crs": "WGS84 lon/lat (EPSG:4326)", "feature_count": len(feats),
                          "attribution": "© OpenStreetMap contributors (ODbL)",
                          **({"note": empty_note} if not feats else {})},
           "features": feats}
    _write(path, doc)


def export_vectors(out: Path, grid: GridSpec, layers: LayerSet, hf: Heightfield, want: set) -> Dict[str, str]:
    """Writes vectors/*.geojson and geometry/*.json for requested layers. Returns {file: description}."""
    from shapely.geometry import LineString
    vec, geo = out / "vectors", out / "geometry"
    vec.mkdir(parents=True, exist_ok=True)
    geo.mkdir(parents=True, exist_ok=True)
    written: Dict[str, str] = {}
    cs = coordinate_doc(grid, hf)
    none = "No matching features exist in the source data for this area (nothing was invented)."

    def line_props(r):
        return {k: r[k] for k in ("id", "osm_id", "category", "cls", "subtype", "name", "ref", "surface",
                                  "surface_source", "width_m", "width_source", "oneway", "lanes")} | {
            "bridge": r["structure"]["bridge"], "tunnel": r["structure"]["tunnel"], "layer": r["structure"]["layer"]}

    def line_feats(recs):
        return [{"type": "Feature", "properties": line_props(r),
                 "geometry": mapping(_to_lonlat_geom(grid, LineString(r["pts"])))} for r in recs]

    groups = {"roads": [r for r in layers.roads if r["category"] == "road"],
              "trails": [r for r in layers.roads if r["category"] == "trail"],
              "railways": [r for r in layers.roads if r["category"] == "railway"]}
    for key, recs in groups.items():
        if key in want:
            _geojson(vec / f"{key}.geojson", grid, line_feats(recs), key, none)
            written[f"vectors/{key}.geojson"] = f"{len(recs)} features"
    if "waterways" in want:
        _geojson(vec / "waterways.geojson", grid, line_feats(layers.waterways), "waterways", none)
        written["vectors/waterways.geojson"] = f"{len(layers.waterways)} features"

    def poly_feats(recs, extra):
        out_ = []
        for r in recs:
            p = {"id": r["id"], "osm_id": r["osm_id"], "cls": r["cls"], "name": r["name"],
                 "clipped_at_edge": r["clipped_at_edge"]}
            p.update(extra(r))
            out_.append({"type": "Feature", "properties": p, "geometry": mapping(_to_lonlat_geom(grid, r["geom"]))})
        return out_

    if "waterbodies" in want:
        _geojson(vec / "waterbodies.geojson", grid, poly_feats(layers.waterbodies, lambda r: {}), "waterbodies", none)
        written["vectors/waterbodies.geojson"] = f"{len(layers.waterbodies)} features"
    if "buildings" in want:
        _geojson(vec / "buildings.geojson", grid, poly_feats(layers.buildings, lambda r: {
            "size_real_m": _r(r["size_real_m"], 2), "orientation_deg": round(r["orientation_deg"], 1),
            "elevation_m": round(r["elevation_m"], 2)}), "buildings", none)
        written["vectors/buildings.geojson"] = f"{len(layers.buildings)} features"
    lu_want = {"forest", "grassland", "meadow", "scrubland", "agriculture", "developed", "parking"} & want
    if lu_want:
        _geojson(vec / "landuse.geojson", grid, poly_feats(layers.landuse, lambda r: {"source_tag": r["source_tag"]}),
                 "landuse", none)
        written["vectors/landuse.geojson"] = f"{len(layers.landuse)} features"

    # ---- local-space geometry -------------------------------------------------------------
    if {"roads", "trails", "railways"} & want:
        def rec(r):
            return {"id": r["id"], "osm_id": r["osm_id"], "category": r["category"], "class": r["cls"],
                    "osm_highway_or_railway": r["subtype"], "name": r["name"], "ref": r["ref"],
                    "surface": {"class": r["surface"], "source": r["surface_source"], "tag": r["surface_tag"]},
                    "width": {"real_m": r["width_m"], "source": r["width_source"], "game_m": r["width_game_m"],
                              "if_scaled_with_terrain_m": r["width_if_scaled_with_terrain_m"],
                              "note": "source 'tag' is measured data in OSM; anything else is a configurable estimate"},
                    "oneway": r["oneway"], "lanes": r["lanes"], "structure": r["structure"],
                    "length_local_m": round(r["length_m"], 2), "length_real_m": round(r["length_real_m"], 2),
                    "clipped_at_edge": r["clipped_at_edge"],
                    "points_original": _pts3(hf, r["pts"], r["elev"]),
                    "elevation_m_original": _r(r["elev"], 2),
                    "points_simplified": _pts3(hf, r["simp"], r["simp_elev"]),
                    "elevation_m_simplified": _r(r["simp_elev"], 2),
                    "kept_vertex_indices_in_original": [int(i) for i in r["keep_idx"]],
                    "shared_vertex_indices_in_original": [int(i) for i in np.flatnonzero(r["must"])]}
        doc = {"schema": SCHEMA, "coordinate_system": cs,
               "simplification": "Douglas-Peucker in local metres; endpoints and every vertex shared with another way "
                                 "(junctions, connectivity) are always kept.",
               "roads": [rec(r) for r in layers.roads if r["category"] != "waterway"],
               "intersections": [{k: (round(v, 3) if isinstance(v, float) else v) for k, v in i.items()}
                                 for i in layers.intersections],
               "road_waterway_crossing_candidates": layers.crossings,
               "crossing_note": "Candidates only. A bridge is confirmed solely where OSM tags the road as bridge."}
        _write(geo / "roads.json", doc)
        written["geometry/roads.json"] = f"{len(doc['roads'])} segments"

    if {"waterways", "waterbodies"} & want:
        def wrec(r):
            return {"id": r["id"], "osm_id": r["osm_id"], "class": r["cls"], "name": r["name"],
                    "width": {"real_m": r["width_m"], "source": r["width_source"], "game_m": r["width_game_m"]},
                    "structure": r["structure"], "flow_direction": "along the point order (OSM digitising direction; "
                    "verify with 'drainage' before relying on it)",
                    "points_original": _pts3(hf, r["pts"], r["elev"]), "elevation_m_original": _r(r["elev"], 2),
                    "points_simplified": _pts3(hf, r["simp"], r["simp_elev"]),
                    "length_local_m": round(r["length_m"], 2), "clipped_at_edge": r["clipped_at_edge"],
                    "drainage": r.get("drainage")}

        def brec(r):
            ext = np.asarray(r["geom"].exterior.coords)
            e = hf.sample_elevation(ext[:, 0], ext[:, 1])
            return {"id": r["id"], "osm_id": r["osm_id"], "class": r["cls"], "name": r["name"],
                    "exterior": _pts3(hf, ext, e), "holes": [_r(np.asarray(h.coords)) for h in r["geom"].interiors],
                    "area_local_m2": round(r["area_m2"], 1), "surface_elevation_m": round(float(np.median(e)), 2),
                    "clipped_at_edge": r["clipped_at_edge"]}
        doc = {"schema": SCHEMA, "coordinate_system": cs,
               "waterways": [wrec(r) for r in layers.waterways], "waterbodies": [brec(r) for r in layers.waterbodies],
               "road_waterway_crossing_candidates": layers.crossings,
               "drainage_warnings": layers.drainage,
               "terrain_note": "The terrain is NOT carved along waterways; waterway heights are samples of the DEM."}
        _write(geo / "waterways.json", doc)
        written["geometry/waterways.json"] = f"{len(layers.waterways)} waterways, {len(layers.waterbodies)} bodies"

    if "buildings" in want:
        def bld(r):
            ext = np.asarray(r["geom"].exterior.coords)
            return {"id": r["id"], "osm_id": r["osm_id"], "source_id": r["osm_id"], "class": r["cls"],
                    "class_source": r["class_source"], "name": r["name"],
                    "center": _r([r["center"][0], r["y"], r["center"][1]]), "elevation_m": round(r["elevation_m"], 2),
                    "size_local_m": _r(r["size_local_m"], 2), "size_real_m": _r(r["size_real_m"], 2),
                    "orientation_deg": round(r["orientation_deg"], 2),
                    "orientation_note": "angle of the long side from +x (east) towards +z (south), 0..180",
                    "area_local_m2": round(r["area_m2"], 2), "levels": r["levels"], "height_tag": r["height_tag"],
                    "footprint": _r(ext), "holes": [_r(np.asarray(h.coords)) for h in r["geom"].interiors],
                    "clipped_at_edge": r["clipped_at_edge"]}
        doc = {"schema": SCHEMA, "coordinate_system": cs, "buildings": [bld(r) for r in layers.buildings],
               "scale_note": "Footprints are scaled with the terrain. size_real_m is the true size for game-side "
                             "generators that should not shrink with map compression."}
        _write(geo / "buildings.json", doc)
        written["geometry/buildings.json"] = f"{len(doc['buildings'])} buildings"
    return written
