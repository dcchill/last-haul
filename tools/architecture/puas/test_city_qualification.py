"""A route receipt has to demonstrate state changes on the right deployment."""
import json
import unittest
from . import city_qualification as checks


class RouteEvidence(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.plans={p["id"]:p for p in checks.city.installed()}
        cls.records={k:(checks.RUN/(k+".txt")).read_text() for k in ("main_1813","coil_mission","main_east")}
        if len(cls.plans)!=json.loads(cls.records["main_1813"].split("CITY READY ")[1].splitlines()[0])["buildings"]:
            raise unittest.SkipTest("review route records have not been refreshed for this installation")

    def test_pilot_evidence(self):
        proof=checks.gameplay(list(self.plans.values()))
        self.assertEqual(proof["refused"],sum(p["access"]=="inaccessible" for p in self.plans.values()))
        self.assertGreater(proof["walked_m"],0)
        self.assertGreater(proof["checks"],0)

    def test_fail_incomplete(self):
        for name,omit in (("main_1813","pass=false"),("main_1813","pass=true"),
                          ("main_1813","/ledger stacks="),("main_1813",'"rooms":'),
                          ("coil_mission","result=done"),("coil_mission","copied   2/2"),
                          ("coil_mission","pursuit contact"),("main_east","traverse east")):
            body=self.records[name]
            self.assertIn(omit,body)
            with self.subTest(name=name,omission=omit):
                with self.assertRaises(ValueError):
                    checks.route(name,body.replace(omit,omit[:1]+"0"+omit[1:]),self.plans,name not in self.plans)
