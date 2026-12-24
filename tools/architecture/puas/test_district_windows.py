"""Exercise cumulative review using the installed pilots and proposed reservations."""
from collections import Counter
from copy import deepcopy
from unittest import TestCase

from . import city_batch,city_check,city_sample,review


class DistrictWindows(TestCase):
    @classmethod
    def setUpClass(cls):
        cls.plans=city_check.installed()
        cls.proposals=city_sample.proposed()
        cls.pilots={k for k,q in cls.proposals.items() if q["group"] in ("Main at 18th","Cary at 13th")}
        cls.scope=("Market arcades","East Franklin Street")

    def test_proposal_only(self):
        self.assertEqual(len(self.pilots),40)
        extras=city_sample.pending_sites(self.proposals,self.pilots,*self.scope)
        self.assertEqual(len(extras),11)
        self.assertEqual(Counter(self.proposals[k]["proposed_access"] for k in extras),
                         dict(full=3,partial=5,conditional=1,inaccessible=2))
        self.assertEqual(city_sample.reservation(self.proposals,self.pilots|extras),
                         dict(full=21,partial=51,conditional=31,inaccessible=46))
        self.assertEqual(city_sample.reservation(self.proposals,self.proposals),
                         dict.fromkeys(review.CITY,0))
        for wrong in ([*self.pilots,next(iter(self.pilots))],[*self.pilots,"missing"]):
            with self.assertRaisesRegex(ValueError,"duplicate or unknown"):
                city_sample.reservation(self.proposals,wrong)
        altered=deepcopy(self.proposals)
        altered[next(iter(extras))]["proposed_access"]="other"
        with self.assertRaisesRegex(ValueError,"proposal access census"):
            city_sample.reservation(altered,self.pilots)

    def test_declared_street(self):
        extras=city_sample.pending_sites(self.proposals,self.pilots,*self.scope)
        rows=[dict(brief=dict(parcel=key)) for key in extras]
        city_batch.check_window(rows,self.pilots,*self.scope)
        for bad in (rows[1:],rows+[rows[0]],rows[1:]+[rows[1]]):
            with self.assertRaisesRegex(ValueError,"differs from requested"):
                city_batch.check_window(bad,self.pilots,*self.scope)
        with self.assertRaisesRegex(ValueError,"already installed"):
            city_batch.check_window(rows,self.pilots|extras,*self.scope)

    def test_installed(self):
        grouped,detail=city_sample.windows(self.plans,self.proposals)
        self.assertEqual([g[2]["counts"] for g in grouped[:2]],
                         [review.PILOT]*(2 if len(self.plans)>=40 else 1))
        self.assertEqual({k for _,_,_,w in grouped for ids in w.values() for k in ids},
                         {p["id"] for p in self.plans})
        if len(self.plans)>40:
            self.assertEqual(detail["installed"],Counter(p["access"] for p in self.plans))
            self.assertEqual(sum(detail["unbuilt_proposals"].values()),200-len(self.plans))
        else:
            self.assertEqual(detail,{})
        with self.assertRaisesRegex(ValueError,"duplicate or unknown"):
            city_sample.windows(self.plans+self.plans[:1],self.proposals)
        with self.assertRaisesRegex(ValueError,"review window|first pilot"):
            city_sample.windows(self.plans[1:],self.proposals)
