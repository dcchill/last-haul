"""Site fit, household reach, and threshold regressions for private Franklin."""
from copy import deepcopy
from importlib.util import find_spec
import json
import unittest

from . import row_house as house, row_house_study, row_house_furnish, city_check, city_wallfit, sight_clearance
from .plan import ROOT
from .review import audit

GIS=all(find_spec(k) for k in ("numpy","shapely","scipy","rasterio","pyproj"))
DATA=(ROOT/"temp/puas/streets.bin").exists() and (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists()


class Schedules(unittest.TestCase):
    def test_no_pilot_claims(self):
        r=json.loads(row_house_study.OUTPUT.read_text())
        self.assertEqual(len({s["site"] for s in r["sections"]}),16)
        self.assertEqual(r["access"],{"full":6,"conditional":1,"inaccessible":9})
        for s in r["sections"]:
            self.assertNotIn("id",s)
            self.assertEqual(len(s["levels"]),2)
            self.assertEqual(bool(s["entry"]),s["access"]!="inaccessible")
            self.assertEqual(bool(s["condition"]),s["access"]=="conditional")
            self.assertGreaterEqual(s["stair_rect"][2]-s["stair_rect"][0],1.2)
            self.assertGreaterEqual(s["bay_width_m"],2.7)
        split,=[s for s in r["sections"] if "split floor" in s["review"]]
        self.assertEqual(split["site"],"way/207711425")
        self.assertAlmostEqual(split["levels"][1]["depth_m"]-split["levels"][0]["depth_m"],8.05799)


@unittest.skipUnless(GIS and DATA,"requires restored GIS streets")
class Franklin(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.frame=house.resolve()
        cls.p=house.compiled(cls.frame)

    def test_reclip_all(self):
        self.assertEqual(row_house_study.screening(),json.loads(row_house_study.OUTPUT.read_text()))

    def test_yard(self):
        p=self.p
        self.assertEqual(p["origin"],[294.599368,7.881,164.60373])
        self.assertEqual(p["row"]["entry"]["axis"],2.31372)
        self.assertEqual(p["row"]["grade"]["floor_clearance_m"],[.08052,.63621])
        self.assertGreater(self.frame["courts"]["east"],3)
        self.assertTrue(all(q["wall"]!="west" for q in p["openings"] if q["a"]=="exterior"))
        self.assertAlmostEqual(p["aprons"][0]["drop"]/p["aprons"][0]["steps"],.143)
        with self.assertRaisesRegex(ValueError,"yard"):
            house.resolve(depth=17.3)

    def test_access_and_stances(self):
        p=self.p
        self.assertEqual(len(audit([p])["scope"][house.KEY]["default"]),10)
        self.assertEqual({s["role"] for s in p["searches"]},{"health","personal","provisions","utility","linen"})
        self.assertEqual(city_wallfit.check(p),sight_clearance.check(p))
        city_check.interaction_plan(p)
        for r in p["rooms"]:
            self.assertIn(r["id"],house.VIEWS)
        medicine=next(s for s in p["searches"] if s["id"]=="medicine")
        self.assertLess(medicine["stand"][1],-13.86)
        self.assertGreater(medicine["stand"][0],1.36)
        altered=deepcopy(p)
        altered["searches"][-1]["stand"]=[1.509,-11.915]
        with self.assertRaisesRegex(ValueError,"stance"):
            row_house_furnish.checked(altered)
        moved=deepcopy(p)
        next(f for f in moved["fixtures"] if f["id"]=="medicine")["center"][1]=.494
        with self.assertRaisesRegex(ValueError,"wc against medicine"):
            row_house_furnish.checked(moved)

    def test_wall_fixings(self):
        moved=deepcopy(self.p)
        wc=next(f for f in moved["fixtures"] if f["id"]=="wc")
        wc["at"][0]-=.206
        with self.assertRaisesRegex(ValueError,"WC rail"):
            row_house_furnish.checked(moved)

    def test_span_and_rise(self):
        for w,d,r in ((6.37,15.31,3.30),(6.56,15.94,3.58)):
            f=house.resolve(width=w,depth=d, rise=r)
            p=house.compiled(f,rise=r)
            self.assertEqual(p["width"],w)
            self.assertEqual(p["depth"],d)
            self.assertEqual(p["floors"][1]["y"],r)
            self.assertEqual(city_wallfit.check(p),sight_clearance.check(p))
            city_check.interaction_plan(p)
            taller=house.section(f,rise=r,storeys=3)
            self.assertEqual(len(taller["levels"]),3)
            self.assertEqual(taller["levels"][1]["stair_to_next"],"return")

    def test_invalid_entry(self):
        f=deepcopy(self.frame)
        f["entry"]["toe_m"]=[-.004,.046]
        with self.assertRaisesRegex(ValueError,"threshold"):
            house.program(f)
        for kw in (dict(storeys=True),dict(rise=2.8),dict(rise=4.1)):
            with self.assertRaisesRegex(ValueError,"section"):
                house.section(self.frame,**kw)
