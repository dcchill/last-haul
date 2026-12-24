"""Check deployed buildings and the live survey, then reproduce the public ledgers.
Python 3.10+, standard library only. Use --write only after reviewing new captures.
"""
from __future__ import annotations

import argparse
import ast
import csv
import io
import json
import math
import re
from collections import Counter, defaultdict
from pathlib import Path

import phase2
import overhaul
from historical import with_phase2
from puas import check as puas

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = ROOT / "Documentation/Architecture"
STANDARD = "ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md"
BEND = ROOT / "data/terrain/river_bend.json"
CATALOG = json.loads((HERE/"catalog.json").read_text())
STREET = ("family","site","stock","use","role","serial","w","d","ceiling","road","paths","walls","parts",
          "columns","bays","site_cuts")
COMMON = ("name","anchor","yaw","floor_y","rooms","furniture","containers")
ROLES = {"provisions","health","utility","linen","personal","service","stock","issue","records","surface"}
DOMESTIC = {"provisions","health","linen","personal","utility","surface"}
BAGS = re.compile(r"duff(el|le)|quick.bag|backpack|suitcase", re.I)


def require(ok, message):
    if not ok:
        raise ValueError(message)


def read(path):
    return json.loads(path.read_text(encoding="utf-8-sig"))


def source_rules():
    # Allow CI to inspect the production fixture library without GIS dependencies.
    tree = ast.parse((ROOT/"tools/maps/badlands/properties.py").read_text())
    return next(ast.literal_eval(s.value) for s in tree.body if isinstance(s,ast.Assign)
                and isinstance(s.targets[0],ast.Name) and s.targets[0].id=="STORAGE")


FIXTURES = source_rules()


def validate_property(key,p,street=True):
    for field in COMMON + (STREET if street else ()):
        require(field in p and p[field] is not None and p[field]!="",f"{key} missing {field}")
    require(p["rooms"] and all(r[0] and r[-5]<r[-3] and r[-4]<r[-2] for r in p["rooms"]),
            f"{key} missing or inverted room")
    if key in ("shade","custody"):
        require(not p.get("searches") and (key=="shade" or "stores" in p["containers"]),
                f"{key} protected storage changed")
        return
    require("stores" not in p["containers"], f"{key} obsolete single supply holder")
    used,roles = set(),[]
    for s in p.get("searches",[]):
        index = s.get("index",-1)
        require(type(index) is int and 0<=index<len(p["furniture"]) and index not in used,
                f"{key} invalid or duplicated fixture {index}")
        used.add(index)
        kind,x,z,angle,*_ = p["furniture"][index]
        role = s.get("role")
        require(role in ROLES and not BAGS.search(kind),f"{key} unjustified fallback to {kind}")
        roles.append(role)
        require(any(r[0]==s.get("room") and r[-5]<=x<=r[-3] and r[-4]<=z<=r[-2] for r in p["rooms"]),
                f"{key} {kind} wrong room")
        a,y,b = s["at"]
        u,v = s["stand"]
        dx,dy,dz = s["size"]
        require(all(math.isfinite(j) for j in (a,y,b,u,v,dx,dy,dz)) and min(dx,dy,dz)>0 and y>0,
                f"{key} invalid placement bounds")
        require(math.dist((a,y,b),(u,1.57,v))<2.2,f"{key} outside interaction range")
        co,si = math.cos(math.radians(angle)), math.sin(math.radians(angle))
        left,front = (a-x)*co-(b-z)*si,(a-x)*si+(b-z)*co
        if role=="surface":
            height = {"camp_table":.70,"dining_table":.765}.get(kind)
            require(height==y and abs(left+.30)<.001 and abs(front-.08)<.001 and dx<=.3 and dz<=.26,
                    f"{key} unsupported or occupied surface on {kind}")
        else:
            matches = kind in FIXTURES.get(role,()) or (role,kind) in {
                ("utility","laundry_basket"),("personal","nightstand")}
            require(matches and dz<=.15 and y<=1.12 and abs(left)<1.13 and -.21<front<1.68,
                    f"{key} wrong compartment or handle for {kind}")
            require(abs(u-a-si*.64)<.002 and abs(v-b-co*.64)<.002,
                    f"{key} blocked side of {kind}")
    require(len(roles)-roles.count("surface")>=2,f"{key} missing distributed storage")
    if p.get("family")=="house":
        require(set(roles)==DOMESTIC,f"{key} incomplete house program")
        require({"Bedroom","Bathroom","Living kitchen"}<={r[0] for r in p["rooms"]},
                f"{key} house has no private or wet service rooms")
    if street:
        cuts=p["site_cuts"]
        for x,z,w,d in cuts+p["columns"]:
            require(all(math.isfinite(n) for n in (x,z,w,d)) and min(w,d)>0,
                    f"{key} invalid support or forecourt obstacle")
        require(len(set(map(tuple,cuts)))==len(cuts),f"{key} repeated site obstruction")
        if p["family"]=="house":
            require(len(cuts)>=dict(adobe=7,ranch=3,bungalow=1)[p["use"]],f"{key} unbaked site obstruction")
        if p["use"]=="cafe":
            require("Staff WC" in {r[0] for r in p["rooms"]},f"{key} missing staff room")
            require(any(w[0]=="z" and w[5]==-1 and any(c<0 and lo>=2.54 and hi>lo for c,_,lo,hi,_ in w[6])
                        for w in p["walls"]),f"{key} obstructed range hood")
        require(len({bay["side"] for bay in p["bays"]})==len(p["bays"]),f"{key} duplicated projection")
        require(len(p["bays"])<=2 and len(p["rooms"])>len(p["bays"]),f"{key} unsupported wing")
        for bay in p["bays"]:
            require(any(abs(r[-2]-bay["z"])<.001 and r[-5]<bay["x"]<r[-3] for r in p["rooms"]),
                    f"{key} wing has no room")
        for r in p["furniture"]:
            require(len(r)>=4,f"{key} invalid furniture record")


def items(sources):
    counts = Counter()
    for row in sources:
        if row[0]=="surface":
            counts[row[1]]+=row[3]
        else:
            for item,n in row[3]:
                counts[item]+=n
    return counts


def validate_bend(land):
    old = read(OUT/"before/river_sites.json")
    for field in old.keys()-{"blocks","buildings"}:
        require(old[field]==land[field],f"Review changes to {field}")
    require("river_raid.gd" in (ROOT/"scenes/maps/badlands/badlands.tscn").read_text(),
            "Obsolete Badlands generator wired into Operations")
    signatures = {}
    for group in ("blocks","buildings"):
        require(old[group].keys()==land[group].keys(),f"Missing migration for {group}")
        for key,p in land[group].items():
            validate_property(key,p,group=="blocks")
            original=old[group][key]
            for field in ("site","anchor","floor_y","yaw","stock","role","family","use"):
                require(original.get(field)==p.get(field),f"{key} changed {field}")
            fixed = dict(original["containers"])
            if key!="custody":
                fixed.pop("stores",None)
            require(p["containers"]==fixed,f"{key} cargo holder changed")
            if group=="blocks":
                sig = json.dumps([p["rooms"],p["furniture"],p["bays"]])
                require(sig not in signatures,f"{key} duplicates {signatures.get(sig)}")
                signatures[sig]=key
    for path in ("scripts/world/whiteout/fitout.gd","scripts/world/badlands/records.gd"):
        require(not re.search(r'(?:cabinet|box)\s*=\s*"duff[el]{2}_bag"',(ROOT/path).read_text()),
                f"Generic supply fallback in {path}")
    rooms=(ROOT/"scripts/world/whiteout/program.gd").read_text()
    require(not re.search(r':\s*\[\s*"duff[el]{2}_bag"',rooms),"Generic department bag")


def checked_surveys(zone,land):
    a,previous,baseline,b = [read(stage/(zone+".json")) for stage in
                             (OUT/"before",OUT/"after",phase2.BASE/"before",phase2.BASE/"current")]
    if zone in phase2.FROZEN:
        require(baseline==b,f"{zone} protected survey changed")
    require(baseline["exterior"]==b["exterior"],f"{zone} exterior stock changed")
    for report in (a,previous,baseline,b):
        for field in ("scene","seed","active","starts","exits","items"):
            require(a[field]==report[field],f"{zone} changed {field}")
        require(a["buildings"].keys()==report["buildings"].keys(),f"{zone} missing building migration")
        everything=report["exterior"]+[s for v in report["buildings"].values() for s in v["sources"]]
        require(items(everything)==Counter(report["items"]),f"{zone} unaccounted items")
        require(sum(s[0]=="surface" for s in everything)==report["loose"],f"{zone} invalid loose count")
        require(len(everything)==report["searches"]+report["loose"],f"{zone} invalid container count")
    for name,r in b["buildings"].items():
        prior=a["buildings"][name]
        check = f"{zone} {name}"
        start=baseline["buildings"][name]
        for field in ("title","scene","access","at"):
            require(start[field]==r[field],f"{check} changed {field}")
        # A moved cabinet must keep the same table, contents, lock and order.
        schedule=lambda v:[s[:2]+s[3:] for s in v["sources"]]
        require(schedule(start)==schedule(r),f"{check} source schedule changed")
        require(r["title"] and r["scene"] and prior["at"]==r["at"],f"{check} missing identity")
        require(items(prior["sources"])==items(r["sources"]),f"{check} property allocation changed")
        locked=lambda v:[s[:5] for s in v["sources"] if len(s)==5 and s[4]]
        require(locked(prior)==locked(r),f"{check} locked supply changed")
        if zone=="badlands":
            key=name.split("/")[-1]
            p=land["blocks"].get(key) or land["buildings"].get(key)
            if p:
                require([t[0] for t in p["rooms"]]==r["rooms"],f"{check} stale room bake")
                expected=len(p["containers"])+sum(s["role"]!="surface" for s in p.get("searches",[]))
                require(sum(s[0]!="surface" for s in r["sources"])==expected,f"{check} stale trigger count")
        if len(r["sources"])==1 and BAGS.search(r["sources"][0][0]):
            require((zone,name)==("eidolon","Buildings/Eidolon Substructure/Level0/S0_4_4"),
                    f"{check} lone bag requires explicit justification")
    if zone=="badlands":
        for n in (163,164):
            name=f"Districts/block_{n}"
            sources=b["buildings"][name]["sources"]
            require(len(sources)>=5 and sum(bool(s[3]) for s in sources)>=3,f"house {n} collapsed")
        require(b["probes"]==b["searches"]-41+b["loose"],"missing Badlands approach proofs")
    elif zone=="woodlands":
        require(b["searches"]==b["loose"]==0 and sum(r.get("supports",0) for r in b["buildings"].values())>=25,
                "Cove exploration policy or inventory changed")
    else:
        probes=b["searches"]-11 if zone=="whiteout" else b["loose"]-a["loose"]
        require(b["probes"]==probes and probes>0,f"{zone} missing physical checks")
    return a,b

def location(zone,name,r,land):
    title = r["title"]
    kind = Path(r["scene"]).stem
    access = r["access"]
    rooms = r["rooms"]
    result = "reviewed"
    note = ""
    if zone=="badlands":
        k = name.split("/")[-1]
        p = land["blocks"].get(k) or land["buildings"].get(k)
        if not p:
            return "service yard","exterior",rooms,"retained","Field supplies, salvage or transport. No occupied shell."
        if k=="shade":
            return "dispatch shade","open canopy",rooms,"retained","Outdoor field records. No indoor allocation."
        if k=="custody":
            return "isolation intake",access,rooms,"protected","Locked isolation case and custody progression."
        if "family" in p:
            return p["family"]+"/"+p["use"],"open",rooms,"refitted","Occupied street plan. One property budget."
        return p["role"],"open",rooms,"refitted","Authored landmark and evidence retained. Supply follows fitted furniture."
    if zone=="woodlands":
        if title=="Covered Market":
            return "map alias","label",[],"alias","Chart alias for Valley/Small Town. Count the building once."
        if title.endswith("Station 07"):
            return "survey station","open",["operations"],"protected","Approved Station 07 office. Four separate insertion posts."
        if kind=="cove_crossings":
            return "infrastructure","exterior",[],"retained","Bridge, closure or yard. No interior."
        if kind=="campus":
            school=(ROOT/"scripts/world/terrain/school/layout.gd").read_text()
            rooms=re.findall(r'\[[-\d.,]+\[[\d,.-]+\],"([^"]+)"',school)
            require(len(rooms)==11,"unregistered school program")
            return "elementary school","open",rooms,"protected","JCC school, shared hall and service spaces."
        if kind!="cove_building":
            return kind,"authored site",[title],"retained","Unique valley structure. Entrance and service limits follow its authored survey."
        if access=="open":
            rooms = {"Farmhouse":["kitchen","parlor","stairs","bedroom","single room","washroom","work porch","sleeping porch"],
                     "Potter House":["pottery bench","sleeping alcove"],
                     "Hay Barn":["implements","livestock bays","hayloft"],"Cove Diner":["dining","cook line"],
                     "General Store":["customer floor","checkout"],"Pharmacy":["counter","shelves"]}.get(title,["one room dwelling"])
        return title,access,rooms,"refitted","Exploration only. "+("Indoor fittings reserved." if access=="open" else "No player interior.")
    if zone=="whiteout":
        return title,"access controlled",rooms,"refitted","Room-specific fixtures, department quota and credential chain."
    if zone=="eidolon":
        if "/Level" in name:
            note="Sector within a shared envelope. Existing rooms, supplies and access remain in service."
        elif rooms:
            note="Authored circulation structure. Retain clear spans and through access."
        else:
            note="Campus parent. Room programs and ordinary searches are listed by sector."
    if name.endswith("/S0_4_4") and zone=="eidolon":
        note="Travel bag abandoned in a single substructure sector. Other sectors have independent stock."
    if name.endswith("/Porch"):
        return "porch","exterior",rooms,"retained","Subassembly belongs to the parent house."
    if access=="ruin":
        note="Authored ruin. Keep the exposed shelter and existing access."
    if not rooms and not note:
        note="Utility or exterior assembly without a registered indoor volume."
    details = r.get("detail",[])
    if details and any(details[:3]):
        result = "refitted"
        note += f" {details[0]} exterior openings, {details[1]} window pairs, {details[2]} door frames."
    elif not note:
        note="Existing authored shelter and stock."
    if not r["sources"]:
        note += " No local allocation."
    return kind,access,rooms,result,note.strip()


def numbers(r):
    sources = r["sources"]
    loose = sum(s[0]=="surface" for s in sources)
    return [len(sources)-loose,loose,sum(items(sources).values())]


# A successful draw in scripts/raid/ar_supply.gd uses just one of these
# existing sources. Keep the physical count and the normal table audit intact.
OPTIC_SOURCES = {
    ("badlands","Districts/command"): ("bl_west", ("Steel Locker","Crate Mil"), "Sentinel in the steel locker or military crate"),
    ("badlands","Districts/custody"): ("bl_isolation", ("Intake",), "either sight in locked Intake"),
    ("everglades","Buildings/Warehouse/Gulf Cold Storage"): ("high_security", ("Sealed Depot Container",), "Sentinel in the sealed depot container"),
    ("whiteout","B2-04"): ("high_security", ("military locker",), "Sentinel in a military locker"),
    ("whiteout","B2-08"): ("high_security", ("military locker",), "Sentinel in a military locker"),
    ("whiteout","B2-09"): ("wo_restricted", ("research case",), "either sight in a research case or Sentinel on a contract guard"),
    ("whiteout","C01"): ("wo_restricted", ("research case",), "either sight in a research case"),
    ("whiteout","E01"): ("high_security", ("military locker",), "Sentinel in a military locker or on a contract guard"),
    ("whiteout","B03"): ("", (), "either sight on the Overseer"),
}


def habitat_neighbors(rows):
    """Record the closest surveyed exterior within wake range, without adding
    fictional buildings or changing site classifications and loot totals."""
    cfg=read(ROOT/"data/wildlife.json")
    for zone,region in cfg["regions"].items():
        positions={}
        for row in rows[1:]:
            if row[0]==zone and row[15]!="alias":
                point=ast.literal_eval(row[18])
                positions[row[1]]=(row,(point[0],point[-1]))
        require(positions,f"No exterior survey for {zone}")
        names=set()
        for name,kind,x,z in region["sites"]:
            require(name not in names and kind in cfg["habitats"],f"Invalid habitat {zone}/{name}")
            names.add(name)
            row,point=min(positions.values(),key=lambda pair:math.dist(pair[1],(x,z)))
            distance=math.dist(point,(x,z))
            if distance<=cfg["limits"]["wake_m"]:
                row[16]+=f" Nearest surveyed site to outdoor wildlife habitat {name} ({distance:.0f} m between origins)."


def ledgers(land):
    rows=[["map","instance","title","archetype","access","before_volumes","program","before_search","before_loose",
           "before_quantity","after_search","after_loose","after_quantity","locks","supports","status","scope","source","position"]]
    summary=[["map","survey_records","refitted","retained_or_protected","chart_alias","unclassified",
              "before_search","after_search","before_loose","after_loose","aim_probes","starts","exits","seed"]]
    catalog=[["map","archetype","instances","rooms_or_functions"]]
    extra=[["map","structure","source","policy"]]
    for zone,reg in CATALOG.items():
        for attr in ("region","folder","program","loot","sources"):
            require(reg.get(attr),f"{zone} missing {attr}")
        for source in reg["sources"]:
            require((ROOT/source).is_file(),f"Missing generation path {source}")
        for rel in reg.get("structures",[]):
            path=Path("scenes/maps")/reg["folder"]/rel
            nodes=re.findall(r'\[node name="([^"]+)"[^\n]*parent="\."', (ROOT/path).read_text())
            for node in nodes:
                if zone=="eidolon" and node in ("Eidolon HQ","Eidolon R&D","Security Operations","Eidolon Substructure","Substructure Access"):
                    continue
                extra.append([zone,node,path.as_posix(),"Authored site or exterior group. Retain its existing allocation."])
        if zone=="bunker":
            scene="scenes/maps/bunker/bunker_greybox.tscn"
            markers=[s for s in (ROOT/scene).read_text().split("[node ")[1:] if 'parent="Markers"' in s and "metadata/accessible" in s]
            require(bool(markers),"Missing bunker service register")
            for marker in markers:
                name=marker.split('"')[1]
                kind=re.search(r'metadata/kind = "([^"]+)"',marker)[1]
                access="open" if "metadata/accessible = true" in marker else "reserved"
                pos=re.search(r'metadata/footprint = (.+)',marker)[1]
                rows.append([zone,"Markers/"+name,name,kind,access,1,kind,0,0,0,0,0,0,0,0,"protected",
                    "Non-raid hub. Keep service inventories, stash, expansion and locks.",scene,pos])
            summary.append([zone,len(markers),0,len(markers),0,0,0,0,0,0,0,0,0,"persistent"])
            continue
        old,new=checked_surveys(zone,land)
        if zone=="badlands":
            for s in land["stops"]:
                extra.append([zone,s[0],"data/terrain/river_bend.json","Independent roadside kit. Outside property budgets."])
        if zone=="woodlands":
            zone_source=(ROOT/"scripts/world/zone_woodlands.gd").read_text()
            require("for insertion in insertions:" in zone_source,"Resurvey insertion posts")
            for i in range(new["starts"]):
                extra.append([zone,f"Survey post {i+1}","scripts/world/terrain/cove_station.gd","Survey marker and dispatch board. No raid inventory."])
        status=Counter()
        for name,r in sorted(new["buildings"].items()):
            prior=old["buildings"][name]
            kind,access,rooms,state,reason=location(zone,name,r,land)
            relocated=numbers(r)[1]-numbers(prior)[1]
            if relocated:
                state="refitted"
                reason+=f" {relocated} additional loose placements from existing stock."
            if (zone,name) in OPTIC_SOURCES:
                table,holders,_=OPTIC_SOURCES[zone,name]
                for holder in holders:
                    require(any(len(s)==5 and s[1]==table and s[0].endswith(holder)
                                and (table!="bl_isolation" or s[4]) for s in r["sources"]),
                            f"{zone}/{name} missing optic source {holder}")
            require(kind and access and reason and state in {"refitted","protected","retained","reviewed","alias"},f"{name} unclassified")
            status[state]+=1
            src=r["scene"].removeprefix("res://")
            if zone=="woodlands" and r["title"].endswith("Station 07"):
                src="scripts/world/terrain/cove_station.gd"
            require((ROOT/src).is_file(),f"missing scene or generator {src}")
            rows.append([zone,name,r["title"],kind,access,len(prior["rooms"])," | ".join(rooms),
                *numbers(prior),*numbers(r),sum(s[4] for s in r["sources"] if len(s)==5),r.get("supports",""),
                state,reason,src,r["at"]])
        summary.append([zone,sum(status.values()),status["refitted"],status["protected"]+status["retained"]+status["reviewed"],
                        status["alias"],0,old["searches"],new["searches"],old["loose"],new["loose"],new["probes"],
                        new["starts"],new["exits"],new["seed"]])
    require(OPTIC_SOURCES.keys() <= {(r[0],r[1]) for r in rows[1:]}, "Missing AR supply site")
    typology=defaultdict(list)
    for row in rows[1:]:
        if row[15]!="alias":
            typology[(row[0],row[3])].append(row[6])
    for (zone,kind),records in sorted(typology.items()):
        catalog.append([zone,kind,len(records)," | ".join(sorted({s for r in records for s in r.split(" | ") if s}))])
    prior=read(OUT/"before/river_sites.json")
    rows[0].extend(["previous_holder","installed_storage"])
    for row in rows[1:]:
        key=row[1].split("/")[-1]
        original=prior["blocks"].get(key,prior["buildings"].get(key)) if row[0]=="badlands" else None
        if not original:
            row.extend(["",""])
            continue
        p=land["blocks"].get(key,land["buildings"].get(key))
        installed=[s["room"]+" / "+p["furniture"][s["index"]][0] for s in p.get("searches",[])]
        row.extend([original["containers"].get("stores","")," | ".join(installed)])
    phase2.extend_coverage(rows,land)
    overhaul.extend_coverage(rows,extra)
    for row in rows[1:]:
        source=OPTIC_SOURCES.get((row[0],row[1]))
        if source:
            row[16]+=f" Shared raid allocation can place {source[2]}."
        if row[0]=="bunker" and row[3]=="quarters":
            row[-3:]=["Optional field case and restored stations. No generated stock",
                      "../Replayability/Bunker.md",
                      "Aisle and close view inspected. Other player layouts open" if row[4]=="open"
                      else "Expansion retained. Player placement review open"]
    habitat_neighbors(rows)
    puas.extend_coverage(rows)
    return {"coverage.csv":rows,"summary.csv":summary,"archetypes.csv":catalog,"structures.csv":extra}


def scene_ledger():
    folder = ROOT/"scenes/maps"
    index={reg["folder"]:z for z,reg in CATALOG.items()}
    require(set(index)=={d.name for d in folder.iterdir() if d.is_dir()},"Unregistered map folder")
    states=dict(re.findall(r'"(\w+)": MapState\.(ACTIVE|FROZEN)',(ROOT/"scripts/raid/raid.gd").read_text()))
    require(set(states)==CATALOG.keys()-{"bunker"},"Zone registry needs a coverage review")
    rows=[["map","availability","file","purpose","direct_rooms","direct_search","direct_loose"]]
    for base in (folder,ROOT/"scenes/tools"):
        for path in sorted(base.rglob("*.tscn")):
            rel=path.relative_to(base)
            zone=index[rel.parts[0]] if base==folder else "tools"
            state=states.get(zone,"hub" if zone=="bunker" else "preview")
            kind=rel.parent.name if len(rel.parts)>2 else state if zone=="tools" else "entry"
            source=path.read_text(encoding="utf-8")
            counts=Counter()
            for script,id_ in re.findall(r'/map/(map_\w+)\.gd" id="([^"]+)"',source):
                counts[script]+=source.count(f'script = ExtResource("{id_}")')
            rows.append([zone,state,path.relative_to(ROOT).as_posix(),kind,counts["map_room"],
                         counts["map_container"]+counts["map_catalog_container"],counts["map_loose"]])
    return rows


def historical():
    data=read(ROOT/"data/terrain/badlands_plan.json")
    rows=[["retired_plan_id","district","role","plan","xyz","angle","open","old_stores","new_stores","independent_courier"]]
    seen=set()
    require(len(data["units"])==len(data["rooms"]),"Owens fixtures missing")
    for u,r in zip(data["units"],data["rooms"]):
        site,role,x,y,z,_,_,_,angle,opened=u
        home=role in {"Cottage","Duplex","Home","Trailer"}
        if home and opened:
            require({"fridge","bathroom_cabinet","dresser","nightstand","shelf_metal"}<={f[0] for f in r["fittings"]},
                    f"{r['id']} incomplete furniture")
        rows.append([r["id"],data["sites"][site][0],role,r["style"],[x,y,z],angle,opened,int(opened),
                     (5 if home else 1) if opened else 0,int(opened and site not in seen)])
        if opened:
            seen.add(site)
    return rows


def policies():
    def evidence_path(path):
        path=path.resolve()
        if path.is_relative_to(OUT/"phase2"):
            return phase2.BASE/path.relative_to(OUT/"phase2")
        return path

    for name in ("AGENTS.md","Documentation/world-generation.md","Documentation/"+STANDARD):
        source=(ROOT/name).read_text(encoding="utf8")
        require("last-haul-architecture/SKILL.md" in source and "references/quality-gate.md" in source,
                f"Missing architecture skill or quality gate in {name}")
    approved = ROOT/"Documentation/Environment/Photoreal/Woodlands/Pass"
    for path in (ROOT/"AGENTS.md", ROOT/"Documentation"/STANDARD,
                 ROOT/"Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md",
                 ROOT/"Documentation/Environment/STANDARD.md", ROOT/".agents/skills/last-haul-architecture/SKILL.md"):
        links = re.findall(r'\]\(([^)]+)\)', path.read_text(encoding="utf8"))
        require(any((path.parent/link.split("#")[0]).resolve() in
                    {approved/"README.md", approved/"index.html"} for link in links),
                f"{path.name} missing approved Woodlands regional comparison")
    for source in (HERE/"instructions.txt").read_text().splitlines():
        path=ROOT/source
        body=path.read_text(encoding="utf-8")
        links=re.findall(r'\]\(([^)]+)\)',body)
        require(any(STANDARD in link and (path.parent/link).resolve()==ROOT/"Documentation"/STANDARD for link in links),
                f"{source} missing mandatory standard")
        for link in links:
            if "Architecture/" in link or "last-haul-architecture/" in link:
                require(evidence_path(path.parent/link.split("#")[0]).exists(),f"Broken {link} from {source}")
    for path in (ROOT/"Documentation"/STANDARD,OUT/"README.md",OUT/"phase2/README.md",
                 *(OUT/"phase2"/file.relative_to(phase2.BASE) for file in phase2.BASE.glob("*/README.md"))):
        for link in re.findall(r'\]\(([^)]+)\)',evidence_path(path).read_text(encoding="utf-8")):
            if not link.startswith(("https://","http://","#")):
                require(evidence_path(path.parent/link.split("#")[0].replace("%20"," ")).exists(),f"Broken {link} from {path.name}")


def evidence():
    def check(path):
        require(path.is_file() and path.stat().st_size>3000,f"Missing capture {path}")
        with path.open("rb") as f:
            require(f.read(2) in (b"\xff\xd8",b"\x89P"),f"Expected screenshot {path}")
    for stage in ("day","evening","night"):
        views=read(OUT/stage/"cameras.json")
        for name in views:
            check(OUT/stage/(name+".jpg"))
        for n in (103,108,150,161,162,163,164):
            for view in (["street","entry","front","rear","flank","oblique","roof","lounge"] if stage=="day" else ["street"]):
                require(f"{n}_{view}" in views,f"Missing {stage} {n} {view}")
    for zone in CATALOG.keys()-{"badlands","bunker"}:
        for stage in ("before","after","evening","night"):
            for view in ["approach","door","room"]+(["front","rear","flank","roof"] if stage=="after" else []):
                check(OUT/stage/f"{zone}_{view}.jpg")
    for path in (OUT/"before").glob("*.jpg"):
        check(path)
        check(OUT/"after"/path.name)
    for filename in ("captures.json","fronts.json"):
        log=read(OUT/"bunker"/filename)
        require(not log["capture_failures"] and not log["failures"],"Rejected bunker capture")
    for name in ("Floor1_Top","Floor2_Top","HallEntrance","StartingRoom","SurfaceReturn","UpperBalcony","Materials_Hall"):
        check(OUT/"bunker"/(name+".jpg"))
    replay=OUT.parent/"Replayability"
    require((replay/"Bunker.md").is_file(),"Missing field case placement notes")
    for name in ("before_approach","before_near","after_approach","after_near","side","unlit_near"):
        check(replay/"case"/(name+".jpg"))
    for name in ("RandomGoods","Materials","Medical","ApparelArmor","ArmsDealer","Gunsmith","FoodEast","FoodWest"):
        for position in ("Front","Counter"):
            check(OUT/"bunker"/(position+"_"+name+".jpg"))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true",help="Rebuild the ledgers after a fresh survey")
    parser.add_argument("--phase2-from",metavar="COMMIT",help="Fill absent Phase 2 evidence from Git in a temporary directory")
    args=parser.parse_args()
    with with_phase2(args.phase2_from):
        verify(args)


def verify(args):
    puas.verify()
    land=read(BEND)
    validate_bend(land)
    tables=ledgers(land)
    tables["scenes.csv"]=scene_ledger()
    tables["retired_owens.csv"]=historical()
    evidence()
    phase2.evidence(args.write and not args.phase2_from)
    for name,rows in tables.items():
        handle=io.StringIO()
        csv.writer(handle,lineterminator="\n").writerows(rows)
        path=OUT/name
        if args.write:
            path.write_text(handle.getvalue(),encoding="utf-8",newline="\n")
        require(path.exists() and path.read_text(encoding="utf-8")==handle.getvalue(),f"Stale ledger {name}")
        print(name,len(rows)-1)
    files={d:sorted(p.stem for p in (OUT/d).glob("*.jpg"))
           for d in ("before","after","day","evening","night","bunker")}
    index=OUT/"captures.js"
    data="const captures = "+json.dumps(files,indent=2)+"\n"
    if args.write:
        index.write_text(data,encoding="utf-8",newline="\n")
    require(index.is_file() and index.read_text()==data,"Stale screenshot index")
    print(sum(map(len,files.values())),"screenshots")
    policies()
    print("Validated map coverage, room programs, placements, protected inventory, seed parity and capture index.")


if __name__=="__main__":
    main()
