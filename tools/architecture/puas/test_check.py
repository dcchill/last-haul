"""Check source/asset coherence without replacing any built output."""
import copy
import json
import unittest

if __package__:
    from . import check, plan
else:
    from tools.architecture.puas import check, plan


class AssetTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.program = plan.compile_plan()
        cls.receipt = json.loads((plan.OUT/"assembly.json").read_text())
        cls.manifest = (plan.OUT/"wharf.json").read_bytes()

    def test_current(self):
        out = check.verify()
        self.assertEqual(out["scope"]["wharf_17"]["default"], ["office", "receiving", "sales"])

    def test_wrong_site(self):
        receipt = copy.deepcopy(self.receipt)
        receipt["inputs"].pop("data/puas/richmond/wharf_lot.json")
        with self.assertRaisesRegex(ValueError, "stale generator"):
            check.verify_plan(self.program, receipt, self.manifest)

    def test_stale_plan(self):
        with self.assertRaisesRegex(ValueError, "stale wharf manifest"):
            check.verify_plan(self.program, self.receipt, self.manifest.replace(b"175011", b"175012"))

    def test_stale_export(self):
        with self.assertRaisesRegex(ValueError,"stale wharf mesh"):
            check.geometry(b"", self.receipt)

    def test_missing_assembly(self):
        receipt = copy.deepcopy(self.receipt)
        receipt["groups"].remove("Grade")
        with self.assertRaisesRegex(ValueError,"missing mesh assembly"):
            check.geometry((plan.OUT/"wharf.glb").read_bytes(), receipt)


if __name__ == "__main__":
    unittest.main()
