"""Regress the retail plan without writing any production or fixture assets."""
import unittest
from unittest.mock import patch

if __package__:
    from . import furnish, plan
else:
    import furnish
    import plan


class FittingTests(unittest.TestCase):
    def setUp(self):
        self.plan = plan.compile_plan()
        self.fixtures = {f["id"]: f for f in self.plan["fixtures"]}

    def validate(self):
        furnish.validate_furniture(self.plan)

    def test_rebuild(self):
        furnish.furnish(self.plan)
        self.assertEqual(self.plan, plan.compile_plan())

    def test_handle_must_belong_to_a_fixture(self):
        self.plan["searches"][1]["at"][0] += .15
        with self.assertRaisesRegex(ValueError, "handle"):
            self.validate()

    def test_approach(self):
        self.fixtures["guest"]["at"] = [2.24, 0, -9.42]
        with self.assertRaisesRegex(ValueError, "approach obstructed"):
            self.validate()

    def test_unknown_asset(self):
        self.fixtures["guest"]["asset"] = "lunch_room/nonexistent"
        with self.assertRaisesRegex(ValueError, "unknown fixture"):
            self.validate()

    def test_wrong_license(self):
        path, credit, slug = furnish.LICENSED["kit/office_desk"]
        with patch.dict(furnish.LICENSED, {"kit/office_desk": (path, credit, slug+"_unapproved")}):
            with self.assertRaisesRegex(ValueError, "CC0"):
                self.validate()

    def test_empty_support(self):
        self.fixtures["retail_0"]["stock"].clear()
        with self.assertRaisesRegex(ValueError, "missing stock"):
            self.validate()

    def test_overlap(self):
        stock = self.fixtures["retail_0"]["stock"]
        stock.append(stock[0])
        with self.assertRaisesRegex(ValueError, "overlaps stock"):
            self.validate()

    def test_overhang(self):
        self.fixtures["compounding"]["stock"][0][3] += .26
        with self.assertRaisesRegex(ValueError, "overhang"):
            self.validate()

    def test_levitation(self):
        self.fixtures["compounding"]["stock"][0][2] += .02
        with self.assertRaisesRegex(ValueError, "detached"):
            self.validate()


if __name__ == "__main__":
    unittest.main()
