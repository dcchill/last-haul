"""Use the first real review window as a regression for publication controls."""
from copy import deepcopy
from unittest import TestCase
from unittest.mock import patch

from . import city_check, city_compile, city_sample, city_furnish, city_wallfit, review


class SampleTests(TestCase):
    @classmethod
    def setUpClass(cls):
        cls.window="Main at 18th"
        proposed=city_sample.proposed()
        cls.plans=[p for p in city_check.installed() if proposed[p["parcel_id"]]["group"]==cls.window]

    def test_survey_window(self):
        audit,walks=city_sample.sample(self.plans,self.window)
        self.assertEqual(audit["counts"],review.PILOT)
        self.assertEqual(audit["remaining_city"],review.CITY)
        self.assertEqual(sum(map(len,walks.values())),20)
        self.assertFalse(audit["warnings"])
        self.assertEqual(len({p["archetype"] for p in self.plans}),10)

    def test_duplicate_or_partial(self):
        for row in (self.plans[:-1],self.plans[:-1]+self.plans[:1]):
            with self.assertRaisesRegex(ValueError,"review window"):
                city_sample.sample(row,self.window)

    def test_independence(self):
        with self.assertRaisesRegex(ValueError,"duplicate"):
            city_sample.sample(self.plans,self.window,self.plans)

    def test_fixture_or_unapproved_promotion(self):
        invalid=deepcopy(self.plans)
        for change in ({"fixture":True},{"fixture":False,"review_only":False}):
            invalid[0].update(change)
            with self.assertRaisesRegex(ValueError,"surveyed review"):
                city_sample.sample(invalid,self.window)

    def test_ticket_fit(self):
        p=city_compile.recipe("n18_cafe")
        room=city_furnish.Room(p,next(r for r in p["rooms"] if r["id"]=="kitchen"))
        for x,z,yaw,reason in [(-5.18,-10.275,90,"opening"),(-4.3,-10.275,90,"detached"),
                                (-5.18,-12.6,90,"outside")]:
            with self.assertRaisesRegex(ValueError,reason):
                room.post("rash",x,z,yaw,y=1.391,cards=[["BROADLEAF","ROASTS","LOT C"]])
        self.assertEqual([n["id"] for n in p["notices"]],["notes","cleaning"])
        for p in self.plans:
            self.assertFalse({f["asset"] for f in p["fixtures"]} & {"market/waybill","market/noticeboard"})

    def test_real_print_size(self):
        p=city_compile.recipe("n18_cafe")
        chart=next(f for f in p["fixtures"] if f["id"]=="chart")
        chart["at"][0]=.411
        with self.assertRaisesRegex(ValueError,"overlaps galley"):
            city_wallfit.check(p)

    def test_high_service_windows(self):
        for key in ("cary_moss","franklin_grist"):
            if key not in city_compile.PROGRAMS:
                continue
            with self.subTest(key=key):
                p=city_compile.recipe(key)
                pane=next(o for o in p["openings"] if o["id"]=="packing")
                pane["at"][1],pane["height"]=1.963,1.449
                with self.assertRaisesRegex(ValueError,"overhead cupboard overlaps packing"):
                    city_wallfit.check(p)

    def test_upper_cupboard(self):
        for key in ("notes","towel_roll"):
            p=city_compile.recipe("n18_cafe")
            f=next(f for f in p["notices"]+p["fixtures"] if f["id"]==key)
            f.update(yaw=0,at=[-2.031,1.391,-12.61])
            with self.assertRaisesRegex(ValueError,"overhead cupboard"):
                city_wallfit.check(p)

    def test_house_menus(self):
        panels=[p["bills"][0] for p in self.plans if p.get("bills")]
        self.assertEqual(len({m["type"] for m in panels}),3)
        self.assertEqual(len({m["title"] for m in panels}),3)
        self.assertEqual(len({f["id"] for p in self.plans for f in p["fixtures"]
                              if f["asset"]=="lunch_room/menu_board"}),1)

    def test_changed_only(self):
        with patch.object(city_compile,"current",return_value=True), patch.object(city_compile,"export") as export:
            city_compile.compile_all([p["id"] for p in self.plans],changed=True,jobs=2)
            export.assert_not_called()
        with self.assertRaisesRegex(ValueError,"rebuild every"):
            city_compile.compile_all([],replay=True,changed=True)
        with self.assertRaisesRegex(ValueError,"worker count"):
            city_compile.compile_all([],jobs=0)
