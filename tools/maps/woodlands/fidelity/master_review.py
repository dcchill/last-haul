"""Publish actual native Woodlands review captures with exact camera matching.

Run from the repository after the regional Godot capture packets have completed.
The old frontage packets are optional and are paired only when their camera,
quality, time and weather match the redeveloped location.
"""
from pathlib import Path
import argparse
import csv
import html
import json
import shutil

ROOT = Path(__file__).resolve().parents[4]
STORE = ROOT / ".godot/woodlands-photorealism"
DOCS = ROOT / "Documentation/Environment/Photoreal/Woodlands/Fidelity"
MATCH = ("eye", "basis", "fov", "hour", "cover", "wet", "storm")
PRESET = ("tier", "resolution", "scale", "renderer")
GROUPS = (
    ("daylight", "delivery", [STORE / "before", STORE / "before-weather"]),
    ("weather", "weather", [STORE / "before-weather"]),
    ("ultra", "ultra-fill", [STORE / "before-ultra"]),
    ("peds", "peds", []),
    ("properties", "fronts", [ROOT / ".godot/woodlands-redevelopment/fronts", ROOT / ".godot/woodsite/fronts"]),
    ("approach-rechecks", "rechecks", []),
    ("studies", "studies", [ROOT / ".godot/woodsite/studies"]),
    ("roads", "road-review", [STORE / "before"]),
    ("regional-roads", "all-roads", []),
    ("advanced-weather", "advanced-weather-fill", []),
    ("motion", "motion", []),
    ("motion-ultra", "motion-ultra-fill", []),
)


def read_manifest(folder):
    return json.loads((folder / "manifest.json").read_text())


def pair_matches(new, old, key):
    return (key in old["frames"]
            and all(new.get(field) == old.get(field) for field in PRESET)
            and all(new["frames"][key].get(field) == old["frames"][key].get(field)
                    for field in MATCH))


def copy_capture(src, key, out):
    output = out / (key + ".jpg")
    output.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(src / output.name, output)
    return output.relative_to(DOCS).as_posix()


def publish_group(group, current, sources):
    after = read_manifest(current)
    olds = [(folder, read_manifest(folder)) for folder in sources if (folder / "manifest.json").is_file()]
    out = DOCS / group
    out.mkdir(exist_ok=True)
    (out / "current-manifest.json").write_text(json.dumps(after, indent=2) + "\n")
    records = []
    matched = {}
    for key, frame in after["frames"].items():
        if not (current / (key + ".jpg")).is_file():
            continue
        row = {"group": group, "station": key, "current": copy_capture(current, key, out / "after"),
               "before": "", "baseline": "", "status": "Current capture"}
        for folder, baseline in olds:
            if pair_matches(after, baseline, key) and (folder / (key + ".jpg")).is_file():
                row["before"] = copy_capture(folder, key, out / "before")
                row["baseline"] = folder.relative_to(ROOT).as_posix()
                row["status"] = "Matched camera, quality and weather"
                matched[key] = {"source": row["baseline"], "frame": baseline["frames"][key]}
                break
        records.append(row)
    (out / "baseline-manifest.json").write_text(json.dumps(matched, indent=2) + "\n")
    print(group, len(records), "frames", len(matched), "matched")
    return records


def frame_card(row):
    current = html.escape(row["current"])
    before = html.escape(row["before"])
    label = html.escape(row["station"])
    status = html.escape(row["status"])
    comparison = (f'<a href="{before}"><img loading="lazy" src="{before}" alt="Baseline {label}">'
                  '<span>Baseline</span></a>') if before else ""
    return (f'<article data-group="{row["group"]}" data-station="{label}"><h2>{label}</h2>'
            f'<p>{status}</p><div class="pair">{comparison}'
            f'<a href="{current}"><img loading="lazy" src="{current}" alt="Current {label}">'
            '<span>Current</span></a></div></article>')


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--captures", type=Path, default=STORE)
    args = parser.parse_args()
    records = []
    for group, folder, sources in GROUPS:
        current = args.captures / folder
        if (current / "manifest.json").is_file():
            records.extend(publish_group(group, current, sources))
    with (DOCS / "register.csv").open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=["group", "station", "current", "before", "baseline", "status"])
        writer.writeheader()
        writer.writerows(records)
    filters = "".join(f'<option value="{group}">{group.replace("-", " ").title()}</option>'
                      for group, _, _ in GROUPS)
    cards = "\n".join(frame_card(row) for row in records)
    page = f"""<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Woodlands photorealism review</title>
<style>
*{{box-sizing:border-box}}body{{background:#141915;color:#e5e8dc;font:15px system-ui;margin:0}}
header{{position:sticky;top:0;background:#202920;padding:20px 4vw;z-index:1;border-bottom:1px solid #4f5c4e}}
h1{{font-size:25px;margin:0 0 10px}}h2{{font-size:17px;margin:0 0 5px}}p{{color:#aebbad}}
label{{margin-right:12px}}input,select{{background:#141915;color:#e5e8dc;border:1px solid #657565;border-radius:4px;padding:8px}}
a{{color:#bfceb1;text-decoration:none}}a:hover{{text-decoration:underline}}main{{padding:20px 4vw}}
article{{border-bottom:1px solid #364337;padding:14px 0 24px;margin-bottom:12px}}
.pair{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(480px,100%),1fr));gap:10px}}
.pair a{{display:block;background:#0d100d}}img{{width:100%;display:block;aspect-ratio:16/9;object-fit:contain}}span{{display:block;padding:8px}}
[hidden]{{display:none!important}}
</style>
<header><h1>Woodlands photorealism review</h1>
<p><a href="README.md">Review record and limitations</a> · <a href="register.csv">Camera and placement register</a> · Open any frame at native resolution.</p>
<label>Review group <select id="group"><option value="">All</option>{filters}</select></label>
<label>Station <input id="search" type="search" placeholder="Name or address"></label></header>
<main>{cards}</main>
<script>
const group=document.getElementById('group'), search=document.getElementById('search');
const update=()=>{{for(const item of document.querySelectorAll('article')){{
item.hidden=(group.value!==''&&item.dataset.group!==group.value)||!item.dataset.station.toLowerCase().includes(search.value.toLowerCase());
}}}};group.addEventListener('change',update);search.addEventListener('input',update);
group.value='daylight';update();
</script></html>"""
    (DOCS / "index.html").write_text(page, encoding="utf-8")


if __name__ == "__main__":
    main()
