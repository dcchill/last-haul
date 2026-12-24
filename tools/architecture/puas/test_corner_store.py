"""Corner return, contact atlas, secret loft and Deane prep regressions."""
from unittest import TestCase
from unittest.mock import patch
from . import city_plan, city_wallfit, city_furnish, corner_store, corner_furnish


class Corners(TestCase):
    def test_deane_towel_cannot_share_utility_panel(self):
        p=city_plan.compile_plan()
        self.assertGreater(city_wallfit.check(p),0)
        next(f for f in p["fixtures"] if f["id"]=="towels")["at"][2]=-14.23
        with patch.object(city_furnish,"PREP_FEED",(-3.187,-14.378,1)):
            with self.assertRaisesRegex(ValueError,"overlaps towels"):
                city_furnish.prep_clearance(p)

    def test_panel_must_clear_cupboard(self):
        p=city_plan.compile_plan()
        with patch.object(city_furnish,"PREP_FEED",(-3.187,-13.83,1)):
            with self.assertRaisesRegex(ValueError,"overlaps pantry"):
                city_furnish.prep_clearance(p)

    def test_transverse_bays(self):
        p=corner_store.compiled()
        self.assertGreater(city_wallfit.check(p),0)
        self.assertEqual(set(s["room"] for s in p["searches"]),{"office","blend","receiving"})
        p["fixtures"].pop(0)
        with self.assertRaisesRegex(ValueError,"atlas"):
            corner_furnish.check(p)

    def test_lease_stays_closed(self):
        p=corner_store.compiled()
        next(o for o in p["openings"] if o["id"]=="tenant")["state"]="operable"
        with self.assertRaisesRegex(ValueError,"leak"):
            city_plan.validate(p)

    def test_entry_and_sink(self):
        p=corner_store.compiled()
        o=next(o for o in p["openings"] if o["id"]=="show_0")
        o["width"]=2.761
        with self.assertRaisesRegex(ValueError,"sill across entry"):
            corner_furnish.check(p)
        o["width"]=1.94
        next(f for f in p["fixtures"] if f["id"]=="pantry")["stock"].pop(0)
        with self.assertRaisesRegex(ValueError,"loose appliance lead"):
            corner_furnish.check(p)

    def test_pier_head_registration(self):
        for q in (1.173,1.245,1.31):
            p=corner_store.program(bevel=q)
            self.assertEqual(p["party"],{"east":"way/207696495","rear":"way/207696517"})
            self.assertFalse(any(o["wall"] in p["party"] and o["a"]=="exterior" for o in p["openings"]))
            for r in p["walls"]:
                if r["id"] in ("flat_front","studio_front"):
                    self.assertAlmostEqual(r["x"]-r["span"]*.5,-p["width"]*.5+q)
                if r["id"] in ("flat_west","studio_west"):
                    self.assertAlmostEqual(r["z"]+r["span"]*.5,-q)
        with self.assertRaisesRegex(ValueError,"unreviewed"):
            corner_store.program(bevel=1.99)
