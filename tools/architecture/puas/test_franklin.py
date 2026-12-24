"""Ferry House and the East Franklin street program on the retained survey."""
from collections import Counter
from copy import deepcopy
import json
import unittest

from . import city_batch, city_sample, site_frame, site_program
from .plan import SURVEY
from .test_site_frame import GIS, RESTORED


@unittest.skipUnless(GIS and RESTORED,"restore the survey and use the GIS interpreter")
class Franklin(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.survey=site_frame.SiteFrames()
        cls.rows={}
        cls.buildings={}
        for path in (SURVEY/"franklin").glob("*.json"):
            b=json.loads(path.read_text())
            r=cls.rows[b["id"]]=site_program.record(b,cls.survey)
            cls.buildings[b["id"]]=city_batch.preview(r)

    def test_east_franklin(self):
        lots=city_sample.pending_sites(city_sample.proposed(),set(),"Market arcades","East Franklin Street")
        self.assertEqual({p["parcel_id"] for p in self.buildings.values()},lots)
        self.assertEqual(Counter(p["access"] for p in self.buildings.values()),
                         dict(full=3,partial=5,conditional=1,inaccessible=2))
        self.assertEqual(sum(len(r["verge"]["requests"]) for r in self.rows.values()),18)
        for key,r in self.rows.items():
            self.assertEqual(r,site_program.record(site_program.original(r),self.survey))
            self.assertEqual(self.buildings[key],city_batch.preview(r))

    def test_guests_have_keys(self):
        b=deepcopy(self.rows["franklin_ferry"]["brief"])
        for lot,trade,count in (("way/207710032","packet",8),("way/224759547","weekly",1)):
            b.update(parcel=lot,trade=trade)
            p=city_batch.preview(site_program.record(b,self.survey))
            self.assertEqual(count,p["service"]["keys"])
            self.assertEqual({r["id"] for r in p["rooms"] if r["reachable"]},{"arrival","clerk","baggage"})
            self.assertEqual({s["id"] for s in p["searches"]},{"ledger","cartons"})
            rooms=Counter(r["floor"] for r in p["rooms"] if r["use"]=="bedroom")
            self.assertEqual(rooms,{f["id"]:count for f in p["floors"][1:]})
            self.assertEqual(p["stairs"][0]["state"],"sealed")
            for o in p["openings"]:
                if o["a"]=="exterior":
                    self.assertNotIn(o["wall"],p["party"])
            at=p["service"]["register"]
            for o in p["openings"]:
                if o["run"]=="street_desk":
                    self.assertGreater(abs(at-o["at"][0]),o["width"]/2+max(1.011,.213*count+.148)/2+.081)

    def test_service_corridor(self):
        p=self.buildings["franklin_ferry"]
        service={r["id"]:r for r in p["rooms"] if r["id"].startswith("service_")}
        self.assertEqual({r["use"] for r in service.values()},
                         {"kitchen","dining","laundry","bath","linen","duty_room"})
        self.assertEqual(set(service),{o["a"] for o in p["openings"]
            if o["id"].startswith("staff_") and o["state"]=="sealed" and o["b"]=="gallery"})
        self.assertTrue(all(not r["reachable"] for r in service.values()))

    def test_reject_bad_hotel(self):
        r=self.rows["franklin_ferry"]
        for fields in (dict(number=-88),dict(history=""),dict(trade="lamp"),dict(rise=2.01)):
            with self.assertRaises(ValueError):
                city_batch.preview(r|{"brief":r["brief"]|fields})
