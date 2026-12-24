"""Tests for survey-bound design proposals. No generated buildings enter the census."""

from collections import Counter
import unittest

if __package__:
    from . import allocation as plan
else:
    import allocation as plan


class AllocationTests(unittest.TestCase):
    def setUp(self):
        self.p, self.b, self.s, self.photos = plan.read_inputs()
        self.first = self.p["groups"][self.p["study_windows"][0]]
        self.service = self.p["groups"]["Tracks and East Cary"]

    def build(self):
        return plan.allocate(self.p, self.b, self.s, self.photos)

    def test_exact_sheet_and_independent_walks(self):
        rows, reserve = self.build()
        self.assertEqual(plan.sheet(rows), plan.OUTPUT.read_text(encoding="utf-8"))
        self.assertEqual(Counter(r["proposed_access"] for r in rows), plan.CITY)
        self.assertEqual((len({r["site"] for r in rows}), len(reserve)), (200, 9))
        self.assertFalse({r["site"] for r in rows} & set(reserve + self.s["crossing_ids_excluded"]))
        for name in self.p["study_windows"]:
            walk = [r for r in rows if r["group"] == name]
            self.assertEqual(Counter(r["proposed_access"] for r in walk), plan.PILOT)
            for field in ("shared_edge", "rear_ray", "corner_review"):
                self.assertTrue(any(r[field] for r in walk))
        self.assertTrue(all(bool(r["need"]) == (r["proposed_access"] == "conditional") for r in rows))
        self.assertTrue(all("id" not in r and "parcel_id" not in r and "condition" not in r for r in rows))
        self.p["groups"] = dict(reversed(self.p["groups"].items()))
        self.assertEqual((rows, reserve), self.build())

    def test_one_study_and_its_source(self):
        rows, _ = self.build()
        r = rows[0]
        self.assertEqual((r["site"], r["mapped_use"], r["family"], r["proposed_access"]),
                         ("way/426916243", "apartments", "iron_druggist/1", "partial"))
        self.assertEqual((r["street"], r["side"], r["rear_ray"]),
                         ("South 19th Street", "NW", "way/749357732"))
        self.service["inaccessible"].append(self.service["partial"].pop(0))
        with self.assertRaisesRegex(ValueError, "19th Street"):
            self.build()

    def test_wrong_boundary(self):
        self.b["polygon_xz"][2][1] += .1
        with self.assertRaisesRegex(ValueError, "boundary"):
            self.build()

    def test_survey_drift(self):
        self.s["sites"][0]["holes"].clear()
        with self.assertRaisesRegex(ValueError, "survey changed"):
            self.build()

    def test_unindexed_photo(self):
        self.p["families"]["walkup"]["photos"][0] = "missing"
        with self.assertRaisesRegex(ValueError, "photo study"):
            self.build()

    def test_wrong_site_or_duplicate(self):
        entry = self.first["full"][0]
        for key in (self.first["full"][1][0], "way/225586223", "way/0", self.s["crossing_ids_excluded"][0]):
            entry[0] = key
            with self.assertRaisesRegex(ValueError, "shortlist"):
                self.build()

    def test_district_overflow(self):
        self.service["inaccessible"].append(self.service["full"].pop())
        with self.assertRaisesRegex(ValueError, "city access mix"):
            self.build()

    def test_window_quota(self):
        self.first["inaccessible"].append(self.first["full"].pop())
        with self.assertRaisesRegex(ValueError, "study mix"):
            self.build()

    def test_distant_substitution(self):
        a, b = self.first["full"], self.service["full"]
        a[0], b[0] = b[0], a[0]
        with self.assertRaisesRegex(ValueError, "disconnected"):
            self.build()

    def test_outside_family_envelope(self):
        self.first["full"][0][1] = "market_hall"
        with self.assertRaisesRegex(ValueError, "incompatible width"):
            self.build()

    def test_mapped_use(self):
        self.p["families"]["office_slab"]["mapped_uses"] = ["house"]
        with self.assertRaisesRegex(ValueError, "mapped use"):
            self.build()

    def test_unfounded_condition(self):
        self.p["families"]["workshop"]["need"] = "auto_unlock"
        with self.assertRaisesRegex(ValueError, "unsupported need"):
            self.build()

    def test_no_corner(self):
        site = next(s for s in self.s["sites"] if s["osm_id"] == plan.STUDY)
        with self.assertRaisesRegex(ValueError, "transverse"):
            plan.corner_street(site, [])


if __name__ == "__main__":
    unittest.main()
