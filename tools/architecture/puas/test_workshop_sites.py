"""Exercise measured workshops with all four proposed access classes."""
from collections import Counter
from copy import deepcopy
from importlib.util import find_spec
import unittest

from . import city_check, city_credentials, review, site_program, workshop_sites
from .plan import ROOT


GIS=all(find_spec(key) for key in ("numpy","shapely","scipy","rasterio","pyproj"))
DATA=(ROOT/"temp/puas/streets.bin").exists() and (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists()


def brief(m,index=0):
    b=dict(id="factory_"+str(index),title="Mills & Co",seed=12123+index,parcel=m["parcel_id"],
           trade=list(workshop_sites.TRADES)[index%3],fit=dict(upper_rise=4.18))
    if m["proposal"]["need"]:
        b.update(credential={"source":"main_1801","fixture":"till","pass":"Repair order"})
    return b


@unittest.skipUnless(GIS and DATA,"requires survey")
class WorkshopSites(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.sites={k:survey.resolve(k,upper_rise=4.18) for k,b in survey._briefs.items()
                   if b["family"]=="workshop" and b["group"] not in ("Main at 18th","Cary at 13th")}

    def test_briefs(self):
        self.assertEqual(len(self.sites),14)
        results=[]
        for i,m in enumerate(self.sites.values()):
            b=brief(m,i)
            if m["issues"]:
                with self.assertRaisesRegex(ValueError,"grade"):
                    workshop_sites.program(m,b)
                continue
            before=deepcopy(m)
            p=workshop_sites.program(m,b)
            self.assertEqual(before,m)
            site_program.validate_fit(p,m,b)
            city_check.interaction_plan(p)
            if m["entry"]:
                self.assertAlmostEqual(p["spawn"][0],m["entry"]["offset_m"])
                self.assertEqual(p["loot_table"],"tool_cabinet")
                self.assertEqual(len(p["searches"]),3)
                self.assertEqual(sum("operator" in item for item in p["fixtures"]),1)
            results.append(p)
        self.assertEqual(Counter(p["access"] for p in results),
                         {"inaccessible":2,"partial":2,"full":1,"conditional":3})
        self.assertEqual({p["plant"]["type"] for p in results},
                         {"day bay","bench loft","twin shed","closed depot"})
        self.assertEqual(review.audit(results)["remaining_city"],review.CITY)

    def test_deep_plant(self):
        m=self.sites["way/365615566"]
        p=workshop_sites.program(m,brief(m))
        self.assertEqual(city_credentials.route(p)["source"],"main_1801")
        self.assertIn("shipping",p["views"])
        self.assertLess(p["plant"]["loft"],p["depth"]*.51)
        self.assertEqual(p["stairs"][0]["state"],"open")
        self.assertTrue(all(r["reachable"] for r in p["rooms"]))
        self.assertTrue(all(o["wall"] not in p["party"] for o in p["openings"] if o["a"]=="exterior"))

    def test_missing_key(self):
        m=self.sites["way/207696490"]
        b=brief(m)
        del b["credential"]
        with self.assertRaisesRegex(ValueError,"credential"):
            workshop_sites.program(m,b)

    def test_lease(self):
        m=self.sites["way/225586216"]
        p=workshop_sites.program(m,brief(m))
        self.assertEqual(p["stairs"][0]["state"],"sealed")
        self.assertEqual(set(r["id"] for r in p["rooms"] if r["reachable"]),{"intake","parts","work"})
        self.assertTrue(p["plant"]["posts"])
        self.assertGreaterEqual(sum(o["id"].startswith("shutter_") for o in p["openings"]),2)
        self.assertEqual(p["plant"]["hand"],1)

    def test_locked(self):
        m=self.sites["way/365615562"]
        p=workshop_sites.program(m,brief(m))
        self.assertNotIn("spawn",p)
        self.assertFalse(p["fixtures"] or p["searches"] or p["aprons"])
        self.assertTrue(all(o["state"]=="sealed" for o in p["openings"] if o["kind"]=="door"))
        self.assertIn("steps",p["plant"])

    def test_door(self):
        m=deepcopy(self.sites["way/207696515"])
        m["entry"]["toe_m"][1]=.12
        with self.assertRaisesRegex(ValueError,"approach"):
            workshop_sites.program(m,brief(m))

    def test_placement(self):
        m=self.sites["way/207696498"]
        p=workshop_sites.program(m,brief(m))
        s=p["searches"][0]
        item=next(f for f in p["fixtures"] if f["id"]==s["fixture"])
        s["stand"]=item["at"][::2]
        with self.assertRaises(ValueError):
            workshop_sites.check(p)


if __name__=="__main__":
    unittest.main()
