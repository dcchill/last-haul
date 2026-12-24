"""Upper floor finish should be uninterrupted over a lower partition."""
from itertools import product
import unittest

from .slab_finish import seat_partitions


class Point(list):
    y=property(lambda self:self[1],lambda self,value:self.__setitem__(1,value))


def part(material,x,z,u,v,height,top=4.2):
    points=[Point(p) for p in product((x,u),(top-height,top),(z,v))]
    return material,points,range(6),None


class SlabFinish(unittest.TestCase):
    def setUp(self):
        self.plan=dict(floors=[dict(id="upper",y=4.2)],
                       rooms=[dict(floor="upper",rect=[0,0,4,4],reachable=True)])
        self.wall=part("plaster",.7,.2,.86,3.65,4.2)
        self.groups={"Shell":[self.wall],"Interiors":[part("wood",0,0,4,1.5,.016),
                                                      part("wood",0,1.5,4,4,.016)]}

    def test_abutting_floor_sections(self):
        self.assertEqual(seat_partitions(self.plan,self.groups),1)
        self.assertEqual({round(p.y,3) for p in self.wall[1]},{0.,4.192})
        self.assertEqual(seat_partitions(self.plan,self.groups),0)
        for board in self.groups["Interiors"]:
            self.assertEqual(max(p.y for p in board[1]),4.2)

    def test_gap_above_stair(self):
        self.groups["Interiors"].append(self.groups["Interiors"][0])
        self.groups["Interiors"][1]=part("wood",0,1.6,4,4,.016)
        self.assertEqual(seat_partitions(self.plan,self.groups),0)
        self.assertEqual(max(p.y for p in self.wall[1]),4.2)

    def test_undisturbed_caps(self):
        for a in (part("plaster",6,.4,6.12,3,4),part("plaster",1,1,1.15,3,.06),
                  part("brick",.7,.2,.86,3.65,4.2),part("plaster",.7,.2,.86,3.65,3.,3.8)):
            self.groups["Shell"]=[a]
            self.assertEqual(seat_partitions(self.plan,self.groups),0)
        self.groups["Shell"]=[self.wall]
        self.plan["rooms"][0]["reachable"]=False
        self.assertEqual(seat_partitions(self.plan,self.groups),0)
