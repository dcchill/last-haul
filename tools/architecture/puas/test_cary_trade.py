"""Regression cases from the second window on the surveyed street surface."""
from collections import Counter
import json
import unittest

from . import city_batch, city_credentials, site_flight, site_frame, site_program
from .plan import SURVEY
from .test_site_frame import GIS, RESTORED


def indexed(p,kind):
    return {r["id"]:r for r in p[kind]}


@unittest.skipUnless(GIS and RESTORED,"requires the restored survey")
class CaryTrade(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.survey=site_frame.SiteFrames()
        cls.rows={}
        cls.plans={}
        for key in ("cary_bonded","s13_pantry","cary_chandler","s13_garnet","main_halyard",
                    "cary_moss","main_freshet","main_turn"):
            b=json.loads((SURVEY/"cary"/(key+".json")).read_text())
            row=cls.rows[key]=site_program.record(b,cls.survey)
            cls.plans[key]=city_batch.preview(row)

    def test_exact_replay(self):
        for k,row in self.rows.items():
            with self.subTest(key=k):
                self.assertEqual(row,site_program.read(k))
                self.assertEqual(row,site_program.record(site_program.original(row),self.survey))
                f=row["frame"]
                p=self.plans[k]
                self.assertEqual(f["proposal"]["proposed_access"],p["access"])
                self.assertEqual(f["site"]["footprint"],p["site"]["footprint"])
        self.assertEqual(Counter(p["access"] for p in self.plans.values()),
                         dict(partial=4,conditional=3,inaccessible=1))

    def test_bonded_pad(self):
        r=self.rows["cary_bonded"]
        f=r["frame"]
        old=self.survey.resolve(f["parcel_id"],width=21.38,depth=20.30)
        self.assertTrue(old["upper_extension"]["required"])
        self.assertFalse(f["upper_extension"]["required"])
        self.assertEqual(f["origin"][1],old["upper_extension"]["full_depth_floor_y_m"])
        self.assertEqual(f["site"]["footprint"],old["upper_extension"]["footprint"])
        stair,=self.plans["cary_bonded"]["aprons"]
        self.assertEqual(stair,site_flight.flight(f["entry"]))
        self.assertEqual(stair["steps"],11)
        for bad in (dict(drop_m=2.951),dict(kind="slab"),dict(landing_m=.41)):
            with self.assertRaisesRegex(ValueError,"different flight"):
                site_flight.flight(f["entry"]|bad)
        with self.assertRaisesRegex(ValueError,"no clear raised"):
            site_flight.survey(self.survey,f)

    def test_traders(self):
        p=self.plans["s13_pantry"]
        self.assertIn("west",p["party"])
        self.assertFalse(any(o["wall"]=="west" and o["a"]=="exterior" for o in p["openings"]))
        f=indexed(p,"fixtures")
        self.assertGreater(f["admin"]["at"][0]-f["till"]["operator"][0],1.19)
        self.assertLess(f["admin"]["at"][2],f["ledger"]["at"][2]-1.49)
        milk=self.plans["cary_moss"]
        o=indexed(milk,"openings")
        self.assertLess(o["entry"]["u"],0.)
        self.assertGreater(o["lease"]["u"],0.)
        self.assertIn("BOTTLE    RETURNS",{r["label"] for r in milk["notices"]})
        self.assertTrue({"milk","returns_0","fridge"}<=indexed(milk,"fixtures").keys())

    def test_independent_authorities(self):
        for key,source,label in (("cary_chandler","cary_harbor","CONSIGNMENTS"),
                                 ("main_halyard","main_davis","PENSIONS"),
                                 ("s13_garnet","s13_finch","ASSAY OFFICE")):
            p=self.plans[key]
            self.assertEqual(city_credentials.route(p)["source"],source)
            self.assertIn(label,{r["label"] for r in p["notices"]})
        p=self.plans["cary_chandler"]
        door=indexed(p,"openings")["office"]
        chair=indexed(p,"fixtures")["seat"]
        self.assertGreater(door["u"]-door["width"]/2-chair["at"][0],.66)

    def test_deep_units(self):
        inn=self.plans["main_turn"]
        self.assertEqual(inn["depth"],42.66)
        self.assertFalse(inn["searches"] or inn["fixtures"] or inn.get("spawn"))
        loft=self.plans["main_freshet"]
        self.assertEqual(len(loft["floors"]),5)
        self.assertEqual({r["id"] for r in loft["rooms"] if r["reachable"]},{"showroom","archive","studio"})
