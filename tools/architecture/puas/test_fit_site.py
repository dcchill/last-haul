"""Regression coverage for the non-issuing Richmond frontage and grade study."""
import json
from importlib.util import find_spec
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[3]
if not __package__:
    sys.path.insert(0,str(ROOT))
GIS = all(find_spec(k) for k in ("numpy", "shapely", "scipy", "rasterio", "pyproj"))
if GIS:
    import numpy as np
    import shapely as sh
    from tools.architecture.puas import fit_site as fit


def site(ring,mark=(.5,.0004),curb=(1.51,5.17)):
    return dict(footprint_xz=ring,holes=[],
                front=dict(wall_xyz=[mark[0],0,mark[1]],curb_xyz=[curb[0],0,curb[1]]))


@unittest.skipUnless(GIS,"requires the GIS environment in tools/geo/requirements.txt")
class Frames(unittest.TestCase):
    def test_oblique_ray_uses_source_edge_normal(self):
        ring=[(-4,0),(0,0),(1,0),(3,0),(3,-12),(-4,-12),(-4,0)]
        for vertices in (ring,ring[::-1]):
            frame=fit.outward(site(vertices))
            self.assertTrue(np.allclose(frame.axis,(1.,0.)))
            self.assertTrue(np.allclose(frame.out,(0.,1.)))
            self.assertEqual(len(frame.merged),3)
            self.assertTrue(np.allclose(frame.points([-.5,-2]),[0,-2]))

    def test_do_not_join_set_back_bay(self):
        ring=[(-4,0),(1,0),(1,-.1),(5,-.1),(5,-13),(-4,-13),(-4,0)]
        frame=fit.outward(site(ring))
        self.assertEqual(frame.merged,(0,))
        with self.assertRaisesRegex(ValueError,"outward segment"):
            fit.outward(site(ring,(0.,-.01)))
        with self.assertRaisesRegex(ValueError,"outward segment"):
            fit.outward(site(ring,curb=(.5,-3)))

    def test_rectangle_never_spans_notch(self):
        poly=sh.Polygon([(-7,0),(7,0),(7,-23),(1,-23),(1,-3.037),
                         (-.6,-3.038),(-.6,-23),(-7,-23)])
        candidates=fit.rectangles(poly)
        self.assertTrue(candidates)
        self.assertLess(candidates[0].shift,0)
        self.assertTrue(any(r.shift>0 for r in candidates))
        for r in candidates:
            self.assertTrue(poly.buffer(-fit.RETURN).covers(
                sh.box(r.left,-fit.FRONT-r.depth,r.right,-fit.FRONT)))

    def test_tapered_lot_yields_shifted_front(self):
        poly=sh.Polygon([(-4,0),(4,0),(2,-19),(-5,-19)])
        r=fit.rectangles(poly)[0]
        self.assertLess(r.shift,-.8)
        self.assertLess(r.width,6)
        self.assertGreater(r.depth,18)
        self.assertFalse(fit.rectangles(sh.box(-1,-10,1,0)))

    def test_approach_reserve(self):
        self.assertTrue(fit.enough_walk(3.,3.49))
        self.assertFalse(fit.enough_walk(3.,3.47))
        self.assertFalse(fit.enough_walk(3.5,4.6))
        self.assertTrue(fit.enough_walk(3.5,5.1))
        self.assertEqual(fit.slope(3.,2.5,2.57,2.)[0],"slab")
        self.assertEqual(fit.slope(3.,2.,2.07,3.)[0],"stair")
        self.assertIsNone(fit.slope(3.,2.5,2.65,2.))
        self.assertIsNone(fit.slope(3.,1.4,1.51,2.))
        self.assertIsNone(fit.slope(3.,2.99,3.01,3.))

    def test_reprioritize_fit_and_approach(self):
        base=dict(depth_m=15,coverage=.9,relief_m=1.21,edge=1,access="partial")
        slab=dict(level_depth_m=15,length_m=2.,kind="slab")
        rank=lambda **overrides: fit.rank(dict(base,**overrides))
        self.assertLess(rank(entry=slab,coverage=.75),rank(entry=None))
        self.assertLess(rank(entry=slab,coverage=.75),rank(entry=dict(slab,kind="stair")))
        self.assertLess(rank(entry=dict(slab,level_depth_m=8)),rank(entry=slab,coverage=.61))

    def test_shared_aisle_never_excuses_intersecting_slabs(self):
        a=(sh.box(-5,0,-2,5),sh.box(-5,5,-3,7),sh.box(-5,7,2,8))
        b=(sh.box(1,0,4,5),sh.box(1,5,3,6),sh.box(1,6,2,9))
        self.assertEqual(fit.conflicts(["a","b"],[a,b]),[])
        self.assertEqual(fit.conflicts(["a","b"],[a,(b[0],sh.box(1,5,3,8),b[2])]),
                         [["a","b","walk","ramp"]])
        self.assertTrue(fit.conflicts(["a","b"],[a,a]))

    @unittest.skipUnless((ROOT/"temp/puas/streets.bin").exists() and
                         (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists(),
                         "restore the verified ground packet and survey first")
    def test_real_report(self):
        report=fit.report()
        self.assertEqual(report,json.loads(fit.OUTPUT.read_text()))
        self.assertEqual(len({r["site"] for r in report["sites"]}),200)
        self.assertEqual(report["conflicts"],[])
        self.assertEqual(report["windows"]["Cary at 13th"]["rectangles"],20)
        for r in report["sites"]:
            if r["access"]=="inaccessible":
                self.assertIsNone(r.get("entry"))
            if r.get("entry"):
                entry=r["entry"]
                self.assertLessEqual(entry["max_walk_step_m"],.12)
                self.assertLess(entry["toe_m"][1],0.)
                self.assertLessEqual(entry["slope"],.32 if entry["kind"]=="slab" else .55)
                self.assertEqual(entry["street"],r["street"])
            if r["site"]=="way/207696505":
                self.assertEqual(r["returns"]["rear"],"blocked by way/207696510")
                self.assertEqual(r["returns"]["left"]["street"],"North 18th Street")
            if r["site"]=="way/225102314":
                self.assertEqual(r["front_segments"],[6,7,8])
            if r["site"]=="relation/11269673":
                self.assertIn("courtyard requires inner returns",r["issues"])


if __name__=="__main__":
    unittest.main()
