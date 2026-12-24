"""Test saved Woodlands approaches and reject stale or disconnected site data."""
import csv
import json
import unittest

from .check import DOCS, ROOT, check_sites


class SiteTests(unittest.TestCase):
    def setUp(self):
        self.layout = json.loads((ROOT/"data/puas/woodlands/district.json").read_text())
        with (DOCS/"woodlands/manifest.csv").open() as stream:
            self.records = list(csv.DictReader(stream))
        self.sites = self.layout["sites"]

    def test_complete(self):
        check_sites(self.layout, self.records)

    def test_lost_parcel(self):
        del self.sites["franklin_view"]
        with self.assertRaisesRegex(ValueError, "Incomplete"):
            check_sites(self.layout, self.records)

    def test_reversed_entry(self):
        self.sites["franklin_orchard"]["entry"].reverse()
        with self.assertRaisesRegex(ValueError, "Reversed"):
            check_sites(self.layout, self.records)

    def test_orphan_drive(self):
        drive = next(s["drive"] for s in self.sites.values() if "drive" in s)
        drive[1] = [(start+end)/2 for start,end in zip(*drive)]
        with self.assertRaisesRegex(ValueError, "Disconnected"):
            check_sites(self.layout, self.records)

    def test_changed_access(self):
        self.sites["franklin_view"]["access"] = "inaccessible"
        with self.assertRaisesRegex(ValueError, "Stale Woodlands frontage"):
            check_sites(self.layout, self.records)

    def test_study_has_no_registration(self):
        self.sites[next(iter(self.layout["grey"]))]["access"] = "full"
        with self.assertRaisesRegex(ValueError, "Stale Woodlands study"):
            check_sites(self.layout, self.records)
