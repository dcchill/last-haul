"""Cary and South 13th. Replay real stage-two proposals without installing them."""
from copy import deepcopy
from importlib.util import find_spec
import json
import unittest

from . import city_credentials, city_plan, site_frame, site_program, workshop_sites
from .plan import ROOT, SURVEY


GIS=all(find_spec(k) for k in ("numpy","shapely","scipy","rasterio","pyproj"))
DATA=(ROOT/"temp/puas/streets.bin").exists() and (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists()
SHOPS=("cary_cates","cary_hicks","cary_ash","s13_harper","cary_overland","s13_exchange")


@unittest.skipUnless(GIS and DATA,"requires surveyed streets")
class CaryShops(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from . import city_batch
        cls.frozen=site_frame.load_cary()
        cls.survey=site_frame.SiteFrames()
        cls.records={key:site_program.record(json.loads((SURVEY/"cary"/(key+".json")).read_text()),cls.survey)
                     for key in SHOPS}
        cls.plans={k:city_batch.preview(record) for k,record in cls.records.items()}

    def test_footprints(self):
        self.assertEqual({k for k,r in self.frozen.items() if r["proposal"]["family"] in ("workshop","counter_shop")},
                         {p["parcel_id"] for p in self.plans.values()})
        for key,p in self.plans.items():
            previous=self.frozen[p["parcel_id"]]
            frame=self.records[key]["frame"]
            self.assertEqual(previous["proposal"],frame["proposal"])
            self.assertEqual(p["access"],previous["proposal"]["proposed_access"])
            self.assertEqual(p["site"]["footprint"],previous["upper_extension"]["footprint"])
            self.assertEqual(p["site"]["frontage"],previous["site"]["frontage"])
            self.assertEqual(p["origin"][::2],previous["origin"][::2])
            self.assertTrue(p["review_only"] and not p["fixture"])
            if key!="cary_overland":
                self.assertEqual(previous,frame)
            self.assertFalse(any(o["wall"] in p["party"] for o in p["openings"] if o["a"]=="exterior"))

    def test_closed_foundations(self):
        surface=self.survey.roads.surface
        for key,face in (("cary_cates","front"),("s13_harper","rear"),("cary_ash",None)):
            p=self.plans[key]
            self.assertFalse(p["aprons"] or p["fixtures"] or p["searches"] or p.get("spawn"))
            self.assertEqual(p["counter"].get("retained"),face)
            stair=p["counter"]["steps"]
            self.assertLess(stair["length"]+.73,p["site"]["frontage"]["gap_m"])
            self.assertLessEqual(stair["drop"]/stair["count"],.18)
            x=next(o["u"] for o in p["openings"] if o["id"]=="entry")
            feet=stair["drop"]*(1-1/stair["count"])
            for t in (-.5,-.25,0,.25,.5):
                grade=surface.height(*city_plan.world(p,x+t*stair["width"],stair["length"]))
                # Crossfall changes the last rise. Reject buried or hanging toes.
                self.assertTrue(.04<=p["origin"][1]-feet-grade<=.22)
            if face:
                z=0 if face=="front" else -p["depth"]
                for t in (-.32,.32):
                    grade=surface.height(*city_plan.world(p,t*p["width"],z))
                    self.assertGreater(p["origin"][1]-grade,1.18)

    def test_raised_service(self):
        p=self.plans["cary_overland"]
        f=self.frozen[p["parcel_id"]]
        upper=f["upper_extension"]
        self.assertEqual(p["origin"][1],upper["full_depth_floor_y_m"])
        self.assertEqual((f["level_depth_m"],p["depth"]),(12.,24.62077))
        self.assertEqual([r["id"] for r in p["rooms"] if r["reachable"]],["intake","work","parts"])
        apron,=p["aprons"]
        self.assertEqual((apron["steps"],apron["landing"],apron["portal"]),(12,.9,"shop"))
        self.assertEqual(p["stairs"][0]["state"],"sealed")
        bad=deepcopy(self.records["cary_overland"])
        bad["frame"]["entry"]["drop_m"]=3.21
        with self.assertRaisesRegex(ValueError,"flight"):
            workshop_sites.program(bad["frame"],bad["brief"])

    def test_alley_lease(self):
        p=self.plans["s13_exchange"]
        dist=city_credentials.route(p)
        self.assertEqual((dist["source"],dist["fixture"]),("cary_hicks","till"))
        issuer=self.plans["cary_hicks"]
        self.assertTrue(issuer["access"]=="full" and any(f["id"]=="till" and f.get("terminal")
                        for f in issuer["fixtures"]))
        self.assertEqual(sum(r["reachable"] for r in p["rooms"]),8)
        self.assertEqual(len(p["searches"]),3)
        self.assertEqual((p["stairs"][0]["state"],len(p["plant"]["posts"])),("open",6))
        self.assertEqual({o["b"] for o in p["openings"] if o["id"].startswith("shutter_")},
                         {"intake","work","parts"})
        self.assertEqual(p["plant"]["east_loft"],p["volumes"][1]["rect"][0])
        self.assertGreater(p["plant"]["east_loft"],0)
        self.assertTrue(all(v["wall"]!="rear" for v in p["openings"] if v["a"]=="exterior"))
        # An occupied alley or a different grade cannot inherit this section.
        for key,value in (("returns",{"right":"blocked"}),("grade",dict(rise_per_m_x=.014))):
            bad=deepcopy(self.records["s13_exchange"])
            bad["frame"][key].update(value)
            with self.assertRaisesRegex(ValueError,"grade"):
                workshop_sites.program(bad["frame"],bad["brief"])


if __name__=="__main__":
    unittest.main()
