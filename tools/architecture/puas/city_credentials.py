"""Resolve scoped FIELD OS passes and check each installed issuer and entrance."""
import json
import math
import re

from . import review
from .plan import SURVEY, require


PILOT = json.loads((SURVEY / "issuers.json").read_text(encoding="utf-8"))


def _vector(value, count):
    return isinstance(value, list) and len(value) == count and all(
        type(v) in (int, float) and math.isfinite(v) for v in value)


def route(plan):
    key = plan["id"]
    gates = [o for o in plan["openings"] if o["state"] == "conditional"]
    if plan["access"] != "conditional":
        require(not gates and not plan["condition"] and "credential" not in plan,
                f"unexpected credential at {key}")
        return None
    condition = plan["condition"]
    require(isinstance(condition, str) and re.fullmatch(r"[a-zA-Z0-9_-]+", condition)
            and len(gates) == 1, f"invalid conditional entry at {key}")
    gate = gates[0]
    require(gate["a"] == "exterior" and gate["kind"] == "door" and gate.get("condition") == condition
            and _vector(gate.get("reader"), 3) and math.dist(gate["reader"], gate["at"]) <= 2.4,
            f"disconnected entrance reader at {key}")
    require(not any(o["kind"] in ("passage", "door") and o["a"] == "exterior"
                    and o["state"] in ("open", "operable") for o in plan["openings"]),
            f"unlocked exterior entrance at {key}")
    entry = plan.get("credential", PILOT["passes"].get(condition))
    require(isinstance(entry, dict) and entry.get("target", key) == key
            and entry.get("portal", gate["id"]) == gate["id"] and all(
                isinstance(entry.get(k), str) and entry[k].strip() for k in ("source", "fixture", "pass")),
            f"invalid credential route at {key}")
    return dict(entry, target=key, portal=gate["id"])


def _station(plan, fixture):
    site = plan["id"]
    feature = fixture["id"]
    key = f"{site}/{feature}"
    stance = fixture.get("operator", PILOT["operators"].get(key))
    socket = fixture.get("terminal", [-.19, 1.35, 1.32])
    require(_vector(stance, 2) and _vector(socket, 3), f"invalid operator coordinates at {key}")
    rooms = [r for r in plan["rooms"] if r["id"] == fixture["room"] and r["reachable"]]
    require(len(rooms) == 1, f"missing operator room at {key}")
    room = rooms[0]
    lo, front, hi, back = room["rect"]
    u, v = stance
    require(lo <= u < hi and front <= v < back, f"operator outside room at {key}")
    floor = next(f for f in plan["floors"] if f["id"] == room["floor"])
    x, y, z = fixture["at"]
    dx, dy, dz = socket
    a = math.radians(fixture["yaw"])
    screen = (x + dx*math.cos(a) + dz*math.sin(a), y + dy, z - dx*math.sin(a) + dz*math.cos(a))
    require(math.dist((u, floor["y"], v), screen) <= 2.35, f"operator out of range at {key}")
    label = "Register" if feature == "till" else feature.replace("_", " ").title()
    return f"{plan['title']} / {label}"


def validate_stations(plans):
    hosts = {p["id"]: p for p in plans}
    require(len(hosts) == len(plans), "duplicate FIELD OS site")
    stations = set()
    files = set()
    for p in plans:
        site = p["id"]
        labels = [_station(p, f) for f in p["fixtures"] if f["id"] == "till" or "terminal" in f]
        if labels:
            reached = {r["floor"] for r in p["rooms"] if r["reachable"]}
            for i, level in enumerate(p["floors"]):
                if level["id"] in reached:
                    sheet = "plan/" + site + ("_floor_"+level["id"] if i else "")
                    require(sheet not in files, f"ambiguous file {sheet}")
                    files.add(sheet)
        rule = route(p)
        if rule:
            key = "credential/" + p["condition"]
            require(key not in files, f"ambiguous file {key}")
            files.add(key)
            labels.append(p["title"] + " / Entrance")
            source = hosts.get(rule["source"])
            require(source and source["access"] in ("full", "partial"),
                    f"no public source for {site}")
            free = review.audit([source])["scope"][source["id"]]["default"]
            matches = [f for f in source["fixtures"] if f["id"] == rule["fixture"]
                       and (f["id"] == "till" or "terminal" in f) and f["room"] in free]
            require(len(matches) == 1, f"unreachable credential issuer at {site}")
        for label in labels:
            require(label not in stations, f"ambiguous FIELD OS station {label}")
            stations.add(label)
