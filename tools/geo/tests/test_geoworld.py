"""Run:  .venv\\Scripts\\python -m unittest discover -s tests -v   (from tools/geo)"""
import json
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np
import rasterio
from rasterio.transform import from_origin

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from geoworld import classify, pipeline as P
from geoworld.grid import make_grid, utm_crs_for, GridSpec
from geoworld.raster import decode_height16, encode_height16
from geoworld.vectors import rdp_keep

OSM = """<?xml version='1.0'?><osm version='0.6'>
<node id='1' lat='{la0}' lon='{lo0}'/><node id='2' lat='{la1}' lon='{lo1}'/><node id='3' lat='{la2}' lon='{lo2}'/>
<node id='4' lat='{la3}' lon='{lo3}'/><node id='5' lat='{la4}' lon='{lo4}'/><node id='6' lat='{la5}' lon='{lo5}'/>
<node id='7' lat='{la6}' lon='{lo6}'/><node id='8' lat='{la7}' lon='{lo7}'/>
<way id='10'><nd ref='1'/><nd ref='2'/><nd ref='3'/><tag k='highway' v='unclassified'/><tag k='width' v='7'/></way>
<way id='11'><nd ref='4'/><nd ref='2'/><tag k='highway' v='path'/></way>
<way id='12'><nd ref='5'/><nd ref='6'/><tag k='waterway' v='stream'/></way>
<way id='13'><nd ref='7'/><nd ref='8'/><nd ref='3'/><nd ref='7'/><tag k='building' v='house'/></way>
</osm>"""


def make_dem(path: Path):
    """500x400 px, 10 m cells, UTM 33N, a tilted plane plus a peak: asymmetric so flips are detectable."""
    h, w = 400, 500
    yy, xx = np.mgrid[0:h, 0:w]
    z = 100 + 0.05 * xx + 0.2 * yy + 80 * np.exp(-(((xx - 150) / 40) ** 2 + ((yy - 120) / 30) ** 2))
    with rasterio.open(path, "w", driver="GTiff", width=w, height=h, count=1, dtype="float32",
                       crs="EPSG:32633", transform=from_origin(500000, 5000000, 10, 10)) as d:
        d.write(z.astype("float32"), 1)


class GridTests(unittest.TestCase):
    def setUp(self):
        self.g = make_grid(utm_crs_for(15, 45), (500000, 4990000, 510000, 5000000), 2000, None, 1024)

    def test_high_relief_quantization(self):
        lo, hi = 202.71958923339844, 3630.083740234375
        elev = np.array([lo, 2254.038818359375, hi], dtype=np.float32)
        encoded = encode_height16(elev, lo, hi)
        self.assertEqual(encoded.tolist(), [0, 39223, 65535])
        error = np.abs(decode_height16(encoded, lo, hi) - elev)
        self.assertLessEqual(error.max(), (hi - lo) / (2 * 65535))

    def test_roundtrip_and_corners(self):
        x = np.array([0, 2000, 0, 2000, 777.7]); z = np.array([0, 0, 2000, 2000, 1234.5])
        lon, lat = self.g.local_to_lonlat(x, z)
        x2, z2 = self.g.lonlat_to_local(lon, lat)
        self.assertLess(np.abs(x - x2).max() + np.abs(z - z2).max(), 1e-6)
        self.assertEqual(tuple(np.round(self.g.local_to_proj(0, 0), 6)), (500000.0, 5000000.0))   # NW corner
        self.assertEqual(tuple(np.round(self.g.local_to_proj(2000, 2000), 6)), (510000.0, 4990000.0))

    def test_uniform_scale_and_pixels(self):
        self.assertAlmostEqual(self.g.sx, 0.2)
        self.assertAlmostEqual(self.g.sx, self.g.sz)
        self.assertEqual((self.g.px_w, self.g.px_h), (1024, 1024))

    def test_aspect_preserved_when_both_given(self):
        g = make_grid(utm_crs_for(15, 45), (0, 0, 10000, 5000), 1000, 1000, 1024)
        self.assertAlmostEqual(g.game_l, 500.0)

    def test_manifest_roundtrip(self):
        g2 = GridSpec.from_dict(json.loads(json.dumps(self.g.to_dict())))
        self.assertEqual(g2.to_dict(), self.g.to_dict())


class ClassifyTests(unittest.TestCase):
    def test_width_tag_vs_estimate(self):
        self.assertEqual(classify.width_for({"width": "7 m"}, "residential", classify.DEFAULT_ROAD_WIDTH_M), (7.0, "tag"))
        self.assertEqual(classify.width_for({}, "residential", classify.DEFAULT_ROAD_WIDTH_M)[1], "estimated")
        self.assertAlmostEqual(classify.parse_width_m("20'"), 6.096)

    def test_lines_and_areas(self):
        self.assertEqual(classify.classify_line({"highway": "track"})["cls"], "track")
        self.assertEqual(classify.classify_line({"highway": "path"})["category"], "trail")
        self.assertEqual(classify.classify_line({"highway": "residential", "surface": "gravel"})["cls"], "unpaved_road")
        self.assertEqual(classify.classify_area({"landuse": "meadow"})["cls"], "meadow")
        self.assertEqual(classify.classify_area({"natural": "water", "water": "pond"})["cls"], "pond")
        self.assertFalse(classify.structure_info({"bridge": "no"})["bridge"])

    def test_rdp_keeps_required_vertices(self):
        pts = np.column_stack([np.arange(20.0), np.zeros(20)])
        must = np.zeros(20, bool); must[7] = True
        self.assertEqual(list(rdp_keep(pts, 0.5, must)), [0, 7, 19])


class EndToEnd(unittest.TestCase):
    def test_synthetic_package_validates_offline(self):
        with tempfile.TemporaryDirectory() as td:
            td = Path(td)
            dem = td / "dem.tif"
            make_dem(dem)
            before = dem.read_bytes()
            g = make_grid(utm_crs_for(15.0, 45.1), (500000, 4996000, 505000, 5000000))
            from pyproj import Transformer
            t = Transformer.from_crs(32633, 4326, always_xy=True)
            pts = [(500500, 4999000), (502000, 4998000), (503500, 4997000), (501000, 4996500),
                   (500300, 4997500), (504000, 4997600), (502500, 4999500), (502700, 4999300)]
            kw = {}
            for i, (e, n) in enumerate(pts):
                lo, la = t.transform(e, n)
                kw[f"lo{i}"], kw[f"la{i}"] = lo, la
            osm = td / "t.osm"
            osm.write_text(OSM.format(**kw))
            s = P.Settings(name="syn", sources=[str(dem)], out_root=td / "out", cache_dir=td / "cache",
                           map_width_m=1000, resolution=512, manual_osm=str(osm), preview_px=256)
            r = P.generate(s)
            self.assertTrue(r["passed"], json.dumps(r["validation"]["errors"], indent=1))
            self.assertEqual(r["layers"].counts["roads"], 1)
            self.assertEqual(r["layers"].counts["trails"], 1)
            self.assertEqual(r["layers"].counts["waterways"], 1)
            self.assertEqual(r["layers"].counts["buildings"], 1)
            self.assertGreaterEqual(len(r["layers"].intersections), 0)
            out = Path(r["out_dir"])
            m = json.loads((out / "manifest.json").read_text())
            self.assertEqual(m["output"]["heightmap_pixels"], [512, 410])
            self.assertTrue(m["validation"]["passed"])
            self.assertEqual(dem.read_bytes(), before)            # source untouched
            road = json.loads((out / "geometry" / "roads.json").read_text())["roads"][0]
            self.assertEqual(road["width"]["source"], "tag")


if __name__ == "__main__":
    unittest.main()
