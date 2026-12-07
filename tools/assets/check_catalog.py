"""Checks the asset acquisition catalog's licensing and completeness rules.

  python tools/assets/check_catalog.py [catalog.xlsx]

Reads the "Catalog" sheet with the standard library only, so it works after the
workbook has been edited and saved in Excel or LibreOffice. Exits 1 on errors.
Rules: Documentation/AssetProduction/ASSET_PIPELINE.md.
"""
import re
import sys
import zipfile
from pathlib import Path
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[2]
CATALOG = ROOT / "Documentation" / "AssetProduction" / "ASSET_ACQUISITION_CATALOG.xlsx"
NS = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main"}
REL_ID = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}id"

REQUIRED = ["ID", "Asset name", "Category", "Source", "Original URL", "Creator", "License",
            "Attribution requirements", "Download date", "Evaluation status",
            "Modification requirements", "Intended use", "Replacement target",
            "Integration status"]
STATUSES = ["Discovered", "Under Review", "Approved", "Adaptation Required", "Integrated", "Rejected"]
INTEGRATION = ["Not downloaded", "Staged", "In game", "Blocked"]
CLEARED = {"Approved", "Adaptation Required", "Integrated"}
ALLOWED = ["CC0 1.0", "CC BY 4.0", "CC BY 3.0", "MIT", "Apache-2.0", "BSD", "Zlib", "OFL 1.1"]


def column_index(ref):
    n = 0
    for ch in re.match(r"[A-Z]+", ref).group():
        n = n * 26 + ord(ch) - 64
    return n - 1


def read_sheet(path, name):
    """Rows of a worksheet as lists of strings."""
    with zipfile.ZipFile(path) as z:
        strings = []
        if "xl/sharedStrings.xml" in z.namelist():
            for item in ElementTree.fromstring(z.read("xl/sharedStrings.xml")).findall("m:si", NS):
                strings.append("".join(t.text or "" for t in item.iter("{%s}t" % NS["m"])))
        book = ElementTree.fromstring(z.read("xl/workbook.xml"))
        rels = ElementTree.fromstring(z.read("xl/_rels/workbook.xml.rels"))
        targets = {r.get("Id"): r.get("Target") for r in rels}
        sheet = next((s for s in book.find("m:sheets", NS) if s.get("name") == name), None)
        if sheet is None:
            raise SystemExit("no sheet named %r in %s" % (name, path))
        target = targets[sheet.get(REL_ID)].lstrip("/")
        if not target.startswith("xl/"):
            target = "xl/" + target
        rows = []
        for row in ElementTree.fromstring(z.read(target)).iter("{%s}row" % NS["m"]):
            cells = []
            for c in row.findall("m:c", NS):
                kind = c.get("t")
                value = c.find("m:v", NS)
                if kind == "inlineStr":
                    text = "".join(t.text or "" for t in c.iter("{%s}t" % NS["m"]))
                elif value is None:
                    text = ""
                elif kind == "s":
                    text = strings[int(value.text)]
                else:
                    text = value.text or ""
                i = column_index(c.get("r"))
                cells += [""] * (i + 1 - len(cells))
                cells[i] = text.strip()
            rows.append(cells)
    return rows


def check(rows):
    errors, warnings = [], []
    header = rows[0] if rows else []
    missing = [c for c in REQUIRED if c not in header]
    if missing:
        return ["missing columns: " + ", ".join(missing)], [], []
    records = []
    for cells in rows[1:]:
        if any(cells):
            records.append({h: (cells[i] if i < len(cells) else "") for i, h in enumerate(header)})
    seen = set()
    for r in records:
        who = "%s (%s)" % (r["ID"] or "?", r["Asset name"] or "unnamed")
        status, integration, licence = r["Evaluation status"], r["Integration status"], r["License"]
        for field in ("ID", "Asset name", "Category", "Source", "Original URL", "License"):
            if not r[field]:
                errors.append("%s: %s is empty" % (who, field))
        if r["ID"] in seen:
            errors.append("%s: duplicate ID" % who)
        seen.add(r["ID"])
        if status not in STATUSES:
            errors.append("%s: unknown evaluation status %r" % (who, status))
        if integration not in INTEGRATION:
            errors.append("%s: unknown integration status %r" % (who, integration))
        if not r["Original URL"].startswith("https://"):
            errors.append("%s: URL must start with https://" % who)
        if status in CLEARED:
            if licence not in ALLOWED:
                errors.append("%s: %s but licence %r is not on the allowed list" % (who, status, licence))
            if not r["Creator"]:
                errors.append("%s: %s without a creator" % (who, status))
        if licence.startswith("CC BY") and status != "Rejected" and not r["Attribution requirements"].startswith("Credit"):
            errors.append("%s: CC BY needs the credit text (starting 'Credit')" % who)
        if re.search(r"\b(NC|ND)\b", licence) and status != "Rejected":
            errors.append("%s: NC and ND licences must be Rejected" % who)
        if integration in ("Staged", "In game") and not r["Download date"]:
            errors.append("%s: %s without a download date" % (who, integration))
        if status == "Integrated" and integration != "In game":
            errors.append("%s: Integrated but not marked In game" % who)
        if integration == "In game" and status != "Integrated":
            warnings.append("%s: in the game but still %s" % (who, status))
        if status == "Rejected" and integration == "In game":
            errors.append("%s: Rejected asset is in the game" % who)
    return errors, warnings, records


def main():
    path = Path(sys.argv[1]) if len(sys.argv) > 1 else CATALOG
    errors, warnings, records = check(read_sheet(path, "Catalog"))
    counts = {}
    for r in records:
        counts[r["Evaluation status"]] = counts.get(r["Evaluation status"], 0) + 1
    print("%d rows: %s" % (len(records), ", ".join("%s %d" % (s, counts[s]) for s in STATUSES if s in counts)))
    for w in warnings:
        print("warning:", w)
    for e in errors:
        print("error:", e)
    print("%d errors, %d warnings" % (len(errors), len(warnings)))
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
