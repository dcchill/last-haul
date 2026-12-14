"""Small repeatable regression tests, using the same bpy environment as build.py."""

import tempfile
import unittest
import zipfile
from pathlib import Path

import evidence as ev
import numpy as np
from capture import RAID, raid
from collection import FAMILIES, Family, visible
from forms import ASYMMETRIC, PARTIAL, SYMMETRIC, UNKNOWN, check_sides, empty
from package import Buffer
from PIL import Image
from pilot import build
from report import bundle, comparison
from roundtrip import decode
from sandbox import Game
from stage_collection import expected_files, payload
from subject import FILES, MAPS, TARGETS, image_uris


class Gates(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.a = self.root / "a.png"
        self.b = self.root / "b.png"
        self.diff = self.root / "delta.png"
        im = Image.new("L", (100, 80))
        im.paste(255, (10, 20, 90, 60))
        im.save(self.a)
        im.save(self.b)

    def test_review_needs_eyes_and_fresh_evidence(self):
        ev.seal(self.root, ["left"], [self.a])
        with self.assertRaises(ValueError):
            ev.verify(self.root, ["left"])
        p = self.root / "review.json"
        r = ev.read(p)
        gate = r["gates"]["left"]
        gate.update(status="pass", observation="Visible contour", views=["unknown.png"])
        ev.write(p, r)
        with self.assertRaises(ValueError):
            ev.verify(self.root, ["left"])
        gate["views"] = ["a.png"]
        ev.write(p, r)
        ev.verify(self.root, ["left"])
        self.a.write_bytes(b"stale")
        with self.assertRaises(ValueError):
            ev.verify(self.root, ["left"])

    def test_refuse_live_tree(self):
        with self.assertRaises(ValueError):
            ev.external(ev.ROOT / "assets")
        with self.assertRaises((FileNotFoundError, ValueError)):
            Game(self.root, Path("godot"))

    def test_block_requires_both_views(self):
        for names in ev.BLOCK_VIEWS.values():
            for name in names:
                (self.root / name).write_bytes(self.a.read_bytes())
        ev.seal(self.root, ev.BASE, self.root.glob("*.png"))
        path = self.root / "review.json"
        data = ev.read(path)
        for key, gate in data["gates"].items():
            gate.update(status="pass", observation="Inspected", views=ev.BLOCK_VIEWS[key])
        ev.write(path, data)
        ev.reviewed_block(self.root)
        data["gates"]["right"]["views"] = ["left.png"]
        ev.write(path, data)
        with self.assertRaisesRegex(ValueError, "right"):
            ev.reviewed_block(self.root)

    def test_wipe_requires_matched_pairs(self):
        paths = {"before/day.jpg", "raid/rifle_ak47/night.jpg"}
        self.assertFalse(comparison(paths))
        content = comparison(paths | {"raid/rifle_ak47/day.jpg"})
        self.assertIn('value="day"', content)
        self.assertNotIn('value="night"', content)

    def test_camera_requires_pose_evidence(self):
        log = self.root / (ev.PILOT + ".log")
        lines = [f"RESTORED {ev.PILOT} parts 2", "inside true on floor true"]
        lines.extend(f"SHOT {name} (1920, 1080) 0" for name in RAID)
        log.write_text("\n".join(lines))
        with self.assertRaisesRegex(ValueError, "camera"):
            raid(None, self.root, ev.PILOT)
        lines.extend(["CAMERA chase verified", "CAMERA profile verified"])
        log.write_text("\n".join(lines))
        with self.assertRaisesRegex(ValueError, "camera"):
            raid(None, self.root, ev.PILOT)
        lines.append("CAMERA inventory verified")
        log.write_text("\n".join(lines))
        raid(None, self.root, ev.PILOT)

    def test_package_keeps_maps_and_excludes_photos(self):
        out = self.root / "study"
        files = [*TARGETS, "study.blend", "reference.png", "reference-mask.png", "quarter.png"]
        for key in files:
            path = out / key
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(self.a.read_bytes())
        for name in ("status", "maps", "components", "exports", "silhouette"):
            ev.write(out / (name + ".json"), {})
        ev.seal(out, ["photo_coverage"], [out / k for k in files])
        keys = ev.verify(out, ())["evidence"]
        dest = self.root / "review.zip"
        bundle(out, dest, "review", keys)
        with zipfile.ZipFile(dest) as archive:
            self.assertIsNone(archive.testzip())
            paths = set(archive.namelist())
            self.assertTrue(set(TARGETS) <= paths)
            self.assertFalse(any(p.startswith("reference") for p in paths))
        for stem in FILES:
            parent = (out / "assets/weapons" / stem).parent
            for uri, expected in zip(image_uris(stem), MAPS.values(), strict=True):
                self.assertEqual((parent / uri).resolve(), out / "assets/weapons" / expected)
        with self.assertRaises(FileExistsError):
            bundle(out, dest, "review", keys)
        with self.assertRaises(ValueError):
            bundle(out, out / "archive.zip", "review", keys)

    def test_no_height_warp(self):
        self.assertEqual(ev.compare_masks(self.a, self.b, self.diff)["iou"], 1.0)
        im = Image.new("L", (100, 80))
        im.paste(255, (10, 30, 90, 50))
        im.save(self.b)
        self.assertAlmostEqual(ev.compare_masks(self.a, self.b, self.diff)["iou"], 0.5)

    def test_clipped_or_empty_mask(self):
        im = Image.new("L", (100, 80))
        im.save(self.b)
        with self.assertRaises(ValueError):
            ev.compare_masks(self.a, self.b, self.diff)
        im.paste(255, (0, 15, 60, 40))
        im.save(self.b)
        with self.assertRaises(ValueError):
            ev.compare_masks(self.a, self.b, self.diff)

    def test_mirror_guard(self):
        pair = [(-0.01, 0, 0), (0.01, 0, 0)]
        self.assertEqual(check_sides(pair, SYMMETRIC, "both", True), 0)
        self.assertEqual(check_sides(pair[:1], ASYMMETRIC, "left"), 1)
        for kind, side, points in [
            (ASYMMETRIC, "left", pair),
            (ASYMMETRIC, "both", pair),
            (SYMMETRIC, "both", pair[:1]),
            (ASYMMETRIC, "right", pair[:1]),
        ]:
            with self.assertRaises(ValueError):
                check_sides(points, kind, side)
        for kind in (PARTIAL, UNKNOWN, ASYMMETRIC):
            with self.assertRaises(ValueError):
                check_sides(pair[:1], kind, "left", True)

    def test_collection_matches_catalog_and_preview(self):
        roster = [item for items, *_ in FAMILIES.values() for item in items]
        self.assertEqual(len(roster), len(set(roster)))
        roster.extend([ev.PILOT, ev.BENCH])
        active = ev.read(ev.ROOT / "data/items.json")["items"]
        self.assertEqual(set(roster), {k for k, v in active.items() if v.get("category") == "weapon"})
        script = (ev.HERE / "walkthrough.gd").read_text(encoding="utf8")
        order = script.split("const ORDER := [")[1].split("]")[0].replace('"', "").split(",")
        self.assertCountEqual(roster, [item.strip() for item in order])

    def test_collection_scope(self):
        (self.root / "collection").mkdir()
        targets = expected_files()
        self.assertTrue(set(TARGETS) < targets)
        self.assertFalse(any("parallax" in k or ".." in k for k in targets))
        self.assertEqual(len(targets), 48)
        for name in ("assets/weapons/parallax/raw.glb", "../test.png", "assets/weapons/other.png"):
            manifest = dict.fromkeys(targets | {name}, "invalid")
            ev.write(self.root / "collection/selection.json", {"sources": manifest})
            with self.assertRaisesRegex(ValueError, "collection targets"):
                payload(self.root)

    def test_service_editions(self):
        family = Family("service")
        empty()
        box = {"bounds_min": [-1, -1, -0.5], "bounds_max": [1, 1, 0.5]}
        art = family.draw({key: box for key in family.items}, detail=True)
        models = [{o.name for o in visible(item, art)} for item in family.items]
        a, b = models
        self.assertTrue(a - b and b - a and a & b)
        self.assertEqual(a | b, set(art.report))
        self.assertEqual(a & b, {o.name for o in art.objects if o["edition"] == "both"})
        self.assertFalse(any(o.modifiers for o in art.objects))
        empty()

    def test_indexed_corners_and_uv_seams(self):
        doc = {}
        buffer = Buffer(doc)
        rows = np.zeros((6, 14))
        rows[:, 3] = rows[:, 7] = rows[:, 9] = 1
        rows[1, 11] = 1
        rows[2, 13] = 1
        p, used, _ = buffer.surface(rows, np.eye(4), 0)
        self.assertEqual(used, 3)
        dst = self.root / "index.glb"
        buffer.save(dst)
        _, array = decode(dst)
        idx = array(p["indices"]).ravel()
        np.testing.assert_array_equal(array(p["attributes"]["TEXCOORD_1"])[idx], rows[:, 12:])
        dst.write_bytes(dst.read_bytes()[:-1])
        with self.assertRaises(ValueError):
            decode(dst)

    def test_both_art_passes(self):
        baseline = ev.read(ev.capture.REVIEW / "interfaces.json")[ev.PILOT]
        for detailed in (False, True):
            empty()
            art = build(baseline, detailed)
            self.assertEqual(len(art.report), len(art.objects))
            self.assertFalse(any(o.modifiers for o in art.objects))
            self.assertEqual({o["side"] for o in art.objects}, {"both", "left", "right"})
            if detailed:
                self.assertEqual(
                    {o["symmetry"] for o in art.objects}, {SYMMETRIC, PARTIAL, UNKNOWN, ASYMMETRIC}
                )
                total = sum(o["triangles"] for o in art.objects)
                self.assertTrue(25000 <= total <= 30000)
                names = set(art.report)
                self.assertTrue({"right_fan", "loop", "left_reveal", "crest_center"} <= names)
        empty()


if __name__ == "__main__":
    unittest.main()
