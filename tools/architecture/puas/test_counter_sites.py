"""Survey replay, room access and frontage checks for independent counter shops."""
from collections import Counter
from copy import deepcopy
from importlib.util import find_spec
import unittest

from . import city_check, city_credentials, counter_sites, review, site_program
from .plan import ROOT


GIS=all(find_spec(key) for key in ("numpy","shapely","scipy","rasterio","pyproj"))
DATA=(ROOT/"temp/puas/streets.bin").exists() and (ROOT/"tools/geo/generated_maps/richmond_survey/manifest.json").exists()


def brief(frame,index=0):
    draft=dict(id="trial_"+str(index),title="Hobson & Co",seed=1917+index,
               parcel=frame["parcel_id"],trade=list(counter_sites.TRADES)[index%3],fit=dict(upper_rise=3.77))
    if frame["proposal"]["need"]:
        draft.update(credential={"source":"main_1801","fixture":"till","pass":"Collection slip"})
    return draft


@unittest.skipUnless(GIS and DATA,"requires surveyed streets")
class Counters(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        from .site_frame import SiteFrames
        cls.survey=SiteFrames()
        candidates=[k for k,b in cls.survey._briefs.items() if b["family"]=="counter_shop"
                    and b["group"] not in ("Main at 18th","Cary at 13th")]
        cls.frames={k:cls.survey.resolve(k,upper_rise=3.77) for k in candidates if k!="way/225102315"}

    def test_run(self):
        self.assertEqual(len(self.frames),17)
        found=[]
        for i,(key,frame) in enumerate(self.frames.items()):
            if key=="way/225274637":
                continue
            b=brief(frame,i)
            original=deepcopy(frame)
            p=counter_sites.program(frame,b)
            self.assertEqual(frame,original)
            self.assertEqual(site_program.validate_fit(p,frame,b),p)
            city_check.interaction_plan(p)
            self.assertEqual(site_program.check_views(p,p["views"]),p["views"])
            found.append(p)
        self.assertEqual(Counter(p["access"] for p in found),{"full":10,"conditional":1,"inaccessible":5})
        self.assertEqual({p["counter"]["type"] for p in found},
                        {"locked display","side stair","packing floor","cross aisle"})
        self.assertEqual(review.audit(found)["remaining_city"],review.CITY)

    def test_stairs(self):
        for key,side in (("way/365615564",-1),("way/207696488",1)):
            frame=self.frames[key]
            p=counter_sites.program(frame,brief(frame))
            self.assertEqual(p["counter"]["stair_side"],side)
            self.assertTrue(all(o["wall"] not in p["party"] for o in p["openings"] if o["a"]=="exterior"))
            self.assertEqual(len(p["searches"]),3)
            self.assertEqual(p["origin"],frame["origin"])
            stair,=p["stairs"]
            self.assertAlmostEqual(stair["rect"][3]-stair["rect"][1],5.6)
            self.assertEqual(len(review.audit([p])["scope"][p["id"]]["default"]),len(p["rooms"]))

    def test_credential(self):
        frame=self.frames["way/207696502"]
        b=brief(frame)
        p=counter_sites.program(frame,b)
        self.assertEqual(city_credentials.route(p)["source"],"main_1801")
        self.assertFalse(review.audit([p])["scope"][p["id"]]["default"])
        self.assertTrue(review.audit([p])["scope"][p["id"]]["unlocked"])
        del b["credential"]
        with self.assertRaisesRegex(ValueError,"credential"):
            counter_sites.program(frame,b)

    def test_closed(self):
        frame=self.frames["way/365615569"]
        p=counter_sites.program(frame,brief(frame))
        self.assertTrue(all(not q["reachable"] for q in p["rooms"]))
        self.assertFalse(p["searches"] or p["aprons"] or p["fixtures"])
        self.assertNotIn("spawn",p)
        self.assertTrue(all(o["state"]=="sealed" for o in p["openings"] if o["kind"]=="door"))
        stair=p["counter"]["steps"]
        self.assertEqual(stair["count"],6)
        self.assertAlmostEqual(stair["drop"]+frame["site"]["frontage"]["wall_xyz"][1],p["origin"][1])
        self.assertGreater(frame["site"]["frontage"]["gap_m"]-stair["length"],.8)
        self.assertLessEqual(stair["drop"]/stair["count"],.18)
        self.assertIn("stoop",p["views"])
        p["site"]["frontage"]["gap_m"]=1.7
        with self.assertRaisesRegex(ValueError,"closed stair"):
            counter_sites.stoop(p)

    def test_clearance(self):
        frame=self.frames["way/365615564"]
        p=counter_sites.program(frame,brief(frame))
        p["searches"][0]["stand"]=p["fixtures"][0]["at"][::2]
        with self.assertRaises(ValueError):
            counter_sites.check(p)

    def test_undercroft(self):
        frame=self.frames["way/225274637"]
        with self.assertRaisesRegex(ValueError,"grade"):
            counter_sites.program(frame,brief(frame))

    def test_blocked_approach(self):
        frame=deepcopy(self.frames["way/207696502"])
        frame["entry"]["toe_m"][1]=.023
        with self.assertRaisesRegex(ValueError,"approach"):
            counter_sites.program(frame,brief(frame))


if __name__=="__main__":
    unittest.main()
