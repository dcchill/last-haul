"""Register the marked GeoWorld sheet and crop the original GeoWorld input data."""
import gzip
import json
from pathlib import Path
import sys

import numpy as np
import osmium
from pyproj import Transformer
import shapely as shp

ROOT = Path(__file__).resolve().parents[3]
GEO = ROOT / "tools/geo"
CACHE = GEO / "cache/badlands"
sys.path.insert(0, str(GEO))
from geoworld import dem, osm

# Three place markers on the 2224 x 1354 north-up reference. X is east, Z south.
METRES_PER_PIXEL = 8.558
ANCHOR = np.array([1360, 600])
CENTRE = np.array([77742.5, 82392.5]) + ANCHOR * METRES_PER_PIXEL
EAST, NORTH = 588927.2440520261 + CENTRE[0], 4099143.906318583 - CENTRE[1]
PLAY_PX = [
    (880,592),(898,559),(969,504),(1058,436),(1163,362),(1234,311),(1278,295),
    (1322,296),(1408,312),(1474,304),(1556,291),(1602,297),(1647,315),(1682,370),
    (1730,426),(1810,518),(1847,588),(1847,644),(1818,705),(1755,759),(1675,819),
    (1587,892),(1550,909),(1504,908),(1406,880),(1325,854),(1289,834),(1261,800),
    (1250,740),(1184,757),(1131,796),(1085,807),(985,806),(921,785),(898,759),(884,699)]
SKY_PX = [
    (727,695),(754,551),(778,462),(844,400),(973,320),(1070,257),(1198,195),
    (1311,153),(1390,80),(1450,53),(1455,0),(2090,0),(2160,90),(2224,200),
    (2224,1354),(1905,1354),(1720,1314),(1565,1300),(1369,1279),(1310,1210),
    (1224,1174),(1129,1120),(1014,1069),(924,1037),(868,966),(790,905),(741,839)]
PLAY = shp.Polygon((PLAY_PX - ANCHOR) * METRES_PER_PIXEL)
SKY = shp.Polygon((SKY_PX - ANCHOR) * METRES_PER_PIXEL)
assert SKY.contains(PLAY)
PBF = CACHE / "basin.osm.pbf"
VECTORS = CACHE / "ellis.jsonl.gz"
SOURCE = Path(__file__).with_name("source")
DEMS = ["USGS_13_n37w116_20201210.tif", "USGS_13_n37w115_20050401.tif"]


def elevation(directory, x0, z0, x1, z1, step):
    paths = [directory / f for f in DEMS]
    crs = dem.inspect_many(paths)["work_crs"]
    assert crs.to_epsg() == 32611
    # Pixel centres coincide with the Godot mesh vertices, including both endpoints.
    d = step / 2
    y = dem.resample_dem(paths, crs, (EAST+x0-d, NORTH-z1-d, EAST+x1+d, NORTH-z0+d),
                         1+(x1-x0)//step, 1+(z1-z0)//step)
    assert np.isfinite(y).all()
    return y


def crop(pbf):
    # Retain area relations and closed taxiway loops. GeoWorld's general road
    # exporter deliberately excludes aeroway, so read these from the same extract.
    project = Transformer.from_crs(4326, 32611, always_xy=True)
    def local(x, y):
        e, n = project.transform(x, y)
        return e - EAST, NORTH - n
    x0,z0,x1,z1 = SKY.bounds
    ll = shp.box(*Transformer.from_crs(32611,4326,always_xy=True).transform_bounds(
        EAST+x0-60, NORTH-z1-60, EAST+x1+60, NORTH-z0+60))
    shp.prepare(ll)
    keys = ["highway","building","waterway","water","landuse","natural","amenity","aeroway"]
    tags = set(keys + ["height","building:levels","intermittent","seasonal","tunnel","surface",
                       "width","est_width","area","lanes","bridge","layer","basin"])
    data = (osmium.FileProcessor(str(pbf)).with_locations().with_areas()
            .with_filter(osmium.filter.KeyFilter(*keys)))
    wkb = osmium.geom.WKBFactory()
    region = SKY.buffer(40)
    shp.prepare(region)
    with gzip.open(VECTORS.with_suffix(".tmp"),"wt",encoding="utf8") as out:
        for o in data:
            if not (o.is_area() or o.is_way()):
                continue
            t = {tag.k:tag.v for tag in o.tags if tag.k in tags}
            area = osm.polygon_like(t) or t.get("aeroway") in {"apron","hangar","helipad","terminal"}
            try:
                if o.is_area() and area:
                    g = shp.from_wkb(wkb.create_multipolygon(o))
                elif o.is_way() and not (o.is_closed() and area) and t.keys() & {"highway","waterway","aeroway"}:
                    g = shp.from_wkb(wkb.create_linestring(o))
                else:
                    continue
            except (osmium.InvalidLocationError, RuntimeError):
                continue
            if not ll.intersects(g):
                continue
            g = shp.transform(g, local, interleaved=False)
            if not region.intersects(g):
                continue
            for piece in shp.get_parts(shp.make_valid(g).intersection(region)):
                if piece.geom_type in ("LineString","Polygon"):
                    out.write(json.dumps([t,shp.to_wkt(piece,rounding_precision=3)],separators=(",",":"))+"\n")
    VECTORS.with_suffix(".tmp").replace(VECTORS)


def features():
    with gzip.open(VECTORS if VECTORS.exists() else SOURCE/VECTORS.name,"rt",encoding="utf8") as stream:
        for row in stream:
            t, geom = json.loads(row)
            yield t, shp.from_wkt(geom)


if __name__ == "__main__":
    from collections import Counter
    print("play / total km²", PLAY.area/1e6, SKY.area/1e6, flush=True)
    crop(Path(sys.argv[1]) if len(sys.argv)>1 else PBF)
    for region in [PLAY, SKY]:
        for key in ["aeroway","building","highway","waterway","water","basin"]:
            print(key,Counter(t[key] for t,g in features() if key in t and region.intersects(g)).most_common(18))
