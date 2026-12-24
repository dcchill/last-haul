"""Negative cases for source geometry, access scopes and diversity. No fixtures qualify a release."""
import copy
import json
import unittest

if __package__:
    from . import parcel, plan, review
else:
    import parcel, plan, review


class PlanTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.input = json.loads(plan.SOURCE.read_text())
        cls.sample = plan.compile_plan(cls.input)

    def setUp(self):
        self.p = copy.deepcopy(self.sample)

    def opening(self, key):
        return next(o for o in self.p["openings"] if o["id"] == key)

    def test_rebuild(self):
        self.assertEqual(plan.digest(self.p),plan.digest(plan.compile_plan(self.input)))
        self.assertEqual(review.audit([self.p])["scope"][self.p["id"]]["default"], ["office","receiving","sales"])
        self.assertEqual(self.p["overrides"], self.input["overrides"])

    def test_override(self):
        edit = copy.deepcopy(self.input)
        edit["overrides"]["upper_bays"]["value"] = 4
        altered = plan.compile_plan(edit)
        self.assertEqual(self.p["rooms"], altered["rooms"])
        self.assertEqual(self.p["fixtures"], altered["fixtures"])
        self.assertEqual(len(self.p["openings"])+2, len(altered["openings"]))
        self.assertEqual(self.p["searches"], altered["searches"])
        self.assertEqual(self.p, plan.compile_plan())
        edit["overrides"]["upper_bays"]["value"] = 9
        with self.assertRaisesRegex(ValueError, "pier width"):
            plan.compile_plan(edit)

    def test_invalid_site(self):
        roads, lots = parcel.test_block()
        lots[0]["footprint"][1][0] += .25
        with self.assertRaisesRegex(ValueError, "setback"):
            parcel.validate_block(roads,lots)

    def test_out_of_room(self):
        self.opening("ledger")["b"] = "receiving"
        with self.assertRaisesRegex(ValueError, "misses receiving"):
            plan.validate(self.p)

    def test_floating_window(self):
        self.opening("receipts")["at"][2] += .25
        with self.assertRaisesRegex(ValueError, "detached"):
            plan.validate(self.p)

    def test_bad_headroom(self):
        self.opening("shop")["height"] = 1.65
        with self.assertRaisesRegex(ValueError, "infeasible"):
            plan.validate(self.p)

    def test_blocked_door(self):
        next(f for f in self.p["fixtures"] if f["id"]=="guest")["at"] = [2.25,0,-9.55]
        with self.assertRaisesRegex(ValueError, "obstructed"):
            plan.validate(self.p)

    def test_closed_unreachable(self):
        self.opening("staff")["state"] = "sealed"
        with self.assertRaisesRegex(ValueError, "unreachable"):
            plan.validate(self.p)

    def test_unauthorized_entry(self):
        self.opening("private")["state"] = "operable"
        with self.assertRaisesRegex(ValueError, "portal leak"):
            plan.validate(self.p)

    def test_closed_rewards(self):
        self.p["objectives"] = [{"id":"invalid","room":"press"}]
        with self.assertRaisesRegex(ValueError, "unreachable objectives"):
            plan.validate(self.p)
        self.p["objectives"].clear()
        self.p["searches"][0]["room"] = "press"
        with self.assertRaisesRegex(ValueError, "unreachable searches"):
            plan.validate(self.p)

    def test_recolor_duplicate_and_neighbor(self):
        other = copy.deepcopy(self.p)
        other.update(id="next", parcel_id="next", seed=21, construction="freshly painted", origin=[self.p["origin"][0]+12,*self.p["origin"][1:]])
        with self.assertRaisesRegex(ValueError, "duplicate building"):
            review.audit([self.p, other])
        other["fixtures"][0]["at"][2] += .12
        issues = review.audit([self.p,other])["warnings"]
        self.assertTrue(any("similar street" in i for i in issues))

    def test_no_fixture_credit(self):
        for stage in ("pilot", "second_pilot", "district", "city"):
            with self.subTest(stage=stage), self.assertRaises(ValueError):
                review.audit([self.p],stage,lots={self.p["parcel_id"]:dict(fixture=True)})

    def test_program_mismatch(self):
        self.p["rooms"][0]["rect"][1] = -11
        with self.assertRaisesRegex(ValueError, "overlapping rooms"):
            plan.validate(self.p)

    def test_wrong_permanent_class(self):
        for key in ("conditional","inaccessible","full"):
            self.p["access"] = key
            with self.subTest(access=key), self.assertRaises(ValueError):
                plan.validate(self.p)


if __name__ == "__main__":
    unittest.main()
