"""Joint checks for surveyed trade floors, rear leases and warehouse yards."""
import unittest
from copy import deepcopy
from itertools import product
from . import city_check, city_wallfit, market_hall_sites, sight_clearance, site_program
from .test_site_frame import GIS, RESTORED

SITES=(301428791,301428793,207703636)
FITS=((23.31,21.77),(19.43,18.57),(21.75,20.84))


@unittest.skipUnless(GIS and RESTORED,"restore survey and use tools/geo requirements")
class ExchangeTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.frames=[survey.resolve(f"way/{way}",width=w,depth=d)
                    for way,(w,d) in product(SITES,FITS)]

    def test_fits(self):
        counts=set()
        for frame,trade in product(self.frames,market_hall_sites.TRADES):
            with self.subTest(parcel=frame["parcel_id"],trade=trade,width=frame["width"]):
                self.assertNotIn(frame["proposal"]["group"],("Main at 18th","Cary at 13th"))
                brief=dict(id="governor_food",title="Governor Market",trade=trade,
                           parcel=frame["parcel_id"],seed=230626)
                old=deepcopy((frame,brief))
                p=market_hall_sites.program(frame,brief)
                self.assertEqual(old,(frame,brief))
                site_program.validate_fit(p,frame,brief)
                site_program.check_views(p,market_hall_sites.views(p))
                city_wallfit.check(p)
                sight_clearance.check(p)
                city_check.interaction_plan(p)
                traders={f["trade"] for f in p["fixtures"] if f["asset"]=="joinery/vendor"}
                self.assertEqual(len(traders),2*p["market"]["bays"])
                if trade=="cooperative":
                    self.assertTrue({"bread","pots"}.issubset(traders))
                fittings={f["id"]:f for f in p["fixtures"]}
                tickets={t["id"]:t["cards"] for t in p["notices"]}
                if trade=="cooperative":
                    self.assertIn("packing",fittings)
                    self.assertIn("dry",fittings)
                    self.assertNotIn("cooler",fittings)
                    self.assertIn("BOWLS",tickets["slips"][0])
                    self.assertEqual(fittings["ledger"]["yaw"],180)
                if trade=="garden":
                    self.assertIn("cooler",fittings)
                    self.assertIn("reserve",fittings)
                    self.assertIn("APPLE",tickets["slips"][2])
                    self.assertEqual(fittings["ledger"]["yaw"],-90)
                counts.add(len(traders))
        self.assertEqual(counts,{2,4})

    def test_lose_the_yard(self):
        f=deepcopy(self.frames[0])
        b=dict(id="governor_food",title="Governor Market",trade="garden",parcel=f["parcel_id"],seed=230626)
        self.assertEqual(market_hall_sites.program(f,b),market_hall_sites.program(f,b))
        f["party_walls"].append(dict(wall="rear",ground=dict(end_gaps_m=[1.6,2.4])))
        with self.assertRaisesRegex(ValueError,"cart yard"):
            market_hall_sites.program(f,b)
