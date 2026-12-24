"""Replay full and closed two-storey houses on the original study parcels."""
from collections import Counter
from copy import deepcopy
from importlib.util import find_spec
import unittest

from . import city_check, review, row_house_sites, site_program
from .plan import ROOT


GIS=all(find_spec(key) for key in ("numpy","shapely","scipy","rasterio","pyproj"))
DATA=(ROOT/"temp/puas/streets.bin").exists() and (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists()


def brief(m,index=0):
    return dict(id="residence_"+str(index),title="Booker House",seed=83722+index,
                parcel=m["parcel_id"],fit=dict(upper_rise=3.49))


@unittest.skipUnless(GIS and DATA,"requires survey")
class RowHouseSites(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.sites={k:survey.resolve(k,upper_rise=3.49) for k,b in survey._briefs.items()
                   if b["family"]=="row_house" and b["group"] not in ("Main at 18th","Cary at 13th")}

    def test_briefs(self):
        self.assertEqual(len(self.sites),16)
        programs=[]
        for i,m in enumerate(self.sites.values()):
            before=deepcopy(m)
            b=brief(m,i)
            if m["parcel_id"]=="way/207711425":
                with self.assertRaisesRegex(ValueError,"split level"):
                    row_house_sites.program(m,b)
                continue
            p=row_house_sites.program(m,b)
            self.assertEqual(before,m)
            site_program.validate_fit(p,m,b)
            city_check.interaction_plan(p)
            self.assertTrue(all(o["wall"] not in p["party"] for o in p["openings"] if o["a"]=="exterior"))
            if m["entry"]:
                self.assertAlmostEqual(p["spawn"][0],m["entry"]["offset_m"])
                self.assertEqual(p["loot_table"],"house_kitchen")
                self.assertTrue(all(r["reachable"] and r["id"] in p["views"] for r in p["rooms"]))
                self.assertTrue(all(f["id"] not in ("wc","basin","shower") for f in p["fixtures"]))
                self.assertTrue({"wc","basin","shower"}<={f["id"] for f in p["joinery"]})
            else:
                self.assertFalse(p["fixtures"] or p["joinery"] or p["aprons"] or p["searches"])
                self.assertTrue(all(o["state"]=="sealed" for o in p["openings"] if o["kind"]=="door"))
            programs.append(p)
        self.assertEqual(Counter(p["access"] for p in programs),{"inaccessible":9,"full":6})
        self.assertEqual({p["row"]["hand"] for p in programs if p["aprons"]},{-1,0,1})
        self.assertEqual(review.audit(programs)["remaining_city"],review.CITY)

    def test_central(self):
        m=self.sites["way/207719000"]
        p=row_house_sites.program(m,brief(m))
        self.assertEqual(p["row"]["front_bands"],2)
        self.assertFalse(p["row"]["deep"])
        self.assertIn("study",p["views"])
        self.assertNotIn("rear_room",p["views"])

    def test_side(self):
        m=self.sites["way/207711419"]
        p=row_house_sites.program(m,brief(m))
        self.assertEqual(p["row"]["hand"],-1)
        self.assertTrue(p["row"]["deep"])
        self.assertIn("rear_room",p["views"])
        self.assertNotIn("study",p["views"])

    def test_stance(self):
        m=self.sites["way/207711419"]
        p=row_house_sites.program(m,brief(m))
        s=p["searches"][0]
        s["stand"]=next(f["at"][::2] for f in p["fixtures"] if f["id"]==s["fixture"])
        with self.assertRaises(ValueError):
            row_house_sites.check(p)

    def test_toe(self):
        m=deepcopy(self.sites["way/207719000"])
        m["entry"]["toe_m"][1]=.12
        with self.assertRaisesRegex(ValueError,"threshold"):
            row_house_sites.program(m,brief(m))


if __name__=="__main__":
    unittest.main()
