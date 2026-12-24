"""Compare the deployed review scene to the surveyed recipes, without loading Blender or GIS."""
from hashlib import sha256
import argparse
import io
import csv
import json
import math
import re
import struct

from . import city_compile, city_plan, review, sight_clearance
from .plan import ROOT, require, SURVEY
from .city_credentials import validate_stations
from .streets_check import verify_streets

OUT = city_plan.OUT
DOCS = ROOT/"Documentation/Architecture/Richmond"
SCENE = "scenes/puas/downtown.tscn"
CODE = ROOT/"scripts/world/puas"


def file_digest(path):
    require(path.is_file(),f"missing {path}")
    return sha256(path.read_bytes()).hexdigest()


def installed():
    register = city_compile.stage()
    require(register["review_only"] is True and register["stage"]=="exemplar",
            "production admission needs verified lots, pilot evidence and remaining quota checks")
    plans = [city_compile.recipe(name) for name in register["properties"]]
    require([p["id"] for p in plans]==register["properties"],"stale city registry")
    return plans


def geometry(path, receipt):
    buf = path.read_bytes()
    require(sha256(buf).hexdigest()==receipt["geometry_sha256"],"stale city model "+path.name)
    magic,version,total,size,kind = struct.unpack_from("<4sIII4s",buf)
    require((magic,version,total,kind)==(b"glTF",2,len(buf),b"JSON"),"invalid city model")
    data = json.loads(buf[20:20+size])
    groups = [m["name"] for m in data["meshes"]]
    require(sorted(groups)==receipt["groups"] and len(groups)==len(set(groups)) and
            {"Shell","Roof","Glazing","Grade"}<=set(groups),"city mesh groups")
    palette = set(re.findall(r'^\s*"([a-z_]+)":\["',(CODE/"wharf.gd").read_text(),re.M))
    palette.update(("stucco","checkers","tile","awning","glass"))
    triangles = 0
    for m in data["meshes"]:
        for piece in m["primitives"]:
            require({"POSITION","NORMAL","TANGENT","TEXCOORD_0"}<=piece["attributes"].keys(),
                    f"{m['name']} vertex data")
            require(data["materials"][piece["material"]]["name"] in palette,"unbound finish "+m["name"])
            triangles += data["accessors"][piece["indices"]]["count"]//3
    require(not data.get("images") and triangles>0,"embedded image or empty city model")
    require(receipt["solids"],"missing collision solid")
    for surface, position, size, axes in receipt["solids"]:
        require(surface in {"concrete","metal","wood","glass"} and len(position)==len(size)==len(axes)==3
                and min(size)>0 and all(math.isfinite(v) for v in position+size)
                and all(len(axis)==3 and abs(math.hypot(*axis)-1)<1e-5 for axis in axes)
                and all(abs(sum(a*b for a,b in zip(axes[i-1],axes[i])))<1e-5 for i in range(3)),
                "city collider axes or shape")
    config = path.with_suffix(".glb.import").read_text().splitlines()
    for flag in ("generate_lods","ensure_tangents","create_shadow_meshes"):
        require("meshes/"+flag+"=true" in config,"city import missing "+flag)
    return triangles


def wall_support(plan, solids):
    """Sample each uncut interval at torso height, including the last and empty runs."""
    levels = {level["id"]:level for level in plan["floors"]}
    def enclosed(point, candidates):
        for _,center,span,axes in candidates:
            dx,dy,dz = (x-c for x,c in zip(point,center))
            if all(abs(dx*a+dy*b+dz*c)<=width/2+.002 for (a,b,c),width in zip(axes,span)):
                return True
        return False

    for wall in plan["walls"]:
        # Interiors of completely sealed properties use non-walkable optical returns.
        if plan["access"]=="inaccessible" and not (wall["id"]==wall["floor"]+"_"+wall["face"] or any(
                o["run"]==wall["id"] and o["a"]=="exterior" for o in plan["openings"])):
            continue
        y = levels[wall["floor"]]["y"]+1.23
        blocks = [s for s in solids if abs(y-s[1][1])<=sum(
            abs(a[1])*d for a,d in zip(s[3],s[2]))*.5+.002]
        start = -wall["span"]/2
        cuts = sorted((o["u"]-o["width"]/2-.054,o["u"]+o["width"]/2+.054)
                      for o in plan["openings"] if o["run"]==wall["id"] and
                      o["at"][1]-.09<y<o["at"][1]+o["height"]+.09)
        for left,right in [*cuts,(wall["span"]/2,0)]:
            if left-start>.11:
                for u in (start+.046,(start+left)/2,left-.046):
                    x,z = city_plan.point(wall,u,wall["thickness"]/2)
                    require(enclosed([x,y,z],blocks),
                            f"{plan['id']} missing solid along {wall['id']} at {u:.3f} m")
            start = right


def interaction_plan(p):
    rooms = {r["id"]:r for r in p["rooms"] if r["reachable"]}
    sources = {r["id"]:r for r in p["fixtures"]}
    require(len(sources)==len(p["fixtures"]),"repeated support ID")
    # Keep the city aligned with EnvironmentalLoot.valid_plan. No loose rewards.
    roles = {"provisions","health","linen","personal","utility","service","stock","records","issue"}
    used=set()
    for socket in p["searches"]:
        support = sources.get(socket["fixture"])
        source = socket["room"]
        require(source in rooms and support and support["id"] not in used and "size" in support and
                support["room"]==source and support["kind"]==socket["kind"] and
                support["yaw"]==socket["yaw"] and socket["role"] in roles,"invalid storage source "+socket["id"])
        used.add(support["id"])
        room=rooms[source]
        a,b,c,d=room["rect"]
        level=next(l for l in p["floors"] if l["id"]==room["floor"])
        x,y,z=socket["at"]
        u,v=socket["stand"]
        require(a<=x<=c and b<=z<=d and a<=u<=c and b<=v<=d and
                level["y"]<y<level["y"]+level["clear"] and len(socket["size"])==3 and min(socket["size"])>0,
                "storage outside room "+socket["id"])
    for o in p["openings"]:
        if o["state"] in ("operable","conditional"):
            require(o["b"] in rooms and (o["a"]=="exterior" or o["a"] in rooms),
                    "moving portal in unreachable room "+o["id"])


def binding(p):
    key = p["id"]
    manifest = OUT/(key+".json")
    data = json.loads((OUT/(key+".assembly.json")).read_text())
    require(data["inputs"]==city_compile.dependencies(p),"stale source "+key)
    require(p["review_only"] and not p["fixture"] and json.loads(manifest.read_text())==p and
            data["manifest_sha256"]==file_digest(manifest),"stale city manifest "+key)
    if p["access"]!="inaccessible":
        layer=OUT/"baked/contacts"/(key+".res")
        require(layer.is_file() and layer.stat().st_size>0,"missing floor contacts "+key)
    interaction_plan(p)
    sight_clearance.check(p)
    wall_support(p,data["solids"])
    triangles = geometry(manifest.with_suffix(".glb"),data)
    path = ROOT/("addons/peds/examples/puas_city_"+key+".res")
    report = json.loads(path.with_suffix(".res.json").read_text())
    require(report["digest"]==file_digest(path) and report["config"]["seed"]==p["seed"] and
            not report["errors"] and not report["skipped"] and
            report["buildings"]["."]["stats"]["connected"]>0 and
            set(report["buildings"]["."]["rooms"])=={r["use"] for r in p["rooms"] if r["reachable"]},"city PEDS "+key)
    if any(f["id"]=="till" or "terminal" in f for f in p["fixtures"]):
        for i,floor in enumerate(p["floors"]):
            if any(r["floor"]==floor["id"] and r["reachable"] for r in p["rooms"]):
                stem = key if not i else key+"_floor_"+floor["id"]
                require((OUT/"baked"/(stem+"_plan.res")).stat().st_size>0,"no chart for "+stem)
    return triangles


def verify():
    ground = verify_streets()
    require((ROOT/SCENE).is_file() and (OUT/"baked/routes.res").stat().st_size>0,
            "missing city scene or nav bundle")
    plans = installed()
    source = {s["osm_id"]:s for s in json.loads((SURVEY/"sites.json").read_text())["sites"]}
    with (DOCS/"proposal.csv").open() as f:
        sites = {row["site"]:row for row in csv.DictReader(f)}
    count = 0
    for p in plans:
        uid = p["parcel_id"]
        require(p["survey_sha256"]==city_plan.digest(source[uid]) and p["access"]==sites[uid]["proposed_access"]
                and p["archetype"].split("/")[0]==sites[uid]["family"],"stale site program "+uid)
        count += binding(p)
    validate_stations(plans)
    audit = review.audit(plans)
    require(audit["remaining_city"]==review.CITY,"exemplar changed city census")
    print("Richmond downtown",len(plans),"review buildings,",count,"exterior and fitted triangles,",
          len(audit["warnings"]),"diversity findings,",ground["tiles"],"ground tiles. No production credit.")
    return audit


def extend_coverage(rows):
    for p in installed():
        sockets = p["searches"]
        record = dict(map="puas_downtown",instance=p["id"],title=p["title"],archetype=p["archetype"],
            access=p["access"],program=" | ".join(r["use"] for r in p["rooms"] if r["reachable"]),
            after_search=len(sockets),after_loose=0,locks=int(bool(p["condition"])),supports=len(sockets),
            status="review only",scope="Surveyed "+p["site"]["frontage"]["street"]+" study. No production credit.",source=SCENE,
            position=[round(x,4) for x in p["origin"]],
            installed_storage=" | ".join(s["room"]+" / "+s["kind"] for s in sockets),
            regional_work=p["construction"],regional_evidence="Richmond/Downtown.md",
            regional_review="Open. Requires family variants and connected block review.")
        require(record.keys()<=set(rows[0]),"unknown downtown coverage column")
        rows.append([record.get(col,"") for col in rows[0]])


def update_coverage():
    """Replace only the downtown rows. Leave other environments byte-identical."""
    path=DOCS.parent/"coverage.csv"
    before=path.read_bytes()
    lines=before.splitlines(keepends=True)
    rows=[next(csv.reader([lines[0].decode()]))]
    extend_coverage(rows)
    stream=io.StringIO()
    csv.writer(stream,lineterminator="\n").writerows(rows[1:])
    result=b"".join(r for r in lines if not r.startswith(b"puas_downtown,"))+stream.getvalue().encode()
    if result!=before:
        require(path.read_bytes()==before,"coverage changed while preparing Richmond entries")
        path.write_bytes(result)


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--coverage",action="store_true",help="Update only the surveyed review rows")
    options=parser.parse_args()
    verify()
    if options.coverage:
        update_coverage()
