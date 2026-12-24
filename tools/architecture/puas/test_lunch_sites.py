"""Exercise the independent restaurant studies through the real GIS and source catalogs."""
from copy import deepcopy
from importlib.util import find_spec
from itertools import product
import unittest

from . import city_check, lunch_sites, site_program
from .lunch_furnish import LevelRoom
from .lunch_sites_furnish import validate
from .review import audit


OUTSIDE=(365615565,207693030,823768827,207710038,207696523,207696509,225586219,207703637,225274642,225274635)


def brief(way,trade="grill",**params):
    return dict(id="sample_room",title="Stone Lane Grill",seed=180278,parcel=f"way/{way}",trade=trade,**params)


def support(p,key):
    return next(v for v in p["fixtures"] if v["id"]==key)


@unittest.skipUnless(find_spec("shapely") and find_spec("numpy"),"use GIS environment to prove survey fits")
class LunchSites(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        cls.survey=SiteFrames()
        cls.frames={way:cls.survey.resolve(f"way/{way}") for way in OUTSIDE}

    def trial(self,way,trade="grill",**params):
        b=brief(way,trade,**params)
        f=self.frames[way]
        self.assertNotIn(f["proposal"]["group"],("Main at 18th","Cary at 13th"))
        before=deepcopy((f,b))
        p=lunch_sites.program(f,b)
        self.assertEqual(before,(f,b))
        site_program.validate_fit(p,f,b)
        site_program.check_views(p,lunch_sites.views(p))
        city_check.interaction_plan(p)
        self.assertFalse(any(o["a"]=="exterior" and o["wall"] in p["party"] for o in p["openings"]))
        self.assertEqual(len(p["searches"]),{"inaccessible":0,"partial":2,"full":3}[p["access"]])
        self.assertEqual([r["id"] for r in p["rooms"] if r["reachable"] and r["floor"]=="club"]!=[],
                         p["access"]=="full")
        return p

    def test_occupations(self):
        for way,trade in product(OUTSIDE,lunch_sites.MENU):
            with self.subTest(way=way,trade=trade):
                self.trial(way,trade)

    def test_structural_changes(self):
        rows=[]
        for way,trade in zip(OUTSIDE,["grill","coffee","bakery","tea","grill"]):
            p=self.trial(way,trade)
            p["id"]="trial_"+str(way)
            rows.append(p)
        report=audit(rows)
        for field in ("mass","structure","facade","layout","occupation","fittings"):
            self.assertGreaterEqual(len({v[field] for v in report["signatures"].values()}),4,field)
        self.assertGreater(support(rows[0],"till")["at"][0],0)
        self.assertLess(support(rows[1],"till")["at"][0],0)
        self.assertTrue(any(o["wall"]=="east" for o in rows[1]["openings"]))
        self.assertEqual(rows[2]["fixtures"],[])

    def test_stable_edits(self):
        before=self.trial(207693030,"coffee")
        after=self.trial(207693030,"coffee",rise=3.874,split=8.164)
        self.assertEqual(after,self.trial(207693030,"coffee",rise=3.874,split=8.164))
        self.assertNotEqual(before["floors"],after["floors"])
        self.assertNotEqual(before["rooms"],after["rooms"])
        for field in ("openings","rooms","searches","fixtures"):
            self.assertEqual([o["id"] for o in before[field]],[o["id"] for o in after[field]])
        self.assertEqual(before["spawn"],after["spawn"])
        reduced=self.trial(207693030,"coffee",split=7.857)
        for key in ("kitchen","wash"):
            self.assertEqual(*([v["id"] for v in row["fixtures"] if v["room"]==key]
                               for row in (before,reduced)))
        self.assertNotEqual(len(before["fixtures"]),len(reduced["fixtures"]))

    def test_brief_errors(self):
        way=365615565
        for args in ({"split":12.982},{"courses":False},{"rise":float("nan")},{"trade":"bar"},
                     {"id":"../copy"},{"access":"partial"},{"seed":-1},{"seed":True},{"width":6.9},
                     {"history":"X"},{"title":"123"},{"parcel":"way/20999999"}):
            with self.subTest(args=args),self.assertRaises(ValueError):
                lunch_sites.program(self.frames[way],dict(brief(way),**args))
        for k,v in (("survey_sha256","bogus"),("radius",1),("depth",1),("entry",None)):
            with self.assertRaises(ValueError):
                lunch_sites.program(dict(self.frames[way],**{k:v}),brief(way))

    def test_lost_datum(self):
        for kind in ("stock","search","prop"):
            p=self.trial(365615565)
            if kind=="search":p["searches"][1]["stand"][0]+=.5
            if kind=="stock":support(p,"pantry")["stock"][0][2]+=.24
            if kind=="prop":support(p,"pantry")["at"][0]-=20.
            rooms={r["id"]:LevelRoom(p,r) for r in p["rooms"] if r["reachable"]}
            with self.assertRaises(ValueError):
                validate(p,rooms)
