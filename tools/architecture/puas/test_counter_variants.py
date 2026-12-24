"""Closed trade counters on constrained commercial frontages."""
from itertools import combinations, product
import json
import unittest

from . import city_plan, counter, counter_variants as variants, parcel, review
from .plan import SURVEY


class VariantTests(unittest.TestCase):
    def setUp(self):
        self.plans = [counter.program(),variants.arcade(),variants.studio()]

    def test_variation(self):
        report = review.audit(self.plans,sightlines=[[p["id"] for p in self.plans]])
        self.assertEqual(report["warnings"],[])
        for key in ("structure","mass","facade","layout","occupation"):
            self.assertEqual(len({s[key] for s in report["signatures"].values()}),3)
        self.assertEqual(self.plans,[counter.program(),variants.arcade(),variants.studio()])

    def test_site_bounds_and_party_walls(self):
        lots = {r["osm_id"]:r for r in json.loads((SURVEY/"sites.json").read_text())["sites"]}
        for p in self.plans[1:]:
            ring = lots[p["parcel_id"]]["footprint_xz"][:-1]
            for pt in p["site"]["footprint"]:
                self.assertTrue(parcel._inside(ring,pt))
            for opening in p["openings"]:
                if opening["a"]=="exterior":
                    self.assertNotIn(opening["wall"],p["party"])
                    self.assertIn(opening["state"],("sealed","glazed"))
            self.assertFalse(p["searches"] or p["fixtures"] or p["loot_table"] or p["objectives"])
            self.assertFalse(any(r["reachable"] for r in p["rooms"]))
        for p,q in combinations(self.plans,2):
            self.assertFalse(parcel._overlap(p["site"]["footprint"],q["site"]["footprint"]))

    def test_recess(self):
        options = variants.SITES["arcade"]
        for width,depth,r,n in product(options.widths,options.depths,(1.21,1.82),(4,5,6)):
            plan = variants.arcade(width,depth,r,n)
            lights = [o for o in plan["openings"] if o["id"].startswith("grinding_arch")]
            self.assertEqual(len(lights),n)
            for opening in plan["openings"]:
                if opening["wall"]=="front" and opening["floor"]=="street" and opening["a"]=="exterior":
                    self.assertAlmostEqual(opening["at"][2],-r-.15)

    def test_studio_partition_and_glass(self):
        options = variants.SITES["studio"]
        for w,d,s in product(options.widths,options.depths,(-.235,.245)):
            plan = variants.studio(w,d,s)
            l = plan["lantern"]
            left,rear,right,front = next(r["rect"] for r in plan["rooms"] if r["id"]=="posing")
            self.assertGreater(l["x"]-l["w"]/2,left)
            self.assertLess(l["x"]+l["w"]/2,right)
            self.assertGreater(l["z"]-l["d"]/2,rear)
            self.assertLess(l["z"]+l["d"]/2,front)

    def test_reject(self):
        for fn,values in ((variants.arcade,{"count":3}),(variants.arcade,{"recess":2.38}),
                          (variants.arcade,{"width":9.84}),(variants.studio,{"depth":9.43}),
                          (variants.studio,{"split":.927})):
            with self.assertRaises(ValueError):
                fn(**values)
        for p in self.plans[1:]:
            next(o for o in p["openings"] if o["a"]=="exterior" and o["kind"]=="door")["state"]="operable"
            with self.assertRaisesRegex(ValueError,"portal leak"):
                city_plan.validate(p)
