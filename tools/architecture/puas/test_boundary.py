"""Parcel regressions, with optional GeoWorld GIS and original-survey replay cases."""

import json
import sys
import unittest
from copy import deepcopy
from importlib.util import find_spec
from pathlib import Path
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[3]
if not __package__:
    sys.path.insert(0, str(ROOT))
from tools.architecture.puas import parcel

DATA = ROOT / "data/puas/richmond"
PACKAGE = ROOT / "tools/geo/generated_maps/richmond_survey"
GIS = all(find_spec(m) for m in ("numpy", "scipy", "rasterio", "shapely", "pyproj"))
if GIS:
    import numpy as np
    from shapely import LineString, Polygon

    from tools.architecture.puas import boundary, grade, sites, wharf_site


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


class ParcelTests(unittest.TestCase):
    def test_fixture_cannot_supply_survey_credit(self):
        roads, lots = parcel.test_block()
        lots[0].update(boundary_id="pretend", fixture=False)
        lot = parcel.validate_block(roads, lots)["wharf-17"]
        self.assertTrue(lot["fixture"])
        self.assertNotIn("boundary_id", lot)
        del roads["fixture"]
        with self.assertRaisesRegex(ValueError, "boundary"):
            parcel.validate_block(roads, lots)

    def test_access_and_grade(self):
        for defect, reason in (
            ("bridge", "at-grade"),
            ("curb", "drainage"),
            ("slope", "unsupported grade"),
            ("id", "unknown service"),
        ):
            roads, lots = parcel.test_block()
            if defect == "bridge":
                roads["roads"][1]["structure"]["bridge"] = True
            if defect == "curb":
                roads["roads"][0]["points_original"][0][1] = 0.3
            if defect == "slope":
                lots[0]["samples"] = [[0, -0.9, -3]]
            if defect == "id":
                lots[0]["service"] = "unknown"
            with self.subTest(defect=defect), self.assertRaisesRegex(ValueError, reason):
                parcel.validate_block(roads, lots)

    def test_overlaps(self):
        roads, lots = parcel.test_block()
        with self.assertRaisesRegex(ValueError, "overlapping lots"):
            parcel.validate_block(roads, lots + [dict(lots[0], id="second")])
        with self.assertRaisesRegex(ValueError, "conflicts with retained"):
            parcel.validate_block(roads, lots, buildings=dict(roads, buildings=lots))

    def test_snapshot_identifiers(self):
        lot = read(DATA / "wharf_lot.json")
        area = read(DATA / "boundary.json")
        planning = read(DATA / "sites.json")
        self.assertEqual(lot["boundary_id"], area["id"])
        self.assertEqual(planning["boundary_id"], area["id"])
        self.assertEqual(len(planning["sites"]), planning["summary"]["whole"])
        self.assertEqual(area["polygon_xz"][0], area["polygon_xz"][-1])
        self.assertFalse(lot["fixture"] or area["fixture"])
        ElementTree.parse(ROOT / "Documentation/Architecture/Richmond/boundary.svg")


@unittest.skipUnless(GIS, "use tools/geo/requirements.txt for polygon checks")
class BoundaryTests(unittest.TestCase):
    def setUp(self):
        self.roads, self.lots = parcel.test_block()
        snapshot = read(DATA / "boundary.json")
        self.manifest = {
            "schema": "lasthaul-geo-manifest/1",
            "validation": {"passed": True},
            "fixture": True,
            "layers": {"counts": {"roads": 6}},
            "sources": {"elevation": snapshot["elevation"], "openstreetmap": snapshot["streets"]},
            "source": {
                "source_crs": snapshot["source_crs"],
                "projected_crs": {"wkt": snapshot["grid"]["work_crs_wkt"]},
            },
        }
        for k in ("grid", "transform", "coordinate_system", "licensing"):
            self.manifest[k] = snapshot[k]
        self.roads["coordinate_system"] = deepcopy(snapshot["coordinate_system"])
        self.trace = {}
        for side, (points, name) in {
            "north": ([[-32, -32], [32, -32]], "East Broad Street"),
            "east": ([[32, -32], [32, 32]], "N 21st St."),
            "south": ([[32, 32], [-32, 32]], "E. Canal St."),
            "west": ([[-32, 32], [-32, -32]], "South 9th Street"),
        }.items():
            self.roads["roads"].append(
                {
                    "id": side,
                    "category": "road",
                    "name": name,
                    "width": {"game_m": 4, "source": "fixture"},
                    "points_original": [[x, 0, z] for x, z in points],
                }
            )
            self.trace[side] = [[side, 0, len(points) - 1]]

    def compile(self):
        return boundary.compile_boundary(self.roads, self.manifest, self.trace)

    def test_inner_edges_and_order_independence(self):
        area = self.compile()
        self.assertEqual(area.polygon.bounds, (-30, -30, 30, 30))
        self.roads["roads"].reverse()
        self.assertEqual(area.id, self.compile().id)
        lot = parcel.validate_block(self.roads, self.lots, boundary=area)["wharf-17"]
        self.assertNotIn("boundary_id", lot)
        with self.assertRaisesRegex(ValueError, "outside Richmond"):
            area.check_features([{"id": "spawn", "kind": "point", "xz": [0, 31]}])

    def test_crossing_a_bend_even_when_all_corners_are_inside(self):
        self.roads["roads"][2]["points_original"].insert(1, [0, 0, -12])
        self.trace["north"][0][2] = 2
        area = self.compile()
        points = [[-24, -20], [24, -20], [24, 5], [-24, 5]]
        area.check_features([{"id": str(i), "kind": "point", "xz": p} for i, p in enumerate(points)])
        for kind, xz in (("polygon", points), ("route", points[:2])):
            with self.subTest(kind=kind), self.assertRaisesRegex(ValueError, "boundary"):
                area.check_features([{"id": "parcel", "kind": kind, "xz": xz}])

    def test_survey_drift(self):
        original = self.compile()
        self.roads["roads"][2]["width"]["game_m"] += 1
        with self.assertRaisesRegex(ValueError, "different road survey"):
            original.check_survey(self.roads)
        self.manifest["transform"]["sx"] = 3
        with self.assertRaisesRegex(ValueError, "transform"):
            self.compile()

    def test_no_implicit_gap_or_road_substitution(self):
        self.roads["roads"][2]["name"] = "West Broad Street"
        with self.assertRaisesRegex(ValueError, "East Broad"):
            self.compile()
        self.roads["roads"][2]["name"] = "East Broad Street"
        self.roads["roads"][3]["points_original"][0][0] = 30
        with self.assertRaisesRegex(ValueError, "gap"):
            self.compile()

    def test_saved_scope(self):
        record = read(DATA / "boundary.json")
        digest = record.pop("id")
        self.assertEqual(boundary._digest(record), digest)
        shape = Polygon(record["polygon_xz"])
        scope = read(DATA / "sites.json")
        self.assertTrue(shape.is_valid and shape.area > 0)
        for s in scope["sites"]:
            self.assertTrue(shape.covers(Polygon(s["footprint_xz"])))
        for road in scope["context_roads"]:
            self.assertTrue(road["xz"])
            for line in road["xz"]:
                self.assertTrue(shape.buffer(0.000001).covers(LineString(line)))
        lot = read(DATA / "wharf_lot.json")
        self.assertTrue(shape.covers(Polygon(lot["footprint"])))
        self.assertTrue(shape.covers(Polygon([p[::2] for p in lot["corners"]])))


@unittest.skipUnless(GIS and (PACKAGE / "manifest.json").exists(), "requires local GeoWorld import")
class SurveyReplay(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.manifest = read(PACKAGE / "manifest.json")
        cls.roads = read(PACKAGE / "geometry/roads.json")
        cls.buildings = read(PACKAGE / "geometry/buildings.json")
        cls.area = boundary.compile_boundary(cls.roads, cls.manifest, read(DATA / "trace.json"))
        cls.terrain = sites.load_terrain(PACKAGE, cls.manifest)
        cls.lot = wharf_site.wharf(cls.roads, cls.buildings, cls.area, cls.terrain)

    def test_replay(self):
        self.assertEqual(self.area.record, read(DATA / "boundary.json"))
        self.assertEqual(self.lot, read(DATA / "wharf_lot.json"))
        planning = sites.screen_sites(PACKAGE, self.roads, self.manifest, self.area)
        self.assertEqual(json.loads(json.dumps(planning)), read(DATA / "sites.json"))
        svg = boundary.overhead(self.area, {self.lot["id"]: self.lot}, planning)
        self.assertEqual(svg, (ROOT / "Documentation/Architecture/Richmond/boundary.svg").read_text())

    def test_reject_forged_join_and_missing_replacement(self):
        for case in ("terrain", "curb", "retained"):
            lot = deepcopy(self.lot)
            if case == "terrain":
                lot["terrain"]["heights"][4][4] -= 0.4
            if case == "curb":
                lot["aprons"]["rear"][3]["curb"][1] += 0.1
            if case == "retained":
                del lot["replacement"]
            with self.subTest(case=case), self.assertRaisesRegex(ValueError, "terrain|curb|retained"):
                parcel.validate_block(
                    self.roads, [lot], buildings=self.buildings, boundary=self.area, terrain=self.terrain
                )

    def test_physical_apron_triangles(self):
        triangles = np.array([tri for material, tri in grade.panels(self.lot) if material in ("paving", "granite")])
        normals = np.cross(triangles[:, 1] - triangles[:, 0], triangles[:, 2] - triangles[:, 0])
        # Vertical curb and stem faces are intentionally kept below the walking surface.
        faces = triangles[np.abs(normals[:, 1]) > 1e-6]
        weights = np.array([[a, b, 12 - a - b] for a in range(13) for b in range(13 - a)]) / 12
        points = (weights @ faces).reshape(-1, 3)
        xyz = np.array([grade.to_world(self.lot, p) for p in points])
        depths = xyz[:, 1] - sites._sample(self.terrain, xyz[:, ::2])
        self.assertGreater(len(points), 0)
        self.assertGreaterEqual(float(depths.min()), -parcel.EPS)
        self.assertLess(float(depths.max()), 0.8)


if __name__ == "__main__":
    unittest.main()
