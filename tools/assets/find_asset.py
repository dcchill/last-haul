"""Looks an asset need up everywhere it may already be answered, before any web search.

  python tools/assets/find_asset.py <word> [<word>...] [--limit N]

Every word must match (case-insensitive) somewhere in a row. Searches, in order:
  1. data/kit.json          kit modules and realism props (KitLib keys)
  2. data/props.json        the prop registry (generated from tools/props/catalog.py)
  3. data/modular_props.json  modular props (scripts/art/modular)
  4. the existing-asset audit CSV (Documentation/AssetProduction)
  5. the acquisition catalog's Catalog sheet: earlier research, including Rejected rows
  6. its Research Gaps sheet: needs already searched for without a result

and prints only the matching rows, one line each. This is the cache of earlier research:
a Rejected or Discovered row means the work is done, read it instead of searching again.
Steps 1-2 of the asset pipeline (Documentation/AssetProduction/ASSET_PIPELINE.md); also
the cheap first call for an AI session, which then reads only these rows, not the files.
"""
import csv
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from check_catalog import CATALOG, read_sheet  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
AUDIT = ROOT / "Documentation" / "AssetProduction" / "EXISTING_ASSET_AUDIT.csv"


def matches(text, words):
    low = text.lower()
    return all(w in low for w in words)


def kit(words):
    for key, e in json.loads((ROOT / "data" / "kit.json").read_text(encoding="utf-8")).items():
        size = "x".join("%.2f" % (b - a) for a, b in zip(e["min"], e["max"]))
        line = "%s  %s/%s  %s m  %s tris  %s" % (key, e.get("group"), e.get("cls"), size, e.get("tris", "?"), ",".join(e.get("materials", [])))
        if matches(line, words):
            yield line


def props(words):
    for p in json.loads((ROOT / "data" / "props.json").read_text(encoding="utf-8"))["props"]:
        place = p.get("placement", {})
        line = "%s  \"%s\"  %s/%s  %s  rooms %s  variants %s" % (p["key"], p.get("name", ""), p.get("category", ""), p.get("kind", ""),
            p.get("gameplay", ""), ",".join(place.get("rooms", [])), ",".join(v["name"] for v in p.get("variants", [])))
        if matches(line, words):
            yield line


def modular(words):
    data = json.loads((ROOT / "data" / "modular_props.json").read_text(encoding="utf-8"))
    for key, p in data["props"].items():
        line = "%s  \"%s\"  family %s  %sx%s m  %s" % (key, p.get("name", ""), p.get("family", ""), p.get("w", "?"), p.get("h", "?"), p.get("contents", ""))
        if matches(line, words):
            yield line


def audit(words):
    with AUDIT.open(encoding="utf-8") as f:
        for r in csv.DictReader(f):
            line = "%s  %s  %s tris  %s/%s  %s" % (r["path"], r["budget_class"], r["triangles"], r["provisional_class"], r.get("reviewed_class") or "-", r["flags"])
            if matches(line, words):
                yield line


def catalog(words, sheet):
    rows = read_sheet(CATALOG, sheet)
    if not rows:
        return
    header = rows[0]
    for cells in rows[1:]:
        if not any(cells):
            continue
        r = {h: (cells[i] if i < len(cells) else "") for i, h in enumerate(header)}
        if sheet == "Catalog":
            line = "%s  %s  [%s, %s]  %s  %s  use: %s  %s" % (r["ID"], r["Asset name"], r["Evaluation status"], r["Integration status"],
                r["License"], r["Original URL"], r["Intended use"], r.get("Notes", ""))
        else:
            line = "  ".join("%s: %s" % (h, r[h]) for h in header if r.get(h))
        if matches(line, words):
            yield line


def main(argv):
    limit = 12
    if "--limit" in argv:
        i = argv.index("--limit")
        limit = int(argv[i + 1])
        argv = argv[:i] + argv[i + 2:]
    words = [w.lower() for w in argv]
    if not words:
        print(__doc__)
        return 2
    sources = [
        ("kit (data/kit.json)", lambda: kit(words)),
        ("prop registry (data/props.json)", lambda: props(words)),
        ("modular props (data/modular_props.json)", lambda: modular(words)),
        ("audit (EXISTING_ASSET_AUDIT.csv)", lambda: audit(words)),
        ("catalog: earlier research", lambda: catalog(words, "Catalog")),
        ("catalog: research gaps", lambda: catalog(words, "Research Gaps")),
    ]
    found = 0
    for title, run in sources:
        hits = list(run())
        if not hits:
            continue
        found += len(hits)
        print("== %s: %d" % (title, len(hits)))
        for line in hits[:limit]:
            print("  " + line)
        if len(hits) > limit:
            print("  ... %d more (--limit)" % (len(hits) - limit))
    if not found:
        print("nothing recorded for %s: search the free libraries (pipeline step 3) and add a catalog row" % " ".join(words))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
