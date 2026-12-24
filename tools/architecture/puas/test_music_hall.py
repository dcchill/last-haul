"""Rehearsal hall grade, audience paths and the failed committee aisle."""
from unittest import TestCase

from . import city_check, city_plan, city_wallfit, music_hall, review, sight_clearance
from .furnish import _bounds


class RehearsalHall(TestCase):
    def test_surveyed_site_and_slope(self):
        p=music_hall.compiled()
        self.assertEqual(p["parcel_id"],"way/207693028")
        self.assertEqual(p["origin"],[403.913978,13.701,240.846056])
        self.assertEqual(p["site"]["frontage"]["street"],"North 19th Street")
        self.assertAlmostEqual(p["aprons"][0]["drop"]/p["aprons"][0]["length"],.152333333,6)
        self.assertFalse(any(o["a"]=="exterior" and o["wall"] in ("east","rear") for o in p["openings"]))

    def test_closed_delivery_service(self):
        p=music_hall.compiled()
        self.assertEqual(set(review.audit([p])["scope"]["n19_hall"]["default"]),
                         {"foyer","assembly","cloak","stair","landing","committee","library"})
        delivery=next(o for o in p["openings"] if o["id"]=="cases")
        self.assertEqual(delivery["wall"],"west")
        delivery["state"]="operable"
        with self.assertRaisesRegex(ValueError,"leak"):
            city_plan.validate(p)

    def test_seated_clearance_across_range(self):
        for rows,rise in ((2,4.23),(3,4.41),(3,4.478)):
            p=music_hall.compiled(rows=rows,rise=rise)
            self.assertEqual(city_wallfit.check(p),sight_clearance.check(p))
            city_check.interaction_plan(p)
            self.assertEqual([c["id"] for c in p["searches"]],["dispatch","coats","ledgers"])
            assembly=[f for f in p["fixtures"] if f["id"].startswith("row_")]
            self.assertEqual(len(assembly),rows*4)
            for f in assembly:
                left,_,right,_=_bounds(f)
                self.assertTrue(right < -3.938 or left > -2.554)
            minimum=min(_bounds(f)[0] for f in p["fixtures"] if f["id"].startswith("delegate_"))
            self.assertGreater(minimum-1.88,1.13)
            self.assertGreater(max(f.get("ceiling",0) for f in p["fixtures"] if f["room"]=="assembly"),7.8)

    def test_unsupported_seating_and_rise(self):
        for args in ({"rows":4},{"rows":True},{"rise":4.9}):
            with self.assertRaisesRegex(ValueError,"section"):
                music_hall.compiled(**args)
