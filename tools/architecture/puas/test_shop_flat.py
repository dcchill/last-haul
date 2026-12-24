"""Clearances at the shop, street stair, upstairs passage and court."""
import json
import unittest

from . import city_plan, parcel, shop_flat, shop_flat_furnish
from .plan import SURVEY


class RowanTests(unittest.TestCase):
    def setUp(self):
        self.plan = shop_flat.compiled()
        self.f = {f["id"]: f for f in self.plan["fixtures"]}

    def test_lot_and_private_level(self):
        p = self.plan
        surveys = json.loads((SURVEY/"sites.json").read_text())
        lot = next(s for s in surveys["sites"] if s["osm_id"]==p["parcel_id"])
        self.assertTrue(all(parcel._inside(lot["footprint_xz"][:-1],q) for q in p["site"]["footprint"]))
        self.assertEqual([q["id"] for q in p["rooms"] if not q["reachable"]],["loft"])
        self.assertEqual(p,shop_flat.compiled())
        self.assertFalse(any(o["wall"] in ("east","west") and o["a"]=="exterior" for o in p["openings"]))
        next(o for o in p["openings"] if o["id"]=="loft_door")["state"]="operable"
        with self.assertRaisesRegex(ValueError,"portal leak"):
            city_plan.validate(p)

    def test_pitched_flight(self):
        stair = self.plan["stairs"][0]
        self.assertEqual(stair["floors"],["street","flat"])
        stair["steps"]=15
        with self.assertRaisesRegex(ValueError,"infeasible stair"):
            city_plan.validate(self.plan)

    def test_quilt(self):
        self.f["quilt"]["at"][0]+=.061
        with self.assertRaisesRegex(ValueError,"quilt"):
            shop_flat_furnish.check(self.plan)

    def test_stock(self):
        self.f["bottles_0"]["stock"][-1][2]+=.004
        with self.assertRaisesRegex(ValueError,"detached"):
            shop_flat_furnish.check(self.plan)

    def test_operator(self):
        self.f["till"]["operator"]=[-.104,-10.564]
        with self.assertRaisesRegex(ValueError,"unusable position"):
            shop_flat_furnish.check(self.plan)

    def test_desk_handles(self):
        compartments = {q["id"]:q for q in self.plan["searches"]}
        self.assertEqual(set(compartments),{"accounts","prescriptions","supplies"})
        records = compartments["accounts"]
        self.assertEqual(records["room"],"bedroom")
        self.assertAlmostEqual(records["at"][1],3.75+.613)
        records["at"][1]-=3.75
        with self.assertRaisesRegex(ValueError,"handles"):
            shop_flat_furnish.check(self.plan)

    def test_depth_and_seed(self):
        for d,c in ((21.65,15.54),(23.24,15.9)):
            p = shop_flat.compiled(shop_flat.Layout(depth=d,counter_end=c,seed=878))
            self.assertEqual(self.plan["stairs"][0],p["stairs"][0])
            self.assertAlmostEqual(p["searches"][-1]["at"][2],-d+.3+2.016+.72)
            self.assertAlmostEqual(p["searches"][1]["at"][2],-c-.16-1.658+.09)
            self.assertNotEqual(self.plan["fixtures"][0]["stock"],p["fixtures"][0]["stock"])
        with self.assertRaisesRegex(ValueError,"clearance"):
            shop_flat.compiled(shop_flat.Layout(depth=21.70,counter_end=15.9))

    def test_counter_installation(self):
        self.f["till"]["stock"].pop(0)
        with self.assertRaisesRegex(ValueError,"register"):
            shop_flat_furnish.check(self.plan)

    def test_customer_aisle(self):
        self.f["mobility"]["at"][0]-=.173
        with self.assertRaisesRegex(ValueError,"blocks customer"):
            shop_flat_furnish.check(self.plan)

    def test_kitchen_supply(self):
        self.f["dish_sink"]["stock"].pop(0)
        with self.assertRaisesRegex(ValueError,"outlet"):
            shop_flat_furnish.check(self.plan)
