"""Main Street retaining line and tenant access in the North 10th study."""
from copy import deepcopy
from importlib.util import find_spec
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from . import city_check, city_credentials, financial_sections, review, site_frame, office_slab_sites
from .plan import ROOT


GIS=all(find_spec(key) for key in ("numpy","shapely","scipy","rasterio","pyproj"))
DATA=(ROOT/"temp/puas/streets.bin").exists() and (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists()


@unittest.skipUnless(GIS and DATA,"requires survey")
class SlabOffices(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        survey=site_frame.SiteFrames()
        cls.frame=survey.resolve(financial_sections.OFFICE,upper_rise=financial_sections.RISE)
        cls.live=financial_sections.schedule(cls.frame,survey.roads.surface)

    def test_survey(self):
        original=deepcopy(self.frame)
        p=office_slab_sites.program(self.frame,office_slab_sites.BRIEF)
        self.assertEqual(original,self.frame)
        self.assertEqual(p["tower"]["section"],self.live)
        self.assertEqual(len(p["floors"]),8)
        self.assertAlmostEqual(sum(f["height"] for f in p["floors"]),31.601)
        self.assertEqual(set(p["party"].values()),{"way/263127149","way/263127151"})
        self.assertFalse(any(o["wall"]=="rear" for o in p["openings"]))
        self.assertEqual({v["wall"] for v in p["tower"]["intakes"]},{"front","west"})
        for v in p["tower"]["intakes"]:
            base=self.live["downhill_bands"][0 if v["wall"]=="west" else v["bay"]]
            self.assertLess(base["service_y_m"],v["sill_y_m"])
            self.assertLessEqual(v["hill_y_m"]+.31,v["sill_y_m"]+.001)

    def test_routes(self):
        p=office_slab_sites.program(self.frame,office_slab_sites.BRIEF)
        city_check.interaction_plan(p)
        route=city_credentials.route(p)
        self.assertEqual((route["source"],route["fixture"],route["portal"]),("main_foster","till","exchange"))
        report=review.audit([p])
        self.assertEqual(report["remaining_city"],review.CITY)
        self.assertEqual(report["scope"][p["id"]],dict(default=[],unlocked=["board","keys","lifts","lobby","records","wash"]))
        self.assertEqual([(f["id"],f["kind"],f["role"]) for f in p["searches"]],
                         [("ledger","office_desk","records"),("cartons","shelf_metal","stock")])
        self.assertTrue(all("operator" in f for f in p["fixtures"] if "terminal" in f))
        self.assertTrue(all(not f["asset"].startswith("joinery/") for f in p["fixtures"]))
        self.assertEqual({f["id"] for f in p["joinery"]},{"wc","basin","rail","keyboard","counter","table"})

    def test_frame_moved(self):
        changed=deepcopy(self.frame)
        changed["origin"][1]+=.01
        with self.assertRaisesRegex(ValueError,"moved"):
            office_slab_sites.program(changed,office_slab_sites.BRIEF)

    def test_intake_changed(self):
        evidence=json.loads(financial_sections.OUTPUT.read_text())
        evidence["sites"][financial_sections.OFFICE]["section"]["possible_vent_bays"][0]["bay"]+=1
        with TemporaryDirectory() as directory:
            path=Path(directory)/"trial.json"
            path.write_text(json.dumps(evidence))
            with patch.object(financial_sections,"OUTPUT",path),self.assertRaisesRegex(ValueError,"wrong survey"):
                office_slab_sites.program(self.frame,office_slab_sites.BRIEF)

    def test_service_lift(self):
        p=office_slab_sites.program(self.frame,office_slab_sites.BRIEF)
        next(o for o in p["openings"] if o["id"]=="lift_1")["state"]="operable"
        with self.assertRaisesRegex(ValueError,"portal"):
            review.audit([p])


if __name__=="__main__":
    unittest.main()
