"""Protect regional source paths and one-to-one property evidence."""
import csv
import unittest
from pathlib import Path
from unittest.mock import patch

import regional_pass as sites


class RegionalDeployment(unittest.TestCase):
    def test_tree_fallback(self):
        read = Path.read_text
        def stale(path, **kwargs):
            code = read(path, **kwargs)
            return code.replace('Lod_tree_', 'Legacy_') if path.name == 'blackwater_trees.gd' else code
        with patch.object(Path, 'read_text', stale), self.assertRaisesRegex(ValueError, 'Lod_tree_'):
            sites.sources()

    def test_same_frame_cannot_pass_as_before_and_after(self):
        with patch.object(Path, 'read_bytes', return_value=b'old frame'):
            with self.assertRaisesRegex(ValueError, 'reused frame'):
                sites.matched_views(sites.PHOTO/'Passes')

    def test_property_evidence(self):
        folder = sites.PHOTO/'Whiteout/Pass/Buildings'
        with (folder/'coverage.csv').open(encoding='utf8',newline='') as file:
            entry = next(csv.DictReader(file))
        for expected, records in [('duplicate', [entry,entry]), ('missing properties', []),
                                  ('missing evidence',[dict(entry,sheet='missing.jpg')])]:
            with self.subTest(message=expected), self.assertRaisesRegex(ValueError,expected):
                sites.join([[],['whiteout',entry['block'],'','','']], 'whiteout', folder, records)
