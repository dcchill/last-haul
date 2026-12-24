"""Replay ten specific split and retaining solutions without issuing an address."""
from copy import deepcopy
from math import ceil, dist
import unittest

from . import (city_check, city_credentials, freight_depot_sites, office_slab_sites, retained_blocks,
               retained_houses, review, site_frame, site_program)
from .city_plan import world
from .financial_sections import measured
from .test_financial_sections import GIS,DATA


def proof_briefs():
    for key,(family,_,rise,_,style,_) in retained_blocks.SCHEMES.items():
        yield key,style,rise,{},family
    for key,style,rise,attributes in (
            (retained_houses.HOUSE,"cord",3.478,{"paint":"cream"}),
            (retained_houses.LIBRARY,"paper",4.112,{"association":"library","radio_door_m":1.378}),
            (retained_houses.RELIEF,"aid",4.262,{"association":"relief"})):
        yield key,style,rise,attributes,("row_house" if style=="cord" else "neighborhood_hall")


@unittest.skipUnless(GIS and DATA,"requires survey")
class HighStreet(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.survey=site_frame.SiteFrames()
        cls.rows={}
        for i,(parcel,style,rise,attributes,family) in enumerate(proof_briefs()):
            f=cls.survey.resolve(parcel,upper_rise=rise)
            if "radio_door_m" in attributes:
                from .radio_entrance import survey
                f=survey(cls.survey,f,attributes["radio_door_m"])
            b=dict(id="test_"+style,title=style.title(),parcel=parcel,seed=8739+i,
                   **attributes,fit=dict(upper_rise=rise))
            if f["entry"]:
                b["credential"]=dict(source="main_1801",fixture="till",**{"pass":"Test key"})
            module={"office_slab":office_slab_sites,"freight_depot":freight_depot_sites}.get(family,retained_houses)
            p=module.program(deepcopy(f),deepcopy(b))
            cls.rows[parcel]=f,b,p,module

    def test_frame_integrity(self):
        for key,(f,b,p,module) in self.rows.items():
            self.assertEqual(p,module.program(f,b))
            self.assertEqual(len(p["floors"]),f["proposal"]["proposed_storeys"])
            self.assertEqual(p["site"]["footprint"],site_frame.footprint(f,f["depth"]))
            self.assertEqual(p["access"],f["proposal"]["proposed_access"])
            self.assertTrue(p["review_only"])
            self.assertFalse(p["site"]["fixture"])
            self.assertEqual(p["views"],site_program.check_views(p,p["views"]))
            city_check.interaction_plan(p)
            site_program.validate_fit(p,f,b)
            with self.assertRaises(ValueError):
                module.program(f,dict(b,parcel="way/1"))
            for opening in p["openings"]:
                if opening["a"]=="exterior" and opening["kind"]=="window":
                    self.assertNotIn(opening["wall"],p["party"])
        report=review.audit([p for _,_,p,_ in self.rows.values()])
        self.assertEqual(report["remaining_city"],review.CITY)

    def test_split_elevation_and_support(self):
        elevated=set()
        for key,(f,b,p,module) in self.rows.items():
            w,d=f["width"]/2,f["total_depth_m"]
            self.assertTrue(all(-w<=q["rect"][0]<q["rect"][2]<=w and
                                -d<=q["rect"][1]<q["rect"][3]<=0 for q in p["volumes"]))
            if not f["upper_extension"]["required"]:
                continue
            elevated.add(key)
            self.assertTrue(f["upper_extension"]["feasible"])
            self.assertGreater(d,f["depth"])
            self.assertEqual(p["volumes"][0]["rect"],[-w,-f["depth"],w,0])
            self.assertEqual(p["volumes"][1]["rect"],[-w,-d,w,0])
            rear=next(r for r in p["walls"] if r["id"]==p["floors"][1]["id"]+"_rear")
            self.assertAlmostEqual(rear["z"],-d)
            terrain=measured(f,self.survey.roads.surface,[-w,-d,w,-f["depth"]])
            self.assertGreaterEqual(p["origin"][1]+p["floors"][1]["y"]-.30-terrain[1],.0789)
            self.assertLess(p["origin"][1]-max(f["grade"]["floor_clearance_m"])-.41,terrain[0])
            changed=deepcopy(f)
            changed["upper_extension"]["feasible"]=False
            with self.assertRaises(ValueError):
                module.program(changed,b)
        self.assertEqual(elevated,{retained_blocks.WEIGH,retained_blocks.GRANARY,retained_houses.HOUSE,
                                   retained_houses.LIBRARY,retained_houses.RELIEF})

    def test_closed_returns(self):
        gates=0
        for f,b,p,_ in self.rows.values():
            if p["access"]!="inaccessible":
                continue
            self.assertFalse(p.get("spawn") or p["aprons"] or p["searches"] or p["fixtures"])
            for gate in p["block"]["closed_front"]:
                gates+=1
                t=gate.get("treads",0)
                lip=gate["y"]-(t-1)*gate["rise"] if t else gate["y"]
                toe=.87+(t-1)*.351 if t else 1.22
                width=1.3 if t else 2.6
                path=[world(f,gate["x"]+width*j*.25,toe) for j in range(-4,5)]
                ground,gap=self.survey.roads.surface.sample(path)
                self.assertLess(max(gap),.00001)
                delta=f["origin"][1]+lip-ground
                self.assertGreater(min(delta),.028 if t else .79)
                self.assertLess(max(delta),.213 if t else 1.528)
        self.assertEqual(gates,12)

    def test_gate_and_stair(self):
        for f,b,p,_ in self.rows.values():
            if p["access"]!="conditional":
                continue
            self.assertEqual(city_credentials.route(p)["portal"],"entry")
            terminal=[q for q in p["fixtures"] if "terminal" in q]
            self.assertEqual(len(terminal),1)
            city_credentials._station(p,terminal[0])
            self.assertIn("reader",p["views"])
            altered=deepcopy(p)
            next(o for o in altered["openings"] if o["id"]=="entry").pop("reader")
            with self.assertRaises(ValueError):
                city_credentials.route(altered)
            if "slope" not in p:
                continue
            rise=p["floors"][1]["y"]
            flight=p["stairs"][0]
            l,end,r,start=flight["rect"]
            self.assertGreaterEqual(r-l,1.55)
            self.assertLessEqual(rise/(start-end),.70)
            depth=(start-end)/flight["steps"]
            i=ceil((start-p["slope"]["header"]+.029)/depth)
            self.assertGreater(rise-.323-i*rise/flight["steps"],2.08)
            self.assertEqual(set(review.audit([p])["scope"][p["id"]]["unlocked"]),
                             {r["id"] for r in p["rooms"]})
            self.assertEqual(p["volumes"][0]["rect"][1],-p["depth"])

    def test_hill_halls(self):
        pair=[self.rows[site][2] for site in (retained_houses.LIBRARY,retained_houses.RELIEF)]
        self.assertEqual(review.audit(pair)["warnings"],[])
        self.assertNotEqual(pair[0]["roof"],pair[1]["roof"])
        for p in pair:
            # The radio measures distance to the player's feet on the ramp.
            # Include the observed 5 cm short stop on the climb.
            entry=next(o for o in p["openings"] if o["id"]=="entry")
            a=p["aprons"][0]
            z=entry["at"][2]+1.15+.05
            stance=(entry["at"][0],-a["drop"]*z/a["length"],z)
            self.assertLess(dist(entry["reader"],stance),2.25)

