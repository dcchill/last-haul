"""Private lodging regressions on two very different surveyed grades."""
import unittest
from copy import deepcopy
from . import boarding_house_sites as lodging,site_program
from .test_site_frame import GIS, RESTORED


@unittest.skipUnless(GIS and RESTORED,"restore survey and use tools/geo requirements")
class Pension(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.sites=[survey.resolve("way/225274632",depth=24.06),survey.resolve("way/207703635",depth=36.52)]

    def test_boards(self):
        for frame in self.sites:
            self.assertNotIn(frame["proposal"]["group"],("Main at 18th","Cary at 13th"))
            for trade in lodging.USES:
                b=dict(parcel=frame["parcel_id"],id="north_rooms",trade=trade,title="Soundings",number=339,seed=401819)
                before=deepcopy(frame)
                p=lodging.program(frame,b)
                self.assertEqual(before,frame)
                self.assertEqual(p,lodging.program(frame,b))
                site_program.validate_fit(p,frame,b)
                site_program.check_views(p,lodging.views(p))
                m=p["lodging"]
                for o in p["openings"]:
                    if o["wall"]=="front" and o["floor"]=="rooms_1":
                        self.assertGreater(abs(o["u"]-m["blade"]),o["width"]/2+.4)
                    if o["a"]=="exterior":
                        self.assertNotIn(o["wall"],p["party"])
                        self.assertFalse(o["kind"]=="door" and o["wall"]=="rear")
                self.assertFalse(any(r["reachable"] for r in p["rooms"]))
                self.assertNotEqual(*m["boots"])
                self.assertLess(m["canopy"]+.64,frame["site"]["frontage"]["gap_m"])
                with self.assertRaises(ValueError):
                    lodging.program(frame,b|{"trade":"flats"})
                with self.assertRaises(ValueError):
                    lodging.program(frame,b|{"bays":10})
