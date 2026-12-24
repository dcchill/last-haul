"""Regression gates for the two private loft conversions and their furnishings."""
from copy import deepcopy
import csv
from importlib.util import find_spec
from itertools import product
import unittest

from .city_check import interaction_plan
from .city_plan import ROOT, validate
from .city_wallfit import check as mounted
from .loft_conversion import compiled
from .loft_variants import cask, colter
from .loft_variants_furnish import check, fit
from .review import audit
from .sight_clearance import check as visible


class LoftTests(unittest.TestCase):
    def test_program(self):
        with (ROOT/"Documentation/Architecture/Richmond/proposal.csv").open() as stream:
            rows={r["site"]:r for r in csv.DictReader(stream)}
        for make, count, upper in ((cask,10,True),(colter,3,False)):
            p=make()
            row=rows[p["parcel_id"]]
            self.assertEqual(row["family"],"loft_conversion")
            self.assertNotIn(row["group"],("Main at 18th","Cary at 13th"))
            self.assertEqual(row["street"],p["site"]["frontage"]["street"])
            self.assertEqual(int(row["proposed_storeys"]),len(p["floors"]))
            self.assertEqual((row["proposed_access"],p["access"]),("partial","partial"))
            self.assertIn(row["shared_edge"],p["party"].values())
            self.assertTrue(p["review_only"])
            self.assertFalse(any(o["a"]=="exterior" and o["wall"] in p["party"] for o in p["openings"]))
            self.assertEqual(sum(r["reachable"] for r in p["rooms"]),count)
            self.assertEqual(sum(s["state"]=="open" for s in p["stairs"]),int(upper))
            self.assertEqual(len(p["searches"]),3)
            self.assertEqual(any(o["at"][1]>4.344 for o in p["searches"]),upper)
            self.assertEqual(make(),p)

    def test_comparison(self):
        variants=[compiled(),cask(),colter()]
        report=audit(variants)
        for key in ("mass","structure","facade","layout","occupation","fittings"):
            self.assertEqual(len({s[key] for s in report["signatures"].values()}),3)

    def test_longitudinal_bays(self):
        for levels, rise in product((3,5),(3.43,3.93)):
            for n, offset in product((7,9),(7.175,7.616)):
                self.check_contacts(colter(levels=levels,rise=rise,bays=n,archive=offset),levels,n)
            for n, x, z in product((5,7),(-1.47,-.893),(7.13,7.67)):
                self.check_contacts(cask(levels=levels,rise=rise,bays=n,divider=x,service=z),levels,n+4)

    def check_contacts(self,p,levels,bays):
        self.assertEqual(len(p["floors"]),levels)
        self.assertEqual(len(p["former"]["returns"]),bays+1)
        self.assertTrue(mounted(p))
        self.assertEqual(mounted(p),visible(p))
        interaction_plan(p)

    def test_frame_limits(self):
        for make in (cask,colter):
            for n in (False,2,4.,6,None):
                with self.assertRaises(ValueError):
                    make(levels=n)
            for h in (True,3.429,"3.5",3.931,float("nan")):
                with self.assertRaises(ValueError):
                    make(rise=h)
        for arg in (dict(divider=-1.48),dict(service=7.68),dict(bays=4),dict(bays=7.)):
            with self.assertRaises(ValueError):
                cask(**arg)
        for arg in (dict(bays=6),dict(bays=10),dict(archive=7.62)):
            with self.assertRaises(ValueError):
                colter(**arg)

    def test_reject_blocked_openings_and_detached_goods(self):
        p=colter()
        for key,attr,value in (("standby","at",[9.066,0,-6.635]),
                               ("depot","operator",[10.89,-4.0]),
                               ("guide","asset","missing/chair"),
                               ("guide","at",[11.659,0,-4.851])):
            q=deepcopy(p)
            next(f for f in q["fixtures"] if f["id"]==key)[attr]=value
            with self.assertRaises(ValueError):
                check(q)
        p=cask()
        with self.assertRaises(ValueError):
            fit(p)
        next(f for f in p["fixtures"] if f["id"]=="hats")["at"][1]-=.27
        with self.assertRaises(ValueError):
            visible(p)

    def test_pulls(self):
        p=cask()
        p["searches"][2]["at"][1]-=4.344
        with self.assertRaises(ValueError):
            check(p)
        p=colter()
        p["searches"][0]["stand"][0]+=.12
        with self.assertRaises(ValueError):
            check(p)
        p=cask()
        next(r for r in p["rooms"] if r["id"]=="bedroom")["reachable"]=False
        with self.assertRaises(ValueError):
            validate(p)

    @unittest.skipUnless(find_spec("shapely") and find_spec("numpy"),"use GIS Python for site replay")
    def test_live_survey(self):
        from .site_frame import SiteFrames
        frames=SiteFrames()
        for p in (cask(),colter()):
            q=frames.resolve(p["parcel_id"])
            for k in ("origin","yaw","width","depth","survey_sha256"):
                self.assertEqual(p[k],q[k])
            self.assertEqual(p["site"]["footprint"],q["site"]["footprint"])
            self.assertGreater(p["former"]["foot"],max(q["grade"]["floor_clearance_m"]))


if __name__=="__main__":
    unittest.main()
