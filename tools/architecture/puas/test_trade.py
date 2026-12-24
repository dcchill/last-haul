"""Shop-fitting contracts for the Ashby, Laurel and Fenwick installations."""
import ast
from itertools import product
import json
import unittest

from . import city_plan, city_check, flats, outfitter, outfitter_furnish, parcel, review, shop_flat
from .plan import ROOT, SURVEY


class TradeTests(unittest.TestCase):
    def setUp(self):
        self.plans=[outfitter.compiled(),flats.cleaners(),flats.gallery()]
        self.open=self.plans[0]
        self.f={f["id"]:f for f in self.open["fixtures"]}

    def test_placements_and_context(self):
        lots={s["osm_id"]:s for s in json.loads((SURVEY/"sites.json").read_text())["sites"]}
        for p in self.plans:
            lot=lots[p["parcel_id"]]
            self.assertTrue(p["review_only"])
            self.assertTrue(all(parcel._inside(lot["footprint_xz"][:-1],q) for q in p["site"]["footprint"]))
            for opening in p["openings"]:
                if opening["a"]=="exterior":
                    self.assertNotIn(opening["wall"],p["party"])
            city_check.interaction_plan(p)
        self.assertEqual(self.plans,[outfitter.compiled(),flats.cleaners(),flats.gallery()])

    def test_flat_separation(self):
        designs=[shop_flat.compiled(),*self.plans[1:]]
        report=review.audit(designs,sightlines=[[p["id"] for p in designs]])
        self.assertFalse(report["warnings"])
        for name in ("structure","mass","facade","layout","occupation"):
            self.assertEqual(len({s[name] for s in report["signatures"].values()}),3)

    def test_cameras(self):
        src=(ROOT/"scripts/world/puas/trade_poses.gd").read_text()
        views=ast.literal_eval(src.split(" := ")[1])
        for p in self.plans:
            group=views[p["id"]]
            self.assertTrue({"street","front","west","east","rear","roof"}<=group.keys())
            for room in p["rooms"]:
                if room["reachable"]:
                    at=group[room["id"]]
                    l,b,r,a=room["rect"]
                    h=next(f["y"] for f in p["floors"] if f["id"]==room["floor"])
                    self.assertTrue(l<at[0]<r and b<at[2]<a and h+1.28<=at[1]<=h+1.88,room["id"])

    def test_closed(self):
        for p in self.plans[1:]:
            self.assertFalse(p["fixtures"] or p["searches"] or p["objectives"] or p["loot_table"])
            self.assertFalse(any(r["reachable"] for r in p["rooms"]))
            door=next(o for o in p["openings"] if o["a"]=="exterior" and o["kind"]=="door")
            door["state"]="operable"
            with self.assertRaisesRegex(ValueError,"portal leak"):
                city_plan.validate(p)

    def test_flat_dimensions(self):
        for depth,bays in product((19.41,20.42),(4,5)):
            p=flats.cleaners(depth,bays)
            self.assertEqual(len([o for o in p["openings"] if o["id"].startswith("flat_living_")]),bays)
            self.assertEqual(len(p["floors"]),3)
        for depth,wing in ((23.3,12.72),(25.68,14.29)):
            p=flats.gallery(depth,wing)
            self.assertEqual(p["volumes"][1]["rect"][1],-wing)
            self.assertEqual(next(w["z"] for w in p["walls"] if w["id"]=="flat_rear"),-wing)
            self.assertEqual(next(w["z"] for w in p["walls"] if w["id"]=="street_rear"),-depth)
        for fn,params in ((flats.cleaners,dict(bays=2)),(flats.cleaners,dict(depth=20.81)),
                          (flats.gallery,dict(wing=15.8)),(flats.gallery,dict(depth=23.3,wing=14.29))):
            with self.assertRaises(ValueError):
                fn(**params)

    def test_access(self):
        delivery=next(o for o in self.open["openings"] if o["id"]=="delivery")
        self.assertEqual(delivery["wall"],"west")
        self.assertTrue(all(r["reachable"] for r in self.open["rooms"]))
        self.open["stairs"][0]["steps"]=16
        with self.assertRaisesRegex(ValueError,"infeasible stair"):
            city_plan.validate(self.open)

    def test_local_paperwork(self):
        for p in (self.open,shop_flat.compiled()):
            items={f["asset"] for f in p["fixtures"]}
            self.assertFalse(items & {"market/waybill","market/noticeboard"})

    def test_stock_room(self):
        self.assertEqual(self.f["tying"]["room"],"stock")
        self.assertEqual(sum(f["asset"]=="valley_props/shelf_metal" and f["room"]=="stock"
                             for f in self.f.values()),1)
        self.f["tying"]["asset"]="valley_props/shelf_metal"
        with self.assertRaisesRegex(ValueError,"fly bench"):
            outfitter_furnish.check(self.open)

    def test_handle_datum(self):
        sockets={s["id"]:s for s in self.open["searches"]}
        self.assertEqual(sockets.keys(),{"tools","ledger","cartons"})
        self.assertAlmostEqual(sockets["tools"]["at"][1],4.60057)
        self.assertAlmostEqual(sockets["ledger"]["at"][1],4.363)
        sockets["tools"]["at"][1]-=3.75
        with self.assertRaisesRegex(ValueError,"compartment"):
            outfitter_furnish.check(self.open)

    def test_till_and_fixtures(self):
        self.f["till"]["operator"]=[2.0,-6.423]
        with self.assertRaisesRegex(ValueError,"register"):
            outfitter_furnish.check(self.open)
        self.f["till"]["operator"]=[-1.562,-6.423]
        self.f["till"]["stock"][0][2]+=.009
        with self.assertRaisesRegex(ValueError,"screen"):
            outfitter_furnish.check(self.open)

    def test_aisles(self):
        self.f["guest"]["at"][2]-=.713
        with self.assertRaisesRegex(ValueError,"blocks ledger"):
            outfitter_furnish.check(self.open)

    def test_stock(self):
        self.f["bench_0"]["stock"][0][2]+=.081
        with self.assertRaisesRegex(ValueError,"unsupported"):
            outfitter_furnish.check(self.open)
