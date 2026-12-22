"""Index possible player copy for editorial review. Run from any directory."""
import argparse
import csv
import json
import re
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TOKEN = re.compile(r'''"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|#.*''')
FIELD = re.compile(r'"(\w+)"\s*:\s*$')
DISPLAY = re.compile(r'(?i)\b(?:\w*(?:text|label|button|prompt|hint|notice|tooltip|title|message|warning|caption|notify|wrapped|toast|say|alert|body|txt)|tr)\b')
FIELDS = set("name short title subtitle label prompt text body bio blurb summary hint pending objective message tooltip caption desc description".split())
COLON = re.compile(r"\s*:")
RULES = {
    "trade": r"recovered for trade\.",
    "clearance": r"confers no clearance",
    "development": r"not implemented|not part of the game|not available yet",
    "consequence": r"\b(?:erase|replace|lose|lost|abandon|irreversible|permanent|destroy|unsynchronized)\b",
    "binding": r"\[[A-Z]\]|\b(?:RMB|LMB)\b",
    "cadence": r"—|\b(?:not just|last hope|wasteland|unforgiving|but not for free)\b",
}


def sources():
    for area in ("data", "scenes", "scripts"):
        for path in sorted((ROOT / area).rglob("*")):
            if path.suffix not in {".gd", ".tscn", ".tres", ".json"}:
                continue
            if path.stem.startswith(("arch_editor", "dev_console")) or "debug" in path.stem or "tools" in path.relative_to(ROOT).parts:
                continue
            if path.is_relative_to(ROOT / "data/arch") or path.name in {
                "props.json", "modular_props.json", "river_bend.json", "whiteout_plans.json",
                "badlands_plan.json", "retired_items.json",
            }:
                continue
            yield path


def candidates(path):
    source = path.read_text(encoding="utf-8-sig")
    if path.suffix == ".json":
        json.loads(source)
    for number, line in enumerate(source.splitlines(), 1):
        code = line.lstrip()
        if path.suffix in {".tscn", ".tres"} and (
            code.startswith(("[", "resource_name =", "metadata/")) or "PackedByteArray(" in code
        ):
            continue
        if code.startswith(("#", ";", "print(", "push_error(", "push_warning(", "assert(")):
            continue
        display = None
        for match in TOKEN.finditer(line):
            token = match.group()
            if token.startswith("#"):
                break
            value = token[1:-1].strip()
            if len(value) > 100 and " " not in value:
                continue
            if not re.search("[a-zA-Z]", value) or COLON.match(line, match.end()):
                continue
            if value.startswith(("res://", "user://", "uid://")) or re.fullmatch(r"[\w.-]*_[\w.-]*", value):
                continue
            key = FIELD.search(line, max(0, match.start()-60), match.start())
            if key and key[1].startswith("_"):
                continue
            field = key[1] if key and key[1] in FIELDS else ""
            if not field and not re.search(r"[a-zA-Z]\s|\s[a-zA-Z]", value):
                if display is None:
                    display = bool(DISPLAY.search(line)) if path.suffix != ".json" else False
                if not display and not re.match("[A-Z]", value):
                    continue
            tags = [tag for tag, pattern in RULES.items()
                    if (tag == "development" and field == "pending") or
                    re.search(pattern, value, 0 if tag == "binding" else re.I)]
            yield number, field or "literal", " ".join(tags), value


def write_index(stream, summary):
    out = csv.writer(stream, lineterminator="\n")
    out.writerow(["source", "candidates", "descriptions", *RULES] if summary
                 else ["source", "line", "field", "signals", "literal"])
    for path in sources():
        name = path.relative_to(ROOT).as_posix()
        rows = list(candidates(path))
        if summary:
            counts = Counter(tag for _, _, tags, _ in rows for tag in tags.split())
            out.writerow([name, len(rows), sum(r[1] in {"desc", "description"} for r in rows),
                          *(counts[tag] for tag in RULES)])
        else:
            out.writerows([name, *row] for row in rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--summary", action="store_true", help="Count candidates per source")
    parser.add_argument("--output", type=Path, help="Write a UTF-8 CSV directly")
    args = parser.parse_args()
    if args.output:
        with args.output.open("w", encoding="utf-8", newline="") as stream:
            write_index(stream, args.summary)
    else:
        sys.stdout.reconfigure(encoding="utf-8", newline="")
        write_index(sys.stdout, args.summary)


if __name__ == "__main__":
    main()
