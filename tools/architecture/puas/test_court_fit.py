"""Unregistered survey sketches. Excludes both pilot groups."""
from copy import deepcopy
from itertools import product
from importlib.util import find_spec
import unittest

from . import city_check, court_fit, court_rooms, site_program
from .city_furnish import inside, parts


SHALLOW=(371544514,225586242)
DEEP=(207771778,207771807)
MASS=(225586245,)


def brief(way,trade="parcel",**kw):
    return dict(parcel=f"way/{way}",id="test_court",title="Test Court",seed=65143,trade=trade,
                history="A porter kept the ground-floor mail room open for shift workers.",**kw)


@unittest.skipUnless(find_spec("shapely") and find_spec("numpy"),"use the survey interpreter")
class CourtFits(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        survey=SiteFrames()
        cls.frames={k:survey.resolve(f"way/{k}") for k in SHALLOW+DEEP+MASS}

    def trial(self,way,trade="parcel",**params):
        frame=self.frames[way]
        b=brief(way,trade,**params)
        keep=deepcopy((frame,b))
        p=court_fit.program(frame,b)
        self.assertEqual((frame,b),keep)
        site_program.validate_fit(p,frame,b)
        site_program.check_views(p,court_fit.views(p))
        city_check.interaction_plan(p)
        self.assertTrue(p["ops"]["hold"])
        self.assertEqual(p["ops"]["issues"],frame["issues"])
        return p

    def test_ground_and_court(self):
        for way,trade in product(SHALLOW,("parcel","laundry")):
            p=self.trial(way,trade)
            self.assertEqual([s["id"] for s in p["searches"]],["ledger","cartons"])
            self.assertEqual({r["floor"] for r in p["rooms"] if r["reachable"]},{"street"})
            self.assertEqual(len(p["floors"]),5)
            self.assertEqual(len(p["stairs"]),2)
            for s in p["stairs"]:
                self.assertEqual(s["floors"],[f["id"] for f in p["floors"]])
                self.assertEqual(s["state"],"sealed")
                self.assertTrue(all(s["rect"][3]-s["rect"][1]>=2*x["landing"]+
                    x["tread"]*(x["risers"]/2-1) for x in s["reserves"]))
            for v in p["volumes"]:
                area=0.
                for plate in v["plates"]:
                    self.assertFalse(parts._intersects(plate,v["court"]))
                    area+=(plate[2]-plate[0])*(plate[3]-plate[1])
                self.assertAlmostEqual(area+abs(v["court"][2]*2*(v["court"][3]-v["court"][1])),
                                       p["width"]*p["depth"])
                for r in p["rooms"]:
                    if r["floor"]==v["id"]:
                        self.assertTrue(any(inside(r["rect"],plate) for plate in v["plates"]))
            self.assertFalse(any(o["a"]=="exterior" and o["run"].endswith("_east") and
                o["wall"] in p["party"] for o in p["openings"]))

    def test_replay_and_edits(self):
        p=self.trial(SHALLOW[1])
        self.assertEqual(p,self.trial(SHALLOW[1]))
        q=self.trial(SHALLOW[1],unit_pitch=8.33,rise=3.842)
        self.assertNotEqual(p["floors"],q["floors"])
        self.assertNotEqual(p["rooms"],q["rooms"])
        for field in ("spawn","searches","party","aprons","site"):
            self.assertEqual(p[field],q[field])
        self.assertGreater(q["ops"]["footing_depth"],self.frames[SHALLOW[1]]["grade"]["floor_clearance_m"][1])

    def test_second_gallery(self):
        p=self.trial(MASS[0],"laundry",layout="narrow")
        self.assertLess(p["service"]["entry"],0)
        self.assertIn("secondary mass review",p["ops"]["issues"])
        self.assertEqual(3,sum(f["id"].startswith("wash_") for f in p["builtins"]))
        for level in p["floors"]:
            connected=set()
            links=[v for v in p["openings"] if v["floor"]==level["id"] and v["kind"]!="window"]
            todo=[level["id"]+"_gallery"]
            while todo:
                current=todo.pop()
                if current in connected:continue
                connected.add(current)
                for o in links:
                    if current in (o["a"],o["b"]):todo.extend((o["a"],o["b"]))
            self.assertFalse(any(r["floor"]==level["id"] and r["id"] not in connected for r in p["rooms"]))
        for o in p["openings"]:
            if "_wing" in o["b"] and o["kind"]=="window":
                self.assertTrue(o["run"].endswith("_return"))
        self.assertFalse(any(r["reachable"] for r in p["rooms"] if "_wing" in r["id"]))
        self.assertFalse(any(o["a"]=="exterior" and o["run"].endswith(("_end","_east"))
                             for o in p["openings"]))
        with self.assertRaises(ValueError):
            self.trial(MASS[0],"parcel",layout="narrow")

    def test_closed_flanks(self):
        for way,trade in zip(DEEP,("mill","garden")):
            p=self.trial(way,trade)
            self.assertTrue(all(not r["reachable"] for r in p["rooms"]))
            self.assertEqual([],p["searches"])
            self.assertEqual(3,len(p["court"]["plates"]))
            self.assertEqual(len(p["floors"]),5)
            self.assertEqual(5,sum(r["use"]=="private_stair" and r["id"].endswith("_arrival")
                                   for r in p["rooms"]))
            for r in p["rooms"]:
                self.assertTrue(any(inside(r["rect"],plate) for plate in p["court"]["plates"]))
                if r["use"]=="flat":
                    self.assertTrue(any(o["kind"]=="window" and o["b"]==r["id"] for o in p["openings"]))

    @unittest.skipUnless("court_flats" in site_program.FAMILIES,"requires isolated relation dispatcher")
    def test_ring(self):
        from . import court_ring, site_frame
        b=dict(brief(11269673,"exchange"),parcel="relation/11269673")
        frame=site_program.record(b,site_frame.SiteFrames())["frame"]
        p=court_fit.program(frame,b)
        self.assertEqual(len(p["volumes"][0]["plates"]),6)
        self.assertEqual(len(p["site"]["holes"]),1)
        self.assertEqual(len(p["site"]["footprint"]),10)
        self.assertTrue(all(not r["reachable"] for r in p["rooms"]))
        for damage in ("close","plate","shape"):
            q=deepcopy(p)
            if damage=="close":q["site"]["holes"]=[]
            elif damage=="plate":q["volumes"][3]["plates"][0][0]+=.041
            else:q["site"]["footprint"][0][1]+=.055
            with self.assertRaises(ValueError):
                court_ring.validate_ring(q)

    def test_holds(self):
        for way in DEEP+MASS:
            with self.assertRaises(ValueError):
                court_fit.program(self.frames[way],brief(way))
        way=SHALLOW[0]
        for k,v in (("unit_pitch",False),("rise",float("nan")),("trade","hotel"),("parcel","way/999933"),
                    ("seed",True),("access","full"),("history",""),("title","-")):
            with self.assertRaises(ValueError):
                court_fit.program(self.frames[way],dict(brief(way),**{k:v}))
        for k,v in (("issues",[]),("yaw",0.),("entry",None),("review_only",False)):
            with self.assertRaises(ValueError):
                court_fit.program(dict(self.frames[way],**{k:v}),brief(way))

    def test_utility_conflicts(self):
        p=self.trial(SHALLOW[0],"laundry")
        machines=[f for f in p["builtins"] if f["id"].startswith("wash_")]
        self.assertEqual(len(machines),4)
        machines[0]["at"]=machines[1]["at"][:]
        with self.assertRaises(ValueError):
            court_rooms.check(p)
