"""Independent caretaker flats fitted to blind and open returns."""
from copy import deepcopy
from importlib.util import find_spec
from itertools import product
import unittest

from . import city_check, site_program, walkup_sites
from .walkup_sites_furnish import FittedRoom, check
from .site_frame import load_cary


DEEP=(207696491,207771802,264523639)
BROAD=(207771784,207771805)
OTHER=(207693032,207771780,225102324,266954826,371544513)


def brief(way,trade="rooms",**params):
    return dict(id="sample_walkup",title="Rose Lodge",seed=174918,parcel=f"way/{way}",trade=trade,**params)


class RetainingWalls(unittest.TestCase):
    def test_return_and_approach(self):
        frames=load_cary()
        for way,trade,side,labels in ((224759549,"rooms","rear",13),(225102304,"porters","west",5)):
            b=brief(way,trade,base="retaining")
            f=frames[b["parcel"]]
            with self.subTest(way=way):
                p=walkup_sites.program(f,b)
                views=site_program.check_views(p,walkup_sites.views(p))
                site_program.validate_fit(p,f,b)
                city_check.interaction_plan(p)
                self.assertIn("base",views)
                self.assertEqual(p["retaining"]["face"],side)
                self.assertNotIn(side,p["party"])
                self.assertEqual(len(p["directory"]),labels)
                self.assertGreater(p["service"]["foundation"],p["retaining"]["height"])
                self.assertGreater(p["retaining"]["return_width_m"],1.86)
                lease={r["id"] for r in p["rooms"] if r["use"]=="flat"}
                self.assertEqual(lease,set(p["directory"])-{"living"})
                for room in lease:
                    adjacent={room,room.split("_")[0]+"_corridor"}
                    self.assertTrue(any({o["a"],o["b"]}==adjacent for o in p["openings"]))
                    self.assertTrue(any(o["wall"] in ("front","rear") and o["b"]==room
                                        and o["kind"]=="window" for o in p["openings"]))
                self.assertFalse(any(o["wall"] in p["party"] and o["a"]=="exterior"
                                     for o in p["openings"]))
                lobby=next(r for r in p["rooms"] if r["id"]=="lobby")
                x=f["entry"]["offset_m"]
                self.assertLessEqual(lobby["rect"][0],x-.602)
                self.assertGreaterEqual(lobby["rect"][2],x+.602)
                for key in ("base","trade"):
                    bad=deepcopy(b)
                    del bad[key]
                    with self.assertRaises(ValueError):walkup_sites.program(f,bad)
                for key in ("returns","grade","issues"):
                    bad=deepcopy(f)
                    if key=="returns":
                        bad[key]["rear" if side=="rear" else "left"]["gap_m"]=.633
                    elif key=="grade":bad[key]["corners_y_m"].reverse()
                    else:bad[key]=[]
                    with self.assertRaises(ValueError):walkup_sites.program(bad,b)


@unittest.skipUnless(find_spec("shapely") and find_spec("numpy"),"use GIS environment to prove survey fits")
class WalkupSites(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.frames={way:survey.resolve(f"way/{way}") for way in DEEP+BROAD+OTHER}

    def trial(self,way,trade="rooms",**opts):
        b=brief(way,trade,**opts)
        f=self.frames[way]
        before=deepcopy((f,b))
        self.assertNotIn(f["proposal"]["group"],("Main at 18th","Cary at 13th"))
        p=walkup_sites.program(f,b)
        self.assertEqual(before,(f,b))
        site_program.validate_fit(p,f,b)
        site_program.check_views(p,walkup_sites.views(p))
        city_check.interaction_plan(p)
        self.assertFalse(any(o["a"]=="exterior" and o["wall"] in p["party"] for o in p["openings"]))
        self.assertEqual(len(p["floors"]),f["proposal"]["proposed_storeys"])
        self.assertEqual({s["room"] for s in p["searches"]},{"kitchen","repair"})
        self.assertEqual({r["floor"] for r in p["rooms"] if r["reachable"]},{"street"})
        self.assertEqual(any(r["id"]=="passage" for r in p["rooms"]),way in DEEP)
        return p

    def test_occupations(self):
        for way,trade in product(DEEP+BROAD,("rooms","porters","tenement")):
            with self.subTest(way=way,trade=trade):
                self.trial(way,trade)

    def test_domestic_plans(self):
        for way in (DEEP[0],BROAD[0]):
            for trade,feature in (("porters","rent_books"),("rooms","cot"),("tenement","table")):
                p=self.trial(way,trade)
                contents={f["id"]:f["asset"] for f in p["fixtures"] if f["room"]=="living"}
                if trade=="porters" and way==DEEP[0]:
                    self.assertEqual(contents["bell_samples"],"valley_props/shopbench")
                    self.assertTrue({"manual","switch_seat","shade","thermos"} <= contents.keys())
                    self.assertNotIn("rent_books",contents)
                    self.assertIn("ringer",walkup_sites.views(p))
                    self.assertIn("WINTER SERVICE",{n["label"] for n in p["notices"]})
                else:
                    self.assertIn(feature,contents)
                    self.assertFalse({"valley_props/sofa","homestead/reading","homestead/braid"}
                                     <= set(contents.values()))
                self.assertEqual("baker" in {f["id"] for f in p["fixtures"]},trade=="tenement")

    def test_variants(self):
        west=self.trial(207696491,"porters")
        east=self.trial(207771802)
        broad=self.trial(207771784,"tenement")
        self.assertEqual([p["service"]["side"] for p in (west,east)],[1,-1])
        self.assertTrue(any(o["wall"]=="east" and o["a"]=="exterior" for o in east["openings"]))
        self.assertTrue(all(o["wall"]=="front" for o in west["openings"] if o["a"]=="exterior"))
        self.assertEqual({r["id"] for r in broad["rooms"] if r["reachable"]},
                         {"lobby","office","repair","living","bedroom","kitchen","bath"})
        self.assertEqual([r["id"] for r in broad["rooms"] if r["use"]=="private_stair"],
                         ["tenants","lease1_stair","lease2_stair"])

    def test_resident_directory(self):
        for way in DEEP+BROAD:
            p=self.trial(way)
            tenants={r["id"]:r for r in p["rooms"] if r["use"]=="flat" or r["id"]=="living"}
            labels=p["directory"]
            self.assertEqual(set(labels),set(tenants))
            self.assertEqual(len(labels),len(set(labels.values())))
            self.assertLessEqual(len(labels),12)
            for rid,r in tenants.items():
                if r["floor"]=="street":
                    self.assertEqual(labels[rid],"1A" if rid=="living" else "1B")
                    continue
                level=r["floor"]
                self.assertEqual(labels[rid][0],str(int(level[-1])+1))
                common=level+"_corridor"
                for src,dst in ((level+"_stair",common),(common,rid)):
                    self.assertTrue(any({o["a"],o["b"]}=={src,dst} for o in p["openings"]))

    def test_stable_edits(self):
        before=self.trial(264523639)
        after=self.trial(264523639,rise=3.72,office=5.23)
        self.assertEqual(after,self.trial(264523639,rise=3.72,office=5.23))
        self.assertNotEqual(before["floors"],after["floors"])
        self.assertNotEqual(before["rooms"],after["rooms"])
        for field in ("rooms","searches"):
            self.assertEqual([o["id"] for o in before[field]],[o["id"] for o in after[field]])
        self.assertEqual(before["spawn"],after["spawn"])

    def test_reject(self):
        way=207696491
        for args in ({"office":4.108},{"rise":False},{"rise":float("nan")},{"trade":"tailor"},
                     {"id":"../copy"},{"access":"partial"},{"seed":True},{"width":6.9},{"history":"X"},
                     {"title":"123"},{"parcel":"way/20999999"}):
            with self.subTest(args=args),self.assertRaises(ValueError):
                walkup_sites.program(self.frames[way],dict(brief(way),**args))
        for k,v in (("survey_sha256","bogus"),("radius",1),("depth",1),("entry",None)):
            with self.assertRaises(ValueError):
                walkup_sites.program(dict(self.frames[way],**{k:v}),brief(way))
        for way in OTHER:
            with self.subTest(way=way),self.assertRaises(ValueError):
                walkup_sites.program(self.frames[way],brief(way))

    def test_compartments(self):
        for kind in ("operator","search","prop"):
            p=self.trial(207696491)
            till=next(f for f in p["fixtures"] if f["id"]=="manager")
            if kind=="search":p["searches"][1]["stand"][0]+=.5
            if kind=="operator":till["operator"][0]+=.42
            if kind=="prop":till["at"][0]-=20.
            rows={r["id"]:FittedRoom(p,r) for r in p["rooms"] if r["reachable"]}
            with self.assertRaises(ValueError):
                check(p,rows)
