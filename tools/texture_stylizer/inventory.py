"""Read-only inventory of texture files, textual Godot references and GLB images."""
import argparse
import json
import os
import re
import struct
from collections import defaultdict
from pathlib import Path

from PIL import Image


TEXT = {".tres", ".tscn", ".gd", ".gdshader", ".gdshaderinc", ".json"}
IMAGES = {".png", ".jpg", ".jpeg", ".webp"}
REFERENCE = re.compile(r'res://[^\s"\'<>]+', re.IGNORECASE)
SLOTS = {"baseColorTexture": "albedo", "metallicRoughnessTexture": "metallic-roughness",
         "normalTexture": "normal", "occlusionTexture": "ao", "emissiveTexture": "emission"}


def glb_images(path):
    path = Path(path)
    with path.open("rb") as f:
        header = f.read(20)
        if len(header) != 20:
            raise ValueError("truncated GLB header")
        magic, version, total, length, kind = struct.unpack("<4sIIII", header)
        if magic != b"glTF" or version != 2 or kind != 0x4E4F534A or total != path.stat().st_size or length > total - 20 or length % 4:
            raise ValueError("invalid GLB header")
        doc = json.loads(f.read(length))
    if not isinstance(doc, dict):
        raise ValueError("GLB JSON must be an object")
    for key in ("images", "textures", "materials"):
        entries = doc.get(key, [])
        if not isinstance(entries, list) or any(not isinstance(item, dict) for item in entries):
            raise ValueError(f"GLB {key} must be an array of objects")
    images = [{"index": i, "name": image.get("name"), "uri": image.get("uri"),
               "embedded": "bufferView" in image, "mime_type": image.get("mimeType"), "uses": []}
              for i, image in enumerate(doc.get("images", []))]
    textures = doc.get("textures", [])
    for material_index, material in enumerate(doc.get("materials", [])):
        pbr = material.get("pbrMetallicRoughness", {})
        if not isinstance(pbr, dict):
            raise ValueError("invalid metallicRoughness material")
        for key, channel in SLOTS.items():
            info = pbr.get(key) if key in {"baseColorTexture", "metallicRoughnessTexture"} else material.get(key)
            if info is None:
                continue
            try:
                index = info["index"]
                if type(index) is not int or not 0 <= index < len(textures):
                    raise ValueError("texture index out of range")
                source = textures[index]["source"]
                if type(source) is not int or not 0 <= source < len(images):
                    raise ValueError("image index out of range")
                images[source]["uses"].append({"material": material_index, "channel": channel, "texcoord": info.get("texCoord", 0)})
            except (KeyError, IndexError, TypeError, ValueError):
                raise ValueError(f"invalid or extension-provided texture reference in material {material_index}: {key}")
    return {"images": images, "extensions_used": doc.get("extensionsUsed", []),
            "extensions_required": doc.get("extensionsRequired", [])}


def scan(root):
    root = Path(root).resolve()
    if not root.is_dir():
        raise ValueError("inventory root must be an existing directory")
    references = defaultdict(set)
    errors = []
    files = []
    def walk_error(exc):
        errors.append({"path": str(exc.filename), "error": str(exc)})
    for directory, subdirs, names in os.walk(root, onerror=walk_error):
        subdirs[:] = sorted(d for d in subdirs if d not in {".git", ".godot", "__pycache__"})
        files.extend(Path(directory) / name for name in sorted(names))
    for path in files:
        if path.suffix.lower() not in TEXT:
            continue
        try:
            content = path.read_text(encoding="utf-8")
            for match in REFERENCE.findall(content):
                references[match.rstrip(",;)}]")].add(path.relative_to(root).as_posix())
        except (UnicodeError, OSError) as exc:
            errors.append({"path": path.relative_to(root).as_posix(), "error": str(exc)})
    images, models = [], []
    for path in files:
        rel = path.relative_to(root).as_posix()
        try:
            if path.suffix.lower() in IMAGES and rel.startswith("assets/"):
                with Image.open(path) as image:
                    size, mode, fmt = list(image.size), image.mode, image.format
                images.append({"path": rel, "size": size, "mode": mode, "format": fmt,
                               "bytes": path.stat().st_size, "referenced_by": sorted(references.get("res://" + rel, [])),
                               "import_settings": path.with_name(path.name + ".import").exists()})
            elif path.suffix.lower() == ".glb" and rel.startswith("assets/"):
                models.append({"path": rel, **glb_images(path)})
        except (OSError, ValueError, struct.error, Image.DecompressionBombError) as exc:
            errors.append({"path": rel, "error": str(exc)})
    return {"images": images, "models": models, "errors": errors,
            "limitations": ["Text references are literal paths only; UID, generated, dynamic and transitive dependencies are not resolved.",
                            "GLB extension texture bindings and external URI dependencies require manual inspection.",
                            "Image roles, UV coverage and texel density cannot be inferred from this inventory."]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    args = parser.parse_args()
    try:
        result = scan(args.root)
        print(json.dumps(result, indent=2))
        if result["errors"]:
            parser.exit(1)
    except (OSError, ValueError) as exc:
        parser.exit(1, f"Error: {exc}\n")
    except KeyboardInterrupt:
        parser.exit(130, "Cancelled.\n")


if __name__ == "__main__":
    main()
