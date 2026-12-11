"""OpenStreetMap acquisition: cache -> Geofabrik regional extract -> OSM API -> Overpass -> manual file.

All providers produce the same thing: a list of features
    {"id": "way/123", "tags": {...}, "geometry": <GeoJSON geometry in lon/lat>}
restricted to the layers that were asked for. Nothing is invented: if a provider has no
roads for the area, the result simply has none, and the report says so.
"""
from __future__ import annotations

import datetime as dt
import hashlib
import json
import time
import xml.etree.ElementTree as ET
from dataclasses import dataclass, field
from pathlib import Path
from typing import Callable, Dict, Iterable, List, Optional, Sequence, Tuple

import shapely
from shapely.geometry import LineString, MultiPolygon, Polygon, box, mapping, shape
from shapely.ops import linemerge, polygonize, unary_union

from . import net

ODBL = {"license": "Open Database License (ODbL) 1.0", "license_url": "https://opendatacommons.org/licenses/odbl/1-0/",
        "attribution": "© OpenStreetMap contributors", "attribution_url": "https://www.openstreetmap.org/copyright"}

GEOFABRIK_INDEX = "https://download.geofabrik.de/index-v1.json"
OSM_API = "https://api.openstreetmap.org/api/0.6/map"
OVERPASS_SERVERS = ["https://overpass-api.de/api/interpreter", "https://overpass.kumi.systems/api/interpreter"]


class AcquireError(Exception):
    pass


# ----------------------------------------------------------------------------
# Which tags matter for which requested layer
# ----------------------------------------------------------------------------
LAYER_KEYS = {
    "roads": ["highway"], "trails": ["highway"], "railways": ["railway"],
    "waterways": ["waterway"], "waterbodies": ["natural", "water", "landuse", "waterway", "wetland"],
    "forest": ["landuse", "natural"], "grassland": ["landuse", "natural"],
    "meadow": ["landuse", "meadow"], "scrubland": ["natural"],
    "agriculture": ["landuse"], "developed": ["landuse"], "buildings": ["building"],
    "parking": ["amenity"],
}
# Keys that can make an element an area (polygon) rather than a line
AREA_KEYS = {"building", "landuse", "natural", "water", "wetland", "leisure", "amenity", "meadow"}
LINE_KEYS = {"highway", "railway", "waterway"}


def keys_for(layers: Iterable[str]) -> List[str]:
    ks = set()
    for l in layers:
        ks.update(LAYER_KEYS.get(l, []))
    # bridges/tunnels and crossings need the way tags only; no extra keys required
    return sorted(ks)


def is_relevant(tags: dict, keys: Sequence[str]) -> bool:
    return any(k in tags for k in keys)


def polygon_like(tags: dict) -> bool:
    """A closed way with these tags is an area, not a ring-shaped road/stream."""
    if tags.get("area") == "yes":
        return True
    if tags.get("area") == "no":
        return False
    if any(k in tags for k in ("building", "landuse", "water", "wetland")):
        return True
    nat = tags.get("natural")
    if nat and nat not in ("tree_row", "cliff", "ridge", "valley", "arete", "coastline", "gorge", "strait"):
        return True
    if tags.get("amenity") == "parking" or tags.get("leisure") in ("park", "garden", "pitch", "golf_course", "nature_reserve"):
        return True
    if tags.get("waterway") == "riverbank":
        return True
    return False


# ----------------------------------------------------------------------------
# Multipolygon assembly from member geometries
# ----------------------------------------------------------------------------
def assemble_polygons(outers: List[List[Tuple[float, float]]], inners: List[List[Tuple[float, float]]]):
    def rings(lines):
        ls = [LineString(c) for c in lines if len(c) >= 2]
        if not ls:
            return []
        merged = linemerge(ls) if len(ls) > 1 else ls[0]
        return list(polygonize(merged))
    outs = rings(outers)
    if not outs:
        return None
    ins = rings(inners)
    result = []
    for o in outs:
        holes = [i for i in ins if o.contains(i.representative_point())]
        g = o.difference(unary_union(holes)) if holes else o
        result.append(g)
    g = unary_union(result)
    if not g.is_valid:
        g = shapely.make_valid(g)
    return g if not g.is_empty else None


def _feature(fid: str, tags: dict, geom) -> dict:
    return {"id": fid, "tags": dict(tags), "geometry": mapping(geom)}


# ----------------------------------------------------------------------------
# Parsers: OSM XML (API) and Overpass JSON (out geom)
# ----------------------------------------------------------------------------
def parse_osm_xml(data: bytes, keys: Sequence[str]) -> List[dict]:
    root = ET.fromstring(data)
    nodes: Dict[str, Tuple[float, float]] = {}
    for n in root.iter("node"):
        nodes[n.get("id")] = (float(n.get("lon")), float(n.get("lat")))
    ways: Dict[str, Tuple[List[Tuple[float, float]], dict]] = {}
    for w in root.iter("way"):
        coords = [nodes[r.get("ref")] for r in w.findall("nd") if r.get("ref") in nodes]
        tags = {t.get("k"): t.get("v") for t in w.findall("tag")}
        ways[w.get("id")] = (coords, tags)
    out: List[dict] = []
    for wid, (coords, tags) in ways.items():
        f = _way_feature(f"way/{wid}", coords, tags, keys)
        if f:
            out.append(f)
    for r in root.iter("relation"):
        tags = {t.get("k"): t.get("v") for t in r.findall("tag")}
        if tags.get("type") not in ("multipolygon", "boundary") or not is_relevant(tags, keys):
            continue
        outers, inners = [], []
        for m in r.findall("member"):
            if m.get("type") == "way" and m.get("ref") in ways:
                (inners if m.get("role") == "inner" else outers).append(ways[m.get("ref")][0])
        g = assemble_polygons(outers, inners)
        if g is not None:
            out.append(_feature(f"relation/{r.get('id')}", tags, g))
    return out


def _way_feature(fid: str, coords, tags: dict, keys: Sequence[str]) -> Optional[dict]:
    if len(coords) < 2 or not is_relevant(tags, keys):
        return None
    closed = len(coords) >= 4 and coords[0] == coords[-1]
    if closed and polygon_like(tags):
        g = Polygon(coords)
        if not g.is_valid:
            g = shapely.make_valid(g)
        return _feature(fid, tags, g) if not g.is_empty else None
    if any(k in tags for k in LINE_KEYS):
        return _feature(fid, tags, LineString(coords))
    return None


def parse_overpass_json(doc: dict, keys: Sequence[str]) -> List[dict]:
    out = []
    for el in doc.get("elements", []):
        tags = el.get("tags", {})
        if el["type"] == "way" and "geometry" in el:
            coords = [(p["lon"], p["lat"]) for p in el["geometry"]]
            f = _way_feature(f"way/{el['id']}", coords, tags, keys)
            if f:
                out.append(f)
        elif el["type"] == "relation" and is_relevant(tags, keys):
            outers, inners = [], []
            for m in el.get("members", []):
                if m.get("type") == "way" and "geometry" in m:
                    c = [(p["lon"], p["lat"]) for p in m["geometry"]]
                    (inners if m.get("role") == "inner" else outers).append(c)
            g = assemble_polygons(outers, inners)
            if g is not None:
                out.append(_feature(f"relation/{el['id']}", tags, g))
    return out


# ----------------------------------------------------------------------------
# PBF extraction (pyosmium)
# ----------------------------------------------------------------------------
def extract_pbf(path: Path, bbox, keys: Sequence[str], progress=None, cancel=None) -> List[dict]:
    import osmium
    region = box(*bbox)
    prep = shapely.prepared.prep(region)
    wkb = osmium.geom.WKBFactory()
    fp = (osmium.FileProcessor(str(path))
          .with_locations().with_areas()
          .with_filter(osmium.filter.KeyFilter(*keys)))
    out, n = [], 0
    for o in fp:
        if not (o.is_way() or o.is_area()):
            continue
        n += 1
        if cancel and n % 20000 == 0:
            cancel()
        if progress and n % 200000 == 0:
            progress(n)
        try:
            if o.is_area():
                tags = {t.k: t.v for t in o.tags}
                if not polygon_like(tags) or not is_relevant(tags, keys):
                    continue
                g = shapely.from_wkb(wkb.create_multipolygon(o))
                fid = ("way/" if o.from_way() else "relation/") + str(o.orig_id())
            else:
                tags = {t.k: t.v for t in o.tags}
                if not any(k in tags for k in LINE_KEYS) or not is_relevant(tags, keys):
                    continue
                if o.is_closed() and polygon_like(tags):
                    continue                          # delivered as an area instead
                g = shapely.from_wkb(wkb.create_linestring(o))
                fid = f"way/{o.id}"
        except Exception:                             # invalid geometry in the source data
            continue
        if prep.intersects(g):
            out.append(_feature(fid, tags, g))
    return out


def pbf_timestamp(path: Path) -> Optional[str]:
    try:
        import osmium
        with osmium.io.Reader(str(path), osmium.osm.OSMOBJECT) as r:
            h = r.header()
            return h.get("osmosis_replication_timestamp") or None
    except Exception:
        return None


# ----------------------------------------------------------------------------
# Providers
# ----------------------------------------------------------------------------
@dataclass
class AcquireSettings:
    cache_dir: Path
    provider_order: Sequence[str] = ("geofabrik", "osm_api", "overpass")
    allow_overpass: bool = False
    timeout: float = 30.0
    retries: int = 4
    manual_file: Optional[Path] = None
    offline: bool = False


@dataclass
class Acquisition:
    features: List[dict]
    sources: List[dict]
    notes: List[str] = field(default_factory=list)
    provider: str = ""


def _now() -> str:
    return dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds")


def _bbox_key(b) -> str:
    return hashlib.sha1(json.dumps([round(v, 5) for v in b]).encode()).hexdigest()[:12]


def _pad(b, f=0.003):
    return (b[0] - f, b[1] - f, b[2] + f, b[3] + f)


def _contains(outer, inner) -> bool:
    return outer[0] <= inner[0] and outer[1] <= inner[1] and outer[2] >= inner[2] and outer[3] >= inner[3]


class Acquirer:
    def __init__(self, s: AcquireSettings, log: Callable[[str], None], progress: Callable[[float, str], None],
                 cancel: Callable[[], None]):
        self.s, self.log, self.progress, self.cancel = s, log, progress, cancel
        (s.cache_dir / "extracts").mkdir(parents=True, exist_ok=True)
        (s.cache_dir / "regions").mkdir(parents=True, exist_ok=True)

    # ---- entry ---------------------------------------------------------------
    def acquire(self, bbox, layers: Sequence[str]) -> Acquisition:
        keys = keys_for(layers)
        want = _pad(bbox)
        if not keys:
            return Acquisition([], [], ["No OSM-based layers were requested."], "none")
        if self.s.manual_file:
            return self._manual(self.s.manual_file, want, keys)
        hit = self._cache_lookup(want, keys)
        if hit:
            return hit
        errors: List[str] = []
        for name in self.s.provider_order:
            if name == "overpass" and not self.s.allow_overpass:
                errors.append("overpass: skipped (optional fallback is switched off)")
                continue
            if self.s.offline and name != "geofabrik":
                errors.append(f"{name}: skipped (offline mode)")
                continue
            self.cancel()
            try:
                self.log(f"Trying data provider: {name}")
                acq = getattr(self, "_" + name)(want, keys)
                self._cache_store(want, keys, acq)
                acq.notes.extend(f"{e}" for e in errors)
                return acq
            except net.Cancelled:
                raise
            except (AcquireError, net.DownloadError) as e:
                errors.append(f"{name}: {e}")
                self.log(f"Provider {name} failed: {e}")
        raise AcquireError("No geographic data provider worked.\n  " + "\n  ".join(errors) +
                           "\nYou can import an OSM file manually (.osm.pbf, .osm or Overpass .json).")

    # ---- cache ---------------------------------------------------------------
    def _cache_lookup(self, want, keys) -> Optional[Acquisition]:
        for f in sorted((self.s.cache_dir / "extracts").glob("*.json")):
            try:
                d = json.loads(f.read_text(encoding="utf-8"))
            except Exception:
                continue
            if _contains(d["bbox"], want) and set(keys) <= set(d["keys"]):
                self.log(f"Using cached geographic data ({f.name}, acquired {d['sources'][0].get('acquired_utc', '?')}).")
                region = box(*want)
                feats = [x for x in d["features"] if shape(x["geometry"]).intersects(region)]
                for s in d["sources"]:
                    s = dict(s, used_from_cache=True)
                return Acquisition(feats, d["sources"], [f"Loaded from cache {f.name}"], "cache:" + d["provider"])
        return None

    def _cache_store(self, want, keys, acq: Acquisition):
        key = f"{acq.provider}_{_bbox_key(want)}_{hashlib.sha1(','.join(keys).encode()).hexdigest()[:6]}"
        doc = {"bbox": list(want), "keys": list(keys), "provider": acq.provider, "created_utc": _now(),
               "sources": acq.sources, "features": acq.features}
        (self.s.cache_dir / "extracts" / f"{key}.json").write_text(json.dumps(doc), encoding="utf-8")

    # ---- Geofabrik -------------------------------------------------------------
    def _regions_on_disk(self):
        for rj in (self.s.cache_dir / "regions").glob("*/region.json"):
            try:
                yield rj.parent, json.loads(rj.read_text(encoding="utf-8"))
            except Exception:
                continue

    def _geofabrik(self, want, keys) -> Acquisition:
        region = box(*want)
        chosen = None
        for d, meta in self._regions_on_disk():              # offline-capable: already downloaded regions
            pbf = d / meta["file"]
            if pbf.exists() and _covers(shape(meta["geometry"]), region):
                chosen = (d, meta)
                break
        if chosen is None:
            if self.s.offline:
                raise AcquireError("offline mode and no downloaded regional extract covers this area")
            self.progress(0.0, "Looking up the regional OpenStreetMap extract")
            idx_path = self.s.cache_dir / "geofabrik_index.json"
            if not idx_path.exists() or time.time() - idx_path.stat().st_mtime > 30 * 86400:
                try:
                    data = net.fetch_bytes(GEOFABRIK_INDEX, self.s.timeout * 4, 3, cancel=self.cancel)
                    idx_path.write_bytes(data)
                except net.DownloadError:
                    if not idx_path.exists():
                        raise
            idx = json.loads(idx_path.read_text(encoding="utf-8"))
            best = None
            for f in idx["features"]:
                p = f["properties"]
                if "pbf" not in p.get("urls", {}):
                    continue
                g = shape(f["geometry"])
                if _covers(g, region) and (best is None or g.area < best[0]):
                    best = (g.area, p, f["geometry"])
            if best is None:
                raise AcquireError("no Geofabrik regional extract covers this area")
            _, p, geom = best
            d = self.s.cache_dir / "regions" / p["id"].replace("/", "_")
            fname = p["urls"]["pbf"].rsplit("/", 1)[-1]
            pbf = d / fname
            url = p["urls"]["pbf"]
            lm = None
            try:
                with net.open_url(url, self.s.timeout, {"Range": "bytes=0-0"}) as r:
                    lm = r.headers.get("Last-Modified")
            except Exception:
                pass
            self.log(f"Downloading regional extract '{p['name']}' once; it is cached for later runs.")
            net.download(url, pbf, timeout=self.s.timeout, retries=self.s.retries,
                         progress=lambda a, b: self.progress(a / b if b else 0.0,
                                                             f"Downloading {fname}: {a >> 20} of {b >> 20} MB"),
                         cancel=self.cancel, md5_url=url + ".md5")
            meta = {"id": p["id"], "name": p["name"], "file": fname, "url": url, "geometry": geom,
                    "downloaded_utc": _now(), "last_modified": lm}
            (d / "region.json").write_text(json.dumps(meta), encoding="utf-8")
            chosen = (d, meta)
        d, meta = chosen
        pbf = d / meta["file"]
        self.progress(0.0, f"Reading roads, water and land use for the area from {meta['name']}")
        feats = extract_pbf(pbf, want, keys, progress=lambda n: self.progress(0.0, f"Scanned {n:,} map objects"),
                            cancel=self.cancel)
        src = dict(ODBL, name=f"OpenStreetMap via Geofabrik regional extract: {meta['name']}",
                   provider="geofabrik", url=meta["url"], acquired_utc=meta.get("downloaded_utc"),
                   extracted_utc=_now(), data_timestamp=pbf_timestamp(pbf) or meta.get("last_modified"),
                   local_file=str(pbf), bbox_lonlat=list(want))
        cov = _coverage(shape(meta["geometry"]), region)
        notes = []
        if cov < 0.999:
            notes.append(f"{(1 - cov) * 100:.1f}% of the selected area lies outside the '{meta['name']}' extract "
                         "(across a region border): features there may be missing.")
        return Acquisition(feats, [src], notes, "geofabrik")

    # ---- OSM API ---------------------------------------------------------------
    def _osm_api(self, want, keys) -> Acquisition:
        feats: Dict[str, dict] = {}
        pending = [want]
        n = 0
        while pending:
            self.cancel()
            b = pending.pop()
            area = (b[2] - b[0]) * (b[3] - b[1])
            if area > 0.2:
                pending += _quads(b)
                continue
            url = f"{OSM_API}?bbox={b[0]:.6f},{b[1]:.6f},{b[2]:.6f},{b[3]:.6f}"
            try:
                data = net.fetch_bytes(url, self.s.timeout * 4, self.s.retries, cancel=self.cancel)
            except net.DownloadError as e:
                if "400" in str(e) or "509" in str(e):          # too many nodes: split
                    if area < 1e-6:
                        raise AcquireError(str(e))
                    pending += _quads(b)
                    continue
                raise AcquireError(str(e))
            for f in parse_osm_xml(data, keys):
                feats[f["id"]] = f
            n += 1
            self.progress(0.0, f"OSM API: {n} tile(s) read")
        src = dict(ODBL, name="OpenStreetMap API 0.6 (live map data)", provider="osm_api", url=OSM_API,
                   acquired_utc=_now(), bbox_lonlat=list(want))
        return Acquisition(list(feats.values()), [src], [], "osm_api")

    # ---- Overpass --------------------------------------------------------------
    def _overpass(self, want, keys) -> Acquisition:
        bb = f"{want[1]:.6f},{want[0]:.6f},{want[3]:.6f},{want[2]:.6f}"
        parts = []
        for k in keys:
            parts.append(f'way["{k}"]({bb});')
            parts.append(f'relation["type"="multipolygon"]["{k}"]({bb});')
        q = f"[out:json][timeout:180];({''.join(parts)});out geom;"
        last = None
        for server in OVERPASS_SERVERS:
            try:
                data = net.fetch_bytes(server, max(self.s.timeout, 200), 2, data=("data=" + _quote(q)).encode(),
                                       headers={"Content-Type": "application/x-www-form-urlencoded"},
                                       cancel=self.cancel)
                feats = parse_overpass_json(json.loads(data.decode("utf-8")), keys)
                src = dict(ODBL, name="OpenStreetMap via Overpass API", provider="overpass", url=server,
                           acquired_utc=_now(), bbox_lonlat=list(want))
                return Acquisition(feats, [src], [], "overpass")
            except net.DownloadError as e:
                last = e
        raise AcquireError(str(last))

    # ---- manual import ---------------------------------------------------------
    def _manual(self, path: Path, want, keys) -> Acquisition:
        path = Path(path)
        if not path.exists():
            raise AcquireError(f"The imported OSM file does not exist: {path}")
        name = path.name.lower()
        if name.endswith(".pbf"):
            feats = extract_pbf(path, want, keys, cancel=self.cancel)
        elif name.endswith(".osm") or name.endswith(".xml"):
            feats = parse_osm_xml(path.read_bytes(), keys)
        elif name.endswith(".json"):
            feats = parse_overpass_json(json.loads(path.read_text(encoding="utf-8")), keys)
        else:
            raise AcquireError("Manual import supports .osm.pbf, .osm (XML) and Overpass .json files.")
        region = box(*want)
        feats = [f for f in feats if shape(f["geometry"]).intersects(region)]
        src = dict(ODBL, name=f"OpenStreetMap data imported from file {path.name}", provider="manual_import",
                   url=None, acquired_utc=_now(), local_file=str(path.resolve()), bbox_lonlat=list(want),
                   note="Licence and date of this file were not verified automatically; the standard ODbL "
                        "attribution is assumed for OpenStreetMap-derived files.")
        return Acquisition(feats, [src], [], "manual_import")


def _coverage(region_poly, bbox_poly) -> float:
    """Fraction of the wanted box inside a (simplified) regional polygon."""
    if region_poly.contains(bbox_poly):
        return 1.0
    if not region_poly.intersects(bbox_poly):
        return 0.0
    return 1.0 - bbox_poly.difference(region_poly).area / bbox_poly.area


def _covers(region_poly, bbox_poly, minimum: float = 0.95) -> bool:
    return _coverage(region_poly, bbox_poly) >= minimum


def _quads(b):
    mx, my = (b[0] + b[2]) / 2, (b[1] + b[3]) / 2
    return [(b[0], b[1], mx, my), (mx, b[1], b[2], my), (b[0], my, mx, b[3]), (mx, my, b[2], b[3])]


def _quote(s: str) -> str:
    import urllib.parse
    return urllib.parse.quote(s, safe="")
