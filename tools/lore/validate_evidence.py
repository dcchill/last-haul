"""Check the playable record catalogue against Quarantine War canon edition 1.1.

Run python tools/lore/validate_evidence.py [path/to/evidence.json] [--self-test].
No engine or dependencies needed. Narrative contradictions still need editorial review.
"""

import argparse
import json
import re
from collections import Counter
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CATALOGUE = ROOT / "data/lore/evidence.json"
LAST = ("Regional authorities are to preserve civilian life and maintain continuity "
        "where possible. Further instructions will follow.")

# Inclusive ranges. A month-only stamp may overlap either end of a phase.
WINDOWS = {
    "Pre-war": ("2028-01", "2033-08-16"),
    "Eden Incident": ("2033-08-17", "2033-08-17"),
    "Breakwater": ("2033-08-17", "2033-10"),
    "Quarantine Declaration": ("2033-09", "2033-09"),
    "Safeguard": ("2033-10", "2034-02"),
    "Congressional Disclosure": ("2033-11", "2034-01"),
    "Winter Emergency": ("2033-11", "2034-01"),
    "Continental Emergency": ("2034-02", "2034-04"),
    "Eidolon Seizure": ("2034-02", "2034-04"),
    "Bastion": ("2034-02", "2034-10"),
    "Lifeline": ("2034-04", "2035-02-17"),
    "International Withdrawal": ("2034-05", "2034-06"),
    "Regionalization": ("2034-07", "2034-09"),
    "Fracture": ("2034-10", "2034-11"),
    "Severance": ("2034-12", "2036-09"),
    "Blackout": ("2035-02-17", "2035-02-17"),
    "Years of Silence": ("2035-02-17", "2036-09"),
}
FIELDS = ("id zone site poi kind title source owner date event visibility thread status "
          "mode label body").split()
CHOICES = {
    "owner": {"JCC", "Eidolon", "Lifeline", "Redline", "Local", "Federal", "International"},
    "visibility": {"public", "internal", "restricted"},
    "thread": {"Origin", "Recovery", "Continuity", "Local"},
    "kind": {"document", "radio"},
    "event": WINDOWS.keys(),
}
EMBARGO = re.compile(
    r"\b(?:EIDOS|AEGIS|SENTINEL|SPECTRE)\b|"
    r"\b(?:deliberate(?:ly)?|intentional(?:ly)?)\s+(?:release|sabotag|compromis)|"
    r"\bforce[ds]?\s+(?:human\s+)?evolution\b|\bRedline['’]s\s+(?:client|sponsor)\b",
    re.I,
)
# Apply the surname rule to signed wartime records as well as current orders.
GIVEN_NAME = re.compile(r"\b(?:General|Gen\.)[ \t]+[A-Z][\w'-]*\.?[ \t]+(?:Rowan|Reyes|Harlow)\b")
EXPANSION = re.compile(
    r"\b(?:HELIX|FIELD(?: OS)?|EDEN|Redline)\b\s*(?:stands for|short for|means|\(|[:=—–-]\s*[A-Z]\w+ [A-Z])"
    r"|\((?:HELIX|FIELD|EDEN|Redline)\)|\b(?:H\.E\.L\.I\.X|E\.D\.E\.N|E\.I\.D\.O\.S|F\.I\.E\.L\.D)\b",
    re.I,
)


def chronology(row, text):
    stamp = row["date"]
    try:
        if not re.fullmatch(r"\d{4}-\d\d(?:-\d\d)?", stamp):
            raise ValueError
        date.fromisoformat(stamp if len(stamp) == 10 else stamp + "-01")
    except ValueError:
        yield "expected a real YYYY-MM or YYYY-MM-DD date"
        return
    if row["event"] in WINDOWS:
        start, end = WINDOWS[row["event"]]
        # Compare at the coarser precision of each pair of ISO stamps.
        if stamp < start[:len(stamp)] or stamp[:len(end)] > end:
            yield f"{row['event']} outside {start} through {end}"
    if row["mode"] == "current" and stamp[:7] != "2036-09":
        yield "only contemporary broadcasts may be marked current"
    if stamp < "2033-09" and re.search(r"\b(?:JCC|Joint Containment Command)\b", text, re.I):
        yield "JCC predates the Quarantine Declaration"
    if stamp < "2034-12" and re.search(r"\b(?:Redline|Severance)\b", text, re.I):
        yield "Redline field record predates Severance"
    if row["owner"] == "Lifeline" and row["event"] != "Lifeline":
        yield "Lifeline dispatch must be dated to Lifeline"
    if row["owner"] == "Redline" and row["event"] != "Severance":
        yield "Redline deployment must be dated to Severance"
    if row["event"] == "Severance" and row["visibility"] == "public":
        yield "public disclosure of Severance"


def validate(rows):
    if not isinstance(rows, list):
        return ["expected an array of evidence records"]
    errors = []
    ids, bodies, links = set(), set(), []
    sites, counts = {}, Counter()
    public_radio, rebroadcasts = {}, []
    last_count = 0
    for number, row in enumerate(rows, 1):
        if not isinstance(row, dict):
            errors.append(f"row {number} is not a record")
            continue
        missing = [k for k in FIELDS if not isinstance(row.get(k), str) or not row[k].strip()]
        if missing:
            errors.append(f"row {number} needs text in {', '.join(missing)}")
            continue
        key = row["id"]
        if not re.fullmatch(r"qw_[a-z0-9_]+", key) or key in ids:
            errors.append(f"{key}: invalid or duplicate evidence ID")
        ids.add(key)
        for field, allowed in CHOICES.items():
            if row[field] not in allowed:
                errors.append(f"{key}: unknown {field} {row[field]!r}")
        if type(row.get("tier")) is not int or row["tier"] not in (0, 1):
            errors.append(f"{key}: ungated catalogue accepts only tiers 0 and 1")
        elif row["visibility"] == "public" and row["tier"] != 0:
            errors.append(f"{key}: public record must be tier 0")
        elif row["visibility"] == "restricted" and row["tier"] != 1:
            errors.append(f"{key}: restricted record must be tier 1")
        modes = {"copy"} if row["kind"] == "document" else {"archive", "current"}
        if row["mode"] not in modes:
            errors.append(f"{key}: invalid mode for {row['kind']}")
        site = row["site"]
        location = (row["zone"], row["poi"])
        if sites.setdefault(site, location) != location:
            errors.append(f"{key}: inconsistent zone or POI for {site}")
        counts[site, row["kind"]] += 1
        if row["kind"] == "radio" and row["visibility"] == "public" and row.get("tier") == 0:
            public_radio[key] = row["zone"]
        if "broadcast" in row:
            # A receiver may repeat another local station's public programme.
            # The transcript and its discovery credit stay at the original site.
            rebroadcasts.append(row)
        related = row.get("related")
        if not isinstance(related, list) or any(not isinstance(item, str) for item in related):
            errors.append(f"{key}: related must be a list of IDs")
        elif key in related or len(related) != len(set(related)):
            errors.append(f"{key}: self-link or repeated link")
        else:
            links.extend((key, target) for target in related)
        if len(row["label"]) > 24:
            errors.append(f"{key}: physical heading exceeds 24 characters")
        body = " ".join(row["body"].casefold().split())
        if body in bodies:
            errors.append(f"{key}: repeated body or transcript")
        bodies.add(body)
        text = "\n".join(row[field] for field in FIELDS)
        errors.extend(f"{key}: {reason}" for reason in chronology(row, text))
        if EMBARGO.search(text):
            errors.append(f"{key}: protected revelation or unapproved name in ungated text")
        if GIVEN_NAME.search(text):
            errors.append(f"{key}: use regional commanders' surnames only")
        if EXPANSION.search(text):
            errors.append(f"{key}: possible invented acronym expansion")
        if key == "qw_last":
            last_count += 1
            if (row["kind"], row["mode"], row["date"], row["event"], row["body"]) != (
                    "radio", "archive", "2035-02-17", "Blackout", LAST):
                errors.append(f"{key}: preserve the exact dated Last Transmission")
    if last_count != 1:
        errors.append("expected one canonical Last Transmission")
    for row in rebroadcasts:
        target = row["broadcast"]
        if (row["kind"] != "document" or not isinstance(target, str)
                or public_radio.get(target) != row["zone"]):
            errors.append(f"{row['id']}: broadcast needs a public radio transcript in the same zone")
        else:
            counts[row["site"], "relay"] += 1
    for site in sites:
        # tools/lore/props/build.py packs exactly two sheets per site atlas.
        if counts[site, "document"] != 2:
            errors.append(f"{site}: expected two printed faces")
        if not counts[site, "radio"] and not counts[site, "relay"]:
            errors.append(f"{site}: receiver has no transcript")
    for key, target in links:
        if target not in ids:
            errors.append(f"{key}: unknown related ID {target}")
    return errors


def self_test(rows):
    """Exercise negative cases in memory, never rewriting the authored catalogue."""
    cases = (
        ({"date": "2033-09"}, "Safeguard outside"),
        ({"date": "2033-11-31"}, "real YYYY-MM"),
        ({"owner": "Redline"}, "predates Severance"),
        ({"date": "2033-08", "event": "Breakwater"}, "JCC predates"),
        ({"body": "HELIX stands for something."}, "acronym expansion"),
        ({"title": "EIDOS"}, "protected revelation"),
        ({"label": "SPECTRE"}, "unapproved name"),
        ({"source": "Maj. Gen. X. Reyes"}, "surnames only"),
        ({"tier": 3}, "ungated catalogue"),
        ({"related": ["qw_missing"]}, "unknown related ID"),
        ({"broadcast": "qw_missing"}, "public radio transcript"),
        ({"broadcast": "qw_freight_call"}, "public radio transcript"),
        ({"broadcast": "qw_intake"}, "public radio transcript"),
        ({"id": "qw_last"}, "duplicate evidence ID"),
    )
    intake = next((row for row in rows if row["id"] == "qw_intake"), None)
    if not intake:
        raise SystemExit("The --self-test fixture requires the original qw_intake row")
    for changes, expected in cases:
        test = [row if row is not intake else {**row, **changes} for row in rows]
        if not any(expected in error for error in validate(test)):
            raise SystemExit(f"Failed to reject {changes!r} for {expected!r}")
    print(f"Rejected {len(cases)} invalid catalogues.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("file", nargs="?", type=Path, default=CATALOGUE)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    try:
        rows = json.loads(args.file.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise SystemExit(str(error)) from error
    errors = validate(rows)
    if errors:
        raise SystemExit("\n".join(errors))
    counts = Counter((row["zone"], row["kind"]) for row in rows)
    for zone in sorted({row["zone"] for row in rows}):
        sites = {row["site"] for row in rows if row["zone"] == zone}
        print(f"{zone}: {len(sites)} sites, {counts[zone, 'document']} documents, "
              f"{counts[zone, 'radio']} radio scripts")
    if args.self_test:
        self_test(rows)


if __name__ == "__main__":
    main()
