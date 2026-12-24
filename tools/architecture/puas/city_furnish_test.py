"""Check the actual East Main plan and adverse mutations. No site issuance."""
import unittest

from . import city_furnish, city_plan


class InteriorTests(unittest.TestCase):
    def setUp(self):
        self.plan = city_plan.market()
        city_furnish.fit(self.plan)
        self.items = {f["id"]: f for f in self.plan["fixtures"]}

    def test_replay_and_occupation(self):
        sample = city_plan.market()
        city_furnish.fit(sample)
        self.assertEqual(sample, self.plan)
        self.assertEqual({f["room"] for f in self.items.values()},
                         {r["id"] for r in sample["rooms"] if r["reachable"]})
        self.assertEqual(sample["loot_table"], "food_supply")
        self.assertEqual({s["id"] for s in sample["searches"]}, {"pantry", "cartons", "ledger"})
        self.assertEqual(len([f for f in self.items.values() if f["asset"] == "market/low_bay"]), 16)
        self.assertEqual(len([f for f in self.items.values() if f["asset"] == "market/wall_bay"]), 2)
        city_plan.validate(sample)

    def test_no_generic_fallback(self):
        self.plan["archetype"] = "other"
        with self.assertRaisesRegex(ValueError, "unqualified"):
            city_furnish.fit(self.plan)

    def test_no_unreachable_furniture(self):
        self.plan["rooms"][0]["reachable"] = False
        with self.assertRaisesRegex(ValueError, "room program"):
            city_furnish.check(self.plan)

    def test_pressure_on_office_door(self):
        self.items["driver"]["at"] = [-5.15, 0, -10.584]
        with self.assertRaisesRegex(ValueError, "door_staff"):
            city_furnish.check(self.plan)

    def test_blocked_aisle(self):
        self.items["seeds"]["at"] = [.65, 0, -3.6]
        with self.assertRaisesRegex(ValueError, "main aisle"):
            city_furnish.check(self.plan)

    def test_standoff(self):
        self.plan["searches"][0]["stand"][0] += .10
        with self.assertRaisesRegex(ValueError, "compartment"):
            city_furnish.check(self.plan)

    def test_stack(self):
        self.items["till"]["stock"][2] = self.items["till"]["stock"][1]
        with self.assertRaisesRegex(ValueError, "overlaps"):
            city_furnish.check(self.plan)

    def test_shelf(self):
        self.items["back_0"]["stock"][-1][2] += .03
        with self.assertRaisesRegex(ValueError, "detached"):
            city_furnish.check(self.plan)

    def test_clearance_overhead(self):
        strip = next(f for f in self.items.values() if f["asset"] == "lunch_room/housing")
        strip["at"][2] = -3.32
        with self.assertRaisesRegex(ValueError, "crosses a beam"):
            city_furnish.check(self.plan)

    def test_unknown_part(self):
        self.items["ledger"]["stock"][1][0] = "unregistered/print"
        with self.assertRaisesRegex(ValueError, "invalid product"):
            city_furnish.check(self.plan)
