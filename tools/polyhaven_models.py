"""Search and prepare Poly Haven models for Godot.

  python tools/polyhaven_models.py search trees
  python tools/polyhaven_models.py search "terrain rock"
  python tools/polyhaven_models.py build quaking_aspen --ratio 0.25 --blender blender
  python tools/polyhaven_models.py build quaking_aspen oak_tree grass_patch

Builds to assets/environment/polyhaven/<asset>.glb and records the source in CREDITS.md.
Requires Blender on PATH (or pass --blender <path>). Poly Haven models are CC0.
"""
import argparse
import hashlib
import json
import re
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path, PurePosixPath

API = "https://api.polyhaven.com"
USER_AGENT = "LastHaulAssetPipeline/1.0 (game environment asset tool)"
ROOT = Path(__file__).resolve().parents[1]


def get_json(url):
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.load(response)


def search(query, limit):
    aliases = {"trees": "tree", "plants": "plant", "rocks": "rock", "flowers": "flower"}
    terms = {aliases.get(term, term) for term in re.findall(r"[a-z0-9]+", query.casefold())}
    if terms & {"terrain", "landscape"}:
        terms.update({"terrain", "landscape", "rock", "cliff", "mountain", "ground"})
    if terms & {"tree", "plant", "plants", "trees", "foliage"}:
        terms.update({"tree", "plant", "foliage", "grass", "flower", "bush", "shrub", "fern"})
    assets = get_json(f"{API}/assets")
    matches = []
    for slug, asset in assets.items():
        if asset.get("type") != 2:
            continue
        fields = " ".join([slug, asset.get("name", ""), asset.get("category", ""),
                            asset.get("description", ""), *asset.get("tags", [])]).casefold()
        words = set(re.findall(r"[a-z0-9]+", fields))
        score = len(terms & words)
        if score:
            matches.append((score, slug, asset))
    for _, slug, asset in sorted(matches, key=lambda item: (-item[0], item[1]))[:limit]:
        print(f"{slug:32} {asset.get('name', slug)} [{asset.get('category', 'model')}]")
    if not matches:
        print("No matching models.")


def download(file_info, path):
    request = urllib.request.Request(file_info["url"], headers={"User-Agent": USER_AGENT})
    path.parent.mkdir(parents=True, exist_ok=True)
    digest = hashlib.md5()
    with urllib.request.urlopen(request, timeout=60) as response, path.open("wb") as output:
        while chunk := response.read(1024 * 1024):
            digest.update(chunk)
            output.write(chunk)
    if file_info.get("md5") and digest.hexdigest() != file_info["md5"]:
        path.unlink(missing_ok=True)
        raise ValueError(f"Checksum mismatch downloading {path.name}")


def get_source(slug, folder):
    files = get_json(f"{API}/files/{slug}")
    # The lowest-resolution Blender file keeps texture paths and material setup intact.
    for fmt, ext in (("blend", ".blend"), ("gltf", ".gltf")):
        resolutions = files.get(fmt, {})
        if not resolutions:
            continue
        resolution = "1k" if "1k" in resolutions else sorted(resolutions)[0]
        main = resolutions[resolution].get(fmt)
        if not main:
            continue
        source = folder / f"source{ext}"
        download(main, source)
        for relative, include in main.get("include", {}).items():
            rel = PurePosixPath(relative)
            target = (folder / Path(*rel.parts)).resolve()
            if not target.is_relative_to(folder.resolve()):
                raise ValueError(f"Unsafe dependency path from Poly Haven: {relative}")
            download(include, target)
        return source
    raise ValueError(f"No Blender or glTF source available for {slug}")


def build(slug, ratio, blender, out):
    slug = slug.strip()
    if not re.fullmatch(r"[a-zA-Z0-9_-]+", slug):
        raise ValueError("Asset ID must contain only letters, numbers, underscores, and hyphens")
    asset = get_json(f"{API}/assets").get(slug)
    if not asset or asset.get("type") != 2:
        raise ValueError(f"Unknown Poly Haven model: {slug}")
    out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="last-haul-polyhaven-") as temp:
        source = get_source(slug, Path(temp))
        target = (out / f"{slug}.glb").resolve()
        command = [blender, "-b", "--factory-startup", "-P", str(Path(__file__).resolve()), "--",
                   "--process", "--input", str(source), "--output", str(target), "--ratio", str(ratio)]
        subprocess.run(command, check=True)

    authors = ", ".join(asset.get("authors", {})) or "Poly Haven"
    credit = f"- [{asset.get('name', slug)}](https://polyhaven.com/a/{slug}) — {authors}; CC0.\n"
    credits = out / "CREDITS.md"
    existing = credits.read_text(encoding="utf-8") if credits.exists() else "# Environment asset credits\n\n"
    if f"/a/{slug})" not in existing:
        credits.write_text(existing + credit, encoding="utf-8")
    print(f"Exported {target}")


def process(args):
    import bpy

    if args.input.lower().endswith(".blend"):
        bpy.ops.wm.open_mainfile(filepath=args.input)
    else:
        bpy.ops.import_scene.gltf(filepath=args.input)
    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    if not meshes:
        raise RuntimeError("Source contains no mesh objects")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        obj.select_set(True)
        modifier = obj.modifiers.new("Game Decimate", "DECIMATE")
        modifier.ratio = args.ratio
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.export_scene.gltf(filepath=args.output, export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if "--process" in argv:
        processor = argparse.ArgumentParser()
        processor.add_argument("--process", action="store_true")
        processor.add_argument("--input", required=True)
        processor.add_argument("--output", required=True)
        processor.add_argument("--ratio", type=float, required=True)
        process(processor.parse_args(argv))
        return

    parser = argparse.ArgumentParser(description="Find Poly Haven models and make decimated game GLBs.")
    subparsers = parser.add_subparsers(dest="command", required=True)
    find = subparsers.add_parser("search", help="search free models by name, category, description, or tags")
    find.add_argument("query", help="for example: terrain, trees, plants, rocks, grass")
    find.add_argument("--limit", type=int, default=30)
    make = subparsers.add_parser("build", help="download, decimate, and export Poly Haven models")
    make.add_argument("assets", nargs="+", help="one or more Poly Haven asset IDs from search results")
    make.add_argument("--ratio", type=float, default=0.25, help="remaining triangle ratio (default: 0.25)")
    make.add_argument("--blender", default="blender", help="Blender executable (default: blender on PATH)")
    make.add_argument("--out", type=Path, default=ROOT / "assets/environment/polyhaven")
    args = parser.parse_args(argv)
    if args.command == "build" and not 0 < args.ratio <= 1:
        parser.error("--ratio must be greater than 0 and at most 1")
    if args.command == "search":
        search(args.query, max(1, args.limit))
    else:
        failed = []
        for slug in args.assets:
            try:
                build(slug, args.ratio, args.blender, args.out.resolve())
            except Exception as error:
                print(f"Failed {slug}: {error}", file=sys.stderr)
                failed.append(slug)
        if failed:
            raise SystemExit(f"Failed assets: {', '.join(failed)}")


if __name__ == "__main__":
    main()
