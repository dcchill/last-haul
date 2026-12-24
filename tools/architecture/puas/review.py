"""Static review of compiled PUAS plans. Never grants visual or gameplay approval.

Review all plans together, including unchanged neighbors on incremental builds.
Pilot counts include test lots. Only district and city runs consume city quotas,
and these require parcel.validate_block results with fixture explicitly false.
"""

from collections import Counter, defaultdict
from hashlib import sha256
from itertools import combinations, pairwise
import json
import math


CITY = dict(full=30, partial=70, conditional=40, inaccessible=60)
PILOT = {key: total // 10 for key, total in CITY.items()}


def _require(ok, message):
    if not ok:
        raise ValueError(message)


def _index(rows, name):
    result = {}
    for row in rows:
        key = row["id"]
        _require(key != "" and key not in result, f"empty or duplicate {name} ID {key!r}")
        result[key] = row
    return result


def _census(plans, stage, lots):
    target = PILOT if stage in ("pilot", "second_pilot") else CITY
    counts = Counter(plan["access"] for plan in plans)
    _require(counts and not counts.keys() - target.keys(), f"empty or unknown access classes {counts}")
    if stage in ("pilot", "second_pilot", "city"):
        _require(counts == target, f"{stage} requires {target}, found {dict(counts)}")
    _require(not counts - Counter(target), f"{stage} exceeds remaining access budget {target}")
    if stage in ("district", "city"):
        for plan in plans:
            lot = (lots or {}).get(plan["parcel_id"], {})
            _require(not plan.get("review_only", True) and lot.get("fixture") is False
                     and lot.get("boundary_id") and plan.get("site",{}).get("boundary_id") == lot["boundary_id"]
                     and plan.get("site",{}).get("footprint") == lot.get("footprint"), f"{plan['id']} missing real parcel or on fixture")
    return {key: counts[key] for key in target}


def _reach(edges):
    seen, stack = set(), ["exterior"]
    while stack:
        room = stack.pop()
        if room not in seen:
            seen.add(room)
            stack.extend(edges[room])
    return seen - {"exterior"}


def _access(plan, rooms, floors):
    """Walk both states of the portal graph. A window never forms a route."""
    key = plan["id"]
    _require(rooms and "exterior" not in rooms, f"{key} invalid room program")
    _require({r["floor"] for r in rooms.values()} == floors.keys(), f"{key} floor program mismatch")
    _require(all(type(r["reachable"]) is bool for r in rooms.values()), f"{key} invalid room scope")
    intended = {r for r in rooms if rooms[r]["reachable"]}
    condition = plan["condition"]
    access = plan["access"]
    _require(isinstance(condition, str) and bool(condition.strip()) == (access == "conditional"),
             f"{key} missing or unexpected access condition")
    paths = defaultdict(set)
    gates = []
    for opening in _index(plan["openings"], f"{key} opening").values():
        a, b = opening["a"], opening["b"]
        at = f"{key}/{opening['id']}"
        _require(a != b and b in rooms and (a == "exterior" or a in rooms), f"{at} invalid room link")
        _require(opening["floor"] == rooms[b]["floor"] and
                 (a == "exterior" or rooms[a]["floor"] == opening["floor"]), f"{at} floor mismatch")
        state = opening["state"]
        if opening["kind"] in ("window", "shopfront"):
            _require(state in ("glazed", "sealed"), f"{at} invalid glazing state")
        else:
            _require(opening["kind"] in ("door", "passage"), f"{at} unknown portal kind")
            if state == "conditional":
                _require(condition and opening.get("condition") == condition, f"{at} unknown condition")
                gates.append((a, b))
            elif state in ("open", "operable"):
                paths[a].add(b)
                paths[b].add(a)
            else:
                _require(state == "sealed", f"{at} unknown portal state")
    # A declared height transition must join real rooms on consecutive levels.
    for stair in _index(plan.get("stairs", []), f"{key} stair").values():
        if stair["state"] == "sealed":
            continue
        at = f"{key}/{stair['id']}"
        a, b = stair["a"], stair["b"]
        _require(stair["state"]=="open" and a in rooms and b in rooms and a!=b,
                 f"{at} invalid stair or landing")
        lo, hi = stair["floors"]
        _require(rooms[a]["floor"]==lo and rooms[b]["floor"]==hi and
                 abs(floors[hi]["y"]-floors[lo]["y"]-floors[lo]["height"])<.001,
                 f"{at} discontinuous storeys")
        x, z, end, front = stair["rect"]
        width, run = sorted((end-x,front-z))
        _require(width>=1.20 and 0<stair["steps"] and floors[lo]["height"]/stair["steps"]<=.195
                 and run/stair["steps"]>=.25 and floors[lo]["height"]/run<=.70,
                 f"{at} infeasible stair")
        paths[a].add(b)
        paths[b].add(a)
    normal = _reach(paths)
    for a, b in gates:
        paths[a].add(b)
        paths[b].add(a)
    reached = _reach(paths)
    _require(reached == intended, f"{key} portal leak or unreachable rooms {sorted(reached ^ intended)}")
    valid = {
        "full": reached == rooms.keys(),
        "partial": bool(normal) and reached < rooms.keys(),
        "conditional": normal < reached,
        "inaccessible": not reached,
    }
    _require(valid[access], f"{key} portal graph contradicts {access} access")
    for kind in ("searches", "objectives"):
        for point in _index(plan.get(kind, []), f"{key} {kind}").values():
            _require(point["room"] in reached, f"{key}/{point['id']} unreachable {kind}")
    return {"default": sorted(normal), "unlocked": sorted(reached)}


def _grid(*values):
    # Small changes in trim, seed or mounting position do not make a new building.
    return tuple(round(x * 10) for x in values)


def _digest(features):
    return sha256(json.dumps(features, separators=(",", ":")).encode()).hexdigest()[:24]


def _profile(plan, rooms, floors, warnings):
    """Compare in local frontage coordinates so lot yaw and world offset disappear."""
    key = plan["id"]
    _require(plan["volumes"] and plan["openings"], f"{key} missing massing or openings")
    volumes = sorted(_grid(*v["rect"], v["height"]) for v in plan["volumes"])
    levels = sorted(_grid(f["y"], f["height"]) for f in floors.values())
    mass = plan["roof"], volumes, levels
    shape = {r: _grid(floors[room["floor"]]["y"], *room["rect"]) for r, room in rooms.items()}
    links, facade, front = [], [], []
    for o in plan["openings"]:
        opening = o["kind"], _grid(*o["at"], o["width"], o["height"])
        if o["a"] == "exterior":
            facade.append((o["wall"], opening))
            if o["wall"] == "front":
                front.append(opening)
        else:
            links.append((sorted((shape[o["a"]], shape[o["b"]])), opening))
    for stair in plan.get("stairs", []):
        if stair["state"] == "open":
            links.append((sorted((shape[stair["a"]], shape[stair["b"]])), ("stair", _grid(*stair["rect"]))))
    layout = sorted(shape.values()), sorted(links)
    # Only planned furnishings enter the signature. Decorative scatter is excluded.
    fittings = defaultdict(list)
    for fixture in _index(plan["fixtures"], f"{key} fixture").values():
        room = fixture["room"]
        _require(room in rooms, f"{key} unknown fixture room {room}")
        x, y, z = fixture["at"]
        left, back, _, _ = rooms[room]["rect"]
        level = floors[rooms[room]["floor"]]["y"]
        fittings[room].append((fixture["kind"], _grid(x - left, y - level, z - back), fixture["yaw"]))
    furniture = sorted((shape[r], sorted(items)) for r, items in fittings.items())
    scripts = {}
    for r in fittings:
        if rooms[r]["reachable"]:
            _, x, z, right, end = shape[r]
            scripts[r] = _digest((rooms[r]["use"], right - x, end - z, sorted(fittings[r])))
    for o in plan["openings"]:
        if o["a"] in scripts and scripts[o["a"]] == scripts.get(o["b"]):
            warnings.append(f"{key} repeated connected room layout {o['a']} and {o['b']}")
    use = sorted((shape[r], room["use"]) for r, room in rooms.items())
    structure = mass, sorted(facade), layout
    return {
        "mass": _digest(mass), "facade": _digest(sorted(facade)), "layout": _digest(layout),
        "fittings": _digest(furniture), "structure": _digest(structure),
        "building": _digest((structure, furniture)),
        "occupation": _digest((plan["construction"], use, plan["history"])),
        "front": sorted(front), "rooms": scripts,
    }


def _diversity(plans, profiles, lots, sightlines, warnings):
    # Sightlines name actual buildings in walk order. Distance also catches
    # opposite frontages on separate blocks even without a recorded camera route.
    pairs = set()
    for route in sightlines:
        _require(set(route) <= plans.keys(), "unknown building in sightline")
        pairs.update(tuple(sorted(pair)) for pair in pairwise(route))
    families = defaultdict(list)
    for key, plan in plans.items():
        families[plan["archetype"]].append(key)
    for family, keys in families.items():
        if len(keys) >= 4 and len({profiles[k]["structure"] for k in keys}) < 3:
            warnings.append(f"{family} fewer than three structural variants among {keys}")
    for a, b in combinations(sorted(plans), 2):
        p, q = plans[a], plans[b]
        x, y = profiles[a], profiles[b]
        _require(x["building"] != y["building"], f"{a} and {b} duplicate building design")
        if x["structure"] == y["structure"]:
            warnings.append(f"{a} and {b} reuse the same structure and plan")
        neighbors = lots.get(p["parcel_id"], {}).get("neighbors", [])
        if ((a, b) not in pairs and q["parcel_id"] not in neighbors
                and math.dist(p["origin"], q["origin"]) > 45):
            continue
        if x["mass"] == y["mass"] or _similar_front(x["front"], y["front"]):
            warnings.append(f"{a} and {b} similar street elevations")
        if set(x["rooms"].values()) & set(y["rooms"].values()):
            warnings.append(f"{a} and {b} repeated furnished room layout")
        if x["occupation"] == y["occupation"]:
            warnings.append(f"{a} and {b} same construction, rooms and occupation history")


def _similar_front(left, right):
    # Require three quarters of the larger frontage within half a metre.
    # This catches a moved door in a four-bay row without treating one
    # common shop window as a repeated street elevation.
    remaining = list(right)
    for kind, dims in left:
        for i, (other, candidate) in enumerate(remaining):
            if kind == other and max(abs(a - b) for a, b in zip(dims, candidate)) <= 5:
                remaining.pop(i)
                break
    return bool(left) and 4 * (len(right) - len(remaining)) >= 3 * max(len(left), len(right))


def audit(plans, stage="exemplar", *, lots=None, previous=(), sightlines=()):
    """Return a JSON-ready plan ledger or raise ValueError on a hard failure.

    For second_pilot pass the first sample in previous. Warnings are open
    review findings. No automated exemption exists for intentional ensembles.
    """
    _require(stage in ("exemplar", "pilot", "second_pilot", "district", "city"), "unknown stage")
    plans, previous = list(plans), list(previous)
    _require(bool(previous) == (stage == "second_pilot"), "second pilot requires the first sample")
    if previous:
        _census(previous, "pilot", lots)
    counts = _census(plans, stage, lots)
    indexed = _index(plans + previous, "building")
    parcels = {p["parcel_id"] for p in indexed.values()}
    _require("" not in parcels and len(parcels) == len(indexed), "empty or repeated parcel")
    profiles, scope, warnings = {}, {}, []
    for key in sorted(indexed):
        plan = indexed[key]
        try:
            rooms = _index(plan["rooms"], f"{key} room")
            floors = _index(plan["floors"], f"{key} floor")
            scope[key] = _access(plan, rooms, floors)
            profiles[key] = _profile(plan, rooms, floors, warnings)
        except (KeyError, TypeError, OverflowError) as exc:
            raise ValueError(f"{key} invalid plan field {exc}") from exc
    _diversity(indexed, profiles, lots or {}, sightlines, warnings)
    remaining = CITY.copy()
    if stage in ("district", "city"):
        remaining = {k: CITY[k] - counts[k] for k in CITY}
    return {"stage": stage, "counts": counts, "remaining_city": remaining,
            "scope": scope, "signatures": profiles, "warnings": sorted(warnings)}
