"""Regression checks for the planar inventory primitive. Run with python -B tools/loot/test_form.py."""
from collections import Counter
import unittest

import numpy as np
import form


class HardBoxTests(unittest.TestCase):
    def test_flat_closed_shell(self):
        for size, bevel, count in [((150, 60, 85), None, 44), ((100, 1, 40), None, 44),
                                   ((18, 4, 10), 0, 12)]:
            with self.subTest(size=size):
                form.start()
                center = np.array([25, 60, -110])
                angles = (10, -15, 30)
                form.hard_box('steel', center, size, bevel, angles)
                edges = Counter()
                triangles = 0
                planes = []
                for vertices, indices in form.surfaces:
                    pos = vertices[:, :3] - center
                    planes.append(pos @ form.rot(*angles))
                    normal = vertices[0, 3:6]
                    np.testing.assert_allclose(vertices[:, 3:6] - normal, 0, atol=1e-9)
                    self.assertGreater(normal @ pos[0], 0)
                    for a, b, c in pos[indices]:
                        # Godot front faces are clockwise.
                        self.assertLess(np.cross(b-a, c-a) @ normal, 0)
                        triangles += 1
                        for p, q in ((a,b), (b,c), (c,a)):
                            edges[tuple(p), tuple(q)] += 1
                self.assertEqual(triangles, count)
                self.assertTrue(all(n == 1 and edges[q,p] == 1 for (p,q),n in edges.items()))
                np.testing.assert_allclose(np.ptp(np.vstack(planes), axis=0), size)
                # Each main face retains at least 80% of both original spans.
                for axis in range(3):
                    faces = [p for p in planes if np.ptp(p[:,axis]) < 1e-8]
                    self.assertEqual(len(faces), 2)
                    for p in faces:
                        spans = np.ptp(p, axis=0) / size
                        self.assertGreaterEqual(np.delete(spans, axis).min(), .8 - 1e-8)

    def test_oversize_bevel_is_rejected(self):
        form.start()
        with self.assertRaises(ValueError):
            form.hard_box('steel', (0,0,0), (150,4,85), bevel=1)
        self.assertFalse(form.surfaces)


if __name__ == '__main__':
    unittest.main()
