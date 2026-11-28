"""
Keeps weapon palette swatches exact: Godot extracts each weapon GLB's embedded palette to a PNG and imports it with
mipmaps and 3D (VRAM) compression, which blurs the 16 px swatches together. This rewrites every
assets/weapons/*/*.png.import to lossless, no mipmaps, no detect_3d. Run `godot --headless --path . --import`
before (so the .import files exist) and after (to re-import with the new settings).

  python tools/weapons/fix_palette_imports.py
"""
import glob
import os
import re

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SETTINGS = {"compress/mode": "0", "mipmaps/generate": "false", "detect_3d/compress_to": "0"}


def main():
    for path in glob.glob(os.path.join(REPO, "assets", "weapons", "*", "*.png.import")):
        s = open(path, encoding="utf-8").read()
        new = s
        for k, v in SETTINGS.items():
            new = re.sub(rf"^{re.escape(k)}=.*$", f"{k}={v}", new, flags=re.M)
        new = new.replace('"vram_texture": true', '"vram_texture": false')
        if new != s:
            open(path, "w", encoding="utf-8", newline="\n").write(new)
            print("fixed", os.path.relpath(path, REPO))


if __name__ == "__main__":
    main()
