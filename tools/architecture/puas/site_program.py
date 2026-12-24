"""Link an authored tenancy to measured ground, a family and explicit camera positions.

Only the current register can commission a property. The catalogues and the 200
planning rows are never enumerated by the compiler. The separate GIS step in
site_trial resolves and replays the frame. Offline builds only read its record.
"""
from copy import deepcopy
from importlib import import_module
import json
from math import dist, isfinite
from pathlib import Path
import re

from .city_plan import validate, world
from .plan import SURVEY, digest, require

FAMILIES = {"lunch_room": "lunch_sites", "counter_shop": "counter_sites",
            "counting_house": "office_sites", "shop_flat": "shop_flat_sites"}
# The remaining study methods have matching source names. Only accept
# complete pairs. Missing methods must never resolve to another family.
for _family in ("workshop","market_hall","corner_store","walkup","boarding_house",
                "loft_conversion","neighborhood_hall","row_house","court_flats",
                "civic_chambers","fire_house","freight_depot","hospital_annex",
                "office_slab","parking_deck"):
    if all(Path(__file__).with_name(_family+suffix).is_file()
           for suffix in ("_sites.py","_sites_build.py")):
        FAMILIES[_family]=_family+"_sites"

FIELDS = ("origin", "yaw", "parcel_id", "survey_sha256", "width", "depth", "radius")
STAMP = "puas-site-program/1"


def valid_id(key):
    return isinstance(key, str) and bool(re.fullmatch(r"[a-z][a-z0-9_]{2,47}", key))


def path(key):
    require(valid_id(key), "invalid site program identifier")
    return SURVEY / "programs" / (key + ".json")


def check_brief(brief):
    require(isinstance(brief, dict) and valid_id(brief.get("id"))
            and type(brief.get("seed")) is int and 0 <= brief["seed"] <= 2147483647
            and isinstance(brief.get("title"), str) and brief["title"].strip()
            and re.fullmatch(r"way/[1-9][0-9]*", str(brief.get("parcel", ""))),
            "expected a named and seeded survey brief")
    forbidden = {"origin", "yaw", "access", "archetype", "footprint", "reviews",
                 "production_credit", "survey_sha256", "fixture", "review_only", "views"}
    require(not forbidden.intersection(brief), "brief cannot bypass survey, access or review")
    fit = brief.get("fit", {})
    require(isinstance(fit, dict) and not set(fit) - {"width", "depth", "upper_rise","flight"}
            and all((x is True) if k=="flight" else (type(x) in (int,float) and isfinite(x) and x>0)
                    for k,x in fit.items()),
            "invalid survey fit parameters")


def record(brief, survey):
    brief=deepcopy(brief)
    curb=brief.pop("frontage",None)
    check_brief(brief)
    fit=dict(brief.get("fit",{}))
    flight=fit.pop("flight",False)
    frame = survey.resolve(brief["parcel"], **fit)
    if flight:
        from . import site_flight
        frame=site_flight.survey(survey,frame)
    family = frame["proposal"]["family"]
    require(family in FAMILIES, "no registered plan and builder for " + family)
    result=dict(schema=STAMP,family=family,brief=brief,frame=frame,frame_sha256=digest(frame))
    if curb is not None:
        from .site_verge import design
        result["verge"]=design(frame,curb,survey.roads)
    return result


def original(row):
    brief=deepcopy(row["brief"])
    if "verge" in row:
        brief["frontage"]=row["verge"]["requests"]
    return brief


def read(key):
    doc = json.loads(path(key).read_text())
    require(isinstance(doc, dict) and set(doc)-{"verge"}=={"schema", "family", "brief", "frame", "frame_sha256"}
            and doc["schema"]==STAMP, "unknown site program " + key)
    brief, frame = doc["brief"], doc["frame"]
    check_brief(brief)
    require(brief["id"]==key and doc["family"] in FAMILIES
            and frame["proposal"]["family"]==doc["family"] and frame["parcel_id"]==brief["parcel"]
            and digest(frame)==doc["frame_sha256"], "stale site program " + key)
    return doc


def registrations(stage, legacy):
    names = stage.get("programs", [])
    require(isinstance(names, list) and all(valid_id(k) for k in names)
            and len(names)==len(set(names)) and not set(names).intersection(legacy)
            and set(names)<=set(stage["properties"]), "unregistered or duplicate site program")
    result, parcels = {}, set()
    for key in names:
        doc = read(key)
        require(doc["brief"]["parcel"] not in parcels, "two programs on one parcel")
        parcels.add(doc["brief"]["parcel"])
        result[key] = (FAMILIES[doc["family"]], "program")
    return result


def check_views(plan, views):
    from .city_evidence import in_room
    require(isinstance(views, dict) and {"street","front","east","west","rear","roof"}<=views.keys(),
            "missing elevation, roof or approach view")
    for name,v in views.items():
        require(isinstance(name,str) and re.fullmatch(r"[a-z][a-z0-9_]{0,47}",name) and isinstance(v,(tuple,list)) and len(v)==7
                and all(type(x) in (float,int) and isfinite(x) for x in v)
                and 20 < v[-1] < 100 and dist(v[:3],v[3:6])>.05
                and dist(v[:3:2],v[3:6:2])>.001, "invalid inspection view " + str(name))
    for room in plan["rooms"]:
        if room["reachable"]:
            require(room["id"] in views, "missing room view " + room["id"])
            in_room(room,views[room["id"]],plan)
    return {key:list(v) for key,v in views.items()}


def validate_fit(p, frame, brief):
    """Reject plan mutations, swapped programs and unmeasured ground-floor approaches."""
    proposal = frame["proposal"]
    key = brief["id"]
    require(p["id"]==key and p["title"]==brief["title"] and p["seed"]==brief["seed"]
            and p["access"]==proposal["proposed_access"] and p["archetype"]==proposal["family"]+"/1",
            "changed tenancy or reserved category " + key)
    require(p.get("review_only") is True and p.get("fixture") is False
            and all(p[field]==frame[field] for field in FIELDS)
            and all(p["site"][field]==frame["site"][field] for field in
                    ("id","frontage","edge","boundary_id","footprint","fixture"))
            and frame["grade"]["floor_clearance_m"][0]>=.07999, "changed survey frame " + key)
    opens = [o for o in p["openings"] if o["a"]=="exterior"
             and o["state"] in {"open","operable","conditional"} and o["kind"] in {"passage","door"}]
    e = frame["entry"]
    if p["access"]=="inaccessible":
        require(not opens and not e and not p.get("aprons") and not p.get("spawn"),
                "public route to a closed property")
    else:
        require(e and any(o["wall"]=="front" and dist(o["at"][::2],e["door_xz_m"])<.0001
                and abs(o["at"][1])<.0001 and o["width"]<=e["span_m"]+.0001
                and any(a["portal"]==o["id"] and abs(a["length"]-e["length_m"])<.0001
                        and abs(a["drop"]-e["drop_m"])<.0001
                        and abs(a.get("landing",0)-e["landing_m"])<.0001 for a in p["aprons"])
                for o in opens), "primary opening or apron misses surveyed approach " + key)
        require(dist(world(p,*e["door_xz_m"]),world(frame,e["offset_m"],-.15))<.0001,
                "changed street placement")
    return validate(p)


def compile_site(key, module):
    doc = read(key)
    require(FAMILIES[doc["family"]]==module, "unregistered family method")
    frame,brief = doc["frame"],doc["brief"]
    family = import_module("."+module,__package__)
    plan = family.program(deepcopy(frame),deepcopy(brief))
    validate_fit(plan,frame,brief)
    views = plan.get("views") or family.views(deepcopy(plan))
    plan["views"] = check_views(plan,views)
    plan["survey_frame"] = doc["frame_sha256"]
    if "verge" in doc:
        from .site_verge import bind
        bind(plan,doc)
    return plan
