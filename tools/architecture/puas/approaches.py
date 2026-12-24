"""Check physical clearance or test interruptions to FIELD OS access.

This headless test uses the same conservative 340 mm radius as raid insertion.
It exercises the static supports, even away from the detail streaming origin.
"""
import argparse
import json
from pathlib import Path
import secrets
import tempfile

from . import city_study as study, route_suite
from .plan import ROOT, require


def audit(work=ROOT, *, interruptions=False):
    data = work / study.DATA
    lots = work / study.LOT
    keys = json.loads((data / "stage.json").read_text())["properties"]
    plans = [json.loads((lots / (key + ".json")).read_text()) for key in keys]
    start = next((p["id"] for p in plans if p["access"] in ("full","partial")), "")
    require(start, "No public starting site")
    gates = [p["id"] for p in plans if p["access"]=="conditional"]
    require(not interruptions or gates, "No reader gates in this stage")
    name = "interruptions" if interruptions else "approaches"
    prefix = "CITY "+name+" "
    # Interruption checks wait through real FIELD OS delays at every gate.
    frames = 1200 + (900*len(gates) if interruptions else 0)
    with tempfile.TemporaryDirectory(dir=work/".godot") as folder:
        profile = Path(folder)/"profile"
        original = profile/"godot/app_userdata/Last Haul/last_haul_profile.json"
        original.parent.mkdir(parents=True)
        token = secrets.token_hex(16)
        original.write_text(token)
        before = original.stat()
        engine, env = route_suite.engine(profile)
        result = study.invoke(work, ".godot/puas-"+name, engine + [
            "--headless", "--path", str(work), "--audio-driver", "Dummy",
            "--fixed-fps", "60", "--quit-after", str(frames),
            "res://tools/architecture/puas/"+name+".tscn", "--",
            "city-capture", "city-stream", "puas-detail", "city-start="+start], env)
        require(original.read_text()==token and before.st_mtime_ns==original.stat().st_mtime_ns
                and before.st_ino==original.stat().st_ino
                and not any(p!=original and p.name.startswith(("puas_", original.name))
                            for p in original.parent.iterdir()), "profile or lock changed")
    _, banner, body = result.partition("Godot Engine")
    require(banner and not any(s.startswith(("WARNING:", "ERROR:", "SCRIPT ERROR:")) for s in body.splitlines()),
            "engine diagnostic in .godot/puas-"+name+".log")
    report, = [json.loads(s.removeprefix(prefix)) for s in body.splitlines() if s.startswith(prefix)]
    if interruptions:
        require(not report["failed"] and sorted(gates)==sorted(report["properties"])
                and report["checks"]>0, "incomplete locked gate exercise")
        return report
    require(not report["failed"] and set(report["properties"])==set(keys), "unresolved clearance")
    for p in plans:
        key = p["id"]
        checks = report["properties"][key]
        expected = {"spawn":int(p["access"]!="inaccessible"),
                    "aprons":sum(o["a"]=="exterior" and o["state"] in ("open","operable","conditional")
                                  and o["kind"] in ("door","passage") for o in p["openings"]),
                    "stations":sum(f["id"]=="till" or "terminal" in f for f in p["fixtures"]),
                    "searches":len(p["searches"])}
        require(all(checks[k]==v for k,v in expected.items()) and checks["samples"]>=checks["aprons"],
                "incomplete stance or apron coverage at "+key)
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--interruptions", action="store_true",
                        help="Exercise transfer and command failures at each conditional property")
    print(json.dumps(audit(**vars(parser.parse_args()))))
