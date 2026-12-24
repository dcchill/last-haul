"""Survey and aperture regression for the two private walk-up studies."""
import csv
from importlib.util import find_spec
import unittest

from .apartments import bents, court, veranda
from .city_plan import ROOT, validate
from .review import audit
from .walkup import compiled


class ApartmentTests(unittest.TestCase):
    def test_survey_and_brief(self):
        with (ROOT/"Documentation/Architecture/Richmond/proposal.csv").open() as stream:
            rows={r["site"]:r for r in csv.DictReader(stream)}
        for p in (veranda(),court()):
            r=rows[p["parcel_id"]]
            self.assertNotIn(r["group"],("Main at 18th","Cary at 13th"))
            self.assertEqual((r["family"],r["proposed_access"]),("walkup","inaccessible"))
            self.assertEqual(len(p["floors"]),int(r["proposed_storeys"]))
            self.assertEqual(p["site"]["frontage"]["street"],r["street"])
            self.assertIn(r["shared_edge"],p["party"].values())
            self.assertFalse(any(o["a"]=="exterior" and o["wall"] in p["party"] for o in p["openings"]))

    def test_private(self):
        for p in (court(),veranda()):
            self.assertTrue(all(o["state"] in ("sealed","glazed") for o in p["openings"]))
            self.assertFalse(any(r["reachable"] for r in p["rooms"]))
            self.assertFalse(any(p[k] for k in ("fixtures","loot_table","searches","objectives","aprons")))
            self.assertFalse("spawn" in p)
            for e in p["lease"]["entries"]:
                door,=[o for o in p["openings"] if o["kind"]=="door" and o["wall"]=="front"
                       and o["a"]=="exterior" and abs(o["u"]-e["axis"])<1e-5]
                self.assertLess(e["drop"]/e["steps"],.19)
                door["state"]="operable"
                with self.assertRaises(ValueError):
                    validate(p)
                door["state"]="sealed"

    def test_structure(self):
        plans=[compiled(),veranda(),court()]
        sig=audit(plans)["signatures"]
        self.assertTrue(all(p["archetype"]=="walkup/1" for p in plans))
        for key in ("structure","mass","facade","layout"):
            self.assertEqual(len({q[key] for q in sig.values()}),3)
        self.assertEqual(len(court()["stairs"]),2)
        self.assertEqual(len(veranda()["stairs"]),1)

    def test_balcony_ends(self):
        for n in (3,4):
            p=veranda(bays=n)
            posts=p["lease"]["bents"]
            self.assertEqual((posts[0],posts[-1]),(4.769,29.79796))
            self.assertTrue(all(2.1<b-a<=4.5 for a,b in zip(posts,posts[1:])))
            entry,=[o for o in p["openings"] if o["id"]=="street_return"]
            entry["at"][2]=-2.8
            self.assertEqual(bents(p),posts)
            entry["a"]="exterior"
            with self.assertRaises(ValueError):
                bents(p)

    def test_variation(self):
        for h in (3.224,3.594):
            for make in (veranda,court):
                self.assertEqual(make(rise=h),make(rise=h))
            for span in (2.66,3.144):
                self.assertEqual(len(court(rise=h,spread=span)["rooms"]),18)
            for b in (3,4):
                self.assertEqual(len(veranda(rise=h,bays=b)["rooms"]),4*(2+b))

    def test_invalid(self):
        for make in (veranda,court):
            for h in (None,3.22,3.6,float("nan"),True,"3.35"):
                with self.assertRaises(ValueError):
                    make(rise=h)
        for n in (True,3.0,2,5):
            with self.assertRaises(ValueError):
                veranda(bays=n)
        for span in (False,2.551,3.15,float("inf")):
            with self.assertRaises(ValueError):
                court(spread=span)

    @unittest.skipUnless(find_spec("shapely") and find_spec("numpy"),"requires the GIS interpreter")
    def test_frame(self):
        from .site_frame import SiteFrames
        frames=SiteFrames()
        for p in (court(),veranda()):
            q=frames.resolve(p["parcel_id"])
            for k in ("origin","yaw","width","depth","survey_sha256"):
                self.assertEqual(p[k],q[k])
            self.assertEqual(p["site"]["footprint"],q["site"]["footprint"])
            self.assertGreater(p["lease"]["foundation"],max(q["grade"]["floor_clearance_m"]))


if __name__=="__main__":
    unittest.main()
