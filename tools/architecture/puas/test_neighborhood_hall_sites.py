"""Independent grade, archive, hall and membership checks on the original proposals."""
from collections import Counter
from copy import deepcopy
from importlib.util import find_spec
import unittest

from . import city_check, city_credentials, review, site_program
from . import neighborhood_hall_sites as halls
from .plan import ROOT


GIS=all(find_spec(key) for key in ("numpy","shapely","scipy","rasterio","pyproj"))
DATA=(ROOT/"temp/puas/streets.bin").exists() and (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists()


def brief(m,index=0):
    b=dict(id="society_"+str(index),title="Lytle Hall",seed=112652+index,parcel=m["parcel_id"],
           association=list(halls.ASSOCIATIONS)[index%2],fit=dict(upper_rise=4.21))
    if m["proposal"]["need"]:
        b.update(credential={"source":"main_1801","fixture":"till","pass":"Association card"})
    return b


@unittest.skipUnless(GIS and DATA,"requires survey")
class HallSites(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.sites={k:survey.resolve(k,upper_rise=4.21) for k,b in survey._briefs.items()
                   if b["family"]=="neighborhood_hall" and b["group"] not in ("Main at 18th","Cary at 13th")}

    def test_grade(self):
        self.assertEqual(len(self.sites),6)
        programs=[]
        for i,m in enumerate(self.sites.values()):
            before=deepcopy(m)
            b=brief(m,i)
            if "undercroft review" in m["issues"]:
                with self.assertRaisesRegex(ValueError,"grade"):
                    halls.program(m,b)
                continue
            p=halls.program(m,b)
            self.assertEqual(before,m)
            site_program.validate_fit(p,m,b)
            city_check.interaction_plan(p)
            self.assertTrue(all(o["wall"] not in p["party"] for o in p["openings"] if o["a"]=="exterior"))
            self.assertAlmostEqual(p["spawn"][0],m["entry"]["offset_m"])
            self.assertTrue(all(r["id"] in p["views"] for r in p["rooms"] if r["reachable"]))
            self.assertEqual({q["id"] for q in p["searches"]},{"coats","ledgers","dispatch"})
            self.assertEqual(p["loot_table"],"filing_drawer")
            programs.append(p)
        self.assertEqual(Counter(p["access"] for p in programs),{"partial":2,"conditional":2})
        self.assertEqual({p["hall"]["hand"] for p in programs},{-1,1})
        self.assertEqual(review.audit(programs)["remaining_city"],review.CITY)

    def test_short(self):
        m=self.sites["way/207711421"]
        p=halls.program(m,brief(m))
        self.assertEqual(p["aprons"][0]["length"],5)
        self.assertEqual(p["stairs"][0]["state"],"sealed")
        self.assertNotIn("committee",p["views"])
        self.assertEqual(p["hall"]["rows"],3)
        self.assertGreater(p["hall"]["axis"],0)

    def test_reader(self):
        m=self.sites["way/207718999"]
        p=halls.program(m,brief(m,1))
        self.assertEqual(p["stairs"][0]["state"],"open")
        self.assertIn("reading",p["views"])
        self.assertIn("committee",p["views"])
        self.assertEqual(p["hall"]["rows"],6)
        self.assertEqual(city_credentials.route(p)["portal"],"porch")
        self.assertLess(p["hall"]["axis"],0)
        self.assertTrue(all(r["reachable"] for r in p["rooms"]))

    def test_no_key(self):
        m=self.sites["way/207696511"]
        b=brief(m)
        del b["credential"]
        with self.assertRaisesRegex(ValueError,"credential"):
            halls.program(m,b)

    def test_archive(self):
        m=self.sites["way/207718999"]
        p=halls.program(m,brief(m))
        handle=next(q for q in p["searches"] if q["id"]=="ledgers")
        handle["stand"]=next(f["at"][::2] for f in p["fixtures"] if f["id"]=="bureau")
        with self.assertRaises(ValueError):
            halls.check(p)


if __name__=="__main__":
    unittest.main()
