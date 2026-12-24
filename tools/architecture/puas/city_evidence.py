"""Bind the downtown contact sheets to actual plans, models, camera poses and game frames."""
import argparse
import csv
from pathlib import Path
import json
import math
import re
import struct
from .city_check import DOCS, OUT, SURVEY, ROOT, installed, file_digest
from .city_plan import world
from .plan import require

FOLDER = DOCS/"downtown"
INDEX = FOLDER/"index.html"
MODES = {"day":(14.77,"clear"),"dusk":(17.76,"clear"),"night":(23.,"clear"),"fog":(14.77,"fog")}
ROOM_VIEW = {("main_1801","sales"):"floor",("main_1793","sales"):"aisle",("main_1793","reserve"):"stock"}
EARLY = {"main_1801":{"office":"cork","front":"front","row_east":"signs","floor":"floor","west":"west"},
         "main_1799":{"court":"bell"},"main_1785":{"street":"juniper"},
         "main_1787":{"desk":"board"},"main_1789":{"clock":"clock"},
         "main_1783":{"entry":"porch","cloak":"hook","gallery":"stair_caps"},
         "n18_hall":{"entry":"gallery","shift":"rail","chamber":"porters_chamber","records":"porters_records","table":"porters_table"},"main_1809":{"dispatch":"dispatch"},"main_1793":{"jars":"jars","bath":"bath_contacts"},
         "main_1813":{"desk":"terminal","ledger":"adjuster"},"main_1795":{"front":"tree","casing":"casing"},"main_1791":{"tea":"red_counter","count":"duplicated_cork","folios":"folios","bake":"kitchen"},"n18_cafe":{"rear":"cafe","bar":"galley","kitchen":"cupboard"},"n18_102":{"bath":"wash","east":"cut","vestibule":"Orchard_vestibule","office":"Orchard_office"}}
FIRST = ("street","front","corner","facade","approach","porch","entry","threshold","reader","lock")


def jpeg_size(path):
    data = path.read_bytes()[:65536]
    require(data[:2]==b"\xff\xd8","invalid JPEG "+str(path))
    i = 2
    while i+9<len(data) and data[i]==255:
        if data[i+1] in (192,193,194):
            h,w = struct.unpack_from(">HH",data,i+5)
            return w,h
        i+=2+int.from_bytes(data[i+2:i+4],"big")
    raise ValueError("No JPEG frame "+str(path))


def in_room(room, pose, p):
    x,y,z = pose[:3]
    a,b,c,d = room["rect"]
    height = y-next(f["y"] for f in p["floors"] if f["id"]==room["floor"])
    require(a<=x<=c and b<=z<=d and 1.28<=height<=1.88,
            f"{p['id']} camera outside {room['id']} or off eye height")


def exterior(plan,pose,neighbors):
    """Disallow 'elevations' shot from inside another property after infill."""
    x,y,z=pose[:3]
    wx,wz=world(plan,x,z)
    for q in neighbors:
        if q["id"]==plan["id"]:
            continue
        ox,oy,oz=q["origin"]
        angle=math.radians(q["yaw"])
        dx,dz=wx-ox,wz-oz
        u=dx*math.cos(angle)-dz*math.sin(angle)
        v=dx*math.sin(angle)+dz*math.cos(angle)
        for level,volume in zip(q["floors"],q["volumes"]):
            a,b,c,d=volume["rect"]
            if a<=u<=c and b<=v<=d and y+plan["origin"][1]<oy+level["y"]+level["height"]:
                raise ValueError(f"{plan['id']} inspection inside {q['id']}")


def plates(plan, neighbors, *, study=False):
    name = plan["id"]
    folder=FOLDER/name
    rooms={ROOM_VIEW.get((name,r["id"]),r["id"]):r for r in plan["rooms"] if r["reachable"]}
    views, modes = {},{}
    for mode,(hour,weather) in MODES.items():
        if study and mode=="dusk":
            continue
        path=folder/mode
        data=json.loads((path/"frames.json").read_text())
        require(data["parcel"]==name and data["engine"].startswith("4.") and
                data["plan"]==file_digest(OUT/(name+".json")) and data["geometry"]==file_digest(OUT/(name+".glb"))
                and data.get("contacts")==(
                    file_digest(OUT/"baked/contacts"/(name+".res")) if rooms else None)
                and data["weather"]==weather and abs(data["hour"]-hour)<.001 and data["seed"]==1801
                and data["registry"]==file_digest(SURVEY/"stage.json")
                and data["streets"]==file_digest(OUT.parent/"streets.scn")
                and data["nav"]==file_digest(OUT/"baked/routes.res")
                and data["buildings"]==len(neighbors)
                and data.get("released")==(plan["access"]=="conditional")
                and data["preset"]=="High" and data["scale"]==1 and data["renderer"]=="forward_plus",
                f"wrong scene, stale geometry or conditions for {name} {mode}")
        keys = data["views"].keys()
        required = {"corner" if name=="main_1801" else "street","front","rear",*rooms}
        if mode=="day":
            required.update(("east","west","roof"))
        require(required<=keys, f"missing {name} {mode} views {sorted(required-keys)}")
        modes[mode] = list(keys)
        for key,report in data["views"].items():
            require(re.fullmatch(r"[a-z0-9_]+",key),"invalid station")
            frame=path/(key+".jpg")
            pose=report["pose"]
            require(len(pose)==7 and all(math.isfinite(v) for v in pose) and 20<pose[-1]<100
                    and report["frames"]>=12 and report["calls"]>0 and report["primitives"]>0 and
                    report["mean_ms"]>0 and report["sha256"]==file_digest(frame) and jpeg_size(frame)==(1920,1080),
                    f"invalid frame {frame}")
            if mode=="day":
                views[key]=pose
                if key in rooms:
                    in_room(rooms[key],pose,plan)
                if key in ("street","front","east","west","rear","roof","approach","threshold"):
                    exterior(plan,pose,neighbors)
            else:
                require(pose==views.get(key),f"unmatched camera {name}/{key}")
    first=[k for k in FIRST if k in views]
    keys=list(dict.fromkeys([*first,*rooms,*views]))
    before=EARLY.get(name,{})
    require(all(k in views and (FOLDER/"before"/(v+".jpg")).is_file() for k,v in before.items()),
            f"missing early view {name}")
    return dict(id=name,title=plan["title"],site=plan["parcel_id"],access=plan["access"],
                street=plan["site"]["frontage"]["street"],story=plan["history"],
                family=plan["archetype"],ring=plan["site"]["footprint"],before=before,keys=keys,
                modes=modes,rooms={k:v["use"] for k,v in rooms.items()},floors=len(plan["floors"]))


def lots(plans):
    receipt=json.loads((SURVEY/"lots.json").read_text())
    require(receipt["streets_sha256"]==file_digest(SURVEY/"streets.json")
            and all(file_digest(ROOT/f)==digest for f,digest in receipt["tools"].items()),
            "stale terrain or lot-audit method")
    require(not receipt["unresolved"] and receipt["boundary"]==plans[0]["site"]["boundary_id"],
            "placement conflicts or stale boundary")
    rows={r["id"]:r for r in receipt["placements"]}
    require(set(rows)=={p["id"] for p in plans},"orphan or missing review placement")
    for p in plans:
        name=p["id"]
        r=rows[name]
        require(not r["issues"] and r["parcel"]==p["parcel_id"] and r["access"]==p["access"] and
                r["floor_clearance_m"][0]>=0,"unresolved placement "+name)
        for suffix in (".json",".assembly.json",".glb"):
            f=OUT/(name+suffix)
            require(file_digest(f)==r["files"][str(f.relative_to(ROOT))],"stale survey acceptance "+name)


def page(plans):
    lots(plans)
    records=[plates(p,plans) for p in plans]
    survey=json.loads((SURVEY/"sites.json").read_text())
    def path(points):
        return "M"+" ".join(f"{x:.1f},{z:.1f}" for x,z in points)
    streets=[(round(road["width_m"],2),path(line)) for road in survey["context_roads"] for line in road["xz"]]
    aoi=json.loads((SURVEY/"boundary.json").read_text())["polygon_xz"]
    with (DOCS/"photos.csv").open(encoding="utf-8") as pack:
        photos={Path(q["file"]).stem:{k:q[k] for k in ("credit","study","sha256","file")}
                for q in csv.DictReader(pack)}
    families=json.loads((SURVEY/"program.json").read_text())["families"]
    for record in records:
        key=record["family"].split("/")[0]
        record["photos"]=families[key]["photos"]
        require(set(record["photos"])<=photos.keys(),"unregistered reference for "+key)
    content=dict(records=records,roads=streets,aoi=path(aoi),photos=photos)
    html=(ROOT/"tools/architecture/puas/downtown.html.in").read_text(encoding="utf-8")
    return html.replace("/* Richmond data */null",json.dumps(content,separators=(",",":")).replace("<","\\u003c"))


def verify(write=False):
    plans=installed()
    result=page(plans)
    if write:
        INDEX.write_text(result,encoding="utf-8")
    require(INDEX.is_file() and INDEX.read_text()==result,"rebuild dated inspection page")
    print("Richmond",len(plans),"surveyed review lots and matched cameras verified")


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true",help="Refresh the local standalone inspection page")
    verify(parser.parse_args().write)
