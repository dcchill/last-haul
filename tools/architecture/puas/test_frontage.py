"""Wall constraints are derived from neighbors, including property beyond the study row."""
import unittest

if __package__:
    from . import frontage
else:
    import frontage


class WallTests(unittest.TestCase):
    def test_arrangement(self):
        record = frontage.verify()
        self.assertEqual(len(record["sites"]), 9)
        self.assertAlmostEqual(record["frontage_m"],81.246)
        self.assertAlmostEqual(record["wall_rise_m"],2.018)
        self.assertAlmostEqual(record["curb_rise_m"],1.845)
        self.assertEqual(sum(r["front"] for r in record["sites"][0]["runs"]),2)
        party = record["sites"][-1]["runs"][2]
        self.assertEqual(party["blind_m"],[[0,15.62329,"way/207703626"]])
        with self.assertRaisesRegex(ValueError,"party wall"):
            frontage.check_opening(party, 5.,1.8,.1)
        frontage.check_opening(record["sites"][-1]["runs"][3],7.,1.8,.1)

    def test_unequal_subdivision(self):
        intervals = frontage.spans((0,2),(14,2),[
            ("a",[(3,8),(3,2),(5,2),(6,2)]),
            ("b",[(19,2),(9,2),(9,-2)]),
            ("c",[(0,2),(-3,2)]),
        ])
        self.assertEqual(intervals,[[3,6,"a"],[9,14,"b"]])
        run = dict(length_m=14,blind_m=intervals)
        frontage.check_opening(run,7.5,2.6,.15)
        for center,w in [(7.5,2.9),(5,1),(1,2)]:
            with self.subTest(center=center), self.assertRaises(ValueError):
                frontage.check_opening(run,center,w,.15)

    def test_conflicting_neighbors(self):
        with self.assertRaisesRegex(ValueError,"more than one"):
            frontage.spans((2,2),(2,15),[("one",[(2,4),(2,8)]),("two",[(2,6),(2,12)])])

    def test_neighbor_on_unselected_lot(self):
        records = frontage.verify()["sites"]
        self.assertNotIn("way/207703652",[r["site"] for r in records])
        for i in (0,1):
            self.assertIn("way/207703652",[k for wall in records[i]["runs"] for _,_,k in wall["blind_m"]])


if __name__=="__main__":
    unittest.main()
