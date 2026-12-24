"""Offices in independent survey frames, including Branch Assay's vault jamb."""
from copy import deepcopy
from itertools import product
import unittest
from . import city_check, city_wallfit, furnish, office_sites, sight_clearance, site_program
from .test_site_frame import GIS, RESTORED


SITES=(1468587128,207693037,207693043,207771788,207771810,224759552,
       225102325,225102328,225274633,263127149,263127151,266954805)


@unittest.skipUnless(GIS and RESTORED,"restore survey and use tools/geo requirements")
class OfficeSites(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.frames={way:survey.resolve(f"way/{way}") for way in SITES}

    def brief(self,way,trade="exchange"):
        frame=self.frames[way]
        brief=dict(id="office_test",parcel=frame["parcel_id"],seed=21987,title="Rook & Moss",trade=trade)
        if frame["proposal"]["proposed_access"]=="conditional":
            brief["credential"]=dict(source="main_1801",fixture="till",**{"pass":"Office pass"})
        return brief

    def test_fits(self):
        sections=set()
        for way,trade in product(SITES,office_sites.USES):
            with self.subTest(way=way,trade=trade):
                frame=self.frames[way]
                self.assertNotIn(frame["proposal"]["group"],("Main at 18th","Cary at 13th"))
                brief=self.brief(way,trade)
                old=deepcopy((frame,brief))
                p=office_sites.program(frame,brief)
                self.assertEqual(old,(frame,brief))
                site_program.validate_fit(p,frame,brief)
                site_program.check_views(p,office_sites.views(p))
                city_wallfit.check(p)
                sight_clearance.check(p)
                city_check.interaction_plan(p)
                sections.add(p["section"])
                self.assertTrue(any(s["id"]=="claims_window" and "terminal" in s for s in p["fixtures"]))
                if p["section"]=="through":
                    door=next(o for o in p["openings"] if o["id"]=="filing")
                    x,y,z=door["at"]
                    h=door["width"]/2+.15
                    for f in p["fixtures"]:
                        if "size" in f:
                            self.assertFalse(furnish._intersects(furnish._bounds(f),[x-h,z-.85,x+h,z+.85]),f["id"])
        self.assertEqual(sections,{"cross","through","row"})

    def test_constrained_changes(self):
        way=225102325
        frame,brief=self.frames[way],self.brief(way)
        p=office_sites.program(frame,brief)
        other=office_sites.program(frame,brief|{"pitch":2.46})
        self.assertNotEqual(p["axes"],other["axes"])
        self.assertEqual(p["fixtures"],other["fixtures"])
        self.assertEqual(p,office_sites.program(frame,brief))
        for key,value in (("parcel","way/1"),("trade","nursery"),("pitch",1.01),("access","full")):
            with self.assertRaises(ValueError):
                office_sites.program(frame,brief|{key:value})
        del brief["credential"]
        with self.assertRaises(ValueError):
            office_sites.program(frame,brief)
