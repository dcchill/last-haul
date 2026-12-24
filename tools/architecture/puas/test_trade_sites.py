"""Repeat the paired warehouse frames and both public-return stairs."""
from copy import deepcopy
import unittest
from .test_site_frame import GIS, RESTORED
from . import city_check, city_wallfit, site_program, sight_clearance
from . import loft_conversion_sites as loft, corner_store_sites as grocer


@unittest.skipUnless(GIS and RESTORED,"restore survey and use tools/geo requirements")
class IndustrialSites(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.warehouse=[survey.resolve("way/"+str(i)) for i in (207771797,207771785,225274634)]
        cls.stores=[survey.resolve("way/"+str(i)) for i in (207710039,207696487,225586222)]

    def check(self,module,q,trade):
        self.assertNotIn(q["proposal"]["group"],{"Main at 18th","Cary at 13th"})
        b=dict(parcel=q["parcel_id"],trade=trade,title="Old Mill",id="old_mill",seed=13152)
        old=deepcopy((b,q))
        p=module.program(q,b)
        self.assertEqual(old,(b,q))
        city_check.interaction_plan(p)
        city_wallfit.check(p)
        sight_clearance.check(p)
        site_program.validate_fit(p,q,b)
        site_program.check_views(p,module.views(p))
        self.assertEqual(p,module.program(q,b))
        with self.assertRaises(ValueError):
            module.program(q,b|dict(parcel="way/1"))
        with self.assertRaises(ValueError):
            module.program(q,b|dict(pitch=.1))
        self.assertTrue(all(o["wall"] not in p["party"] for o in p["openings"] if o["a"]=="exterior"))
        return p

    def test_mirrored_press(self):
        hands=set()
        for q in self.warehouse:
            for trade in loft.TRADES:
                with self.subTest(parcel=q["parcel_id"],trade=trade):
                    p=self.check(loft,q,trade)
                    hands.add(p["former"]["hand"])
                    self.assertEqual(len(p["searches"]),3)
                    self.assertEqual(len(p["floors"]),q["proposal"]["proposed_storeys"])
        self.assertEqual(hands,{-1,1})

    def test_corner_returns(self):
        installations=set()
        for q in self.stores:
            for trade in grocer.USES:
                with self.subTest(parcel=q["parcel_id"],trade=trade):
                    p=self.check(grocer,q,trade)
                    installations.add((p["return_wall"],p["deep"]))
                    self.assertEqual(len(p["searches"]),3 if p["deep"] else 2)
                    objects=[f["asset"] for f in p["fixtures"]]
                    self.assertLessEqual(objects.count("market/low_bay")+objects.count("market/wall_bay"),18)
                    self.assertEqual(objects.count("market/till"),1)
        self.assertEqual(installations,{("east",True),("west",True),("west",False)})
