import hashlib
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from PIL import Image

from workspace import create_trial


class WorkspaceTests(unittest.TestCase):
    def test_trial_keeps_source_and_records_hashes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "source.png"
            Image.new("RGBA", (8, 4), (10, 20, 30, 77)).save(source)
            original = source.read_bytes()
            manifest_path = create_trial(source, root / "outputs", "albedo")
            manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
            self.assertEqual(source.read_bytes(), original)
            self.assertEqual((manifest_path.parent / "original.png").read_bytes(), original)
            self.assertEqual(manifest["source_sha256"], hashlib.sha256(original).hexdigest())
            self.assertEqual(manifest["output_sha256"], hashlib.sha256((manifest_path.parent / "processed.png").read_bytes()).hexdigest())
            self.assertNotEqual(manifest_path, create_trial(source, root / "outputs", "albedo"))
            with self.assertRaisesRegex(ValueError, "original source"):
                create_trial(manifest_path.parent / "processed.png", root / "outputs", "albedo")

    def test_unsupported_input_does_not_create_trial(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "source.png"
            Image.new("I;16", (2, 2)).save(source)
            with self.assertRaises(ValueError):
                create_trial(source, root / "outputs", "albedo")
            self.assertFalse((root / "outputs").exists())

    def test_dry_run_matches_output_without_writes(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "source.png"
            Image.new("RGB", (8, 4), (30, 60, 90)).save(source)
            preview = create_trial(source, None, "albedo", dry_run=True)
            self.assertEqual(list(root.iterdir()), [source])
            result = create_trial(source, root / "output", "albedo")
            actual = json.loads(result.read_text())
            self.assertEqual(preview["output_sha256"], actual["output_sha256"])
            self.assertEqual(preview["runtime"], actual["runtime"])

    def test_failed_publication_removes_partial_trial(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "source.png"
            Image.new("RGB", (2, 2)).save(source)
            before = source.read_bytes()
            for failure in (OSError("disk failure"), KeyboardInterrupt()):
                with patch("workspace.os.rename", side_effect=failure):
                    with self.assertRaises(type(failure)):
                        create_trial(source, root / "outputs", "ao")
                self.assertEqual(list((root / "outputs").iterdir()), [])
                self.assertEqual(source.read_bytes(), before)

    def test_invalid_inputs_rejected_in_dry_run_too(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "source.png"
            Image.new("RGB", (2, 2)).save(source, icc_profile=b"profile")
            with self.assertRaisesRegex(ValueError, "color profile"):
                create_trial(source, None, "albedo", dry_run=True)
            source.write_bytes(b"not an image")
            with self.assertRaises(OSError):
                create_trial(source, None, "albedo", dry_run=True)


if __name__ == "__main__":
    unittest.main()
