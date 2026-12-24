"""Survey, private rooms and roof light checks for the side-hall lodging house."""
import json
import unittest

from . import boarding, city_plan, parcel, workshop
from .plan import SURVEY


class LodgingTests(unittest.TestCase):
    def setUp(self):
        self.plan = boarding.program()

    def test_in_bounds(self):
        p = self.plan
        study = json.loads((SURVEY/"sites.json").read_text())
        poly = next(s for s in study["sites"] if s["osm_id"] == p["parcel_id"])["footprint_xz"][:-1]
        for point in p["site"]["footprint"]+p["yard"]["ring"]:
            self.assertTrue(parcel._inside(poly,point))
        neighbor = workshop.program()
        self.assertEqual(neighbor["parcel_id"],p["party"]["west"])
        self.assertFalse(parcel._overlap(p["site"]["footprint"],neighbor["site"]["footprint"]))

    def test_blind_parties(self):
        for o in self.plan["openings"]:
            if o["a"]=="exterior":
                self.assertIn(o["wall"],("front","rear"))

    def test_skylight(self):
        roof = self.plan["skylight"]
        left,bottom,right,top = self.plan["stairs"][0]["rect"]
        self.assertLess(left,roof["x"]-roof["width"]/2)
        self.assertGreater(right,roof["x"]+roof["width"]/2)
        self.assertLess(bottom,roof["z"]-roof["depth"]/2)
        self.assertGreater(top,roof["z"]+roof["depth"]/2)

    def test_locked(self):
        p = self.plan
        self.assertEqual(p,boarding.program())
        self.assertFalse(any(r["reachable"] for r in p["rooms"]))
        self.assertFalse(p["searches"] or p["objectives"] or p["fixtures"])
        self.assertEqual(len([r for r in p["rooms"] if r["use"]=="bedroom"]),4)
        next(o for o in p["openings"] if o["id"]=="balcony")["state"] = "operable"
        with self.assertRaisesRegex(ValueError,"portal leak"):
            city_plan.validate(p)
