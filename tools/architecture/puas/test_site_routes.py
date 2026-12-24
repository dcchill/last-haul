"""Exercise movement transcript validation without launching an editor or writing a stage."""
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from . import site_routes as routes


class Measures(unittest.TestCase):
    def setUp(self):
        temp=TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.w=Path(temp.name).resolve()
        self.logs=self.w/".godot/city-routes-test"
        self.logs.mkdir(parents=True)
        data=self.w/routes.DATA
        lot=self.w/routes.LOT
        metadata=self.w/routes.TOOLS
        data.mkdir(parents=True)
        metadata.mkdir(parents=True)
        (lot/"baked").mkdir(parents=True)
        for path in (data/"issuers.json",lot/"baked/routes.res", lot.parent/"streets.scn", metadata/"route_suite.py"):
            path.write_text("unit test")
        (data/"stage.json").write_text(json.dumps({"properties":["first","second"]}))
        for key,access in (("first","full"),("second","inaccessible")):
            (lot/(key+".json")).write_text(json.dumps(
                dict(id=key,access=access,openings=[{"state":"operable"}],searches=[{}])))
            for ext in (".glb",".assembly.json"):
                (lot/(key+ext)).write_text("unit test")
        (self.w/"routes.log").write_text(str(self.logs)+"\nfirst 32 checks 10.23 m\nsecond sealed insertion rejected\nCITY SUITE PASS 2 puas-detail\n")
        (self.logs/"first.txt").write_text('Godot Engine v4.test\nCITY READY {"id":"first","polygons":123,"buildings":2}\n'
            'CITY WALK PASS {"checks":32,"metres":10.23,"id":"first","nav_polygons":123,"door_transitions":2,"storage_views":2}\n')
        (self.logs/"second.txt").write_text("Godot Engine v4.test\nERROR: Downtown review rejected. Unknown insertion second\n")
        self.old=routes.measure(self.w)
        (self.w/routes.RECEIPT).write_text(json.dumps(self.old))

    def test_exact_set(self):
        self.assertEqual(routes.verify(self.w),self.old)
        path=self.logs/"second.txt"
        path.rename(self.logs/"other.txt")
        with self.assertRaises(ValueError):routes.verify(self.w)

    def test_reject_substitution(self):
        path=self.logs/"first.txt"
        text=path.read_text()
        for a,b in (("first","second"),("32","37"),("views\":2","views\":0"),
                    ("transitions\":2","transitions\":1"),("READY","UNAVAILABLE")):
            path.write_text(text.replace(a,b))
            with self.assertRaises(ValueError):routes.measure(self.w)
        path.write_text(text+"\n")
        with self.assertRaises(ValueError):routes.verify(self.w)

    def test_changed_issuer(self):
        (self.w/routes.DATA/"issuers.json").write_text("new credential source")
        with self.assertRaises(ValueError):routes.verify(self.w)

    def test_obsolete_bake(self):
        (self.w/routes.LOT/"baked/routes.res").write_text("replaced unit test")
        with self.assertRaises(ValueError):routes.verify(self.w)

    def test_reject_banner_alone(self):
        (self.w/"routes.log").write_text(str(self.logs)+"\nCITY SUITE PASS 2 puas-detail\n")
        with self.assertRaises(ValueError):routes.verify(self.w)

    def test_sealed_admission(self):
        path=self.logs/"second.txt"
        path.write_text(path.read_text()+'CITY READY {"id":"second"}\n')
        with self.assertRaises(ValueError):routes.measure(self.w)

    def test_redirected_trace(self):
        path=self.logs/"second.txt"
        other=self.w/"older.txt"
        path.rename(other)
        path.symlink_to(other)
        with self.assertRaises(ValueError):routes.measure(self.w)
