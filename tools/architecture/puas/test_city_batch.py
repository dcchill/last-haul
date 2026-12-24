"""Review additions must not replace earlier leases or quietly reallocate a quota."""
from copy import deepcopy
from unittest import TestCase
from . import city_batch, review


class ExpansionTests(TestCase):
    def setUp(self):
        classes=[a for a,n in review.PILOT.items() for _ in range(n)]
        self.base=[dict(id=f"lease_{i}",seed=i,parcel_id=f"way/{i}",title=f"Lease {i}",access=a)
                   for i,a in enumerate(classes)]
        self.rows=[]
        for i,a in enumerate(classes,20):
            q=dict(family="counter_shop",proposed_access=a,group="Cary at 13th")
            b=dict(id=f"lease_{i}",seed=i,parcel=f"way/{i}",title=f"Lease {i}")
            if a=="conditional":
                b["credential"]={"source":"lease_21"}
            self.rows.append(dict(brief=b,family=q["family"],frame=dict(proposal=q)))
        self.reserve={r["brief"]["parcel"] for r in self.rows}

    def select(self,rows):
        return city_batch.select(self.base,rows,{"counter_shop"},self.reserve)

    def test_independent(self):
        before=deepcopy(self.rows)
        self.assertEqual(list(self.select(self.rows)),[f"lease_{i}" for i in range(20,40)])
        self.assertEqual(before,self.rows)
        for value in (dict(id="lease_1"),dict(seed=5),dict(title="LEASE 5"),
                      dict(id="lease_24"),dict(parcel="way/24")):
            rows=deepcopy(self.rows)
            rows[0]["brief"].update(value)
            with self.assertRaisesRegex(ValueError,"repeated"):
                self.select(rows)

    def test_held_group(self):
        with self.assertRaisesRegex(ValueError,"independent"):
            self.select(self.rows[1:])
        for change in (dict(group="unrelated"),dict(proposed_access="partial")):
            rows=deepcopy(self.rows)
            rows[0]["frame"]["proposal"].update(change)
            with self.assertRaisesRegex(ValueError,"independent"):
                self.select(rows)
        self.rows[0]["brief"]["parcel"]="way/300"
        with self.assertRaisesRegex(ValueError,"independent"):
            self.select(self.rows)

    def test_unqualified(self):
        with self.assertRaisesRegex(ValueError,"unqualified"):
            city_batch.select(self.base,self.rows,[],self.reserve)
        self.rows[0]["brief"]["credential"]={"source":"lease_21"}
        with self.assertRaisesRegex(ValueError,"credential"):
            self.select(self.rows)

    def test_overspend(self):
        self.base.extend(dict(id=f"last_{i}",seed=503+i,parcel_id=f"way/{i+572}",title=f"Last {i}",
                              access="full") for i in range(27))
        with self.assertRaisesRegex(ValueError,"quota"):
            self.select(self.rows)
