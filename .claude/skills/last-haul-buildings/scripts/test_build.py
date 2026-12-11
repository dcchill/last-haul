import argparse
import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import build


class BuildTests(unittest.TestCase):
    def test_invalid_level_index_has_source_location(self):
        spec = {"levels": [{}], "circulation": [{"from": 0, "to": -1, "at": [0, 0]}]}
        with self.assertRaisesRegex(ValueError, r"spec\.circulation\[0\]\.to"):
            build.validate_spec(spec)

    def test_failed_checks_retain_report_and_success_publishes_once(self):
        with tempfile.TemporaryDirectory() as temp, contextlib.redirect_stdout(io.StringIO()):
            root = Path(temp)
            spec = root / "input.json"
            spec.write_text('{"id":"example","levels":[{}]}', encoding="utf-8")
            builds = root / "builds"
            args = argparse.Namespace(spec=spec, output="example", no_renders=True)
            check = {"ok": False, "failures": ["unreachable room"]}

            def run(stage, marker, flags, **kwargs):
                if stage == "export":
                    package = Path(flags[-1])
                    package.mkdir()
                    (package / "validation.json").write_text('{}', encoding="utf-8")
                return check if stage == "check" else {"ok": True}

            with patch.object(build, "BUILDS", builds), patch.object(build, "run", side_effect=run), \
                    patch.object(argparse.ArgumentParser, "parse_args", return_value=args):
                with self.assertRaisesRegex(ValueError, "Isolated checks failed"):
                    build.main()
                self.assertFalse((builds / "example").exists())
                (failed_report,) = builds.glob(".staging/*/package/validation.json")
                self.assertEqual(json.loads(failed_report.read_text())["isolated_check"], check)

                check = {"ok": True, "shots": ["renders/exterior.png"]}
                build.main()
                published = builds / "example" / "validation.json"
                before = published.read_bytes()
                self.assertEqual(json.loads(before)["isolated_check"], check)
                with self.assertRaisesRegex(ValueError, "Package already exists"):
                    build.main()
                self.assertEqual(published.read_bytes(), before)


if __name__ == "__main__":
    unittest.main()
