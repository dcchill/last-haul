"""Validate the deployed regional road graph and its district interfaces."""
import gzip
import json
import math
from pathlib import Path
import unittest

import numpy as np
from shapely.geometry import LineString, Point, box

ROOT = Path(__file__).resolve().parents[3]
TERRAIN = ROOT / "data/terrain"


class RegionalRoadTests(unittest.TestCase):
    def setUp(self):
        self.net = json.loads((TERRAIN / "woodlands_roads.json").read_text())
        self.roads = self.net["roads"]
        self.city = json.loads((ROOT / "data/puas/woodlands/district.json").read_text())
        self.play = box(-4436, -3172, 5448, 2808)

    def test_regional_components_join(self):
        available = [r for r in self.roads if not r.get("visual_only")]
        neighbours = {}
        for r in available:
            neighbours.setdefault(r["a"], set()).add(r["b"])
            neighbours.setdefault(r["b"], set()).add(r["a"])
        seen = set()
        queue = [self.roads[34]["a"]]
        while queue:
            at = queue.pop()
            if at in seen:
                continue
            seen.add(at)
            queue.extend(neighbours[at] - seen)
        self.assertEqual(seen, set(neighbours))
        for route in (29, 33, 36, 41, 42, 43):
            self.assertIn(self.roads[route]["a"], seen)
            self.assertIn(self.roads[route]["b"], seen)

    def test_profiles_and_dry_corridors(self):
        river = json.loads((TERRAIN / "woodlands_features.json").read_text())["rivers"]
        for r in [self.roads[i] for i in (41,42,43,44,45,46,49)]:
            p = np.asarray(r["p"])
            s = np.linalg.norm(np.diff(p[:, [0, 2]], axis=0), axis=1)
            self.assertLessEqual(float(np.max(abs(np.diff(p[:, 1])) / s)), .08 if r["cls"] == "main" else .105)
            line = LineString(p[:, [0, 2]])
            for stream in river:
                self.assertGreater(line.distance(LineString(stream["p"])), stream["w"] + r["w"])
            for position, key in [(p[0], "a"), (p[-1], "b")]:
                self.assertLess(math.dist(position, self.net["nodes"][r[key]]), .002)

    def test_boundary_continuations(self):
        for route, extension in [(33, 44), (36, 45), (29, 46)]:
            original, visual = self.roads[route], self.roads[extension]
            self.assertTrue(visual["visual_only"])
            self.assertEqual(original["a"], visual["a"])
            line = LineString([p[::2] for p in visual["p"]])
            self.assertTrue(line.disjoint(self.play))
            self.assertTrue(Point(original["p"][0][::2]).distance(self.play) > 0)
            self.assertTrue(LineString([p[::2] for p in original["p"]]).crosses(self.play))

    def test_town_connections(self):
        east_main = LineString(self.city["roads"][0][1])
        self.assertLess(east_main.distance(Point(self.roads[41]["p"][0][::2])), .01)
        self.assertLess(east_main.distance(LineString([p[::2] for p in self.roads[17]["p"]])), .25)
        cary = LineString(self.city["roads"][2][1])
        self.assertLess(cary.distance(LineString([p[::2] for p in self.roads[34]["p"]])), .1)
        self.assertEqual(len(self.city["placements"]), 51)

    def test_baked_heights(self):
        with gzip.open(TERRAIN / "woodlands_height.gz") as f:
            h = np.frombuffer(f.read(), dtype="<u2").reshape(4051, 2501) * .02
        for road in [self.roads[i] for i in (41,42,43,49)]:
            p = np.asarray(road["p"])
            ix = np.rint((p[:, 0] + 4500) / 4).astype(int)
            iz = np.rint((p[:, 2] + 7000) / 4).astype(int)
            self.assertLess(float(np.max(abs(h[iz, ix] - p[:, 1]))), .6, road["id"])


if __name__ == "__main__":
    unittest.main()
