"""Assemble local Godot review captures into browsable paired contact sheets.

Run after fidelity_audit.py. ROOT holds before/after/{fidelity,fidelity_raid},
plus base/raid and final/raid from the extended pilot passes. No source
photographs, downloaded models or user locations go into the published sheets.
"""
import argparse
import csv
import json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

DOC = Path("Documentation/AssetProduction/Equipment/Fidelity")
FILES = DOC / "views"
STUDIO = ["quarter", "side", "reverse", "detail", "field"]
PILOTS = ("smg_fmg9", "rifle_ak47", "rifle_parallax")
MIXED = ("rifle_parallax_variant", "rifle_parallax_fitted", "rifle_galil_collector",
         "rifle_m4_carbine_alternate", "rifle_ak47_reverse")


def read(path):
    return path.read_text(encoding="utf-8")


def tile(path, width, height):
    with Image.open(path) as source:
        pic = source.convert("RGBA")
    pic.thumbnail((width, height), Image.Resampling.LANCZOS)
    bg = Image.new("RGB", (width, height), "#677077")
    bg.paste(pic, ((width - pic.width) // 2, (height - pic.height) // 2), pic)
    return bg


def sheet(path, rows, width, height):
    if not rows or path.exists() and all(p.stat().st_mtime < path.stat().st_mtime for row in rows for p in row[1:]):
        return
    result = Image.new("RGB", (width * 2, height * len(rows)))
    for i, (_, left, right) in enumerate(rows):
        result.paste(tile(left, width, height), (0, i * height))
        result.paste(tile(right, width, height), (width, i * height))
    result.save(path, quality=89, method=4)


def proofs(root, pages):
    # Compact sheets for the reviewer's first pass. Keep the full pairs in the gallery.
    for label, pairs, w, h, across, down in pages:
        font = ImageFont.load_default(size=13)
        n = across * down
        for page in range(0, len(pairs), n):
            image = Image.new("RGB", (across*(2*w+4), down*(h+23)), "#192127")
            draw = ImageDraw.Draw(image)
            for index, (name, left, right) in enumerate(pairs[page:page+n]):
                x = index % across * (2*w+4)
                y = index // across * (h+23)
                image.paste(tile(left, w, h), (x, y))
                image.paste(tile(right, w, h), (x+w+1, y))
                draw.text((x+3, y+h+2), name, font=font)
            image.save(root / f"{label}{page//n}.jpg", quality=94)


def build(root, proof, pool):
    with (DOC / "catalog.csv").open(encoding="utf-8") as f:
        catalog = {r["id"]: r for r in csv.DictReader(f) if r["variant"] == "default"}
    items = {}
    for filename in ("items", "armory", "attachments"):
        items.update(json.loads(read(Path("data") / (filename + ".json")))["items"])
    owners = {}
    for key, item in items.items():
        w = item.get("weapon", {})
        for slot in w.get("separated_factory", []):
            owners.setdefault(w["factory"][slot], []).append(key)
    new = root / "after/fidelity"
    old = root / "before/fidelity"
    totals = json.loads(read(new / "triangles.json"))
    mounts = new.parent / "mounted"
    fitted = json.loads(read(mounts / "triangles.json"))
    data = {}
    overview, finishes, games, builds, installs, jobs = [], [], [], [], [], []
    for k, rec in sorted(catalog.items(), key=lambda pair: (pair[0].startswith("part_"), pair[0])):
        origin = owners[k][0] if k in owners else k
        assert sum(totals[k].values()) == int(rec["visible_triangles"]), k
        def pair(view, left=origin, right=k):
            return view, old / f"{left}_{view}.webp", new / f"{right}_{view}.webp"
        pages = [pair(view) for view in STUDIO]
        variants = {}
        overview.append((k, *pages[0][1:]))
        host = ""
        if rec["kind"] == "part":
            host = fitted[k+"__host"]
            left, right = (mounts / f"{k}__{s}_quarter.webp" for s in ("off","on"))
            if left.read_bytes() == right.read_bytes():
                raise ValueError(f"{k} had no visible effect on {host}")
            pages.append(("slot empty vs fitted", left, right))
            variants["slot empty vs fitted"] = fitted[k+"__on"]
            installs.append((k+" · "+host, left, right))
        for finish in rec["finish_options"].split():
            row = pair("field", k+"__"+finish, k+"__"+finish)
            pages.append(("paint · " + finish, *row[1:]))
            finishes.append((k+" "+finish, *row[1:]))
        for suffix in sorted(key for key in totals if key.startswith(k+"__")):
            name = suffix[len(k)+2:]
            left = suffix if name == "hd" else k
            row = pair("quarter", left, suffix)
            pages.append((("HD · " if name == "hd" else "factory vs ") + name, *row[1:]))
            variants[pages[-1][0]] = totals[suffix]
            builds.append((suffix, *row[1:]))
        for i in range(1,4):
            shot = new / f"{k}__use{i}_field.webp"
            if shot.exists():
                pages.append((f"clean vs use {i}", new / f"{k}_field.webp", shot))
        swatches = [new / f"{k}_field.webp"] + [r[2] for r in pages if r[0].startswith(("paint", "clean"))]
        if len(set(p.read_bytes() for p in swatches)) != len(swatches):
            raise ValueError(f"{k} duplicate finish or condition")
        raid = []
        if rec["kind"] == "weapon":
            for view in ("day", "profile", "third"):
                filename = f"fidelity_raid/{k}_{view}.jpg"
                raid.append((view, root / "before" / filename, root / "after" / filename))
                games.append((k+" "+view, *raid[-1][1:]))
        if k in PILOTS:
            for view in ("approach","entered","walking","ads","reload","night","torch","inventory","pickup"):
                filename = f"raid/{k}/{view}.jpg"
                raid.append((view, root / "base" / filename, root / "final" / filename))
        if not proof:
            jobs.append(pool.submit(sheet, FILES / (k+".webp"), pages, 660, 352))
            jobs.append(pool.submit(sheet, FILES / (k+"-raid.webp"), raid, 768, 432))
        record = {col: rec[col] for col in ("status","baseline","changes","issues","visible_triangles","source_status")}
        record.update(name=items[k]["name"], origin=origin, views=[r[0] for r in pages],
                      raid=[r[0] for r in raid], counts=totals[k], variants=variants,
                      hosts=owners.get(k, [host] if host else []), fitted=host)
        data[k] = record
    if proof:
        proofs(root, [("mounts",installs,228,122,3,6), ("catalog",overview,225,120,3,6), ("builds",builds,273,146,2,6),
                      ("paints",finishes,120,64,5,10), ("raid",games,224,126,3,6)])
        return
    for job in jobs:
        job.result()
    if (root / "mixed").exists():
        sheet(FILES / "mixed.webp", [(name, root/"mixed"/name/"day.jpg", root/"mixed"/name/"ads.jpg")
                                      for name in MIXED], 672, 378)
    with (DOC / "triangles.csv").open("w", encoding="utf-8", newline="") as f:
        out = csv.writer(f, lineterminator="\n")
        out.writerow(["id","build","component","triangles","total_visible_triangles"])
        for key, costs in sorted(totals.items()):
            k, _, variant = key.partition("__")
            if k.startswith("part_"):
                costs = {k: sum(costs.values())}
            for name, number in costs.items():
                if name in ["optic", "muzzle"]:
                    name = "fixed_" + name
                out.writerow([k,variant or "default",name,number,sum(costs.values())])
        for k, record in data.items():
            if k+"__on" in fitted:
                assembly = fitted[k+"__on"]
                host = fitted[k+"__host"]
                out.writerow([k,"on_"+host,k,assembly[k],sum(assembly.values())])
    template = read(Path(__file__).with_suffix(".html"))
    (DOC / "gallery.html").write_text(template.replace("/*ITEMS*/{}", json.dumps(data, ensure_ascii=False).replace("</","<\\/")), encoding="utf-8")
    print(len(data), "catalog entries,", sum(len(r["views"])+len(r["raid"]) for r in data.values()), "pairs")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--proof", action="store_true")
    args = parser.parse_args()
    FILES.mkdir(exist_ok=True)
    with ThreadPoolExecutor(max_workers=5) as pool:
        build(args.root, args.proof, pool)
