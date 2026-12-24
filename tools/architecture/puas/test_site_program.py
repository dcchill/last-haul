"""A real deep office and sealed bank are independent observations of two survey frames."""
from copy import deepcopy
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch
from . import accounts, site_frame, site_program as sp
from .plan import ROOT
from .test_site_frame import GIS,RESTORED


def brief(p):
    return {"id":p["id"],"title":p["title"],"parcel":p["parcel_id"],"seed":p["seed"]}


class AddressChecks(unittest.TestCase):
    def test_unsafe_brief(self):
        original=brief(accounts.slip())
        sp.check_brief(original)
        for change in (dict(id="../wrong"),dict(title=" "),dict(seed=True),dict(seed=-1),
                       dict(parcel="unknown"),dict(fit={"width":float("nan")}),
                       dict(fit={"yaw":50}),dict(access="full"),dict(review_only=False)):
            with self.subTest(change=change), self.assertRaises(ValueError):
                sp.check_brief(original | change)

    def test_cameras(self):
        p=accounts.slip()
        views=json.loads((ROOT/"Documentation/Architecture/Richmond/studies/slip_records/day/frames.json").read_text())["views"]
        photos={key:v["pose"] for key,v in views.items()}
        self.assertEqual(sp.check_views(p,photos),photos)
        for k in ("roof","files","street","rear","lobby","east"):
            with self.assertRaises(ValueError):
                sp.check_views(p,{n:v for n,v in photos.items() if n!=k})
        for key,x in (("lobby",[10.,1.5,0,0,1.6,1,60]),("front",[0]*7),
                      ("files",[0,3.8,-17,0,0,1,72]),("street",[1,2,3,4,5,6,float("inf")])):
            with self.assertRaises(ValueError):
                sp.check_views(p,photos|{key:x})

    def test_unknown_or_duplicate_dispatch(self):
        for names in (["../x"], ["main_1801"], ["new_key"]*2, ["absent"]):
            with self.assertRaises(ValueError):
                sp.registrations({"properties":["main_1801","new_key"],"programs":names},{"main_1801":1})
        self.assertFalse(sp.registrations({"properties":["main_1801"]},{}))


@unittest.skipUnless(GIS and RESTORED, "restore survey and use tools/geo requirements")
class SurveyApproach(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.survey=site_frame.SiteFrames()
        cls.open=accounts.slip()
        cls.closed=accounts.trust()
        cls.rows={p["id"]:sp.record(brief(p),cls.survey) for p in (cls.open,cls.closed)}

    def test_frame_replay(self):
        for p in (self.open,self.closed):
            doc=self.rows[p["id"]]
            self.assertEqual(doc,sp.record(brief(p),self.survey))
            self.assertEqual(p,sp.validate_fit(p,doc["frame"],doc["brief"]))

    def test_threshold_and_identity(self):
        for k,v in (("parcel_id",self.closed["parcel_id"]),("title","Other"),("seed",17),
                    ("archetype","walkup/1"),("access","full"),("depth",12.)):
            with self.subTest(field=k), self.assertRaises(ValueError):
                sp.validate_fit(self.open|{k:v},self.rows[self.open["id"]]["frame"],brief(self.open))
        for k,v in (("length",1.),("drop",.28),("landing",.16),("portal","admit")):
            plan=deepcopy(self.open)
            plan["aprons"][0][k]=v
            with self.assertRaises(ValueError):
                sp.validate_fit(plan,self.rows[plan["id"]]["frame"],brief(plan))
        p=deepcopy(self.open)
        p["openings"][0]["at"][0]+=.025
        with self.assertRaises(ValueError):
            sp.validate_fit(p,self.rows[p["id"]]["frame"],brief(p))
        p=self.closed|{"spawn":[0,0,1]}
        with self.assertRaises(ValueError):
            sp.validate_fit(p,self.rows[p["id"]]["frame"],brief(p))

    def test_frozen_record(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(sp,"SURVEY",Path(tmp)):
            key=self.open["id"]
            target=sp.path(key)
            target.parent.mkdir()
            doc=deepcopy(self.rows[key])
            target.write_text(json.dumps(doc))
            self.assertEqual(sp.read(key),doc)
            stage={"properties":[key],"programs":[key]}
            self.assertEqual(sp.registrations(stage,{}),{key:("office_sites","program")})
            doc["frame"]["origin"][1]+=.01
            target.write_text(json.dumps(doc))
            with self.assertRaises(ValueError):
                sp.read(key)


if __name__=="__main__":
    unittest.main()
