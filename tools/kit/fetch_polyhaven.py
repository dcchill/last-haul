"""Downloads Poly Haven models (CC0) as 1K glTF, for tools/kit/blender/adapt.py.

    python -I tools/kit/fetch_polyhaven.py <download_dir> [asset ids...]

Each asset goes into its own new folder, <download_dir>/<id>/, with the creator list in
info.json. Without ids, fetches the assets adapt.py needs. <download_dir> must be outside
the repository."""
import hashlib
import json
import sys
import urllib.request
from pathlib import Path

ASSETS = ["metal_office_desk", "steel_frame_shelves_01", "power_box_01", "industrial_wall_lamp",
          "industrial_pastic_container", "industrial_microscope"]


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "AssetPipeline/1.0"})
    return urllib.request.urlopen(req, timeout=90).read()


def main():
    root = Path(sys.argv[1]).resolve()
    if Path(__file__).resolve().parents[2] in [root, *root.parents]:
        sys.exit("download outside the repository")
    for asset in sys.argv[2:] or ASSETS:
        folder = root / asset
        if folder.exists():
            print(asset, "already there")
            continue
        folder.mkdir(parents=True)
        entry = json.loads(fetch("https://api.polyhaven.com/files/" + asset))["gltf"]["1k"]["gltf"]
        files = {asset + ".gltf": entry, **entry.get("include", {})}
        for name, f in files.items():
            target = (folder / name).resolve()
            if folder not in target.parents:
                sys.exit("unsafe path in listing: " + name)
            data = fetch(f["url"])
            if "md5" in f and hashlib.md5(data).hexdigest() != f["md5"]:
                sys.exit("checksum mismatch: " + name)
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_bytes(data)
        info = json.loads(fetch("https://api.polyhaven.com/info/" + asset))
        (folder / "info.json").write_text(json.dumps({"name": info["name"], "authors": info["authors"]}), encoding="utf-8")
        print(asset, "ok", sum((folder / n).stat().st_size for n in files) // 1024, "KB")


if __name__ == "__main__":
    main()
