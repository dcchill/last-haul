"""Downloads ambientCG material sets (CC0) for tools/textures/prep_textures.gd.

    python -I tools/textures/fetch_ambientcg.py <download_dir> [asset ids...]

Each set is unpacked into its own new folder, <download_dir>/<id>/. Without ids, fetches
every set the PBR library needs. <download_dir> must be outside the repository."""
import sys
import urllib.request
import zipfile
from pathlib import Path

LIBRARY = ["Metal046B", "Metal032", "Metal009", "Concrete034", "PaintedPlaster017", "Tiles107",
           "Plastic010", "Rubber004", "Fabric030", "Rust009", "PaintedMetal004", "PaintedMetal006",
           "SurfaceImperfections003",
           "Planks023A", "Asphalt025C", "Ground079S", "Gravel023"]


def main():
    root = Path(sys.argv[1]).resolve()
    if Path(__file__).resolve().parents[2] in [root, *root.parents]:
        sys.exit("download outside the repository")
    for asset in sys.argv[2:] or LIBRARY:
        folder = root / asset
        if folder.exists():
            print(asset, "already there")
            continue
        folder.mkdir(parents=True)
        req = urllib.request.Request("https://ambientcg.com/get?file=%s_1K-JPG.zip" % asset,
                                     headers={"User-Agent": "AssetPipeline/1.0"})
        archive = folder / (asset + ".zip")
        archive.write_bytes(urllib.request.urlopen(req, timeout=90).read())
        with zipfile.ZipFile(archive) as z:
            for name in z.namelist():
                if name.endswith(".jpg"):
                    z.extract(name, folder)
        archive.unlink()
        print(asset, "ok")


if __name__ == "__main__":
    main()
