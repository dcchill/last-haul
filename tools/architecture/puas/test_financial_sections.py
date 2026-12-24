"""Retaining levels in the Financial District remain bounded by the actual street surface."""
from copy import deepcopy
from importlib.util import find_spec
import unittest

from . import financial_sections as sections
from .plan import ROOT


GIS=all(find_spec(key) for key in ("numpy","shapely","scipy","rasterio","pyproj"))
DATA=(ROOT/"temp/puas/streets.bin").exists() and (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists()


@unittest.skipUnless(GIS and DATA,"requires survey")
class FinancialSections(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        cls.survey=SiteFrames()
        cls.report=sections.records(cls.survey)

    def test_scope(self):
        sites=self.report["sites"]
        self.assertEqual(len(sites),11)
        self.assertEqual({k for k,v in sites.items() if "section" in v},{sections.OFFICE,sections.CHAMBERS})
        self.assertTrue(all("undercroft review" in v["issues"] for v in sites.values()))
        self.assertEqual(sites["way/236488187"]["minimum_rise_m"],5.14)
        self.assertEqual(self.report["production_credit"],0)

    def test_levels(self):
        for k,height in ((sections.OFFICE,8),(sections.CHAMBERS,4)):
            s=self.report["sites"][k]["section"]
            y=s["levels_and_roof_y_m"][0]
            self.assertEqual(len(s["levels_and_roof_y_m"]),height+1)
            self.assertEqual(len(s["downhill_bands"]),8)
            for b in s["downhill_bands"]:
                self.assertLess(b["buried_to_y_m"],b["terrain_y_m"][0])
                if b["service_y_m"] is not None:
                    self.assertGreaterEqual(b["service_y_m"]+.0001,b["terrain_y_m"][1]+.08)
                    self.assertGreaterEqual(b["clear_m"],2.48)
                    self.assertAlmostEqual(b["service_y_m"]+b["clear_m"]+.30,y)
            for v in s["possible_vent_bays"]:
                self.assertNotIn(v["wall"],s["blind_walls"])
                self.assertLessEqual(v["hill_y_m"]+.31,v["sill_y_m"]+.0001)

    def test_split(self):
        frame=self.survey.resolve(sections.CHAMBERS,upper_rise=sections.RISE)
        changed=deepcopy(frame)
        changed["upper_extension"]["required"]=True
        with self.assertRaisesRegex(ValueError,"split"):
            sections.schedule(changed,self.survey.roads.surface)

    def test_blind(self):
        frame=self.survey.resolve(sections.OFFICE,upper_rise=sections.RISE)
        frame["party_walls"]=[]
        with self.assertRaisesRegex(ValueError,"party wall"):
            sections.schedule(frame,self.survey.roads.surface)


if __name__=="__main__":
    unittest.main()
