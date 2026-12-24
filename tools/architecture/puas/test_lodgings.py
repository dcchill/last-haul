import unittest
from . import lodgings as homes, boarding, review
from .city_plan import validate


class LodgingTest(unittest.TestCase):
    def test_street_and_private_stairs(self):
        for maker, suites, levels, entries in [(homes.rail,1,4,2), (homes.terrace,2,3,4)]:
            p=maker()
            self.assertEqual(p,maker())
            self.assertEqual(len(p["stairs"]),2)
            self.assertEqual(len(p["lodging"]["portals"]),suites)
            self.assertEqual(len(p["floors"]),levels)
            self.assertNotIn("spawn",p)
            external=[o for o in p["openings"] if o["a"]=="exterior"]
            self.assertEqual(sum(o["kind"]=="door" for o in external),entries)
            self.assertTrue(all(o["wall"] not in p["party"] for o in external))
            self.assertFalse(p["fixtures"] or p["searches"] or any(r["reachable"] for r in p["rooms"]))
            self.assertLessEqual(p["lodging"]["drop"]/p["lodging"]["steps"],.175)
            for core in p["stairs"]:
                self.assertEqual(core["floors"],[l["id"] for l in p["floors"]])
                for level in core["floors"]:
                    x,y,z,t=core["rect"]
                    self.assertTrue(any(r["floor"]==level and r["use"]=="stair" and
                        r["rect"][0]<=x<z<=r["rect"][2] and r["rect"][1]<=y<t<=r["rect"][3] for r in p["rooms"]))

    def test_crew_board_clears_bell_and_casing(self):
        p=homes.rail()
        x=p["lodging"]["board"]
        self.assertLess(x,0)
        for leaf in p["openings"]:
            if leaf["run"]=="street_front":
                self.assertGreater(abs(x-leaf["u"]),leaf["width"]/2+.3195+.08)

    def test_alternatives_and_differences(self):
        plans=[homes.rail(),homes.terrace(),boarding.program()]
        record=review.audit(plans)
        self.assertFalse(record["warnings"])
        self.assertEqual(len({r["structure"] for r in record["signatures"].values()}),3)
        alternate=homes.rail(bays=7,rise=3.33)
        self.assertNotEqual(len(plans[0]["rooms"]),len(alternate["rooms"]))
        self.assertEqual(plans[0]["parcel_id"],alternate["parcel_id"])
        self.assertEqual(plans[0]["site"],alternate["site"])

    def test_no_unreachable_rooms_or_arbitrary_sites(self):
        for edit in [dict(bays=10),dict(bays=True),dict(rise=2.3)]:
            with self.assertRaises(ValueError):
                homes.rail(**edit)
        for field,value in [("survey","unverified"),("suites",3),("street_drop",11)]:
            with self.assertRaises(ValueError):
                homes.compile_lodging(homes.RAIL | {field:value})
        p=homes.terrace()
        leaf=next(o for o in p["openings"] if o["a"]=="exterior" and o["kind"]=="door")
        leaf["state"]="operable"
        with self.assertRaisesRegex(ValueError,"portal leak"):
            validate(p)
