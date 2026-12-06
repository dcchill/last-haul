"""Sets the import settings of the textures Godot extracts from adapted GLBs under
assets/third_party: VRAM compressed with mipmaps, normal maps in two-channel form, colour
maps high quality. Godot only does this itself once a texture is seen in the editor.
Run after the first import, then import again:

    godot --headless --path . --import
    python tools/kit/texture_imports.py
    godot --headless --path . --import
"""
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def main():
    changed = 0
    for f in sorted((ROOT / "assets" / "third_party").rglob("*.import")):
        if f.name.split(".")[-2].lower() not in ("jpg", "png"):
            continue
        text = f.read_text(encoding="utf-8")
        name = f.name.lower()
        normal = "_nor_" in name or "normal" in name
        colour = "_diff_" in name or "albedo" in name or "emissi" in name
        want = {"compress/mode": "2", "compress/normal_map": "1" if normal else "2",
                "compress/high_quality": "true" if colour else "false",
                "mipmaps/generate": "true", "detect_3d/compress_to": "0"}
        new = text
        for key, value in want.items():
            new = re.sub(r"^%s=.*$" % re.escape(key), "%s=%s" % (key, value), new, flags=re.M)
        if new != text:
            f.write_text(new, encoding="utf-8", newline="\n")
            changed += 1
    print(changed, "import files updated")


if __name__ == "__main__":
    main()
