"""Plan the Richmond workload against the pinned survey. No building or parcel issuance."""

import argparse
from collections import Counter, defaultdict
import csv
from hashlib import sha256
from io import StringIO
from itertools import pairwise
import json
from math import atan2, dist, hypot, pi, sqrt
from pathlib import Path

if __package__:
    from .review import CITY, PILOT
else:
    from review import CITY, PILOT

ROOT = Path(__file__).resolve().parents[3]
DATA = ROOT / "data/puas/richmond"
DOCS = ROOT / "Documentation/Architecture/Richmond"
PHOTOS = DOCS / "photos.csv"
OUTPUT = DOCS / "proposal.csv"  # Keep the planning sheet out of Godot's translation importer.
STUDY = "way/426916243"


def require(test, reason):
    if not test:
        raise ValueError(reason)


def read_inputs():
    def read(name):
        return json.loads((DATA / name).read_text(encoding="utf-8"))

    return read("program.json"), read("boundary.json"), read("sites.json"), PHOTOS.read_text(encoding="utf-8")


def digest(record):
    data = json.dumps(record, separators=(",", ":"), sort_keys=True, allow_nan=False)
    return sha256(data.encode()).hexdigest()


def check_sources(program, boundary, survey, photos):
    # Bind to the complete output of sites.screen_sites, including holes, exclusions,
    # frontage rays and clipped road context. Never reclip or synthesize geometry here.
    require(program["schema"] == "puas-richmond-program/1", "unsupported brief")
    require(boundary["schema"] == "puas-richmond-boundary/1" and boundary["fixture"] is False
            and program["boundary_id"] == boundary["id"] == survey["boundary_id"]
            and digest({k: v for k, v in boundary.items() if k != "id"}) == boundary["id"],
            "boundary changed or fixture supplied")
    require(survey["schema"] == "puas-richmond-planning/1" and digest(survey) == program["sites_sha256"],
            "survey changed, re-screen and review the shortlist")
    require(sha256(photos.encode()).hexdigest() == program["photos_sha256"], "photo manifest changed")
    sources = {Path(row["file"]).stem for row in csv.DictReader(StringIO(photos))}
    require(len(sources) == 43 and 15 <= len(program["families"]) <= 20, "incomplete index or catalog")
    for name, rules in program["families"].items():
        refs = set(rules["photos"])
        require(2 <= len(refs) == len(rules["photos"]) <= 4 and refs <= sources, f"{name} photo study")
        require(rules["need"] in ("", "key_review", "credential_review"), f"{name} unsupported need")


def measure(site):
    """Front-normal bounding spans of the mapped outline, never a fitted rectangle."""
    front = site["front"]
    x, _, z = front["wall_xyz"]
    u, _, v = front["curb_xyz"]
    length = hypot(u-x, v-z)
    dx, dz = (u-x)/length, (v-z)/length
    points = site["footprint_xz"]

    def span(a, b):
        offsets = [a*px + b*pz for px, pz in points]
        return round(max(offsets) - min(offsets), 2)

    side = ("N", "NE", "E", "SE", "S", "SW", "W", "NW")[round(atan2(-dx, dz)*4/pi) % 8]
    return dict(street=front["street"], side=side, wall_x=x, wall_z=z, mapped_use=site["use"],
                width_m=span(dz, -dx), depth_m=span(dx, dz), area_m2=site["area_m2"],
                gap_m=front["gap_m"], rise_m=front["rise_m"], relief_m=site["relief_m"],
                rear_ray=site["rear"]["road"] if site["rear"] else "")


def shortlist(survey, ranking):
    require(all(ranking[k] > 0 for k in ("span_m", "narrow_m", "step_m")), "invalid ranking")
    sites = {r["osm_id"]: measure(r) for r in survey["sites"] if not r["exclude"] and not r["conflicts"]
             and r.get("front", {}).get("street") and r["osm_id"] not in survey["crossing_ids_excluded"]}

    def difficulty(key):
        r = sites[key]
        return max(ranking["narrow_m"]/r["width_m"], sqrt(r["area_m2"])/ranking["span_m"],
                   abs(r["rise_m"])/ranking["step_m"]), key

    order = sorted(sites, key=difficulty)
    total = sum(CITY.values())
    require(len(order) >= total, f"only {len(order)} candidates, review in-bound options")
    return {key: sites[key] for key in order[:total]}, order[total:]


def corner_street(site, roads):
    """Flag nearest transverse street for an exposure study. No new access ray."""
    x, _, z = site["front"]["wall_xyz"]
    u, _, v = site["front"]["curb_xyz"]
    matches = []
    for r in roads:
        if (not r["name"] or r["name"] == site["front"]["street"] or r["layer"]
                or r["kind"] not in {"residential", "secondary", "primary", "tertiary", "unclassified"}):
            continue
        for path in r["xz"]:
            for (ax, az), (bx, bz) in pairwise(path):
                dx, dz = bx-ax, bz-az
                length = hypot(dx, dz)
                if not length or abs((x-u)*dx + (z-v)*dz) < .8*length*hypot(x-u, z-v):
                    continue
                for px, pz in site["footprint_xz"]:
                    t = min(1, max(0, ((px-ax)*dx + (pz-az)*dz) / length**2))
                    gap = hypot(px-ax-t*dx, pz-az-t*dz) - r["width_m"]/2
                    if gap <= 15:
                        matches.append((gap, r["name"]))
    require(matches, f"{site['osm_id']} lacks nearby transverse street")
    return min(matches)[1]


def shared_edges(survey):
    """Exact common survey segments. Flag a review even if the neighbor is unselected."""
    edges = defaultdict(list)
    for site in survey["sites"]:
        for a, b in pairwise(site["footprint_xz"]):
            if dist(a, b) >= 2:
                edges[tuple(sorted((tuple(a), tuple(b))))].append(site["osm_id"])
    shared = defaultdict(set)
    for owners in edges.values():
        for owner in owners:
            shared[owner].update(set(owners) - {owner})
    return shared


def check_fit(key, metrics, family, levels, rules, access):
    require(type(levels) is int and (access != "partial" or levels > 1), f"{key} floor scope")
    for name in ("width_m", "depth_m", "area_m2", "levels"):
        low, high = rules[name]
        value = levels if name == "levels" else metrics[name]
        require(0 < low <= value <= high, f"{key} {family} incompatible {name}")
    use = metrics["mapped_use"]
    require(use == "unclassified" or use in rules["mapped_uses"], f"{key} mapped use {use}")
    require(access != "conditional" or rules["need"], f"{key} no condition study")
    require((key == STUDY) == (family == "iron_druggist/1") and
            (key != STUDY or (access == "partial" and levels == 3 and metrics["rear_ray"])),
            "retain the partial 19th Street study")


def address(row):
    return row["wall_x"], row["wall_z"]


def check_window(name, rows):
    require(Counter(r["proposed_access"] for r in rows) == PILOT, f"{name} study mix")
    # A local review walk, measured as hops between wall stations. No route claims.
    reached = {rows[0]["site"]}
    for _ in rows:
        reached.update(b["site"] for a in rows if a["site"] in reached
                       for b in rows if dist(address(a), address(b)) <= 60)
    require(len(reached) == len(rows), f"{name} disconnected window")


def allocate(program, boundary, survey, photos):
    check_sources(program, boundary, survey, photos)
    available, reserve = shortlist(survey, program["ranking"])
    neighbors = shared_edges(survey)
    sites = {s["osm_id"]: s for s in survey["sites"]}
    windows = program["study_windows"]
    require(len(windows) == len(set(windows)) == 2 and set(windows) <= program["groups"].keys(),
            "two independent study windows required")
    rows = []
    for group, brief in program["groups"].items():
        require(brief.keys() == CITY.keys() | {"district"}, f"{group} unexpected columns")
        start = len(rows)
        for access in CITY:
            for key, family, levels in brief[access]:
                require(key in available, f"{key} duplicate, reserve or absent from shortlist")
                require(family in program["families"], f"{key} unknown family {family}")
                rules = program["families"][family]
                metrics = available.pop(key)
                check_fit(key, metrics, family, levels, rules, access)
                side_street = corner_street(sites[key], survey["context_roads"]) if family == "corner_store" else ""
                rows.append(dict(site=key, district=brief["district"], group=group, family=family,
                                 proposed_storeys=levels, proposed_access=access,
                                 need=rules["need"] if access == "conditional" else "", **metrics,
                                 corner_review=side_street, shared_edge=" ".join(sorted(neighbors[key]))))
        if group in windows:
            check_window(group, rows[start:])
    require(not available and Counter(r["proposed_access"] for r in rows) == CITY, "city access mix")
    require({r["family"] for r in rows} == program["families"].keys(), "unused family")
    # Surface neighboring study briefs to vary. This is not the compiled-plan audit.
    for a in rows:
        a["repeat_review"] = " ".join(sorted(b["site"] for b in rows if a != b and
            a["family"] == b["family"] and dist(address(a), address(b)) <= 25))
    rows.sort(key=lambda r: (r["site"] != STUDY, r["district"], r["group"], r["street"],
                             r["side"], r["wall_x"], r["wall_z"], r["site"]))
    return rows, reserve


def sheet(rows):
    buf = StringIO()
    writer = csv.DictWriter(buf, fieldnames=rows[0].keys(), lineterminator="\n")
    writer.writeheader()
    writer.writerows(rows)
    return buf.getvalue()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    options = parser.add_mutually_exclusive_group()
    options.add_argument("--check", action="store_true", help="compare the planning sheet (default)")
    options.add_argument("--write", action="store_true", help="rebuild the planning sheet")
    args = parser.parse_args()
    try:
        rows, reserve = allocate(*read_inputs())
        body = sheet(rows)
        if args.write:
            OUTPUT.write_text(body, encoding="utf-8", newline="")
        else:
            require(OUTPUT.read_text(encoding="utf-8") == body, "stale proposal.csv, review before --write")
    except (OSError, ValueError, KeyError, TypeError) as error:
        parser.error(str(error))
    print(f"Richmond planning only: {len(rows)} sites, {len(reserve)} in reserve. No buildings counted.")


if __name__ == "__main__":
    main()
