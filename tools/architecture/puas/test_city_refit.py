from copy import deepcopy
import unittest

from .city_refit import verify_fit


class OccupiedReview(unittest.TestCase):
    def setUp(self):
        self.old=dict(id="office",access="partial",condition="",overrides={"lettering":"RENT"},
                      fixtures=[dict(id="desk",at=[1,0,2])],views={},rooms=[dict(id="study")],
                      searches=[dict(id="ledger",room="study",fixture="desk",stand=[1,3],at=[1,1,2])])

    def test_furniture_moves_with_handle_and_lens(self):
        new=deepcopy(self.old)
        new["fixtures"][0]["at"][2]+=1
        new["searches"][0]["at"][2]+=1
        new["searches"][0]["stand"][1]+=1
        new["views"]["study"]=[0,1.5,1,1,1,3,68]
        verify_fit(self.old,new)

    def test_protect_installed_leases(self):
        for key,val in (("access","full"),("rooms",[]),("overrides",{}),("condition","quest"),
                        ("parcel_id","way/31"),("searches",[])):
            with self.subTest(key=key), self.assertRaises(ValueError):
                verify_fit(self.old,dict(self.old,**{key:val}))

    def test_glazing_preserves_head_and_all_portals(self):
        pane=dict(kind="window",state="glazed",a="exterior",b="office",height=1.449,at=[4,1.963,-5])
        old=dict(self.old,openings=[pane])
        revised=dict(pane,height=1.147,at=[4,2.265,-5])
        verify_fit(old,dict(old,openings=[revised]))
        for mutation in (dict(kind="door"),dict(b="lobby"),dict(height=2),dict(at=[3,2.265,-5])):
            with self.subTest(mutation=mutation), self.assertRaises(ValueError):
                verify_fit(old,dict(old,openings=[dict(revised,**mutation)]))
        with self.assertRaises(ValueError):
            verify_fit(old,dict(old,openings=[]))

    def test_protect_saved_references(self):
        for key in ("id","fixture","room"):
            new=deepcopy(self.old)
            new["searches"][0][key]="different"
            with self.subTest(key=key), self.assertRaises(ValueError):
                verify_fit(self.old,new)
