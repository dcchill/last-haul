"""Regression checks for scene bindings and the matched furniture views."""
import csv
import json
import unittest
from pathlib import Path
from unittest.mock import patch

import regional_furniture as seats


class RegionalFurniture(unittest.TestCase):
    def test_legacy_scene_binding(self):
        scene = seats.ROOT/'scenes/maps/everglades/buildings/gulf_lodge.tscn'
        stale = scene.read_text().replace('terrain/blackwater_parlor.gd', 'map/map_furniture.gd')
        with patch.object(Path, 'read_text', return_value=stale):
            with self.assertRaisesRegex(ValueError, 'legacy'):
                seats.authored_slots(scene)

    def test_doubled_sofa(self):
        with patch.object(Path, 'read_text', return_value='[node name="eden_headquarters_sofa_0"]'):
            with self.assertRaisesRegex(ValueError, 'baked sofa'):
                seats.authored_slots(Path('headquarters.tscn'))

    def test_room_records(self):
        with (seats.PHOTO/'Whiteout/Furniture/placements.csv').open(newline='',encoding='utf8') as file:
            rows = list(csv.DictReader(file))
        for key, value, message in (
            ('model', 'bed', 'incompatible model'),
            ('sheet', 'missing.jpg', 'missing room comparison'),
            ('camera', rows[0]['camera'], 'Duplicate'),
        ):
            with self.subTest(key=key), self.assertRaisesRegex(ValueError, message):
                duplicate = dict(rows[0], camera='extra')
                duplicate[key] = value
                seats.installations('whiteout', [rows[0], duplicate])

    def test_wrong_deck_height(self):
        folder = seats.PHOTO/'Whiteout/Furniture'
        with (folder/'placements.csv').open(newline='',encoding='utf8') as file:
            rows = list(csv.DictReader(file))
        views = json.loads((folder/'cameras.json').read_text())
        views[rows[0]['camera']][1] += .2
        with patch.object(Path, 'read_text', return_value=json.dumps(views)):
            with self.assertRaisesRegex(ValueError, 'standing height'):
                seats.installations('whiteout', rows)
