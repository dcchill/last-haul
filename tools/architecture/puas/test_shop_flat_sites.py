"""Measured party-wall parcels, retail inventory and seated work clearances."""
from copy import deepcopy
from importlib.util import find_spec
from itertools import product
import unittest

from . import city_check, shop_flat_sites, site_program
from .shop_flat_sites_furnish import FittedRoom, check


OPEN=(207696489,207696504,207696507,207703619,207703633,207771789,225586243,365615563)
SHUT=(207696495,207711431,207711437,225274636,225361988)
REJECT=(207693031,207693035,207711422,225102316)


def brief(way,trade="chemist",**params):
    return dict(id="sample_shop",title="Orange Terrace",seed=180278,parcel=f"way/{way}",trade=trade,**params)


@unittest.skipUnless(find_spec("shapely") and find_spec("numpy"),"use GIS environment to prove survey fits")
class ShopFlatSites(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.frames={way:survey.resolve(f"way/{way}") for way in OPEN+SHUT+REJECT}

    def trial(self,way,trade="chemist",**params):
        b=brief(way,trade,**params)
        f=self.frames[way]
        self.assertNotIn(f["proposal"]["group"],("Main at 18th","Cary at 13th"))
        before=deepcopy((f,b))
        p=shop_flat_sites.program(f,b)
        self.assertEqual(before,(f,b))
        site_program.validate_fit(p,f,b)
        site_program.check_views(p,shop_flat_sites.views(p))
        city_check.interaction_plan(p)
        self.assertFalse(any(o["a"]=="exterior" and o["wall"] in p["party"] for o in p["openings"]))
        self.assertEqual(len(p["searches"]),{"chemist":3,"stationer":2,"lamps":0,"tailor":0}[trade])
        self.assertEqual({r["floor"] for r in p["rooms"] if r["reachable"]},
                         {"street","flat"} if way in OPEN else set())
        self.assertTrue(any(o["kind"]=="shopfront" and o["b"] in {"sales","display"} for o in p["openings"]))
        return p

    def test_occupations(self):
        for sites,trades in ((OPEN,("chemist","stationer")),(SHUT,("lamps","tailor"))):
            for way,trade in product(sites,trades):
                with self.subTest(way=way,trade=trade):
                    self.trial(way,trade)

    def test_variants(self):
        small=self.trial(365615563)
        broad=self.trial(207696489,"stationer")
        long=self.trial(225586243)
        self.assertEqual([p["service"]["side"] for p in (small,broad)],[-1,1])
        self.assertNotIn("work",[r["id"] for r in small["rooms"]])
        self.assertIn("work",[r["id"] for r in broad["rooms"]])
        self.assertLessEqual({"study","shipping"},{r["id"] for r in long["rooms"]})
        ledger=next(s for s in small["searches"] if s["id"]=="ledger")
        self.assertEqual(ledger["room"],"living")
        self.assertGreater(ledger["at"][1],small["floors"][1]["y"])

    def test_stable_edits(self):
        before=self.trial(207696489,"stationer",split=18.22)
        after=self.trial(207696489,"stationer",rise=3.874,split=18.05)
        self.assertEqual(after,self.trial(207696489,"stationer",rise=3.874,split=18.05))
        self.assertNotEqual(before["floors"],after["floors"])
        self.assertNotEqual(before["rooms"],after["rooms"])
        for field in ("openings","rooms","searches","fixtures"):
            self.assertEqual([o["id"] for o in before[field]],[o["id"] for o in after[field]])
        self.assertEqual(before["spawn"],after["spawn"])

    def test_brief_errors(self):
        way=365615563
        for args in ({"split":12.982},{"courses":False},{"rise":float("nan")},{"trade":"tailor"},
                     {"id":"../copy"},{"access":"partial"},{"seed":-1},{"seed":True},{"width":6.9},
                     {"history":"X"},{"title":"123"},{"parcel":"way/20999999"}):
            with self.subTest(args=args),self.assertRaises(ValueError):
                shop_flat_sites.program(self.frames[way],dict(brief(way),**args))
        for k,v in (("survey_sha256","bogus"),("radius",1),("depth",1),("entry",None)):
            with self.assertRaises(ValueError):
                shop_flat_sites.program(dict(self.frames[way],**{k:v}),brief(way))
        for k in REJECT:
            with self.subTest(way=k),self.assertRaises(ValueError):
                shop_flat_sites.program(self.frames[k],brief(k,"chemist" if self.frames[k]["entry"] else "tailor"))

    def test_lost_datum(self):
        for kind in ("operator","search","prop"):
            p=self.trial(365615563)
            till=next(f for f in p["fixtures"] if f["id"]=="till")
            if kind=="search":p["searches"][1]["stand"][0]+=.5
            if kind=="operator":till["operator"][0]+=.42
            if kind=="prop":till["at"][0]-=20.
            rows={r["id"]:FittedRoom(p,r) for r in p["rooms"] if r["reachable"]}
            with self.assertRaises(ValueError):
                check(p,rows)
