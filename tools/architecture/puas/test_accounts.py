import unittest
from . import accounts, counting_house, review, sight_clearance, city_wallfit


class AccountCases(unittest.TestCase):
    def test_street_shutters_ignore_parallel_partitions(self):
        for width in (9,11):
            p=accounts.trust(bays=width)
            self.assertFalse(p["fixtures"] or p["searches"] or any(r["reachable"] for r in p["rooms"]))
            self.assertTrue(any(o["wall"]=="front" and o["a"]!="exterior" for o in p["openings"]))
            self.assertEqual(p["street_grilles"],["cash","manager"])
            self.assertEqual(len([o for o in p["openings"] if o["run"]=="street_front"]),width)

    def test_work_aisle(self):
        for lobby in (8.57,8.861,9.367):
            p=accounts.slip(lobby=lobby)
            self.assertEqual([s["room"] for s in p["searches"]],["surveyors","files"])
            self.assertEqual(city_wallfit.check(p),4)
            self.assertEqual(sight_clearance.check(p),4)
            self.assertTrue(all(o["wall"] not in p["party"] for o in p["openings"] if o["a"]=="exterior"))
            pic=next(f for f in p["fixtures"] if f["id"]=="licenses")
            pic["at"][2]=-6.942
            with self.assertRaisesRegex(ValueError,"masked by claims"):
                sight_clearance.check(p)

    def test_shared_millwork_different_layout(self):
        plans=[accounts.trust(),accounts.slip(),counting_house.compiled()]
        a=review.audit(plans)
        self.assertFalse(a["warnings"])
        self.assertEqual(len({r["structure"] for r in a["signatures"].values()}),3)
        self.assertEqual(plans[1],accounts.slip())
        for f,args in ((accounts.trust,{"bays":6}), (accounts.trust,{"rise":3.1}),
                       (accounts.slip,{"lobby":9.43,"division":14.921})):
            with self.assertRaises(ValueError):
                f(**args)
