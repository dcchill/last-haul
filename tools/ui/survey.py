"""Regenerate the static interaction review index from the working tree."""
import csv
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PATTERNS = {
    "interaction": r"\b(?:\w*prompt|interact|get_interact_time)\b",
    "feedback": r"\b(?:notice|notify|alert|warn|toast|feedback|message|_say|_notice|_fail)\b",
    "keys": r"\bKEY_\w+|\[[A-Z]\]|\.is_action_\w+\(",
    "gates": r"\.disabled\b|\.set_item_disabled\(",
    "controls": r"\b(?:button|menu_item|label|wrapped|Button|LineEdit|OptionButton|TabContainer|Label|ScrollContainer|CheckBox|HSlider|PopupMenu)(?:\.new)?\(",
    "wayfinding": r"\b(?:sign|label3d|signage|wayfinding|placard|landmark|poi)\b",
}
rx = [re.compile(p, re.I) for p in PATTERNS.values()]


def rows():
    for area in ("scenes", "scripts", "data"):
        for path in sorted((ROOT / area).rglob("*")):
            if path.suffix not in {".gd", ".tscn", ".tres", ".json", ".gdshader"}:
                continue
            source = path.read_text(encoding="utf-8-sig")
            yield [path.relative_to(ROOT).as_posix(), source.count("\n")+1,
                   *(len(p.findall(source)) for p in rx)]


if __name__ == "__main__":
    out = csv.writer(sys.stdout, lineterminator="\n")
    out.writerow(["source", "lines", *PATTERNS])
    out.writerows(rows())
