"""Compile a local architectural program. No runtime seed or implicit site selection."""
from __future__ import annotations

from collections import defaultdict
from hashlib import sha256
from itertools import combinations
import json
from pathlib import Path

if __package__:
    from . import grade, review
    from .furnish import furnish, validate_furniture
else:
    import grade, review
    from furnish import furnish, validate_furniture

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
OUT = ROOT / "assets/puas"
SOURCE = ROOT / "data/puas/wharf.json"
SURVEY = ROOT / "data/puas/richmond"
LOT = SURVEY / "wharf_lot.json"
VERSION = "puas/1"
RECIPE = "iron_druggist/1"


def inputs():
    """Dependencies of the parcel compiler, including the shared mesh authoring primitives."""
    files = [HERE / name for name in ("plan.py","build.py","furnish.py","grade.py","review.py")]
    files.extend([SOURCE, LOT, SURVEY/"boundary.json", ROOT/"tools/maps/woodlands/fidelity/forms.py"])
    return {str(path.relative_to(ROOT).as_posix()): sha256(path.read_bytes()).hexdigest() for path in files}


def require(ok, reason):
    if not ok:
        raise ValueError(reason)


def digest(obj):
    return sha256(json.dumps(obj, sort_keys=True, allow_nan=False, separators=(",", ":")).encode()).hexdigest()


def program(spec, lot):
    require(spec["archetype"] == RECIPE and spec["access"] == "partial", "unqualified recipe or use")
    expected = [grade.to_world(lot,(x,0,z))[::2] for x,z in ((-4.5,0),(4.5,0),(4.5,-14),(-4.5,-14))]
    require(lot["footprint"] == expected and not lot.get("party"), "iron frontage needs a detached 9 × 14 footprint")
    boundary = json.loads((SURVEY/"boundary.json").read_text())
    require(lot["fixture"] is False and lot["boundary_id"] == boundary["id"] and lot["patch_margin_m"] > 0
            and lot["id"] == spec["parcel_id"], "unverified placement or survey mismatch")
    require(lot["foundation"] == "retained_aprons/1" and lot["support"]["fill_m"][1] < .80
            and min(lot["setbacks"][1::2]) >= 2, "foundation or side alley does not fit")
    require(type(spec["seed"]) is int and 0 <= spec["seed"] <= 2147483647, "invalid seed")
    settings = {"upper_bays": 4, "office_axis": 2.25}
    for key, edit in spec["overrides"].items():
        require(key in settings and edit["reason"].strip(), f"unknown or unexplained override {key}")
        settings[key] = edit["value"]
    count = settings["upper_bays"]
    require(type(count) is int and count in (3, 4), "upper bay count leaves inadequate pier width")
    levels, rooms, openings, walls, volumes = [], [], [], [], []
    plan = dict(spec, schema=VERSION, parcel_id=lot["id"], fixture=lot["fixture"],
                origin=lot["origin"], yaw=lot["yaw"], review_only=True, walk_bounds=[-10,-36,10,15],
                survey_sha256=digest(lot), spawn=[0, .10, 3.1], floors=levels, rooms=rooms,
                volumes=volumes, openings=openings, walls=walls, fixtures=[], searches=[],
                roof="rear fall, stepped parapets, separate receiving roof", objectives=[],
                settings=settings, site={k:v for k,v in lot.items()
                         if k not in ("terrain","extended_road","aprons")})
    # Each run is measured from its exterior face, with +u toward the viewer's right.
    # The wall frame carries the portal and the collision cut together.
    def wall(name, face, x, z, span, thickness=.3):
        walls.append(dict(id=f"{key}_{name}", floor=key, face=face, x=x, z=z,
                          span=span, thickness=thickness))

    def room(name, use, rect):
        rooms.append(dict(id=name, floor=key, use=use, rect=rect, reachable=key == "street"))

    def cut(uid, run, dest, u, sill, w, h, kind="window", state="glazed", src="exterior", recess=None):
        rw = next(r for r in walls if r["id"] == f"{key}_{run}")
        x, z = point(rw, u, rw["thickness"]/2 if recess is None else recess)
        openings.append(dict(id=uid, floor=key, run=rw["id"], wall=rw["face"], a=src, b=dest,
                             at=[x, round(y+sill, 4), z], u=u, width=w, height=h, kind=kind,
                             state=state))

    for key, y, height, depth in (("street", 0, 4.15, 14), ("press", 4.15, 3.55, 11.2),
                                  ("bindery", 7.7, 3.55, 11.2)):
        levels.append(dict(id=key, y=y, height=height, clear=round(height-.30, 3)))
        volumes.append(dict(id=key, rect=[-4.5, -depth, 4.5, 0], height=height))
        wall("front", "front", 0, 0, 9)
        wall("rear", "rear", 0, -depth, 9)
        for sign, name in ((1, "east"), (-1, "west")):
            wall(name, name, sign*4.5, -depth/2, depth-.60)
        if key == "street":
            room("sales", "pharmacy", [-4.2, -8.4, 4.2, -.3])
            room("receiving", "stockroom", [-4.2, -13.7, .4, -8.55])
            room("office", "office", [.55, -13.7, 4.2, -8.55])
            wall("backshop", "front", 0, -8.4, 8.4, .15)
            wall("office", "east", .55, -11.125, 5.15, .15)
            cut("shop", "front", "sales", 0, 0, 1.7, 2.46, "passage", "open", recess=1.15)
            for side, x in (("left", -2.425), ("right", 2.425)):
                cut(side, "front", "sales", x, 0, 2.95, 3.28, "shopfront", recess=.22)
            cut("stock", "backshop", "receiving", -1.55, 0, 1.40, 2.38, "passage", "open", "sales")
            cut("staff", "backshop", "office", settings["office_axis"], 0, 1.15, 2.18, "door", "operable", "sales")
            cut("delivery", "rear", "receiving", 1.55, 0, 1.25, 2.18, "door", "operable")
            cut("receipts", "rear", "receiving", 3.2, 1.25, 1.06, 1.48)
            cut("ledger", "rear", "office", -2.5, 1.25, 1.66, 1.48)
            for i, z in enumerate((-3.5, -6.5, -9.65, -12.25)):
                cut(f"west_{i}", "west", "sales" if i<2 else "receiving", 7+z, 2.69, 1.55, .68)
        else:
            room(key, "print_" + key, [-4.2, -7.1, 4.2, -.3])
            room(key+"_core", "private_stair_and_services", [-4.2, -10.9, 4.2, -7.25])
            wall("core", "front", 0, -7.1, 8.4, .15)
            cut(key+"_hall", "core", key+"_core", 0, 0, 1.1, 2.2, "passage", "open", key)
            for i in range(count):
                cut(f"{key}_arch_{i}", "front", key, (i-(count-1)/2)*8.1/count,
                    .62, 1.42 if count == 3 else 1.13, 2.32)
            for i, u in enumerate((-2.7, 0, 2.7)):
                cut(f"{key}_rear_{i}", "rear", key+"_core", u, .96, 1.05, 1.74)
            for i, z in enumerate((-2.1, -5.35, -9.1)):
                cut(f"{key}_west_{i}", "west", key if i<2 else key+"_core", 5.6+z, .82, 1.2, 1.95)
            if key == "press":
                cut("private", "east", key+"_core", 3.84, 0, 1.14, 2.22, "door", "sealed")
    return plan


def point(run, u, inset):
    a, b = {"front": (1, 0), "east": (0, -1), "rear": (-1, 0), "west": (0, 1)}[run["face"]]
    return [round(run["x"]+a*u+b*inset, 5), round(run["z"]+b*u-a*inset, 5)]


def validate(plan):
    review.audit([plan])
    runs = {w["id"]: w for w in plan["walls"]}
    rooms = {r["id"]: r for r in plan["rooms"]}
    levels = {f["id"]: f for f in plan["floors"]}
    used = defaultdict(list)
    for a, b in combinations(rooms.values(), 2):
        if a["floor"] == b["floor"]:
            require(any(a["rect"][i+2] <= b["rect"][i] or b["rect"][i+2] <= a["rect"][i]
                        for i in (0, 1)), f"overlapping rooms {a['id']}, {b['id']}")
    for o in plan["openings"]:
        uid = o["id"]
        r = runs[o["run"]]
        f = levels[o["floor"]]
        x, y, z = o["at"]
        t = r["thickness"]
        inset = {"shop": 1.15, "left": .22, "right": .22}.get(uid, t/2)
        require(r["floor"] == f["id"] and o["wall"] == r["face"] and [x,z] == point(r, o["u"], inset),
                f"{uid} detached from wall")
        portal = o["kind"] in ("door", "passage")
        require(o["width"] > 0 and o["height"] > 0 and y >= f["y"] and y+o["height"] <= f["y"]+f["clear"]
                and (not portal or (o["width"] >= 1 and o["height"] >= 2 and y == f["y"])),
                f"{uid} infeasible opening")
        start, end = (o["u"]+sign*o["width"]/2 for sign in (-1, 1))
        require(max(abs(start),abs(end)) < r["span"]/2 and all(start >= b+.08 or end <= a-.08
                for a,b in used[o["run"]]), f"{uid} missing pier or portal overlap")
        used[o["run"]].append((start, end))
        for link, d in ((o["a"], -.01), (o["b"], t+.01)):
            if link == "exterior":
                require(t == .30, f"{uid} false exterior link")
                continue
            l, back, right, front = rooms[link]["rect"]
            for u in (start, end):
                xx, zz = point(r, u, d)
                require(l <= xx <= right and back <= zz <= front, f"{uid} misses {link}")
    validate_furniture(plan)
    for s in plan["searches"]:
        l, back, right, front = rooms[s["room"]]["rect"]
        x, y, z = s["at"]
        require(l <= x <= right and back <= z <= front and 0 < y < 2, f"{s['id']} unsupported storage")
    return plan


def compile_plan(spec=None):
    plan = program(spec if spec is not None else json.loads(SOURCE.read_text()), json.loads(LOT.read_text()))
    furnish(plan)
    return validate(plan)


def write(plan):
    OUT.mkdir(parents=True, exist_ok=True)
    dest = OUT / "wharf.json"
    encoded = json.dumps(plan, indent=2, sort_keys=True, allow_nan=False)+"\n"
    if not dest.exists() or dest.read_text() != encoded:
        dest.write_text(encoded)
    print(plan["id"], digest(plan), review.audit([plan])["counts"])


if __name__ == "__main__":
    write(compile_plan())
