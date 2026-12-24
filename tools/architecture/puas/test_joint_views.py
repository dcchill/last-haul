"""Geometry-only camera regressions. No trial placement or quota entries."""
from copy import deepcopy
import unittest

from . import joint_views as q


class Ground:
    def height(self,x,z):
        return .015*x-.01*z


def plan(key="subject", origin=(0.,0.,0.), yaw=0., width=8., depth=15., rise=8.):
    return dict(id=key,origin=origin,yaw=yaw,width=width,depth=depth,
                floors=[dict(id="street",y=0.,height=rise)],
                volumes=[dict(rect=[-width*.5,-depth,width*.5,0.])],
                rooms=[dict(id="shop",rect=[-3.,-11.,3.,-1.],floor="street",reachable=True)],
                views=dict(front=[0,1.6,11,0,3,0,65],street=[3,1.6,9,0,3,0,62],
                           east=[14,1.6,-7,4,3,-7,65],west=[-14,1.6,-7,-4,3,-7,65],
                           rear=[0,1.6,-24,0,3,-15,65],roof=[0,20,-4,0,8,-8,65],
                           shop=[1,1.6,-3,2,1,-6,70]))


class JointViews(unittest.TestCase):
    def test_enclosed_rear_needs_both_returns_and_continuous_obstruction(self):
        p=plan()
        p["party"]={"east":"a","west":"b","rear":"c"}
        def rear(gap):
            neighbors=[plan("a",(8.2,0,0),depth=30,rise=11),
                       plan("b",(-8.2,0,0),depth=30,rise=11),
                       plan("c",(0,0,-15-gap),rise=12)]
            return q.Survey(p,neighbors,Ground()).solve("rear",p["views"]["rear"])
        result=rear(.35)
        self.assertEqual(result["kind"],"blind")
        self.assertIn("enclosed",result)
        self.assertGreater(result["primary"][1],12)
        self.assertGreater(result["second"][2],0)
        self.assertEqual(result["day"],"joint_rear_walk")
        self.assertEqual(rear(.61)["kind"],"unresolved")
        del p["party"]["west"]
        self.assertEqual(rear(.35)["kind"],"unresolved")

    def test_engine_json_round_trip(self):
        from .city_gallery import same_pose
        p=[1.1,1.456,4.2490000000000006,0,0,0,70]
        self.assertTrue(same_pose(p,[1.1,1.456,4.249,0.,0.,0.,70.]))
        for bad in (p[:-1],None,[True,*p[1:]],[1.10000001,*p[1:]]):
            self.assertFalse(same_pose(bad,p))

    def test_orchard_foliage_requires_an_installed_tree_and_walkable_replacement(self):
        p=plan("n18_102")
        p["views"]["approach"]=[7.136,-.076,8.368,.186,2.717,.097,64]
        original=deepcopy(p["views"])
        self.assertEqual(q.resolve(p,[p],Ground())[1],{})
        host=plan("street",(51.,0.,0.))
        host["streetscape"]=[dict(kind="pasture_maple",at=[5.291-51,0,5.602])]
        poses,draft=q.resolve(p,[p,host],Ground())
        self.assertEqual(set(draft),{"approach"})
        self.assertEqual(p["views"],original)
        new=poses["approach"]
        self.assertEqual(new[3:],original["approach"][3:])
        self.assertEqual(new[::2][:2],[1.42,8.516])
        probe=dict(intercept="n18_102",contacts=[],nav=True,near=.17,support=False)
        checks={"n18_102/approach":dict(original=dict(intercept="n18_102"),primary=probe)}
        self.assertIn("approach",q.qualify(p,original,draft,checks)[2])
        probe["support"]=True
        self.assertEqual(q.qualify(p,original,draft,checks)[0],{"approach":new})

    def test_isolated_and_mutation(self):
        p=plan()
        before=deepcopy(p)
        poses, report=q.resolve(p,[p],Ground())
        self.assertEqual(report,{})
        self.assertEqual(poses,p["views"])
        poses["front"][0]+=4
        self.assertEqual(p,before)

    def test_occupied_seat_and_blind_wall(self):
        p=plan()
        next_door=plan("adjacent",(9.,0.,0.),width=10.,rise=12.)
        before=deepcopy(p)
        views,changes=q.resolve(p,[p,next_door],Ground())
        row=changes["east"]
        self.assertEqual(row["kind"],"blind")
        self.assertEqual(row["occupied"],["adjacent"])
        self.assertGreater(views["east"][1],8.)
        position=views["joint_east_walk"]
        self.assertAlmostEqual(position[1],Ground().height(position[0],position[2])+q.EYE,places=4)
        self.assertEqual({k:v for k,v in views.items() if k in p["views"] and k!="east"},
                         {k:v for k,v in p["views"].items() if k!="east"})
        self.assertEqual((views,changes),q.resolve(p,[next_door,p],Ground()))
        self.assertEqual(p,before)

    def test_rotated_building_across_an_alley(self):
        p=plan()
        q2=plan("opposite",(11.,0.,-7.),yaw=90.,width=14.,depth=3.)
        poses,changes=q.resolve(p,[q2,p],Ground())
        row=changes["east"]
        self.assertEqual(row["occupied"],[])
        self.assertEqual(row["obscured"],["opposite"])
        self.assertEqual(row["kind"],"elevation")
        self.assertEqual(poses["east"][-1],65)
        self.assertIn("joint_east_seam",poses)
        self.assertTrue(q.Survey(p,[q2],Ground()).visible(poses["east"][:3],poses["east"][3:6]))

    def test_upper_setback_and_beyond_target(self):
        p=plan()
        across=plan("behind",(21.,0.,0.))
        low=plan("lower",(9.,0.,0.),rise=3.)
        survey=q.Survey(p,[across,low],Ground())
        self.assertEqual(survey.blockers([14,8,-7],[4,6,-7]),[])
        self.assertEqual(survey.blockers([14,1,-7],[4,2,-7]),["lower"])

    def test_lost_street_and_elevation_are_distinct(self):
        p=plan(width=31.)
        q2=plan("opposite",(1.,0.,29.),width=47.,depth=8.)
        p["views"]["front"][2]=24.
        p["views"]["street"][2]=25.
        poses,changes=q.resolve(p,[p,q2],Ground())
        self.assertEqual(changes["street"]["kind"],"approach")
        self.assertNotIn("joint_street_seam",poses)
        self.assertGreater(poses["front"][2],14.)
        self.assertGreater(abs(poses["street"][0]-poses["street"][3]),9.)

    def test_gate_closeup_preserves_latch_across_narrow_alley(self):
        p=plan()
        p["views"]["dock"]=[.4,.82,-19.44,-1.7,1.37,-15.167,64]
        other=plan("opposite",(0.,0.,-18.6),width=26.)
        views,changes=q.resolve(p,[p,other],Ground())
        self.assertEqual(changes["dock"]["occupied"],["opposite"])
        self.assertEqual(changes["dock"]["kind"],"approach")
        self.assertEqual(views["dock"][3:],p["views"]["dock"][3:])
        self.assertAlmostEqual(views["dock"][2],-18.)
        self.assertTrue(q.Survey(p,[other],Ground()).visible(views["dock"][:3],views["dock"][3:6]))

    def test_preserve_and_require_rooms(self):
        for key in ["shop","roof","front","east","west"]:
            p=plan()
            del p["views"][key]
            with self.assertRaises(ValueError):
                q.resolve(p,[p],Ground())
        p=plan()
        p["views"]["shop"][1]=3.
        with self.assertRaises(ValueError):
            q.resolve(p,[p],Ground())

    def test_real_hit_can_preserve_a_return(self):
        p=plan()
        q2=plan("opposite",(11.,0.,-7.),yaw=90.,width=14.,depth=3.)
        _,draft=q.resolve(p,[q2,p],Ground())
        checks={"subject/east":{"original":{"intercept":"subject"}}}
        self.assertEqual(q.qualify(p,p["views"],draft,checks),({},{"east":"retained"},{}))

    def test_roof_clears_unreported_parapet(self):
        p=plan()
        pose=p["views"]["roof"]
        raised=pose.copy()
        raised[1]+=4
        draft={"roof":dict(original=pose,occupied=[],obscured=["high"],kind="elevated",primary=raised)}
        checks={"subject/roof":{"original":{"intercept":"subject"},"primary":{"intercept":"subject"}}}
        self.assertEqual(q.qualify(p,p["views"],draft,checks),({"roof":raised},{"roof":"elevated"},{}))

    def test_unwalkable_pose_cannot_be_accepted(self):
        p=plan()
        q2=plan("opposite",(11.,0.,-7.),yaw=90.,width=14.,depth=3.)
        _,draft=q.resolve(p,[q2,p],Ground())
        checks={"subject/east":{"original":{"intercept":"opposite"},
                                "primary":dict(intercept="",nav=False,near=.5,contacts=[],support=True),
                                "second":dict(intercept="")}}
        patches,_,issues=q.qualify(p,p["views"],draft,checks)
        self.assertFalse(patches)
        self.assertIn("east",issues)


if __name__ == "__main__":
    unittest.main()
