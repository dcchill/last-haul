"""Regression checks for right returns and the rear loading office."""
import unittest
from unittest.mock import patch
from . import provisions as shop, city_plan, corner_store, review, city_wallfit, sight_clearance


class Packet(unittest.TestCase):
    def test_sections(self):
        for cross,facade,rise in [(-12.22,4,3.694),(-12.91,6,4.027),(-12.41,5,3.82)]:
            p=shop.compiled(cross=cross,facade=facade,upper_rise=rise)
            self.assertEqual(len(p["axes"]),facade)
            self.assertEqual([s["id"] for s in p["searches"]],["pantry","cartons","ledger"])
            self.assertEqual(p["stairs"][0]["state"],"sealed")
            self.assertFalse(any(o["a"]=="exterior" and o["wall"]=="west" for o in p["openings"]))
            self.assertEqual(city_wallfit.check(p),7)
            self.assertEqual(sight_clearance.check(p),7)
        for edits in (dict(cross=-12.19),dict(facade=7),dict(upper_rise=3.2)):
            with self.assertRaisesRegex(ValueError,"unreviewed"):
                shop.compiled(**edits)

    def test_fingerprints(self):
        result=review.audit([shop.compiled(),city_plan.compile_plan(),corner_store.compiled()])
        self.assertFalse(result["warnings"])
        for kind in ("structure","occupation"):
            self.assertEqual(len({v[kind] for v in result["signatures"].values()}),3)

    def test_reversed_chair(self):
        original=shop.books
        def obstruct(r):
            original(r)
            next(f for f in r.plan["fixtures"] if f["id"]=="chair")["at"][2]=r.rect[3]-3.687
        with patch.object(shop,"books",obstruct),self.assertRaisesRegex(ValueError,"blocked search ledger"):
            shop.compiled()

    def test_changing_lease(self):
        p=shop.compiled()
        next(o for o in p["openings"] if o["id"]=="leases")["state"]="open"
        with self.assertRaises(ValueError):
            city_plan.validate(p)
