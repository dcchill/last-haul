"""Publish the West End repair comparisons and doorway screening sheets."""
import csv
import json
import shutil
from pathlib import Path

from PIL import Image, ImageDraw
import master_review as gallery

STORE = gallery.ROOT / ".godot/repair"
OUT = gallery.DOCS.parent / "Repair"
PACKETS = (
    ("daylight", "after", "before"),
    ("weather", "weather-after", "weather-before"),
    ("transfers", "transfer-after", "transfer-before"),
    ("details", "more-after", "more-before"),
    ("connections", "others-after", "others-before"),
    ("service", "service-after", "service-before"),
    ("peds", "peds-after", "peds-before"),
)


def survey(packet):
    source = STORE / packet
    dest = OUT / "screening"
    dest.mkdir(exist_ok=True, parents=True)
    files = sorted(source.glob("*.jpg"))
    manifest = source / "manifest.json"
    if manifest.exists():
        frames = json.loads(manifest.read_text())["frames"]
        assert set(frames) == {p.stem for p in files}
        shutil.copy2(manifest, dest / (packet + ".json"))
    assert files, packet
    rows = []
    for number, start in enumerate(range(0, len(files), 25), 1):
        page = dest / f"{packet}-{number:02}.jpg"
        subset = files[start:start+25]
        sheet = Image.new("RGB", (1600, 202*((len(subset)+4)//5)), "#18201c")
        draw = ImageDraw.Draw(sheet)
        for i, path in enumerate(subset):
            x, y = i % 5 * 320, i // 5 * 202
            with Image.open(path) as frame:
                frame.thumbnail((320, 180), Image.Resampling.LANCZOS)
                sheet.paste(frame, (x,y))
            draw.text((x+4, y+182), path.stem.removesuffix("_clear"), fill="#e1e6db")
            rows.append([packet, path.stem, page.name, i//5+1, i%5+1])
        sheet.save(page, quality=93)
    return rows


def overview():
    """Four matched contact pairs. Keep labels outside the native frames."""
    views = [("daylight", "market_front", "Deane storefront"),
             ("daylight", "market_in", "Entry to sales floor"),
             ("details", "county_porch", "County Road"),
             ("transfers", "works_street", "Works Street")]
    sheet = Image.new("RGB", (1624, 490*len(views)+12), "#142019")
    draw = ImageDraw.Draw(sheet)
    for i, (group, station, label) in enumerate(views):
        y = i*490
        for side, x in (("before", 8), ("after", 816)):
            draw.text((x+4, y+11), f"{side.upper()}    /    {label}", fill="#e7ecdb", font_size=18)
            with Image.open(OUT / group / side / (station + "_clear.jpg")) as frame:
                sheet.paste(frame.resize((800, 450), Image.Resampling.LANCZOS), (x, y+40))
    sheet.save(OUT / "overview.jpg", quality=95)


def main():
    OUT.mkdir(exist_ok=True, parents=True)
    gallery.DOCS = OUT
    gallery.STORE = STORE
    gallery.GROUPS = [(name, after, [STORE / before]) for name, after, before in PACKETS]
    for name, after, before in PACKETS:
        a = gallery.read_manifest(STORE / after)
        b = gallery.read_manifest(STORE / before)
        for field in ("engine", "gpu", "conditions", "args", "sample_seed"):
            assert a[field] == b[field], (name, field)
        assert set(a["frames"]) == set(b["frames"]), name
        for path, manifest in ((after, a), (before, b)):
            assert {p.stem for p in (STORE / path).glob("*.jpg")} == set(manifest["frames"]), path
        for key in a["frames"]:
            assert gallery.pair_matches(a, b, key), (name, key)
            for field in ("samples", "shadow_range", "exposure", "sky_time", "wind", "fog", "sun", "room"):
                assert a["frames"][key][field] == b["frames"][key][field], (name, key, field)
    gallery.main()
    overview()
    for name, _, before in PACKETS:
        shutil.copy2(STORE / before / "manifest.json", OUT / name / "baseline-run.json")
    page = OUT / "index.html"
    html = page.read_text().replace("Woodlands photorealism review", "Woodlands · Deane Market and the valley")
    html = html.replace("Camera and placement register</a>",
                        'Camera register</a> · <a href="screening/index.csv">Room and walking sheets</a>')
    # Allow direct links to a particular station, even outside daylight.
    page.write_text(html.replace("group.value='daylight';update();", """
const focus = location.hash.slice(1);
const found = [...document.querySelectorAll('article')].find(a => a.dataset.station === focus);
group.value = found ? found.dataset.group : 'daylight';
if(found) search.value = focus;
update();
"""))
    register = OUT / "register.csv"
    register.write_text(register.read_text())
    # Keep a small set of actual intermediate renders with their camera data.
    iterations = OUT / "iteration"
    iterations.mkdir(exist_ok=True)
    trial_manifest = iterations / "manifest.json"
    trials = json.loads(trial_manifest.read_text()) if trial_manifest.exists() else {}
    for packet, station in (("pilot2", "market_in"), ("street2", "market_front"),
                            ("demo2", "works_street"), ("yards", "county_blue")):
        key = station + "_clear"
        src = STORE / packet
        if not (src / "manifest.json").exists():
            assert packet in trials and (iterations / (packet + ".jpg")).is_file(), packet
            continue
        record = gallery.read_manifest(src)
        record["frames"] = {key: record["frames"][key]}
        trials[packet] = record
        shutil.copy2(src / (key + ".jpg"), iterations / (packet + ".jpg"))
    trial_manifest.write_text(json.dumps(trials, indent=2) + "\n")
    observations = []
    for name in ("studies", "rooms", "frontage", "walk-forward", "walk-reverse"):
        rows = survey(name)
        if name.startswith("walk-"):
            assert [row[1] for row in rows] == [f"step_{i*24:04}" for i in range(1, len(rows)+1)]
        else:
            assert len(rows) == {"studies": 157, "rooms": 209, "frontage": 51}[name]
        observations.extend(rows)
    with (OUT / "screening/index.csv").open("w", newline="") as f:
        writer = csv.writer(f, lineterminator="\n")
        writer.writerow(["run", "frame", "file", "row", "column"])
        writer.writerows(observations)


if __name__ == "__main__":
    main()
