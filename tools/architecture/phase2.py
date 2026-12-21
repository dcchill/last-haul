"""Migration notes and frame checks for the second reconstruction review."""
import json
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BASE = ROOT/"Documentation/Architecture/phase2"
FROZEN = {"terminal","perimeter","eidolon"}
SHOPS = {"Materials","Medical","RandomGoods","Gunsmith","ArmsDealer","ApparelArmor","FoodEast","FoodWest"}
WHITEOUT = {
    "B04":"Hoist hall", "C04":"Split decontamination", "F06":"Laundry and drying",
    "F07":"Warming shelter", "D04":"Mechanical control", "E02":"Response garage", "G02":"Workshop",
}
SERVICES = {"C01","C02","D03","H01","H02","A00","A03","C00"}
BEND = {
    "ranch":"Extend car shade under existing cross ridge, revise wet room and fit-out",
    "bungalow":"Deep trussed porch, paired sash and private wet room",
    "adobe":"Split roof levels, portal, courtyard returns, buttresses and wet room",
    "cafe":"Curved canopy, booth seating, kitchen pass, range exhaust and staff WC",
    "chapel":"Retain sanctuary tower and lit nave. Add rear service shelter",
}
PROGRAM = {
    "hall":"Paired openings, service entrance and entrance gallery or central daylight roof",
    "trade":"Revised daylight and receiving edge with existing display bays",
    "assembly":"Retain clear social floor, revise rear shelter",
    "shed":"Suspended loading cover and sheltered service exit. Retain marshalling lane",
    "depot":"Suspended freight door canopy and lighting with protected rear exit",
    "hangar":"Paired banks of steel end sash under the bowstring, brace rails and rear service shelter",
}


def intervention(row,land):
    zone,name,title,kind,access=row[:5]
    key=name.split("/")[-1]
    if zone in FROZEN:
        return "excluded","Frozen scene and runtime dependencies","before/"+zone+".json"
    proof=zone+"/README.md"
    if zone=="badlands" and key in land["blocks"]:
        prop=land["blocks"][key]
        use=prop["use"]
        change=BEND.get(use,PROGRAM.get(prop["family"]))
        if use in {"garage","brakes","motors","rescue"}:
            change="Folded glazed motor door with threshold guides and distinct overhead clearance"
        if use in {"plant","repair","avionics","toolroom"}:
            change="Northlight roof with repeated trusses and glazed vertical faces"
        state="reconstructed" if use in {"adobe","bungalow","cafe","plant","repair","avionics","toolroom"} else "revised"
        other="badlands/opposite_after/"+key[6:]+"_opposite.jpg"
        return state,change,other if (BASE/other).is_file() else "badlands/survey_after/"+key[6:]+"_lot.jpg"
    if zone=="everglades":
        if name.startswith("Eden/"):
            return "retained","Existing conservatory, lab or public program. Retain handcrafted EDEN access",proof
        return "revised" if access=="ruin" else "reconstructed","Camp structure, service edge and fittings. Preserve damage and stock",proof
    if zone=="woodlands" and row[17].endswith("cove_building.gd"):
        if title not in {"Barber","Hardware","Old Homestead","Burned Homestead"}:
            return "revised","Reassembled local porch, roof or frontage. "+("Occupied fit-out" if access=="open" else "Retain closure"),proof
        return "retained","Sealed infill or fire ruin. No new entry or stock",proof
    if zone=="whiteout":
        if key in WHITEOUT:
            return "reconstructed",WHITEOUT[key]+". Retain deck coordinates and locks",proof
        if key=="F02":
            return "revised","Adjust linen cart clearance",proof
        if key in SERVICES or key.startswith(("B1-","B2-","B3-")):
            return "revised","Room-specific overhead services or clinical fittings. Retain aisles",proof
        return "retained","Keep authored envelope and room schedule",proof
    if zone=="bunker":
        if key in SHOPS:
            return "revised","Rebuild staff counter for "+title+". Retain service locator",proof
        return "retained","Reserved expansion" if access=="reserved" else "Existing hub service and player inventory",proof
    return "retained",row[16],proof


def extend_coverage(rows,land):
    baseline={f.stem:json.loads(f.read_text())["buildings"] for f in (BASE/"before").glob("*.json")}
    rows[0].extend(["phase2_strategy","phase2_work","phase2_evidence","phase2_review","phase2_prior_program",
                    "phase2_baseline_search","phase2_baseline_loose","phase2_empty","phase2_sources"])
    actions=Counter()
    for row in rows[1:]:
        action,work,proof=intervention(row,land)
        actions[action]+=1
        if not work or not (BASE/proof).is_file():
            raise ValueError(f"Missing Phase 2 evidence for {row[:2]} at {proof}")
        old=baseline.get(row[0],{}).get(row[1],{})
        places=old.get("sources",[])
        loose=sum(s[0]=="surface" for s in places)
        empty=sum(not s[3] for s in places)
        labels=" | ".join(s[0]+" ("+s[1]+")" for s in places)
        review="See regional review and exceptions"
        if action=="excluded":
            review="Frozen. Scene and survey comparison only"
        elif action=="retained":
            review="Unchanged. See regional limits"
        elif row[0]=="whiteout" and row[1] not in WHITEOUT:
            review="Fixture pass only. Full room review pending"
        elif row[0]=="woodlands" and row[4]!="open":
            review="Exterior only. Existing access retained"
        elif row[0]=="badlands":
            review="Lot and typology sample. Close inspection pending for remaining instances"
        row.extend([action,work,"phase2/"+proof,
                    review," | ".join(old.get("rooms",[])) or row[3],len(places)-loose,loose,empty,labels])
    print("Phase 2 coverage",dict(actions))


def evidence(write):
    # Same-camera pairs only. Supplementary views remain separate.
    groups = [
        ("Live survey","before","current"),
        ("River Bend · day","badlands/before","badlands/current"),
        ("River Bend · lots","badlands/survey_before","badlands/survey_after"),
        ("River Bend · opposite approach","badlands/opposite_before","badlands/opposite_after"),
        ("River Bend · dusk","badlands/before_evening","badlands/evening"),
        ("River Bend · night","badlands/before_night","badlands/night"),
        ("Cove","woodlands/baseline","woodlands/lots"),
        ("Blackwater","everglades/before","everglades/current"),
        ("Borealis","whiteout/before","whiteout/after"),
        ("Borealis · sectors","whiteout/survey","whiteout/facades"),
        ("Bunker","bunker/baseline","bunker/current"),
    ]
    for zone in ("badlands","everglades","whiteout","woodlands","bunker"):
        if not (BASE/zone/"README.md").is_file():
            raise ValueError("Missing review for "+zone)
    for d in ["before","current","iteration1","iteration2","survey_before","survey_after",
              "evening","night","before_evening","before_night","opposite_before","opposite_after"]:
        sub=BASE/"badlands"/d
        for shot in json.loads((sub/"cameras.json").read_text()):
            if not (sub/(shot+".jpg")).is_file():
                raise ValueError(f"Missing {d}/{shot}")
    pairs={}
    used=set()
    for group,left,right in groups:
        a=set(f.name for f in (BASE/left).glob("*.jpg"))
        b=set(f.name for f in (BASE/right).glob("*.jpg"))
        if not a or a-b:
            raise ValueError(f"Missing matched frames in {group} {sorted(a-b)[:6]}")
        if left.startswith("badlands/"):
            poses=lambda p: json.loads((BASE/p/"cameras.json").read_text())
            if poses(left)!=poses(right):
                raise ValueError("Camera drift in "+group)
        pairs[group]=[[left+"/"+f,right+"/"+f] for f in sorted(a)]
        used.update(f for pair in pairs[group] for f in pair)
    for path in sorted(BASE.rglob("*.jpg")):
        with path.open("rb") as f:
            header=f.read(2)
            f.seek(-2,2)
            if header!=b"\xff\xd8" or f.read()!=b"\xff\xd9" or path.stat().st_size<3000:
                raise ValueError(f"Invalid frame {path}")
        key=path.relative_to(BASE).as_posix()
        if key not in used:
            pairs.setdefault(str(Path(key).parent.as_posix()),[]).append([key])
    target=BASE/"views.js"
    data="const views = "+json.dumps(pairs,ensure_ascii=False,indent=1)+"\n"
    if write:
        target.write_text(data,encoding="utf-8",newline="\n")
    if not target.exists() or target.read_text(encoding="utf-8")!=data:
        raise ValueError("Stale Phase 2 gallery")
    print("Phase 2",len(used)//2,"pairs,",sum(len(s) for g in pairs.values() for s in g),"frames")
