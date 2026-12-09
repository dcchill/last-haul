import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

from PIL import Image


ROOT = Path(__file__).resolve().parents[2]


class CliTests(unittest.TestCase):
    def run_cli(self, *args, module=True):
        command = ["-m", "tools.texture_stylizer"] if module else [str(Path(__file__).with_name("trial.py"))]
        return subprocess.run([sys.executable, *command, *map(str, args)], cwd=ROOT,
                              capture_output=True, text=True, timeout=30)

    def test_both_entry_points_and_real_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source = root / "texture with spaces.png"
            Image.new("RGB", (8, 4), (40, 80, 120)).save(source)
            for module in (True, False):
                result = self.run_cli(source, "--channel", "albedo", "--dry-run", module=module)
                self.assertEqual(result.returncode, 0, result.stderr)
                self.assertEqual(json.loads(result.stdout)["output_size"], [8, 4])
            result = self.run_cli(source, "--channel", "albedo", "--output", root / "outputs")
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue(Path(result.stdout.strip()).is_file())

    def test_failures_have_nonzero_status_without_tracebacks(self):
        with tempfile.TemporaryDirectory() as tmp:
            source = Path(tmp) / "invalid.png"
            Image.new("I;16", (2, 2)).save(source)
            for args in ((source,), (source, "--resolution", "0"),
                         (source, "--flip-normal-y"), (source.with_name("missing.png"),)):
                result = self.run_cli(*args, "--channel", "albedo", "--dry-run")
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Error:", result.stderr)
                self.assertNotIn("Traceback", result.stderr)

    def test_inventory_reports_errors_and_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "assets").mkdir()
            (root / "assets/broken.glb").write_bytes(b"bad")
            result = subprocess.run([sys.executable, "-m", "tools.texture_stylizer.inventory", str(root)],
                                    cwd=ROOT, capture_output=True, text=True, timeout=30)
            self.assertEqual(result.returncode, 1)
            self.assertEqual(len(json.loads(result.stdout)["errors"]), 1)


if __name__ == "__main__":
    unittest.main()
