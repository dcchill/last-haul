"""Verify the regional review against the game captures and the owner's optional offline pack.

Run with --write to regenerate the local viewer data, camera index and timing table.
Image integrity checks use Pillow. No downloads or production writes.
"""
import argparse
import csv
import hashlib
import io
import json
import statistics
from pathlib import Path

from PIL import Image

BASE = Path(__file__).resolve().parents[2] / "Documentation/Environment/Photoreal"
ZONES = ("badlands", "woodlands", "whiteout")
SURVEYS = (*ZONES, "perimeter", "terminal", "eidolon", "everglades")
# Group comparable views by the physical relationship to inspect.
STUDIES = {
    "badlands": {
        "cottonwood_canyon": "rim terrace plateau canyon",
        "low_desert_wash_groundcover": "bank channel channel_margin feeder",
        "desert_wash_trail_and_transitional_vegetation": "window_trail juniper",
        "cracked_asphalt": "highway curve narrows",
        "fort_howard_hospital": "command billetstep airstrip",
        "bluewater_motel": "mercy_drive 103_clapboard porch",
        "manufactured_home_interior": "lounge 108_inside laundry",
        "abandoned_service_interior": "151_inside 150_inside",
    },
    "woodlands": {
        "dan_lawson_place": "valley mill creek",
        "forest_road_bridge": "forest road verge relay slope stand understory",
        "woodland_waterfall": "water ford",
        "fort_ord_barracks": "door office reverse vault",
        "trumplilly_farmhouse_and_outbuilding": "farmhouse_clapboard farmhouse_front chapel_approach",
        "home_kitchen": "farmhouse_inside meadow_cabin_inside ridge_cabin_inside",
        "minden_motel": "general_store_approach",
        "bodie_store": "general_store_inside",
    },
    "whiteout": {
        "mount_washington_summit": "valley ridge ice icebank north south east",
        "alpine_cable_car_terminal": "bridge highstation cable",
        "mount_washington_rime_building": "staff freight approach near",
        "mount_washington_observatory_rime": "array",
        "hoover_dam_controls": "thermal plant nave recovery",
        "fort_howard_hospital": "ward intake",
        "california_kitchen": "mess washup",
    },
}
PROPERTIES = {
    "Badlands": ("before", "after", {
        "route66_service_station": "150_front 214_front 150_side 214_side",
        "california_kitchen": "150_pass 214_dining 150_prep",
        "california_gas_meters": "150_rear 214_rear",
    }),
    "Woodlands": ("before", "after", {
        "woodland_cabin": "ridge_cabin_front hollow_cabin_rear",
        "home_kitchen": "ridge_cabin_work hollow_cabin_work ridge_cabin_room",
        "bodie_store": "general_store_stock cove_diner_stock",
    }),
    "Whiteout": ("baseline", "revised", {
        "mount_washington_rime_building": "C04_street F06_street",
        "california_kitchen": "C04_showers C04_mix F06_sink",
        "hoover_dam_controls": "F06_control F06_laundry",
    }),
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def check_sources(folder):
    refs = {}
    with (BASE / "references.csv").open(encoding="utf8") as f:
        index = {r["file"]: r for r in csv.DictReader(f) if r["file"]}
    if folder:
        files = {p.relative_to(folder).as_posix() for p in folder.rglob("*") if p.is_file()}
        require(files == index.keys(), f"Unexpected or missing sources {files ^ index.keys()}")
    for name, r in index.items():
        if folder:
            data = (folder / name).read_bytes()
            require(hashlib.sha256(data).hexdigest() == r["sha256"], name)
        if r["kind"] in ("Photograph", "Real photograph"):
            refs[Path(name).stem] = r
    print(f"{len(index)} local files indexed, {len(refs)} photographic studies")
    return refs


def paired_image(left, right, resolution=None):
    with Image.open(BASE / left) as a, Image.open(BASE / right) as b:
        require(a.size == b.size == (resolution or a.size), f"Dimensions differ for {left} or {right}")
        a.verify()
        b.verify()


def check_ledgers():
    def rows(name):
        with (BASE / name).open(encoding="utf8", newline="") as file:
            return list(csv.DictReader(file))

    for texture in rows("textures.csv"):
        source = BASE.parents[2] / texture["existing_source"]
        require(hashlib.sha256(source.read_bytes()).hexdigest() == texture["sha256"], source)
        require((BASE.parents[2] / texture["credits"]).is_file(), texture["credits"])
    gates = rows("compliance.csv")
    required = {(zone, f"GA{n:02d}") for zone in ZONES for n in range(1, 41)}
    require(len(gates) == len(required) and
            {(r["map"].lower(), r["gate"]) for r in gates} == required, "Incomplete gate table")
    for item in gates:
        require((BASE / item["evidence"]).is_file() and item["status"] in
                ("PASS", "FAIL", "NOT VERIFIED", "NOT APPLICABLE"), item)
    deployments = {(r["map"], r["instance"]): r for r in rows("../../Architecture/coverage.csv")}
    for entry in rows("rollout.csv"):
        deployment = deployments[entry["map"], entry["instance"]]
        require(entry["work"] in deployment["regional_work"] and
                entry["proof"] in deployment["regional_review"] and
                (BASE / entry["proof"]).is_file(), entry)
    for zone in ZONES:
        original = json.loads((BASE / "before" / zone / "manifest.json").read_text())
        notes = [r for r in rows("holdouts.csv") if r["map"] == zone]
        require(len(notes) == 8 and {r["station"] for r in notes} == set(original["holdouts"]), zone)
        for stage in ("before", "after", "before_support", "support", "walk"):
            text = (BASE / stage / zone / "run.txt").read_text()
            require("SCRIPT ERROR" not in text and "SHADER ERROR" not in text, f"{stage}/{zone}")


def cohort(zone, old, new, index, gallery, profiles):
    def read(stage):
        return json.loads((BASE / stage / zone / "manifest.json").read_text())
    a, b = read(old), read(new)
    for field in ("renderer", "gpu", "engine", "tier", "resolution", "scale", "holdouts", "sample_seed", "conditions"):
        require(a[field] == b[field], f"Different {field} on {zone} in {new}")
    require(a["sample_seed"] == 714023 and len(a["holdouts"]) == 8, zone)
    require(len({tuple(v) for v in a["holdouts"].values()}) == 4, zone)
    refs = {name: ref for ref, names in STUDIES[zone].items() for name in names.split()}
    if new in ("after", "profile"):
        normal = [k for k in a["frames"] if k.endswith("_clear")]
        expected = 40 if new == "after" else 31
        require(len(normal) == 23 and len(a["frames"]) == expected, f"Incomplete survey {zone}")
        for k in a["holdouts"]:
            require(k+"_side" in a["frames"] and k+"_clear" in normal, k)
        for stage, sample in [(old, a), (new, b)]:
            timing = [sample["frames"][k] for k in normal]
            require(all(f["samples"] == 100 for f in timing), zone)
            values = [statistics.median(f[k] for f in timing) for k in
                      ("mean_ms", "p95", "p99", "gpu_ms", "cpu_ms", "calls", "primitives")]
            profiles.append([zone, stage, sample["load_ms"], *[round(v, 3) for v in values],
                             max(f["worst"] for f in timing), round(max(f["vram"] for f in timing) / 2**20)])
    for shot, before in a["frames"].items():
        final = b["frames"][shot]
        station, state = shot.rsplit("_", 1)
        for k in ("eye", "basis", "fov", "hour", "cover", "sky_time"):
            require(before[k] == final[k], f"{zone}/{shot} moved {k} {before[k]} → {final[k]}")
        left, right = [f"{stage}/{zone}/{shot}.jpg" for stage in (old, new)]
        paired_image(left, right, (1920, 1080))
        kind = new if new != "after" else ("holdout" if station in a["holdouts"] else "fixed")
        index.append([zone, station, kind, state, refs[station], left, right, before["eye"], before["basis"],
                      before["fov"], before["hour"], a["conditions"]["seed"], before["exposure"], final["exposure"]])
        if new == "after" or state == "plain" or station in ("command", "vault"):
            gallery.append([zone, kind, shot, refs[station], left, right])


def write_or_check(path, data, write):
    if write:
        (BASE / path).write_text(data, encoding="utf8")
    require((BASE / path).read_text(encoding="utf8") == data, f"Stale {path}. Review, then run with --write")


def check_deployment(zone):
    # Each run starts at the game's loading layer and then records 12 draws.
    # Match frame zero separately from later physics steps and contact times.
    starts = {}
    for phase in ("reveal", "live", "loading"):
        if phase == "loading" and zone == "badlands":
            continue
        run = BASE / phase / zone
        lines = (run / "run.txt").read_text().splitlines()
        poses = [line for line in lines if line.startswith("REVEAL ")]
        require(len(poses) == 12 and poses[-1].endswith("grounded true"), run)
        starts[phase] = poses[0]
        if phase == "live":
            packet = json.loads(next(s[7:] for s in lines if s.startswith("DEPLOY ")))
            require(packet["zone"] == zone and packet["raid_no"] == 17 and
                    packet["population"] != "none", run)
        for tick, pose in enumerate(poses):
            require(pose.startswith(f"REVEAL {zone} {tick} "), run)
        for shot in ["loading.jpg", *(f"visible_{n:02}.jpg" for n in range(12))]:
            with Image.open(run / shot) as frame:
                require(frame.size == (1920, 1080), run / shot)
                frame.verify()
    if "loading" in starts:
        require(starts["loading"] == starts["reveal"], starts)
    return 12 * len(starts)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sources", type=Path, help="Root of extracted offline archive")
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    refs = check_sources(args.sources)
    for zone in SURVEYS:
        left, right = [(BASE / "checks" / ("reports-" + phase) / (zone + ".json")).read_bytes()
                       for phase in ("before", "after")]
        require(left == right, f"Deployment changed in {zone}")
    index = [["map","station","set","state","study","before","after","eye","basis","fov","hour","raid_seed",
              "original_exposure","revised_exposure"]]
    profiles = [["map","stage","load_ms","median_mean_ms","median_p95_ms","median_p99_ms","median_gpu_ms",
                 "median_cpu_ms","median_draws","median_primitives","worst_frame_ms","max_vram_mib"]]
    gallery = []
    for name, (old, new, studies) in PROPERTIES.items():
        for ref, stations in studies.items():
            for shot in stations.split():
                left, right = [f"{name}/{stage}/{shot}.jpg" for stage in (old, new)]
                paired_image(left, right)
                gallery.append([name.lower(), "property", shot, ref, left, right])
    reveals = 0
    for zone in ZONES:
        reveals += check_deployment(zone)
        cohort(zone, "before", "after", index, gallery, profiles)
        cohort(zone, "before_support", "support", index, gallery, profiles)
        if zone == "whiteout":
            cohort(zone, "before_profile", "profile", index, gallery, profiles)
        run = BASE / "walk" / zone
        frames = json.loads((run / "manifest.json").read_text())["frames"]
        require(len(frames) == 15 and f"EXIT {zone} clear true" in (run / "run.txt").read_text(), zone)
        for k in frames:
            with Image.open(run / (k+".jpg")) as frame:
                frame.verify()
    used = {entry[3]: refs[entry[3]] for entry in gallery}
    for path, rows in (("comparison.csv", index), ("profile.csv", profiles)):
        stream = io.StringIO()
        csv.writer(stream, lineterminator="\n").writerows(rows)
        write_or_check(path, stream.getvalue(), args.write)
    payload = json.dumps({"views": gallery, "photos": used}, ensure_ascii=False, indent=1)
    write_or_check("review.js", f"const review = {payload}\n", args.write)
    check_ledgers()
    print(f"Verified {len(index)-1} paired regional frames, {len(gallery)} boards, 45 walk frames, "
          f"{reveals} loading exit frames, 7 deployment surveys")


if __name__ == "__main__":
    main()
