"""Generate an offline comparison viewer. Files are read directly from the evidence tree."""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT/"Documentation/Environment"
SETS = [
    ("Buildings", "original", "revised"),
    ("Street details", "detail_before", "detail_after"),
    ("Wall survey", "old_stock", "stock"),
    ("Diffuse light", "old_cloud", "cloud"),
    ("Follow-up", "profile_before", "profile_after"),
    ("Native 4K", "uhd_before", "uhd_after"),
    ("River Bend", "Badlands/before", "Badlands/after"),
    ("Backcountry", "Woodlands/before", "Woodlands/after"),
    ("Workplaces", "Interiors/before", "Interiors/after"),
    ("Map survey", "before", "after")]
START = ["Badlands/after/channel.jpg", "Woodlands/after/creek_guard.jpg", "revised/162_clapboard.jpg",
         "detail_after/162_casework.jpg", "detail_after/164_utility.jpg",
         "revised/103_clapboard.jpg", "revised/164_clapboard.jpg", "revised/farmhouse_clapboard.jpg",
         "detail_after/general_store_receiving.jpg", "Badlands/after/window_approach.jpg",
         "Badlands/after/cut_entry.jpg",
         "Woodlands/after/steps.jpg", "Interiors/after/B1-04_filtration_near.jpg",
         "Interiors/after/cold_store_Office_Desk0_near.jpg", "Interiors/after/bunker/Counter_FoodEast.jpg"]


def build():
    entries = []
    for label, a, b in SETS:
        for new in sorted((OUT/b).rglob("*.jpg")):
            rel = new.relative_to(OUT/b)
            old = OUT/a/rel
            if old.is_file():
                entries.append([label, rel.with_suffix("").as_posix(), old.relative_to(OUT).as_posix(),
                                new.relative_to(OUT).as_posix()])
    index = {entry[3]: i for i,entry in enumerate(entries)}
    highlights = [index[path] for path in START]
    html = (Path(__file__).with_name("viewer.html")).read_text(encoding="utf8")
    data = json.dumps(entries,ensure_ascii=False).replace("</","<\\/")
    (OUT/"index.html").write_text(html.replace("/*DATA*/",data).replace("/*PICKS*/",json.dumps(highlights)),
                                  encoding="utf8",newline="\n")
    print(len(entries), "pairs")


if __name__ == "__main__":
    build()
