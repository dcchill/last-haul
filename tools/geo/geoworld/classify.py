"""Turns OSM tags into Last Haul classes.

Everything here is a plain tag lookup. Widths that come from a `width` tag are marked
"tag"; every other width is an *estimate* from a configurable table and is marked
"estimated" so a game-side system never mistakes it for a measurement.
"""
from __future__ import annotations

import re
from typing import Dict, Optional, Tuple

PAVED_HIGHWAYS = {"motorway", "trunk", "primary", "secondary", "tertiary", "residential", "unclassified",
                  "living_street", "road", "motorway_link", "trunk_link", "primary_link", "secondary_link",
                  "tertiary_link"}
TRAIL_HIGHWAYS = {"path", "footway", "bridleway", "cycleway", "steps", "pedestrian", "via_ferrata"}
PAVED_SURFACES = {"asphalt", "paved", "concrete", "concrete:plates", "concrete:lanes", "paving_stones", "sett",
                  "cobblestone", "bricks", "metal", "wood", "chipseal", "bitumen"}
UNPAVED_SURFACES = {"unpaved", "gravel", "fine_gravel", "dirt", "ground", "earth", "grass", "sand", "mud",
                    "compacted", "pebblestone", "rock", "dirt/sand", "grass_paver", "woodchips", "salt", "snow", "ice"}

DEFAULT_ROAD_WIDTH_M = {
    "motorway": 12.0, "trunk": 10.0, "primary": 9.0, "secondary": 8.0, "tertiary": 7.0, "residential": 6.0,
    "unclassified": 5.5, "living_street": 5.0, "road": 5.0, "service": 3.5, "track": 3.0,
    "path": 1.2, "footway": 1.5, "bridleway": 2.0, "cycleway": 2.0, "steps": 1.5, "pedestrian": 4.0,
    "rail": 3.6, "light_rail": 3.2, "narrow_gauge": 2.5, "tram": 2.6, "preserved": 3.6,
    "river": 15.0, "stream": 2.5, "creek": 2.5, "canal": 8.0, "drain": 1.5, "ditch": 1.2,
    "_default": 3.0,
}
DEFAULT_WATERWAY_WIDTH_M = {k: DEFAULT_ROAD_WIDTH_M[k] for k in ("river", "stream", "creek", "canal", "drain", "ditch")}
WATERWAY_LINES = {"river", "stream", "creek", "canal", "drain", "ditch", "tidal_channel", "fairway"}
RAIL_LINES = {"rail", "light_rail", "narrow_gauge", "tram", "preserved", "funicular", "monorail"}

LANDUSE_CLASSES: Dict[Tuple[str, str], str] = {}
for _k, _v, _c in [
    ("landuse", "forest", "forest"), ("natural", "wood", "forest"),
    ("landuse", "meadow", "meadow"),
    ("landuse", "grass", "grassland"), ("landuse", "village_green", "grassland"),
    ("landuse", "recreation_ground", "grassland"), ("natural", "grassland", "grassland"),
    ("natural", "scrub", "scrubland"), ("natural", "heath", "scrubland"),
    ("landuse", "farmland", "agriculture"), ("landuse", "farmyard", "agriculture"),
    ("landuse", "orchard", "agriculture"), ("landuse", "vineyard", "agriculture"),
    ("landuse", "plant_nursery", "agriculture"), ("landuse", "greenhouse_horticulture", "agriculture"),
    ("landuse", "animal_keeping", "agriculture"), ("landuse", "paddock", "agriculture"),
    ("landuse", "residential", "developed"), ("landuse", "commercial", "developed"),
    ("landuse", "industrial", "developed"), ("landuse", "retail", "developed"),
    ("landuse", "construction", "developed"), ("landuse", "railway", "developed"),
    ("landuse", "military", "developed"), ("landuse", "garages", "developed"),
    ("landuse", "education", "developed"), ("landuse", "institutional", "developed"),
    ("landuse", "religious", "developed"), ("landuse", "brownfield", "developed"),
    ("landuse", "landfill", "developed"), ("landuse", "quarry", "developed"), ("landuse", "cemetery", "developed"),
    ("amenity", "parking", "parking"),
]:
    LANDUSE_CLASSES[(_k, _v)] = _c
WATER_LANDUSE = {"reservoir", "basin"}


def parse_width_m(s: Optional[str]) -> Optional[float]:
    """OSM width values: '5', '5 m', '16 ft', "16'". Returns metres or None."""
    if not s:
        return None
    m = re.match(r"^\s*([0-9]+(?:[.,][0-9]+)?)\s*(m|ft|'|feet)?\s*$", str(s))
    if not m:
        return None
    v = float(m.group(1).replace(",", "."))
    if m.group(2) in ("ft", "'", "feet"):
        v *= 0.3048
    return v if v > 0 else None


def width_for(tags: dict, cls_key: str, table: Dict[str, float]) -> Tuple[float, str]:
    w = parse_width_m(tags.get("width")) or parse_width_m(tags.get("est_width"))
    if w:
        return w, "tag"
    lanes = tags.get("lanes")
    if lanes and str(lanes).isdigit() and tags.get("highway"):
        return int(lanes) * 3.2, "estimated_from_lanes"
    return table.get(cls_key, table.get("_default", 3.0)), "estimated"


def surface_info(tags: dict, highway: str) -> Tuple[str, str]:
    """(surface class, how known). Classes: paved / unpaved / unknown."""
    s = (tags.get("surface") or "").lower()
    if s in PAVED_SURFACES:
        return "paved", "tag"
    if s in UNPAVED_SURFACES:
        return "unpaved", "tag"
    if highway in PAVED_HIGHWAYS:
        return "paved", "inferred_from_highway_class"
    if highway in ("track", "path", "bridleway"):
        return "unpaved", "inferred_from_highway_class"
    return "unknown", "unknown"


def classify_line(tags: dict) -> Optional[dict]:
    """Road/trail/railway/waterway line -> {category, cls, ...}; None if it is not one."""
    hw = tags.get("highway")
    if hw:
        if tags.get("area") == "yes" or hw in ("proposed", "construction", "platform", "corridor", "elevator"):
            return None
        surf, how = surface_info(tags, hw)
        if hw in TRAIL_HIGHWAYS:
            cat, cls = "trail", "trail"
        elif hw == "track":
            cat, cls = "road", "track"
        elif hw == "service":
            cat, cls = "road", "service_road"
        elif hw in PAVED_HIGHWAYS or hw == "road":
            cat, cls = "road", ("unpaved_road" if surf == "unpaved" else "paved_road")
        else:
            cat, cls = "road", "other_road"
        return {"category": cat, "cls": cls, "subtype": hw, "surface": surf, "surface_source": how,
                "width_key": hw.replace("_link", "") if hw.endswith("_link") else hw}
    rw = tags.get("railway")
    if rw in RAIL_LINES:
        return {"category": "railway", "cls": "railway", "subtype": rw, "surface": "rail",
                "surface_source": "inferred_from_railway", "width_key": rw}
    ww = tags.get("waterway")
    if ww in WATERWAY_LINES:
        return {"category": "waterway", "cls": ww, "subtype": ww, "width_key": ww}
    return None


def structure_info(tags: dict) -> dict:
    """Bridge / tunnel / culvert / ford as *tagged*; never inferred from geometry."""
    br = tags.get("bridge")
    tn = tags.get("tunnel")
    return {
        "bridge": bool(br and br != "no"), "bridge_type": br if br and br != "no" else None,
        "tunnel": bool(tn and tn != "no"), "tunnel_type": tn if tn and tn != "no" else None,
        "culvert": tn == "culvert", "ford": tags.get("ford") not in (None, "no"),
        "layer": int(tags["layer"]) if str(tags.get("layer", "")).lstrip("-").isdigit() else 0,
    }


def classify_area(tags: dict) -> Optional[dict]:
    """Polygon -> {kind: building|waterbody|landuse, cls}. None if it is none of those."""
    if tags.get("building") and tags.get("building") != "no":
        b = tags["building"]
        return {"kind": "building", "cls": "unclassified" if b == "yes" else b}
    nat, wat = tags.get("natural"), tags.get("water")
    if nat == "water" or wat or tags.get("landuse") in WATER_LANDUSE or tags.get("waterway") == "riverbank":
        cls = wat or ("reservoir" if tags.get("landuse") in WATER_LANDUSE else
                      "river" if tags.get("waterway") == "riverbank" else "water")
        return {"kind": "waterbody", "cls": cls}
    if nat == "wetland" or tags.get("wetland"):
        return {"kind": "waterbody", "cls": "wetland", "subtype": tags.get("wetland")}
    for k in ("landuse", "natural", "amenity"):
        c = LANDUSE_CLASSES.get((k, tags.get(k, "")))
        if c:
            return {"kind": "landuse", "cls": c, "source_tag": f"{k}={tags[k]}"}
    return None
