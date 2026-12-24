"""Exercise the independent check on the same triangle data the importer sees."""
import struct
import unittest

from .upper_finish import verify


class UpperFloorTest(unittest.TestCase):
    def setUp(self):
        self.plan = dict(id="fixture", floors=[dict(id="upper",y=4.2)],
                         rooms=[dict(id="landing",floor="upper",reachable=True,rect=[0,0,3,3])])
        self.mesh = dict(meshes=[dict(name="Shell",primitives=[
                         dict(material=0,attributes=dict(POSITION=0),indices=1)])],
                         materials=[dict(name="plaster")],
                         accessors=[dict(type="VEC3",componentType=5126,bufferView=0,count=3),
                                    dict(type="SCALAR",componentType=5123,bufferView=1,count=3)],
                         bufferViews=[dict(byteStride=16),dict(byteOffset=48)])

    def cap(self, height, x=.25, reverse=False):
        points = [(x,0),(x,.125),(x+2,.125)]
        binary = b"".join(struct.pack("<fff4x",u,height,v) for u,v in points)
        verify(self.plan,self.mesh,binary+struct.pack("<HHH",0,2 if reverse else 1,1 if reverse else 2))

    def test_plaster_through_floorboards(self):
        with self.assertRaisesRegex(ValueError,"flush plaster cap"):
            self.cap(4.2)
        self.cap(4.192)
        self.cap(4.2,reverse=True)
        self.cap(4.2,x=3)
        self.mesh["materials"][0]["name"] = "wood"
        self.cap(4.2)

    def test_closed_floor(self):
        self.plan["rooms"][0]["reachable"] = False
        self.cap(4.2)
