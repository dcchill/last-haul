import json
import struct
import tempfile
import unittest
from pathlib import Path

from PIL import Image
from inventory import glb_images, scan


def write_glb(path, doc):
    chunk = json.dumps(doc).encode()
    chunk += b" " * (-len(chunk) % 4)
    path.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 20 + len(chunk), len(chunk), 0x4E4F534A) + chunk)


class InventoryTests(unittest.TestCase):
    def test_material_slots_and_references(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "assets").mkdir()
            Image.new("RGB", (3, 2)).save(root / "assets/test.png")
            (root / "material.tres").write_text('path="res://assets/test.png"', encoding="utf-8")
            write_glb(root / "assets/model.glb", {"images": [{"bufferView": 0, "mimeType": "image/png"}],
                      "textures": [{"source": 0}], "materials": [{"normalTexture": {"index": 0}}]})
            result = scan(root)
            self.assertEqual(result["images"][0]["referenced_by"], ["material.tres"])
            self.assertEqual(result["models"][0]["images"][0]["uses"][0]["channel"], "normal")
            self.assertEqual(result["errors"], [])

    def test_bad_model_reported(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "assets").mkdir()
            (root / "assets/bad.glb").write_bytes(b"bad")
            self.assertEqual(len(scan(root)["errors"]), 1)

    def test_malformed_materials_do_not_abort_scan(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "assets").mkdir()
            docs = [[], {"images": [None]}, {"textures": {}},
                    {"materials": [{"pbrMetallicRoughness": []}]},
                    {"images": [{}], "textures": [{"source": -1}],
                     "materials": [{"normalTexture": {"index": 0}}]},
                    {"images": [{}], "textures": [{"source": 0}],
                     "materials": [{"normalTexture": {"index": -1}}]},
                    {"images": [{}], "textures": [{"source": True}],
                     "materials": [{"normalTexture": {"index": 0}}]}]
            for index, doc in enumerate(docs):
                write_glb(root / f"assets/bad{index}.glb", doc)
            Image.new("RGB", (1, 1)).save(root / "assets/good.png")
            result = scan(root)
            self.assertEqual(len(result["errors"]), len(docs))
            self.assertEqual(len(result["images"]), 1)

    def test_missing_root_is_an_error(self):
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(ValueError):
                scan(Path(tmp) / "missing")


if __name__ == "__main__":
    unittest.main()
