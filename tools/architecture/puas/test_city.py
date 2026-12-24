"""Regressions for failures first identified in the deployed downtown walk."""
from copy import deepcopy
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from . import city_compile,city_plan,city_check,city_evidence,counter_variants,furnish,review,walkup
from .plan import SURVEY


class CityTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.plans={p["id"]:p for p in city_check.installed()}

    def test_infeasible_lot(self):
        p=deepcopy(self.plans["main_1787"])
        p["site"]["footprint"][0][0]+=1.5
        with self.assertRaisesRegex(ValueError,"footprint"):
            city_plan.validate(p)

    def test_unregistered_brief(self):
        with self.assertRaisesRegex(ValueError,"Unregistered"):
            city_compile.recipe("way/unregistered")

    def test_impossible_room(self):
        p=deepcopy(self.plans["main_1801"])
        p["rooms"][0]["rect"][0]=-19
        with self.assertRaisesRegex(ValueError,"bounds"):
            city_plan.validate(p)

    def test_off_axis_window(self):
        p=deepcopy(self.plans["main_1787"])
        target=next(o for o in p["openings"] if o["kind"]=="window")
        target["at"][2]-=.05
        with self.assertRaisesRegex(ValueError,"misplaced"):
            city_plan.validate(p)

    def test_blocked_door(self):
        p=deepcopy(self.plans["main_1787"])
        next(o for o in p["openings"] if o["id"]=="plant")["width"]=.76
        with self.assertRaisesRegex(ValueError,"passage"):
            city_plan.validate(p)

    def test_duplicate_at_new_address(self):
        first=self.plans["main_1785"]
        copied=deepcopy(first)
        copied.update(id="repeat",parcel_id="duplicate",seed=13455)
        with self.assertRaisesRegex(ValueError,"duplicate|identical"):
            review.audit([first,copied])

    def test_impossible_objective(self):
        p=deepcopy(self.plans["main_1813"])
        for key in ("searches","objectives"):
            bad=deepcopy(p)
            bad[key].append(dict(id="file_box",room="lift"))
            with self.assertRaisesRegex(ValueError,"unreachable"):
                city_plan.validate(bad)

    def test_conditional_bypass(self):
        p=deepcopy(self.plans["main_1787"])
        next(o for o in p["openings"] if o["id"]=="overhead")["state"]="open"
        with self.assertRaisesRegex(ValueError,"contradicts"):
            city_plan.validate(p)

    def test_remote_pass(self):
        plans=deepcopy(self.plans)
        next(o for o in plans["main_1787"]["openings"] if o["id"]=="shop")["reader"][1]=53
        with self.assertRaisesRegex(ValueError,"reader"):
            city_check.validate_stations(list(plans.values()))

    def test_missing_register(self):
        plans=deepcopy(self.plans)
        plans["main_1801"]["fixtures"]=[]
        with self.assertRaisesRegex(ValueError,"issuer"):
            city_check.validate_stations(list(plans.values()))

    def test_counter_returns(self):
        p=self.plans["n18_102"]
        rows=json.loads((city_plan.OUT/"n18_102.assembly.json").read_text())["solids"]
        city_check.wall_support(p,rows)
        # Omit one final east run to reproduce the open apartment found on the first walk.
        bad=[s for s in rows if not (abs(s[1][0]-10.53)<.01 and s[2][0]>10 and s[0]=="concrete")]
        with self.assertRaisesRegex(ValueError,"missing solid"):
            city_check.wall_support(p,bad)

    def test_false_landing(self):
        p=deepcopy(self.plans["n18_102"])
        p["stairs"][0]["ascent"][4][1]=3.52
        with self.assertRaisesRegex(ValueError,"turn"):
            walkup.checked(p)

    def test_unbound_storage_and_sealed_doors(self):
        p=deepcopy(self.plans["n19_101"])
        p["searches"][0]["role"]="patterns"
        with self.assertRaisesRegex(ValueError,"storage"):
            city_check.interaction_plan(p)
        p=deepcopy(self.plans["n19_101"])
        next(o for o in p["openings"] if o["id"]=="lease_suite_0")["state"]="operable"
        with self.assertRaisesRegex(ValueError,"moving portal"):
            city_check.interaction_plan(p)

    def test_rights_and_missing_asset(self):
        with TemporaryDirectory() as tmp:
            credit=Path(tmp)/"LICENSE"
            with patch.dict(furnish.LICENSED,{"kit/office_desk":("none.glb",str(credit),"metal_office_desk")}):
                for text in ("CC0 1.0 https://polyhaven.com/a/metal_office_desk","all rights reserved"):
                    credit.write_text(text)
                    if text.startswith("all"):
                        model=Path(tmp)/"test.glb"
                        model.write_bytes(b"")
                        furnish.LICENSED["kit/office_desk"]=(str(model),str(credit),"metal_office_desk")
                    with self.assertRaisesRegex(ValueError,"CC0"):
                        furnish._sources()

    def test_site_edit_retention(self):
        name="n18_arcade"
        doc=json.loads((SURVEY/"overrides"/(name+".json")).read_text())
        original=deepcopy(doc)
        base=city_compile.edited(name,counter_variants.arcade,doc)
        self.assertEqual(base,city_compile.recipe(name))
        self.assertEqual(original,doc)
        changed=deepcopy(doc)
        changed["edits"]["recess"]["value"]=1.58
        rebuilt=city_compile.edited(name,counter_variants.arcade,changed)
        self.assertEqual(rebuilt["recess"],1.58)
        self.assertEqual(rebuilt["id"],base["id"])
        self.assertNotEqual(rebuilt["openings"],base["openings"])
        self.assertEqual(city_compile.recipe(name),base)
        for key,value,reason in [("roof",1.42,"footing"),("count",False,"test"),("recess",7.0,"size"),("recess",1.5," ")]:
            invalid=deepcopy(doc)
            invalid["edits"][key]={"value":value,"reason":reason}
            with self.assertRaises(ValueError):
                city_compile.edited(name,counter_variants.arcade,invalid)

    def test_wrong_evidence(self):
        room=self.plans["main_1787"]["rooms"][0]
        with self.assertRaisesRegex(ValueError,"eye height"):
            city_evidence.in_room(room,[0,5.72,-3],self.plans["main_1787"])
        with self.assertRaisesRegex(ValueError,"inspection inside"):
            city_evidence.exterior(self.plans["main_1785"],[14.021,1.577,-7.349],list(self.plans.values()))


if __name__=="__main__":
    unittest.main()
