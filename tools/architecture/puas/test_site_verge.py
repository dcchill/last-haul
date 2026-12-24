from unittest import TestCase
from . import site_verge


class Plane:
    def height(self,x,z):
        return 2.518+.08*x-.03*z


class VergeTests(TestCase):
    def test_world_slopes(self):
        f=dict(origin=[0,2.518,0],yaw=90)
        h,grad=site_verge.section(Plane(),f,0,4,0,.724)
        self.assertAlmostEqual(h,.32)
        self.assertEqual(grad,[.03,.08])
        h,grad=site_verge.section(Plane(),f,1,4,-90,.351)
        self.assertAlmostEqual(h,.35)
        self.assertEqual(grad,[.08,-.03])

    def test_steep(self):
        class Step:
            def height(self,x,z):
                return 0.4 if x>0 else 0.
        with self.assertRaisesRegex(ValueError,"uneven"):
            site_verge.section(Step(),dict(origin=[0,0,0],yaw=0),0,2,0,.53)

    def test_stale(self):
        p={"survey_frame":"new"}
        with self.assertRaisesRegex(ValueError,"stale"):
            site_verge.bind(p,dict(verge={"schema":"puas-verge/1","frame":"old"}))
        site_verge.bind(p,{})
        self.assertNotIn("streetscape",p)
