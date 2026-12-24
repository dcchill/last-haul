"""Coverage of non-issuing building frames on both ring orders and the real shortlist."""
from importlib.util import find_spec
from copy import deepcopy
import json
import math
from pathlib import Path
import sys
import unittest

ROOT = Path(__file__).resolve().parents[3]
if not __package__:
    sys.path.insert(0,str(ROOT))
from tools.architecture.puas import city_plan, site_frame as sf
GIS = all(find_spec(k) for k in ("numpy","shapely","scipy","rasterio","pyproj"))
RESTORED = ((ROOT/"temp/puas/streets.bin").exists() and
            (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists())
if GIS:
    import shapely as sh
    from tools.architecture.puas import fit_site


class CaryFrames(unittest.TestCase):
    def test_read_without_gis(self):
        frames = sf.load_cary()
        self.assertEqual(len(frames),20)
        self.assertEqual(sum(bool(p["entry"]) for p in frames.values()),14)
        self.assertEqual(sum(bool(p["party_walls"]) for p in frames.values()),18)
        self.assertEqual(sum(len(p["party_walls"]) for p in frames.values()),42)
        self.assertEqual(sum(p["upper_extension"]["required"] for p in frames.values()),3)
        for p in frames.values():
            self.assertNotIn("id",p)
            self.assertTrue(p["review_only"])
            self.assertEqual(p["proposal"]["group"],"Cary at 13th")
            self.assertEqual(p["site"]["footprint"],sf.footprint(p,p["depth"]))
        first = frames["way/225102292"]["party_walls"][0]
        self.assertEqual((first["owner"],first["wall"]),("way/225102293","east"))
        self.assertEqual(first["ground"]["overlap_m"],12)
        self.assertEqual(first["full_depth"]["overlap_m"],24.16659)
        self.assertLess(first["full_depth"]["end_gaps_m"][0],first["ground"]["end_gaps_m"][0])
        self.assertEqual([r["wall"] for r in frames["way/224759555"]["party_walls"]],
                         ["rear","rear","west","west"])

    def test_reject_altered_inputs_and_digest(self):
        original = sf.read(sf.CARY)
        with self.assertRaisesRegex(ValueError,"stale"):
            sf._checked(dict(original,inputs={}))
        with self.assertRaisesRegex(ValueError,"stale"):
            sf._checked(dict(original,review_only=False))
        with self.assertRaisesRegex(ValueError,"changed"):
            sf._checked(dict(original,records_sha256=""))

    def test_reject_off_sheet_geometry_even_after_hash_update(self):
        original = sf.read(sf.CARY)
        for field,value,reason in (("returns",{},"site"),("id","pretend","site"),
                                   ("party_walls",[],"wall"),("entry",None,"entry"),
                                   ("depth",24.16659,"placement"),("yaw",1.3,"placement")):
            trial = deepcopy(original)
            trial["frames"]["way/225102292"][field] = value
            trial["records_sha256"] = sf.digest(trial["frames"])
            with self.subTest(field=field),self.assertRaisesRegex(ValueError,reason):
                sf._checked(trial)
        trial = deepcopy(original)
        trial["frames"].pop("way/225102302")
        trial["records_sha256"] = sf.digest(trial["frames"])
        with self.assertRaisesRegex(ValueError,"roster"):
            sf._checked(trial)

    def test_exact_reversed_party_line(self):
        a = [(0,0),(8,0),(8,-6),(0,-6),(0,0)]
        b = [(8,0),(12,0),(12,-6),(8,-6),(8,0)]
        for ring in (a,a[::-1]):
            p = dict(site=dict(reversed=ring!=a),parcel_id="A",origin=[4,0,0],yaw=0,
                     proposal=dict(shared_edge="B"),width=7,depth=4,total_depth_m=5)
            rows = sf._walls(p,{"A":dict(footprint_xz=ring),"B":dict(footprint_xz=b)})
            self.assertEqual(rows[0]["wall"],"east")
            self.assertEqual(rows[0]["ground"]["end_gaps_m"],[.5,.5])
            self.assertEqual(rows[0]["full_depth"]["interval_m"],[-5,0])


@unittest.skipUnless(GIS,"use tools/geo/requirements.txt")
class LocalFrames(unittest.TestCase):
    def test_reversal_and_offset(self):
        ring = [(1,2),(7,10),(23,-2),(17,-10),(1,2)]
        candidate = fit_site.Rectangle(-3.,4.,11.)
        placements = []
        for points in (ring,ring[::-1]):
            site = dict(footprint_xz=points,holes=[],
                        front=dict(wall_xyz=[4,2,6],curb_xyz=[1,3,9]))
            frame = fit_site.outward(site)
            p = dict(sf.position(frame,candidate,7.25),width=7.)
            footprint = sf.footprint(p,11.)
            self.assertTrue(sh.Polygon(points).covers(sh.Polygon(footprint)))
            self.assertEqual(p["origin"],[4.5,7.25,6.25])
            self.assertEqual(city_plan.world(p,0,.25),[4.3,6.4])
            self.assertEqual(city_plan.world(p,0,1.25),[3.5,7.])
            placements.append((p,footprint))
        self.assertEqual(*placements)

    def test_overrides_cannot_enlarge_or_shift(self):
        r = fit_site.Rectangle(-7.5,4.5,22.4)
        self.assertIs(sf.trim(r,None,None),r)
        self.assertEqual(sf.trim(r,8,11.5),fit_site.Rectangle(-5.5,2.5,11.5))
        for width,depth in [(15,11.5),(11,22.401),(3,22),(7,3),(-1,7),
                            (math.nan,None),(None,math.inf),(True,9)]:
            with self.assertRaises(ValueError):
                sf.trim(r,width,depth)


@unittest.skipUnless(GIS and RESTORED,"restore checked Richmond streets, survey and GIS environment")
class RealFrames(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.frames = sf.SiteFrames()

    def test_replay_exact_shortlist(self):
        count = opened = split = viable = standard = 0
        errors = {"way/225102315":"width must exceed 3","relation/11269673":"courtyard"}
        for key,row in self.frames._rows.items():
            if key in errors:
                with self.assertRaisesRegex(ValueError,errors[key]):
                    self.frames.resolve(key)
                continue
            p = self.frames.resolve(key)
            self.assertEqual(p,json.loads(json.dumps(p,allow_nan=False)))
            self.assertTrue(p["review_only"])
            self.assertNotIn("id",p)
            self.assertEqual(p["site"]["boundary_id"],self.frames.boundary)
            self.assertEqual(p["site"]["footprint"],sf.footprint(p,p["level_depth_m"]))
            self.assertEqual(p["site"]["edge"],row["edge"])
            self.assertAlmostEqual(p["yaw"],row["yaw"],4)
            self.assertAlmostEqual(p["site"]["shift_m"],row["shift_m"],4)
            self.assertGreaterEqual(p["grade"]["floor_clearance_m"][0],.07999)
            self.assertEqual(p["depth"],p["level_depth_m"])
            self.assertEqual(p["total_depth_m"],row["depth_m"])
            self.assertEqual(bool(p["entry"]),row["access"]!="inaccessible")
            count += 1
            split += p["upper_extension"]["required"]
            viable += p["upper_extension"]["feasible"]
            e = p["entry"]
            if e is None:
                continue
            opened += 1
            standard += e["standard_slope"]
            self.assertEqual(e["road"],p["site"]["frontage"]["road"])
            self.assertEqual(e["floor_y_m"],p["origin"][1])
            self.assertEqual(e["level_depth_m"],p["depth"])
            self.assertEqual(e["door_xz_m"],[e["offset_m"],-.15])
            self.assertEqual(e["landing_xyz"][::2],city_plan.world(p,*e["landing_xz_m"]))
            start,end = e["ray_xyz"]
            self.assertEqual(start[::2],city_plan.world(p,e["offset_m"],0))
            self.assertAlmostEqual(math.dist(start[::2],end[::2]),e["gap_m"],5)
            self.assertLessEqual(e["max_walk_step_m"],.12)
            self.assertLessEqual(e["toe_m"][1],.02)
            self.assertLessEqual(e["slope"],.32 if e["standard_slope"] else .55)
        self.assertEqual((count,opened,standard,split,viable),(198,140,138,26,25))

    def test_replay_held_out_snapshot(self):
        self.assertEqual(sf.snapshot(self.frames),sf.read(sf.CARY))

    def test_compare_city_plan_and_merged_front(self):
        key = "way/225102314"
        p = self.frames.resolve(key)
        info = p["site"]
        self.assertEqual(info["front_segments"],[6,7,8])
        self.assertEqual(info["edge"],7)
        comparison = city_plan.surveyed("comparison",key,7,p["width"],p["depth"],p["origin"][1],
                                        info["shift_m"],info["setback_m"])
        for field in ("origin","yaw","survey_sha256"):
            self.assertEqual(p[field],comparison[field])
        self.assertEqual(info["footprint"],comparison["site"]["footprint"])

    def test_split_and_reduced_depth(self):
        key = "way/225102292"
        p = self.frames.resolve(key)
        upper = p["upper_extension"]
        self.assertEqual((p["depth"],p["total_depth_m"]),(12.,24.16659))
        self.assertEqual((p["origin"][1],upper["full_depth_floor_y_m"]),(21.975,22.764))
        self.assertTrue(upper["required"] and upper["feasible"])
        self.assertEqual(upper["footprint"],sf.footprint(p,p["total_depth_m"]))
        self.assertNotEqual(p["site"]["frontage"]["wall_xyz"],p["entry"]["ray_xyz"][0])
        narrow = self.frames.resolve(key,width=17.,depth=12.)
        self.assertEqual((narrow["width"],narrow["depth"]),(17.,12.))
        self.assertFalse(narrow["upper_extension"]["required"])
        self.assertEqual(narrow["origin"][::2],p["origin"][::2])
        self.assertLess(narrow["origin"][1],p["origin"][1])
        self.assertNotEqual(narrow["entry"]["offset_m"],p["entry"]["offset_m"])
        self.assertNotEqual(narrow["entry"]["drop_m"],p["entry"]["drop_m"])

    def test_grade_can_block_upper_reach(self):
        key = "way/236488187"
        low = self.frames.resolve(key)
        self.assertIn("upper extension blocked",low["issues"])
        self.assertFalse(low["upper_extension"]["feasible"])
        self.assertLess(low["upper_extension"]["clearance_under_slab_m"],0)
        self.assertEqual(low["upper_extension"]["minimum_rise_m"],5.14)
        high = self.frames.resolve(key,upper_rise=5.14)
        self.assertTrue(high["upper_extension"]["feasible"])
        self.assertGreaterEqual(high["upper_extension"]["clearance_under_slab_m"],.08)

    def test_no_unreviewed_candidate(self):
        with self.assertRaisesRegex(ValueError,"outside the reviewed proposal"):
            self.frames.resolve("way/0")
        with self.assertRaisesRegex(ValueError,"invalid rise"):
            self.frames.resolve("way/225102292",upper_rise=math.nan)
        key = "way/225102302"
        row = self.frames._rows[key]
        try:
            self.frames._rows[key] = dict(row,shift_m=row["shift_m"]+.3)
            with self.assertRaisesRegex(ValueError,"stale selected"):
                self.frames.resolve(key)
        finally:
            self.frames._rows[key] = row


if __name__=="__main__":
    unittest.main()
