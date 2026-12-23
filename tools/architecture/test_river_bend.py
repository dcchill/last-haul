"""Exercise visual regressions on in-memory copies of the River Bend inputs."""
import json
import unittest
from pathlib import Path
from unittest.mock import patch

import river_bend as bend


class RiverBend(unittest.TestCase):
    def test_replaced_sources(self):
        original = Path.read_text
        for script, active, broken in (
            ('bend_surfaces.gd', '_nor_gl.jpg', '_diffuse.jpg'),
            ('street_frame.gd', 'street_finish.gd', 'bend_building.gd'),
            ('frontage.gd', 'fleet.fit(', 'legacy.fit('),
            ('vegetation.gd', 'Flora.WILLOW,true', 'Flora.WILLOW,false'),
            ('ellis_strip.gdshader', 'shoulder_mix(', 'texture('),
            ('street_interiors.gd', 'fittings.install', 'house.install'),
            ('river_fittings.gd', 'stock.parlor.parts(id,dye)', 'stock.legacy.parts(id,dye)'),
        ):
            def substitute(path, *args, **kwargs):
                text = original(path, *args, **kwargs)
                return text.replace(active,broken) if path.name==script else text

            with self.subTest(script=script), patch.object(Path, 'read_text', substitute):
                with self.assertRaisesRegex(ValueError,script):
                    bend.source_checks()

    def test_moved_seat(self):
        plan = json.loads(bend.cameras.LAND.read_text())
        chair = next(r for r in plan['blocks']['block_163']['furniture'] if r[0]=='armchair')
        chair[1] += .2
        with self.assertRaisesRegex(ValueError,'163_.*armchair'):
            bend.furniture(plan)

    def test_raised_low_camera(self):
        original = Path.read_text
        def move_camera(path, *args, **kwargs):
            text = original(path, *args, **kwargs)
            if path==bend.OUT/'Plants/low.json':
                record = json.loads(text)
                record['frames']['plateau_clear']['eye'] = '(0, 10, 20)'
                return json.dumps(record)
            return text

        with patch.object(Path,'read_text',move_camera):
            with self.assertRaisesRegex(ValueError,'Low comparison'):
                bend.survey(json.loads(bend.cameras.LAND.read_text()))

    def test_missing_route(self):
        plan = json.loads(bend.cameras.LAND.read_text())
        plan['roads'].pop('Canyon highway')
        with self.assertRaisesRegex(ValueError,'Route coverage'):
            bend.survey(plan)
