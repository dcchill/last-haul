"""Geometric regressions on synthetic contacts and optional original survey verification."""
from importlib.util import find_spec
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[3]
if not __package__:
    sys.path.insert(0, str(ROOT))
GIS = all(find_spec(k) for k in ("numpy", "shapely", "scipy", "rasterio", "pyproj"))
if GIS:
    import numpy as np
    import shapely as sh
    from tools.architecture.puas import lots


class FittingTests(unittest.TestCase):
    def test_partial_workshops(self):
        from tools.architecture.puas import workshop_variants, review
        for fn, entries, expected in (
                (workshop_variants.watch, ["shop"], {"display", "repair", "timing"}),
                (workshop_variants.wheel, ["shop", "lane"], {"counter", "fitting", "machine", "dispatch"})):
            p = fn()
            self.assertEqual(p["access"], "partial")
            self.assertEqual([r["portal"] for r in p["aprons"]], entries)
            rooms = {r["id"]: r for r in p["rooms"]}
            access = review._access(p, rooms, {f["id"]: f for f in p["floors"]})
            self.assertEqual(set(access["default"]), expected)
            self.assertEqual(access["default"], access["unlocked"])
            self.assertTrue(all(r["room"] in expected and r["role"] in ("stock", "records", "issue", "service")
                                for r in p["searches"]))
            self.assertEqual(len(p["searches"]), 3)
            self.assertEqual(len([f for f in p["fixtures"] if f.get("operator")]), 1)

    def test_workshop_reserved_routes(self):
        from tools.architecture.puas import workshop_variants, workshop_variants_furnish
        for fn, item, target in ((workshop_variants.watch, "visitor", [-1.45,0,-1.871]),
                                 (workshop_variants.wheel, "truing", [-3.118,0,-3.186])):
            p = fn()
            next(f for f in p["fixtures"] if f["id"]==item)["at"] = target
            with self.assertRaisesRegex(ValueError, "blocked aisle"):
                workshop_variants_furnish.validate(p)
            p = fn()
            p["searches"][0]["stand"][1] -= .124
            with self.assertRaisesRegex(ValueError, "search plan"):
                workshop_variants_furnish.validate(p)
            p = fn()
            next(f for f in p["fixtures"] if f.get("operator"))["operator"][0] += .231
            with self.assertRaisesRegex(ValueError, "terminal"):
                workshop_variants_furnish.validate(p)

    def test_freight_program(self):
        from tools.architecture.puas import loft_conversion, review
        for depth in (12.8, 15.8):
            for rise in (4.32,4.52):
                for lease in ("pattern","survey"):
                    for banks in (2,3):
                        p=loft_conversion.compiled(lease=lease,rear_depth=depth,rise=rise,banks=banks)
                        rooms={r["id"]:r for r in p["rooms"]}
                        access=review._access(p,rooms,{f["id"]:f for f in p["floors"]})
                        self.assertFalse(access["default"])
                        self.assertEqual(len(access["unlocked"]),9)
                        for door in p["openings"]:
                            if door["kind"]=="door" and not rooms[door["b"]]["reachable"]:
                                self.assertEqual(door["state"],"sealed")
                        self.assertEqual([r["role"] for r in p["searches"]],["records","issue","stock"])
                        self.assertAlmostEqual(p["searches"][-1]["at"][1],rise+.463)

    def test_freight_limits(self):
        from tools.architecture.puas import loft_conversion,loft_conversion_furnish
        for args in (dict(lease="garage"),dict(rear_depth=11),dict(rise=5),dict(banks=1)):
            with self.assertRaisesRegex(ValueError, "loft program"):
                loft_conversion.compiled(**args)
        p=loft_conversion.compiled()
        next(f for f in p["fixtures"] if f["id"]=="return")["at"]=[5.51,0,-3.342]
        with self.assertRaisesRegex(ValueError,"post"):
            loft_conversion_furnish.check(p)

    def test_hall_configs(self):
        from tools.architecture.puas.neighborhood_hall import compiled
        for organization in ("ward", "mutual"):
            for rows in (2, 3, 4):
                for rise in (4.06, 4.29):
                    p = compiled(organization=organization, bench_rows=rows, rise=rise)
                    chairs = [f for f in p["fixtures"] if f["asset"]=="joinery/ward_seat"]
                    self.assertEqual(len(chairs), 2*rows)
                    self.assertAlmostEqual(p["searches"][-1]["at"][1], rise+.964)
                    self.assertTrue(all(v["room"] != "pantry" for v in p["searches"]))

    def test_hall_limits(self):
        from tools.architecture.puas.neighborhood_hall import compiled
        for args in (dict(bench_rows=5), dict(rise=4.7), dict(roof_rise=1.7), dict(organization="unknown")):
            with self.assertRaisesRegex(ValueError, "hall section"):
                compiled(**args)

    def test_no_detached_storage(self):
        from tools.architecture.puas import neighborhood_hall, neighborhood_hall_furnish, workshop, workshop_furnish
        for f, support in ((neighborhood_hall, neighborhood_hall_furnish), (workshop, workshop_furnish)):
            p = f.compiled()
            p["searches"][0]["at"][0] += .1
            with self.assertRaises(ValueError):
                support.validate(p)

    def test_no_blocked_approach(self):
        from tools.architecture.puas import neighborhood_hall, neighborhood_hall_furnish, workshop, workshop_furnish
        for f, support, key, position in (
                (neighborhood_hall, neighborhood_hall_furnish, "row_0_1", [-.54,0,-5.15]),
                (workshop, workshop_furnish, "return", [-3.36,0,-6.81])):
            p = f.compiled()
            next(v for v in p["fixtures"] if v["id"]==key)["at"] = position
            with self.assertRaises(ValueError):
                support.validate(p)


@unittest.skipUnless(GIS, "use tools/geo/requirements.txt for survey and geometry checks")
class GeometryTests(unittest.TestCase):
    def setUp(self):
        self.surface = lots.Surface.__new__(lots.Surface)
        self.faces = np.array([[[0, 0, 0], [1, 1, 0], [1, 3, 1]],
                               [[1, 3, 1], [0, 2, 1], [0, 0, 0]]])
        self.surface._index(self.faces)

    def test_packed_surface_extrema(self):
        self.assertAlmostEqual(self.surface.height(.4, .9), 2.2)
        _, y, _ = self.surface.clip(sh.box(.2, .3, .7, .4))
        self.assertEqual(lots.span(y), [.8, 1.5])
        with self.assertRaisesRegex(ValueError, "No ground"):
            self.surface.height(1.001, 1.)

    def test_inverted_faces_rejected(self):
        with self.assertRaisesRegex(ValueError, "winding"):
            self.surface._index(self.faces[:, ::-1])

    def test_topology_matches_height_and_twin_order(self):
        from tools.architecture.puas.streets_audit import topology
        boundary=sh.box(0,0,1,1)
        self.assertEqual(topology(self.faces,boundary)["paired_edges"],1)
        for axis in range(3):
            faces=self.faces.astype(float)
            faces[0,2,axis]-=.0001
            with self.assertRaisesRegex(ValueError,"seam"):
                topology(faces,boundary)
        with self.assertRaisesRegex(ValueError,"Overlapping"):
            topology(np.stack([self.faces[0],self.faces[0]]),boundary)
        with self.assertRaisesRegex(ValueError,"two faces"):
            topology(np.vstack([self.faces,self.faces]),boundary)

    def test_tilted_body_separation(self):
        a = lots.SIGNS * [.35, 1., .12]
        rotation = lots.rotation(-41)
        self.assertTrue(lots.solid_hit(a, a @ rotation, np.eye(3), rotation))
        self.assertFalse(lots.solid_hit(a, a @ rotation + [0, 2., 0], np.eye(3), rotation))

    def test_hull_is_only_a_broad_phase(self):
        lot = self.piece(1)
        lot.groups["gable"] = np.vstack([self.faces, self.faces+[5, 0, 0]])
        lot.occupied = lot.envelopes["gable"] = sh.box(0, 0, 6, 1)
        self.assertFalse(lot.overlaps(sh.box(3, 0, 4, .8)))
        self.assertIn("gable", lot.overlaps(sh.box(.45, -.1, .47, 1.1)))

    def piece(self, y):
        lot = lots.Lot.__new__(lots.Lot)
        lot.groups = {"gable": self.faces+[0, y, 0]}
        lot.occupied = sh.box(0, 0, 1, 1)
        lot.envelopes = {"gable": lot.occupied}
        lot.bodies = np.array([], dtype=object)
        return lot

    def test_vertical_clearance(self):
        self.assertTrue(lots.conflicts(self.piece(0), self.piece(0))[0])
        warnings, layers = lots.conflicts(self.piece(0), self.piece(5))
        self.assertFalse(warnings)
        self.assertEqual(layers[0]["minimum_vertical_separation_m"], 2)

    def test_buried_slab(self):
        lot = self.piece(0)
        lot.boxes = np.array([lots.SIGNS * [.5, 1., .5]+[.5, .5, .5]])
        lot.basis = np.array([np.eye(3)])
        lot.halves = np.array([[.5, 1., .5]])
        self.assertEqual(lots.slab_check(self.surface, lot, 0)["above_surface_m"], [-1.5, 1.5])

    @unittest.skipUnless((ROOT / "temp/puas/streets.bin").is_file() and
                         (ROOT / "tools/geo/generated_maps/richmond_survey/manifest.json").is_file(),
                         "regenerate the offline GeoWorld and ground packets first")
    def test_real_installations(self):
        report = lots.audit()
        self.assertEqual(report, lots.read(lots.DEST))
        self.assertEqual(report["unresolved"], 0)
        actual = {p["id"]: p["approaches"] for p in report["placements"]}
        self.assertEqual(len(actual["main_1785"]), 1)
        self.assertEqual(len(actual["main_1801"]), 2)
        self.assertFalse(actual["main_1799"])
        if "main_1787" in actual:
            self.assertEqual(len(actual["main_1787"]), 1)


if __name__ == "__main__":
    unittest.main()
