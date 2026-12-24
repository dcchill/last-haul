"""Both storeys of the luncheonette, including invalid placements."""
import unittest

from . import lunch, lunch_furnish


class DiningTests(unittest.TestCase):
    def setUp(self):
        self.plan = lunch.compiled()
        self.items = {r["id"]:r for r in self.plan["fixtures"]}

    def test_replay_and_ledger(self):
        self.assertEqual(lunch.compiled(),self.plan)
        ledger = next(r for r in self.plan["searches"] if r["id"] == "ledger")
        self.assertAlmostEqual(ledger["at"][1],3.85+.613)
        self.assertEqual(ledger["room"],"office")
        self.assertEqual(self.items["pantry"]["room"],"kitchen")
        self.assertEqual(self.items["cartons"]["room"],"stock")
        self.assertEqual(self.plan["loot_table"],"food_supply")

    def test_upstairs_chair_on_ground(self):
        self.items["seat_0_0_1"]["at"][1] = 0
        with self.assertRaisesRegex(ValueError,"outside floor"):
            lunch_furnish.validate(self.plan)

    def test_misaligned_stock(self):
        self.items["line_0"]["stock"][0][2] += .024
        with self.assertRaisesRegex(ValueError,"unsupported"):
            lunch_furnish.validate(self.plan)

    def test_rolled_edge(self):
        self.items["cafe_0"]["stock"][0][3] = .299
        with self.assertRaisesRegex(ValueError,"table overhang"):
            lunch_furnish.validate(self.plan)

    def test_no_till(self):
        self.items["till"]["stock"].pop(0)
        with self.assertRaisesRegex(ValueError,"till screen"):
            lunch_furnish.validate(self.plan)

    def test_unplugged(self):
        self.items["pantry"]["stock"].pop(0)
        with self.assertRaisesRegex(ValueError,"counter outlet"):
            lunch_furnish.validate(self.plan)

    def test_air(self):
        self.items["range"]["flue"] += .13
        with self.assertRaisesRegex(ValueError,"stove extraction"):
            lunch_furnish.validate(self.plan)

    def test_blocked_landing(self):
        self.items["visitor"]["at"] = [-2.487,3.85,-9.305]
        self.items["visitor"]["room"] = "banquet"
        with self.assertRaisesRegex(ValueError,"blocks landing"):
            lunch_furnish.validate(self.plan)
