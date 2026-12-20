"""Verify River Bend imports, optionally restoring original Poly Haven files."""
from pathlib import Path
import argparse
import hashlib
import json
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[3]
REPORT = ROOT/"Documentation/Badlands/redrock"


def checksum(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def restore(stage, name, meta):
    path = (stage/name).resolve()
    assert stage in path.parents and meta["url"].startswith("https://dl.polyhaven.org/file/ph-assets/")
    if path.is_file():
        data = path.read_bytes()
    else:
        request = Request(meta["url"],headers={"User-Agent":"LastHaulBadlands/1.0"})
        with urlopen(request,timeout=90) as response:
            data = response.read()
    if len(data)!=meta["size"] or hashlib.md5(data).hexdigest()!=meta["md5"]:
        raise ValueError(f"Publisher checksum mismatch at {path}")
    if not path.exists():
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(data)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--stage",type=Path,help="Check or fetch originals in a separate directory outside the project")
    args = parser.parse_args()
    if args.stage:
        stage = args.stage.resolve()
        assert ROOT not in (stage,*stage.parents)
    survey = json.loads((REPORT/"survey.json").read_text())
    pinned = ROOT/"tools/maps/badlands/source/river_bend.npz"
    assert checksum(pinned)==survey["windows"]["River Bend"]["grid_sha256"]
    catalogue = json.loads((REPORT/"polyhaven.json").read_text(encoding="utf-8"))
    checked = restored = 0
    for key,entry in catalogue.items():
        assert entry["license"]=="CC0 1.0" and entry["authors"]
        if args.stage:
            for name,meta in entry["source_files"].items():
                restore(stage,key+"/"+name,meta)
                restored += 1
        for name,value in entry.get("installed",{}).items():
            path = ROOT/name
            assert checksum(path)==value and path.with_suffix(path.suffix+".import").is_file(),name
            assert (path.parent/"LICENSE.txt").is_file()
            checked += 1
    print(f"Survey grid verified, {checked} Godot inputs, {restored} publisher files checked")


if __name__=="__main__":
    main()
