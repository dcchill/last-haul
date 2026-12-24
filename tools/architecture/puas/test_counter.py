"""Bell Bindery is a single inaccessible exterior with a surveyed service court."""
import json
import math
import unittest

from . import city_plan, counter, parcel, review
from .plan import SURVEY


class BellTests(unittest.TestCase):
    def setUp(self):
        self.plan = counter.program()

    def test_placement(self):
        p = self.plan
        original = json.loads((SURVEY/"sites.json").read_text())
        site = next(s for s in original["sites"] if s["osm_id"] == p["parcel_id"])
        self.assertFalse(p["site"]["fixture"])
        self.assertEqual(p["site"]["boundary_id"], original["boundary_id"])
        for corner in p["site"]["footprint"]+p["yard"]["ring"]:
            self.assertTrue(parcel._inside(site["footprint_xz"][:-1],corner))
        neighbor = city_plan.compile_plan()
        self.assertEqual(neighbor["parcel_id"], p["party"]["east"])
        self.assertFalse(parcel._overlap(p["site"]["footprint"],neighbor["site"]["footprint"]))
        self.assertLess(math.dist(p["site"]["footprint"][1],neighbor["site"]["footprint"][0]),.15)
        self.assertFalse(review.audit([p,neighbor])["warnings"])

    def test_party_walls(self):
        loft = self.plan["volumes"][1]
        for o in self.plan["openings"]:
            self.assertNotEqual(o["wall"], "west")
            if o["wall"] == "east":
                self.assertLess(o["at"][2]+o["width"]*.5,loft["rect"][1])

    def test_monitor_cuts(self):
        p = self.plan
        edge = p["volumes"][1]["rect"][1]
        for m in p["monitors"]:
            self.assertLess(m["z"] + .5*m["depth"],edge)
            self.assertLess(m["width"],p["width"]-.6)
            self.assertGreater(min(m["width"],m["rise"],m["depth"]),0)
            edge = m["z"] - .5*m["depth"]
        self.assertGreater(edge,-p["depth"]+.3)

    def test_lock(self):
        self.assertEqual(self.plan,counter.program())
        self.assertFalse(self.plan["fixtures"] or self.plan["searches"] or self.plan["loot_table"])
        for o in self.plan["openings"]:
            if o["kind"] == "door":
                self.assertEqual(o["state"],"sealed")
                o["state"] = "operable"
                with self.assertRaisesRegex(ValueError,"portal leak"):
                    city_plan.validate(self.plan)
                o["state"] = "sealed"

    def test_no_drop(self):
        self.plan["searches"] = [dict(id="hidden",room="press")]
        with self.assertRaisesRegex(ValueError, "unreachable searches"):
            city_plan.validate(self.plan)
