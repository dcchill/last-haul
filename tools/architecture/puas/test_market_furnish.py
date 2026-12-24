"""Reproduce the Millrace stand, reach and shipping-lane checks offline."""
from copy import deepcopy
from math import hypot
import unittest
from .market_furnish import fit, validate, parts
from .market_hall import WAY, SOURCE, program, compiled


# Measurements from six SiteFrames.resolve samples.
# Exercise the same footprint on one surveyed way at each available span.
FRAME = {
    19:(18.5,-8.48,.197,6.204,.08076,.6497),
    22:(21.5,-9.98,.18,6.216,.08084,.70455),
    24:(24.,-10.98,.178,6.224,.08059,.73369),
    34:(26.,-15.98,.142,6.238,.08087,1.52769),
    37:(28.,-16.56,.143,6.246,.08055,2.40194),
}


def footprint(w):
    d,entry,drop,y,low,high=FRAME[w]
    return dict(parcel_id=WAY,width=w,depth=d,level_depth_m=d,total_depth_m=d,
                survey_sha256=SOURCE,review_only=True,party_walls=[],
                grade={"floor_clearance_m":[low,high]},
                entry=dict(offset_m=entry,length_m=1.25 if w<30 else 1.50,
                           drop_m=drop,span_m=1.84,floor_y_m=y,
                           road="way/699605460",kind="slab"))


def by_id(p,key):
    return next(f for f in p["fixtures"] if f["id"]==key)


class TestTradingFloor(unittest.TestCase):
    def test_samples(self):
        for w in (None,*FRAME):
            with self.subTest(width=w):
                plan=compiled(footprint(w) if w else None)
                expected=deepcopy(plan)
                fit(plan)
                self.assertEqual(plan,expected)
                self.assertEqual(plan["loot_table"],"food_supply")
                self.assertEqual({q["id"] for q in plan["searches"]},{"pantry","cartons","ledger"})
                for search in plan["searches"]:
                    h,j,z=search["at"]
                    f=by_id(plan,search["id"])
                    x,v=search["stand"]
                    self.assertAlmostEqual(hypot(x-h,v-z),.9,places=4)
                    self.assertEqual(f["room"],search["room"])
                    self.assertEqual(f["yaw"],search["yaw"])
                    self.assertLessEqual(j,1.5)
                self.assertEqual({f["room"] for f in plan["fixtures"]},
                                 {q["id"] for q in plan["rooms"] if q["reachable"]})

    def test_frontages(self):
        short,paired,main=[compiled(q) for q in (footprint(19),footprint(22),None)]
        sales=lambda p:[q for q in p["fixtures"] if q["asset"]=="joinery/vendor"]
        self.assertEqual([len(sales(p)) for p in (short,paired,main)],[2,4,8])
        self.assertEqual({q["yaw"] for q in sales(short)},{0})
        self.assertEqual({q["yaw"] for q in sales(paired)},{-90,90})
        self.assertEqual(by_id(short,"cartons")["room"],"cart")
        self.assertEqual(by_id(main,"cartons")["room"],"stock")
        self.assertNotIn("dispatch_board", [n["id"] for n in short["notices"]])

    def test_different_trades(self):
        for count in (3,4,5):
            p=compiled(bays=count)
            trades=[q["trade"] for q in p["fixtures"] if "trade" in q]
            self.assertEqual(len(set(trades)),count*2)
            self.assertTrue(all(by_id(p,t+"_work")["stock"] for t in trades))
        with self.assertRaises(ValueError):
            compiled(footprint(34),bays=5)

    def test_visibility(self):
        p=program()
        next(q for q in p["rooms"] if q["id"]=="stair")["reachable"]=True
        with self.assertRaises(ValueError):
            fit(p)
        self.assertFalse(p["fixtures"])
        p=program()
        p["market"]["aisle"]+=3.12
        with self.assertRaises(ValueError):
            fit(p)
        self.assertFalse(p["searches"])

    def test_irregular_stock(self):
        for index,value in ((0,"market/unlisted"), (1,12.), (2,1.8), (3,float("nan"))):
            p=compiled()
            by_id(p,"coffee")["stock"][0][index]=value
            with self.assertRaises(ValueError):
                validate(p)
        p=compiled()
        stand=by_id(p,"fruit")
        stand["stock"].append(stand["stock"][0][:])
        with self.assertRaises(ValueError):
            validate(p)
        p=compiled()
        by_id(p,"seed_light")["ceiling"]=3.25
        with self.assertRaises(ValueError):
            validate(p)

    def test_shipping_lane(self):
        for w in (None,19,22):
            p=compiled(footprint(w) if w else None)
            l,b,e,f=next(q["rect"] for q in p["rooms"] if q["id"]=="cart")
            truck=next(q for q in p["fixtures"] if q["asset"]=="joinery/dray" and q["room"]=="cart")
            truck["at"]=[(l+e)*.5,0,(b+f)*.5]
            with self.assertRaisesRegex(ValueError,"obstructs"):
                validate(p)

    def test_moved_storage(self):
        p=compiled()
        by_id(p,"till")["operator"]=[0,0]
        with self.assertRaises(ValueError):
            validate(p)
        p=compiled()
        p["searches"][0]["stand"][0]+=1.
        with self.assertRaises(ValueError):
            validate(p)
        p=compiled()
        p["loot_table"]="pharmacy_shelf"
        with self.assertRaises(ValueError):
            validate(p)


if __name__=="__main__":
    unittest.main()
