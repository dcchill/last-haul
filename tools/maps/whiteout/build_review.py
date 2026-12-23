"""Assemble the Whiteout review from matching in-engine frames."""
import csv
import json
import math
from pathlib import Path
from statistics import mean
import sys

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
RAW = ROOT / ".godot/borealis-build"
OUT = ROOT / "Documentation/Environment/Photoreal/Whiteout/Pass/Buildings"
PLANS = json.loads((ROOT / "data/terrain/whiteout_plans.json").read_text())
YARDS = ("B02", "D02", "H03", "H04")


def write_rows(name, rows):
    OUT.mkdir(parents=True, exist_ok=True)
    with (OUT / name).open("w", newline="") as stream:
        csv.writer(stream, lineterminator="\n").writerows(rows)


def frames(folder):
    return sorted(p.stem for p in (RAW / folder).glob("*.jpg"))


def sheet(file, keys, folders, headers, width, columns=1, quality=80):
    height = round(width * 9 / 16)
    stride = height + 20
    rows = math.ceil(len(keys) / columns)
    panel = (width + 2) * len(headers) + 4
    result = Image.new("RGB", (columns * panel, rows * stride + 24), "#17202b")
    draw = ImageDraw.Draw(result)
    font = ImageFont.load_default()
    for i in range(columns):
        for j, header in enumerate(headers):
            draw.text((i * panel + j * (width + 2) + 5, 6), header, "#94c7df", font=font)
    for i, key in enumerate(keys):
        x = (i % columns) * panel
        y = 24 + (i // columns) * stride
        for j, folder in enumerate(folders):
            src = folder(key) if callable(folder) else folder
            with Image.open(RAW / src / (key + ".jpg")) as image:
                assert image.size == (1280, 720)
                thumb = image.resize((width, height), Image.Resampling.LANCZOS)
            result.paste(thumb, (x + j * (width + 2), y))
        draw.text((x + 5, y + height + 3), key, fill="#e6edf3", font=font)
    dest = OUT / file
    dest.parent.mkdir(parents=True, exist_ok=True)
    result.save(dest, quality=quality, optimize=True, subsampling=2)


def tour():
    schedule = json.loads((RAW / "tour/schedule.json").read_text())
    views = json.loads((RAW / "tour/views.json").read_text())
    assert schedule == json.loads((RAW / "base-tour/schedule.json").read_text())
    assert views == json.loads((RAW / "base-tour/views.json").read_text())
    assert len(schedule) == len(views) == 857
    assert set(schedule) == set(frames("tour")) == set(frames("base-tour"))
    patches = set(frames("revisit"))
    assert len(patches) == 6
    rows = [["frame", "title", "x", "y", "z", "tx", "ty", "tz", "sheet"]]
    for start in range(0, len(views), 60):
        keys = list(views)[start:start + 60]
        path = f"rooms/{1 + start // 60:02}.jpg"
        sheet(path, keys, ["base-tour", lambda k: "revisit" if k in patches else "tour"],
              ["Before", "Installed"], 168, 4, 76)
        for key in keys:
            rows.append([key, schedule[key], *[round(v, 4) for v in views[key]], path])
    write_rows("rooms.csv", rows)


def work(code):
    local = {
        "A01": "Ash cheeks and lamp guards, glulam saddles, gallery fins and snow rolls",
        "A02": "Lodge entrance returns, deep lintels and pressed snow rails",
        "B03": "Calibrated wall instruments and trace pipes",
        "C02": "Sample transfer bay, pressure register, clean returns and bridge-side riser",
        "D01": "Paired thermal returns, flanged shoes and cable-clear canopy stays",
        "E04": "Identity tags and heated sample inlet",
        "E05": "Radio keys, dispatch forms and weather-head feeds",
        "F01": "Runner pleats, hanging lamps, cuff rails and balcony knee braces",
        "F02": "Guest valances and balcony returns with snow guards",
        "F03": "Dining oak, folded deep sill pans and a traced service end",
        "F04": "Bed lines, enamel cove rails and insulated supply end",
        "F07": "Wet wool rack, clothes hooks and deep timber sashes",
        "B2-02": "Ward gas headwalls and parked service drops",
        "B2-04": "Freezer evaporators with grilles and condensate returns",
        "B2-08": "Disconnected abandoned lab lines with slack conductors",
        "B2-09": "Locked custody card bank at the vault",
        "B1-02": "Linen shelf, lights and handover at the twin berths",
    }
    if code in local:
        note = local[code]
    elif code.startswith("B2-"):
        note = "Clean lining, replaceable cart rail, wrapped returns and sealed slab joints"
    elif code.startswith("B3-"):
        note = "Cold aisle steel, impact rails, portal surrounds and trowelled slab"
    elif "level" in PLANS[code][0]:
        note = "Streamed plant lining, slab joints and protected door returns"
    elif code in ("C04", "F06"):
        note = "Wet-room enamel, deck tile, reveal channels and heated entrance details"
    elif code in ("C03", "E02", "G01", "G02", "G03", "H02"):
        note = "Caged sash lights, traced isolators and hazard bands on freight piers"
    elif code in ("H05", "G05", "E03"):
        note = "Sleeved weather head and grille, side number and isolator"
    else:
        note = "Fabricated sills, heated portal returns, wall courses and sectional door surrounds"
    return f"{note}. {sum(len(d['rooms']) for d in PLANS[code])} room views."


def installed(key):
    return "signs" if key.partition("_")[0] in {"E03", "E05", "G05", "H05"} else "final"


def sites():
    rows = [["block", "work", "sheet"]]
    old = set(frames("before"))
    assert len(old) == 369
    assert old | set(frames("before-detail")) == set(frames("final"))
    for code in [*PLANS, *YARDS, "B1", "B2", "B3"]:
        keys = sorted(k for k in old if k.startswith(code + "_"))
        old.difference_update(keys)
        path = f"sites/{code}.jpg"
        sheet(path, keys, ["before", installed], ["Before", "Installed"],
              448 if len(keys) <= 2 else 304, 1 if len(keys) < 5 else 2, 76)
        if code in PLANS:
            rows.append([code, work(code), path])
    assert not old
    write_rows("coverage.csv", rows)
    keys = frames("before-detail")
    sheet("desks.jpg", keys, ["before-detail", "final"], ["Before", "Installed"], 322, 2)
    for title, keys in {
        "wind": "A01_street A01_door D01_street F01_street",
        "rooms": "F01_room C02_room B2-04_room B2-09_room",
        "yards": "H03_transformer D02_fan B02_yoke H04_gallery",
    }.items():
        sheet(title + ".jpg", keys.split(), ["before", "final"], ["Before", "Installed"], 672, quality=88)


def pilots():
    keys = frames("base-pilot")
    assert all(keys == frames(f) for f in ["trial", "trial2", "trial3", "weather/day", "weather/night", "weather/storm", "low"])
    for i in range(0, len(keys), 14):
        sheet(f"pilots/{1+i//14}.jpg", keys[i:i+14],
              ["base-pilot", "trial", "trial2", "trial3", "weather/day"],
              ["Before", "Wall and floor", "Equipment", "Winter returns", "Installed"], 294)
        sheet(f"light/{1+i//14}.jpg", keys[i:i+14],
              ["weather/day", "weather/dusk", "weather/night", "weather/heavy", "weather/storm", "low"],
              ["Day", "Dusk", "Night", "Heavy snow", "Storm", "Low without post"], 256, quality=82)
    sheet("corrections.jpg", "E04_room E05_room F07_room B1-02_room B2-08_room B2-09_room H04_gallery".split(),
          ["after", "final"], ["First installation", "Retest"], 438)


def returns():
    keys = frames("returns")
    assert len(keys) == 128 and keys == frames("retest")
    for i in range(0, len(keys), 32):
        sheet(f"returns/{1+i//32}.jpg", keys[i:i+32], ["returns", lambda k: "signs" if installed(k) == "signs" else "retest"],
              ["First installation", "Retest"], 248, 2, 76)
    sheet("signs.jpg", ["E03_side", "E05_side", "G05_side", "H05_side"],
          ["retest", "signs"], ["Screen and pipe conflicts", "Retest"], 336)


def checks():
    lines = (RAW / "nav.log").read_text().splitlines()
    names = ("SYNCED ", "EMPTY ", "SHAFTS ", "ROOM WALK ", "SEARCH total ", "WALK ", "SURVEY ", "DESKS ", "LAYOUT ")
    write_rows("checks.csv", [["live roll 13"]] + [[l] for l in lines if l.startswith(names)])
    bench = []
    for condition in ["before", "after"]:
        data = []
        for line in (RAW / (condition+"-sample.log")).read_text().splitlines():
            if line.startswith("BENCH "):
                fields = line.split()
                entry = [float(v) for v in fields[3::2]]
                data.append(entry)
                if not bench:
                    bench.append(["build", "station", *fields[2::2]])
                bench.append([condition, fields[1], *entry])
        assert len(data) == 10
        summary = [condition, "mean across stations", *[round(mean(a), 3) for a in zip(*data)]]
        bench.append(summary)
        print(summary)
    write_rows("stations.csv", bench)


if __name__ == "__main__":
    group = {"checks": checks, "returns": returns, "sites": sites, "tour": tour, "pilots": pilots}
    for stage in sys.argv[1:] or group:
        group[stage]()
