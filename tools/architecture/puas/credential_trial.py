"""Rehearse an alternate claim desk in a private pair of real premises.

The normal map and its credential routes are never edited. The two-property
study uses a new pass, the Canal register fixture, actual entrance hardware,
a fresh nav bake, and a plain player walk via Network in both directions.
"""
from copy import deepcopy
import json
from pathlib import Path
import sys

from . import city_credentials, city_study, route_suite
from .plan import require

SOURCE = "main_1809"
TARGET = "main_1813"
TOKEN = "trial_claims_desk"
RULE = {"source": SOURCE, "fixture": "register", "pass": "Claims pass"}


def change(path, before, after):
    source = path.read_text(encoding="utf-8")
    require(source.count(before) == 1 and not path.is_symlink(), f"unexpected study input {path.name}")
    path.write_text(source.replace(before, after), encoding="utf-8")


def negatives(a, b):
    """Exercise the same validation that accepts a registered source."""
    terminal = next(f for f in b["fixtures"] if f["id"] == RULE["fixture"])
    door = next(o for o in a["openings"] if o["state"] == "conditional")
    count = 0
    for obj, field, invalid in (
        (a["credential"], "source", "unknown"),
        (a["credential"], "fixture", "missing"),
        (a["credential"], "pass", ""),
        (a["credential"], "target", SOURCE),
        (a["credential"], "portal", "rear"),
        (a, "condition", "bad/name"),
        (b, "access", "inaccessible"),
        (terminal, "operator", [-900, 0]),
        (terminal, "terminal", [0, 0, 800]),
        (door, "reader", [120, 1, 1]),
        (door, "condition", "different"),
        (door, "state", "open"),
    ):
        was = obj.copy()
        obj[field] = invalid
        try:
            city_credentials.validate_stations([a, b])
        except ValueError:
            count += 1
        else:
            raise AssertionError(f"Accepted invalid {field} = {invalid}")
        finally:
            obj.clear()
            obj.update(was)
    twin = deepcopy(a)
    twin.update(id="review_only", title="Second reader")
    try:
        city_credentials.validate_stations([a, b, twin])
    except ValueError as err:
        require("ambiguous file credential/" in str(err), "wrong duplicate-pass rejection")
        count += 1
    else:
        raise AssertionError("duplicate pass accepted")
    return count


def observe(work):
    """Exercise camera staging in a disposable, headless scene."""
    script = "res://tools/architecture/puas/credential_observer.gd"
    scene = Path(route_suite.SCENE.removeprefix("res://"))
    path = work/"observer.tscn"
    source = (work/scene).read_text()
    require(source.count("res://scripts/world/puas/city_runtime.gd") == 1, "Unexpected scene resource")
    path.write_text(source.replace("res://scripts/world/puas/city_runtime.gd", script))
    engine, env = route_suite.engine(work/"inspection")
    full = city_study.invoke(work, "observer", engine+["--path", str(work), "--audio-driver", "Dummy",
        "--headless", "--fixed-fps", "60", "--quit-after", "1200", "res://observer.tscn", "--",
        "city-capture", "city-start="+TARGET], env)
    _, banner, log = full.partition("Godot Engine")
    proof = f"CITY inspection {TARGET} pass=true locked=false open=true restored=true"
    require(banner and proof in log and "CITY observer released=1" in log and not any(
        s.startswith(("ERROR:", "SCRIPT ERROR:", "WARNING:")) for s in log.splitlines()), "Observer failed")
    print(proof, flush=True)


def main():
    work = city_study.prepare([TARGET, SOURCE])
    folder = work/city_study.TOOLS
    change(folder/"counting_house.py", 'condition="main_1813_claims",',
           f'condition="{TOKEN}", credential={RULE!r},')
    change(folder/"counting_house_build.py", '("CLAIMS","DEANE","MARKET")', '("CLAIMS","CANAL","CYCLE")')
    city_study.build(work, "compile")
    plans = [json.loads((work/city_study.LOT/(key+".json")).read_text()) for key in (TARGET, SOURCE)]
    city_credentials.validate_stations(plans)
    print("Rejected", negatives(*plans), "invalid issuer schedules", flush=True)
    city_study.run_engine(work, TARGET, "bake")
    text = city_study.invoke(work, "check", [sys.executable, "-m", "tools.architecture.puas.route_suite", TARGET])
    require("CITY SUITE PASS 1" in text, "isolated trial walk failed")
    output = Path(text.splitlines()[0])
    log = (output/(TARGET+".txt")).read_text(encoding="utf-8")
    for proof in (f"CITY {TARGET} pass=false locked=true open=false",
                  f"CITY {TARGET} pass=true locked=false open=false",
                  f"CITY credential credential/{TOKEN} from={SOURCE}/register target={TARGET}/shop source_door=true",
                  f"CITY door {SOURCE}/shop open=true", f"CITY door {SOURCE}/shop open=false"):
        require(proof in log, f"missing walk evidence {proof}")
    reports = [json.loads(s.removeprefix("CITY WALK PASS ")) for s in log.splitlines()
               if s.startswith("CITY WALK PASS ")]
    require(len(reports) == 1 and reports[0]["door_transitions"] == 6, "door coverage changed")
    (work/"issuer.txt").write_text(log, encoding="utf-8")
    observe(work)
    print("CITY CREDENTIAL PASS", reports[0])


if __name__ == "__main__":
    main()
