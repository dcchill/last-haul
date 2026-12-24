"""Real service-site plans, including hospital transfer and closed driving lanes."""
from copy import deepcopy
import json
from math import hypot
import unittest

from . import city_check, city_credentials, parking_deck_sites, review, site_frame, site_program
from . import fire_house_sites, freight_depot_sites, hospital_annex_sites
from .test_financial_sections import DATA,GIS


class DeckEnvelope(unittest.TestCase):
    def test_turns_and_ramp(self):
        deck=parking_deck_sites
        v=deck.VEHICLE
        a,b=deck.TRACKS
        h=v["width"]/2
        spans=deck.section()
        self.assertLess(spans["pitch"],.12)
        self.assertEqual(spans["pitch"],1.605/15)
        self.assertGreater(spans["headroom"],v["height"]+.2)
        self.assertGreater(spans["passing"],.24)
        self.assertEqual(len(spans["stops"]),8)
        samples=list(deck.turn())
        self.assertEqual(len(samples),162)
        for r,x,z,t in samples:
            self.assertAlmostEqual(hypot(x,z),r)
            self.assertLess(hypot(r+h,v["reach"]),12-.31)
        self.assertLess(hypot(a+h,v["reach"]),b-h)
        entrance=list(deck.turn(street=True))
        for i,lane in enumerate(deck.TRACKS):
            self.assertEqual(entrance[i*81],(lane,lane,3.15,0))
            _,x,z,t=entrance[(i+1)*81-1]
            self.assertAlmostEqual(t,.779)
            self.assertGreater(z,8)
            self.assertLess(x,lane)

    def test_oversized_envelope(self):
        for field,dimension in (("width",3.5),("reach",5.6),("height",2.45)):
            bad=dict(parking_deck_sites.VEHICLE)
            bad[field]=dimension
            with self.assertRaisesRegex(ValueError,"turn or headroom"):
                parking_deck_sites.section(bad)


@unittest.skipUnless(GIS and DATA,"requires surveyed ground")
class ServicePlans(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        survey=site_frame.SiteFrames()
        cls.programs={}
        for name,module in (
                ("grace_engine",fire_house_sites),("cary_quay",freight_depot_sites),
                ("s10_deck",parking_deck_sites),("governor_recovery",hospital_annex_sites),
                ("governor_east",hospital_annex_sites)):
            brief=json.loads((site_frame.STUDY.parent/"studies"/"briefs"/(name+".json")).read_text())
            row=site_program.record(brief,survey)
            before=deepcopy(row)
            plan=module.program(row["frame"],brief)
            if row!=before:
                raise ValueError("study program mutated its survey")
            cls.programs[name]=plan,brief,row["frame"],module

    def test_real_tenancies_and_profiles(self):
        for name,(p,b,f,module) in self.programs.items():
            self.assertEqual(module.program(f,b),p)
            self.assertEqual(p["site"]["footprint"],f["site"]["footprint"])
            self.assertEqual(len(p["floors"]),f["proposal"]["proposed_storeys"])
            self.assertFalse(f["upper_extension"]["required"])
            city_check.interaction_plan(p)
            self.assertEqual(p["views"],site_program.check_views(p,p["views"]))
            self.assertEqual(review.audit([p])["remaining_city"],review.CITY)
            self.assertTrue(p["review_only"])
            self.assertFalse(p["fixture"])

    def test_companion_works(self):
        patient=self.programs["governor_recovery"][0]
        relief=self.programs["governor_east"][0]
        city_credentials.validate_stations([patient,relief])
        self.assertEqual(city_credentials.route(relief)["fixture"],"directory")
        self.assertEqual(city_credentials.route(relief)["source"],"governor_recovery")
        for p in (patient,relief):
            self.assertEqual(sum(q["reachable"] for q in p["rooms"]),7)
            self.assertTrue({"journals","drape","screen","care_0","exam_0"}<={f["id"] for f in p["joinery"]})
            self.assertIn("casters",p["views"])
            self.assertIn("sink",p["views"])
            self.assertEqual({q["role"] for q in p["searches"]},{"health","records"})
        gate=next(o for o in relief["openings"] if o["id"]=="transfer")
        self.assertEqual((gate["a"],gate["state"]),("exterior","sealed"))
        self.assertIn("steps",relief["aprons"][0])
        changed=deepcopy(relief)
        next(o for o in changed["openings"] if o["id"]=="transfer")["state"]="operable"
        with self.assertRaisesRegex(ValueError,"unlocked exterior"):
            city_credentials.route(changed)

    def test_loading_and_ladder(self):
        depot=self.programs["cary_quay"][0]
        self.assertAlmostEqual(depot["aprons"][0]["drop"],1.116,places=2)
        self.assertEqual(depot["aprons"][0]["steps"],7)
        self.assertGreater(depot["dock"]["returns"]["rear"]["gap_m"],11)
        self.assertFalse(any(o["wall"]=="west" and o["a"]=="exterior" for o in depot["openings"]))
        station=self.programs["grace_engine"][0]
        self.assertEqual({q["floor"] for q in station["rooms"] if q["reachable"]},
                         {s["id"] for s in station["floors"]})
        self.assertEqual(sum(s["state"]=="open" for s in station["stairs"]),1)
        for p in (depot,station):
            self.assertTrue(any(o["kind"]=="door" and o["wall"]=="front"
                                and o["state"]=="sealed" for o in p["openings"]))
            self.assertEqual(len([o for o in p["openings"] if o["state"]=="conditional"]),1)

    def test_deck_locked(self):
        p,b,f,module=self.programs["s10_deck"]
        self.assertEqual(p["parking"],parking_deck_sites.section())
        self.assertEqual(p["access"],"inaccessible")
        self.assertFalse(any(r["reachable"] for r in p["rooms"]))
        self.assertFalse(p["aprons"] or p["searches"] or p.get("spawn"))
        stale=deepcopy(f)
        stale["width"]-=.05
        with self.assertRaisesRegex(ValueError,"unsupported parking"):
            module.program(stale,b)

