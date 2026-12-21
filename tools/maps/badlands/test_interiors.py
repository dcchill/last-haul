"""Mutation checks for the deployed room audit. No files are changed."""
import json
import unittest
from copy import deepcopy

from audit_interiors import audit
from measured import Drawing
from rooms import ROOT


class InteriorAudit(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        data = json.loads((ROOT/"data/terrain/river_bend.json").read_text(encoding="utf8"))
        cls.flight = data["buildings"]["flight"]
        cls.home = data["blocks"]["block_162"]
        cls.office = data["blocks"]["block_108"]

    def setUp(self):
        self.room = deepcopy(self.home)

    def findings(self):
        _,_,errors = audit({"sample":self.room,"flight":self.flight})
        return {issue[1] for issue in errors}

    def add(self,key,x,z,yaw=0):
        drawing = Drawing("","",0,(),0,0,0)
        drawing.place(key,x,z,yaw)
        self.room["furniture"].extend(drawing.furniture)
        self.room["footprints"].append(list(drawing.bounds[0].exterior.coords)[:4])

    def test_generated_programs_are_stable(self):
        from towns import buildings
        land = json.loads((ROOT/"data/terrain/river_bend.json").read_text())["blocks"]
        generated = buildings()
        self.assertEqual(generated, buildings())
        self.assertEqual(generated.keys(),land.keys())
        for key,plan in generated.items():
            baked = land[key]
            for field in ("rooms","walls","parts","paths","furniture","bays","searches","mounts","surfaces","columns","site_cuts"):
                self.assertEqual(json.loads(json.dumps(plan[field])),baked[field],(key,field))

    def test_clean(self):
        self.assertFalse(self.findings())

    def test_forecourt_barrier(self):
        self.room["site_cuts"].append([0,self.room["d"]/2+.12,2.,.2])
        self.assertIn("blocked exterior approach",self.findings())

    def test_blocked_entry(self):
        self.add("bookshelf",0,self.room["d"]/2-.32)
        self.assertTrue({"doorway","passage"} <= self.findings())

    def test_glass(self):
        a = self.room["w"]/2
        self.add("locker",a-.53,self.room["d"]*.27,-90)
        self.assertIn("window",self.findings())

    def test_mount_over_glass(self):
        self.room["mounts"][0][1:5] = [self.room["w"]*.29,1.7,self.room["d"]/2-.16,180]
        self.assertIn("unsupported mount",self.findings())

    def test_missing_contact(self):
        self.room["surfaces"][0][3] += .18
        self.room["floor_offsets"]["toilet"] = .14
        self.assertTrue({"floating or overhanging","ground contact"} <= self.findings())

    def test_reversed_operator(self):
        self.room = deepcopy(self.office)
        next(r for r in self.room["furniture"] if r[0]=="dining_chair")[3] += 180
        self.assertIn("unpaired desk",self.findings())

    def test_detached_prop(self):
        self.room["surfaces"][0][0] = -1
        self.assertIn("invalid support",self.findings())

    def test_repeated_plan(self):
        _,_,errors = audit({"a":self.room,"b":deepcopy(self.room),"flight":self.flight})
        self.assertIn("duplicate arrangement",{issue[1] for issue in errors})

    def test_collision(self):
        self.add(*self.room["furniture"][0])
        self.assertIn("collision",self.findings())


if __name__=="__main__":
    unittest.main()

