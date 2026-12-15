"""Reconcile the two runtime traversals. A missing asset, reference or shot is fatal."""
import ast
import csv
import json
import re
import struct
import sys
from collections import Counter
from pathlib import Path
sys.dont_write_bytecode = True
from families import AREAS, BY_ID, FLEET, GROUND, NEUTRAL, SPECIAL, TREE, WITNESS

ROOT = Path(__file__).resolve().parents[4]
D = ROOT/"Documentation/Woodlands/fidelity"
S = "res://scripts/world/terrain/"
C = "res://assets/terrain/cove/"
BEFORE, AFTER = [json.loads((D/k/"census.json").read_text()) for k in ("before","after")]
LANG = ("silhouette","construction","edges_shading","materials","close_range","context","integration","efficiency")
refits = next(ast.literal_eval(n.value) for n in ast.parse(Path(__file__).with_name("workshop.py").read_text(encoding="utf-8")).body
              if isinstance(n,ast.Assign) and n.targets[0].id=="REWORK")
REVIEW = json.loads((Path(__file__).with_name("review.json")).read_text(encoding="utf-8"))
ANGLES = json.loads((D/"near/angles.json").read_text()) if (D/"near/angles.json").exists() else {}
EVIDENCE = set()


def checks(key,role="asset"):
    # Only adjudicated rows may pass. Each issue below overrides a specific gate.
    result = {k:"pass" for k in LANG}
    if key=="station_shade":
        for gate in LANG[:6]:
            result[gate] = "not applicable | shadow-only proxy with no visible surfaces"
    if key.startswith("tree_") and key.endswith("_1"):
        result["close_range"] = "not applicable | distance replacement outside the full-tree band"
    if role=="lettering":
        for gate in ["construction","edges_shading"]:
            result[gate] = "not applicable | printed letter face, mounting reviewed under the sign support"
    if key not in REVIEW["inspected"]:
        result["close_range"] = "fail | Inspect in context and record the assessment."
    if key in REVIEW["pending"]:
        result["close_range"] = "fail | "+REVIEW["pending"][key]
    for issue in REVIEW["issues"]:
        if key in issue["ids"]:
            for k in issue["gates"]:
                assert k in LANG
                result[k] = "fail | "+issue["action"]
    return result


def siteviews(lot):
    key = lot.lower().replace(" ","_")
    views = [] if lot=="Station07" else [key]
    return list(dict.fromkeys(views+WITNESS.get(lot,"").split()))


def evidence(views=(),obj=None):
    pair = {}
    for stage in ("before","after"):
        files = [f"{stage}/{name}.jpg" for name in views]
        if obj and obj!="station_shade" and (stage=="after" or obj in legacy):
            files.extend(f"{stage}/object_{obj}_{i}.jpg" for i in range(2))
        if stage=="after" and obj in ANGLES:
            files.append(f"near/{obj}.jpg")
        assert files, (obj,stage)
        EVIDENCE.update(files)
        pair[stage] = files
    return pair


def record(key,path,family,variant,priority,role,owner,dependencies,spawn,issue,action,status,proof,gates):
    return dict(id=key,path=path,family=family,variant=variant,priority=priority,visibility=role,
                ownership=owner,dependencies=dependencies,spawn=spawn,baseline_issue_or_retention_reason=issue,
                treatment=action,disposition=status,evidence=proof,criteria=gates,
                acceptance="open" if any(v.startswith("fail") for v in gates.values()) else "reviewed")


legacy = {Path(k).stem for k in BEFORE["assets"]}
def asset(key):
    name = Path(key).stem
    family,issue,action = BY_ID[name]
    before = BEFORE["assets"].get(key)
    after = AFTER["assets"][key]
    owner = "Woodlands"
    dependency = "Static detail. No interaction, animation or save state. Existing site solids remain authoritative."
    variant = name
    status = "rebuild"
    priority = "P1"
    role = "near scenery"
    if key.startswith("res://"):
        placements = after["placements"]
        if name in {"used_bandage_wrapper","flattened_grass_patch"}:
            (original,),(revised,) = before["placements"],placements
            assert original[:2]==revised[:2]==["Quarantine Zone",False]
            assert original[2].split("O:")[0]==revised[2].split("O:")[0]
            def position(entry):
                return ast.literal_eval(entry[2].split("O: ")[1].rstrip("]"))
            shift = [y-x for x,y in zip(position(original),position(revised))]
            expected = (0,-0.008,-0.30) if name=="used_bandage_wrapper" else (0,-0.005506,0)
            assert all(abs(x-y)<0.00001 for x,y in zip(shift,expected)),shift
        else:
            assert placements==before["placements"],key
        assert max(abs(x-y) for x,y in zip(after["size"],before["size"]))<0.001,key
        assert all(m and m in AFTER["finishes"] and f==22 and ("CNR"==t or m in ("transfer","endgrain"))
                   for m,t,f in after["surfaces"]),key
        source = C+"valley_props.glb#"+name
        owner = "Shared source retained. Local render override."
        spawn = dict(source=key,count=len(placements),by_lot=dict(Counter(p[0] for p in placements)),
                     blocking=sum(p[1] for p in placements),reference="assets/"+key+"/placements")
        dependency = "Source AABB and pivot retained. Static copy, blocking flag per placement. Station props inherit their parent transforms."
        if name in {"used_bandage_wrapper","flattened_grass_patch"}:
            spawn["placement_edit"] = ("Clear the edge of the aid case by 30 cm and lower the paper by 8 mm."
                if name=="used_bandage_wrapper" else "Seat on the local height sample plus 3 mm beside the queue rail.")
        if name in refits and name not in ("wheel_chocks","sharps_container","discarded_disposable_glove"):
            status = "substantially refine"
            action = refits[name].capitalize()+". Rework retained geometry and reassign physical finishes."
        if name in FLEET:
            source = key
            status = "substantially refine"
            owner = "Shared original geometry. Woodlands material overrides only."
            dependency = "Native part transforms and material slots. Scenery only. Source collision envelope and original blocking flag."
            assert after["triangles"]==before["triangles"],key
            assert len(after["surfaces"])==len(before["surfaces"]),key
            assert all(slot.startswith("fleet_") or slot in ("sills","corroded") for slot,_,_ in after["surfaces"]),key
            priority,role="P0","scenic vehicle"
        elif max(after["size"])<0.45:
            priority,role="P2","small dressing at hand or ground height"
        views = siteviews(placements[0][0])
    elif key.startswith("station_"):
        status = "already passes"
        source = C+"station.glb#"+name.removeprefix("station_")
        spawn = dict(count=1,reference="Station07/DispatchOffice/"+name.removeprefix("station_"))
        assert after==before,key
        priority = "P0"
        role = "shadow caster" if name=="station_shade" else "office interior"
        views = siteviews("Station07")
    elif key.startswith(("ground_","tree_")):
        tree = key.startswith("tree")
        i = int(key.split("_")[1])
        source = S+"cove_plants.gd#"+("trees" if tree else "ground")
        variant = TREE[i]+(" far" if key.endswith("_1") else " full") if tree else GROUND[i]
        status = "substantially refine"
        spawn = dict(reference=S+"dem_terrain.gd#"+("_trees_in + _plan_trees" if tree else "_plan_grass + add_regrowth"),
                     species=i,count="streamed by terrain tile")
        dependency = "Existing tree collision from _trees_in. Ground cover has no gameplay collision. Existing density, seed, rotation and reach."
        views = ["forest","understory","east","north","south","water"]
        priority,role = "P0","streamed MultiMesh"
    else:
        source = C+key.split("/")[0]+".glb#"+name
        entries = AFTER["fittings"][key]
        spawn = dict(count=len(entries),by_lot=dict(Counter(p[0] for p in entries)),reference="fittings/"+key)
        views = [NEUTRAL.get(name,"logs")]+siteviews(entries[0][0])
        if name in ("console","infeed","roll","drive","exchange","scrubber","exhaust"):
            priority,role = "P0","equipment"
    out = record(name,source,family,variant,priority,role,owner,dependency,spawn,issue,action,status,
                 evidence(list(dict.fromkeys(views)),name),checks(name))
    out["census_key"] = key
    for stage,data in (("before",before),("after",after)):
        out[stage] = dict(triangles=data["triangles"],size_m=data["size"],surfaces=data["surfaces"]) if data else "part of procedural site assembly"
    return out


def group(data):
    result = {}
    for call,counts in data["modules"].items():
        result.setdefault(call.partition(":")[0],{})[call] = counts
    return result


def assembly(key,base,final):
    script,method = key.split("/")
    area = script.removeprefix("cove_").removesuffix(".gd")
    family,issue,action = AREAS[area]
    action = SPECIAL.get(method,action)
    status = "substantially refine"
    if method in ("bench","_roller_line","_log","strip_light","_bale"):
        status = "rebuild"
    stable = {
        "construct":"Existing slab and floor thickness, site elevations and footprints tied to terrain.",
        "_inside":"Signed-off dispatch fittings and authored overhead lamp remain coordinated with the office.",
        "_mural":"Existing lettering follows the brick finish and retains the approved wording.",
        "_canvas_end":"Custom cut gable and door reveal meet the existing rib and skirt.",
        "slab":"Flat poured slab with distinct top course and supporting edge. No exposed moving parts.",
        "end_wall":"Built jambs and transom match the clear opening and preserve the entrance."
    }
    if method in stable and (method!="_inside" or area=="station"):
        status,issue,action = "already passes",stable[method],"Keep the structural profile."
    if method=="_panel":
        action = "Pin slightly curled sheets with cropped form fields and individual fasteners."
    if method=="_tractor":
        issue = "Preserve the original farm vehicle profile. Separate its rubber, faded paint, oxidised metal and lamp response from building materials."
        def tractor_layout(rows):
            return Counter((call.split("/")[-1],tuple(sorted(counts.items()))) for call,counts in rows.items())
        assert tractor_layout(base)==tractor_layout(final)
    if method=="_bale":
        issue = "Box-shaped hay and flat strips above and below the loft."
    if method=="_weather":
        action = "Footing moss in overlapping low cushions and narrow runoff at the facade."
    if method=="_ruins":
        action = "Broken bond at chimney, projecting hearth and split stud ends."
    if method=="_shop_sides":
        action = "Downspout collars, wall saddles, outlet elbow, door hinge plates and kick protection."
    if method=="conduit":
        action = "Continuous swept elbows and flexible returns with transported cross sections and smooth normals."
    if method=="_garage":
        action = "Shutter guides, drum and rubber bottom return over both openings."
    lots = sorted({lot for seq in [base,final] for part in seq.values() for lot in part})
    views = list(dict.fromkeys(v for lot in lots for v in siteviews(lot)))
    if method=="_roller_line":
        views += ["studio_feed","studio_rolls","studio_panel"]
    result = record(key,S+script+"#"+method,family,method,"P0" if method in ("build_site","_roller_line","_inside") else "P1",
                  "modular construction","Woodlands","Per-lot solids. Materials from cove_building or cove_station and private fittings.",
                  dict(lots=lots,before=base,after=final),issue,action,status,evidence(views),checks(key))
    if method=="_mural":
        result["spawn"]["wording"] = {"General Store":["COVE FEED","GRAIN   •   SEED"],"Sheriff":["COUNTY","SHERIFF"]}
    if method=="_bale":
        result["spawn"]["generator"] = S+"cove_hay.gd#build"
        result["spawn"]["variants"] = {"floor":3,"loft":3}
    return result


def performance():
    rows = {}
    for stage in ["before","after"]:
        for run in ["profile","dense"]:
            log = (D/stage/(run+".txt")).read_text(encoding="utf-8-sig")
            assert "ERROR:" not in log and "scale 1.0" in log
            load = int(re.search(r"LOAD ms (\d+)",log)[1])
            for line in log.splitlines():
                if line.startswith("BENCH "):
                    _,name,*vals = line.split()
                    row = rows.setdefault(name,{"camera":name,"session":run})
                    row[stage+"_load_ms"] = load
                    for m,v in zip(vals[::2],vals[1::2]):
                        row[stage+"_"+m] = float(v) if "." in v else int(v)
    assert len(rows)==30 and all("before_mean" in r and "after_mean" in r for r in rows.values()),len(rows)
    for row in rows.values():
        row["delta_mean_ms"] = round(row["after_mean"]-row["before_mean"],2)
    with (D/"performance.csv").open("w",newline="") as file:
        writer = csv.DictWriter(file,list(row),lineterminator="\n")
        writer.writeheader()
        writer.writerows(rows.values())


def validate_sources(assets):
    """Extra nodes, silent fallback materials and stripped UVs fail the bake."""
    stats = {}
    for name in ["sitework","timberworks","valley_props","station"]:
        path = C+name+".glb"
        glb = ROOT/path[6:]
        sidecar = Path(str(glb)+".import").read_text(encoding="utf-8")
        if name!="station":
            for setting in ["meshes/ensure_tangents","meshes/generate_lods","meshes/create_shadow_meshes"]:
                assert setting+"=true" in sidecar,glb
        with glb.open("rb") as src:
            magic,version,length,size,kind = struct.unpack("<4sIII4s",src.read(20))
            assert (magic,version,length,kind)==(b"glTF",2,glb.stat().st_size,b"JSON")
            data = json.loads(src.read(size))
        names = {n["name"] for n in data["nodes"] if "mesh" in n}
        assert names=={r["path"].split("#")[1] for r in assets if r["path"].startswith(path+"#")},name
        for mesh in data["meshes"]:
            for part in mesh["primitives"]:
                assert {"POSITION","NORMAL","TEXCOORD_0","TANGENT"}<=set(part["attributes"])
                assert 0<=part["material"]<len(data["materials"])
        stats[path] = {"mesh_count":len(names),"bytes":length,"slots":[r["name"] for r in data["materials"]]}
    for filename in ["transfers.png","endgrain.jpg","hay_albedo.png","hay_normal.png","hay_orm.png"]:
        sidecar = (ROOT/(C[6:]+filename+".import")).read_text(encoding="utf-8")
        assert "mipmaps/generate=true" in sidecar and "compress/mode=2" in sidecar
    return stats


def main():
    assert BEFORE["collision"]==AFTER["collision"],"Site collider change"
    assert set(BEFORE["assets"])==set(AFTER["assets"])-set(AFTER["fittings"])
    assert len(legacy)==len(BEFORE["assets"])
    assert set(BY_ID)=={Path(k).stem for k in AFTER["assets"]}
    assert len(AFTER["lots"])==52
    lots = {}
    for name,(tris,surfaces,xf) in AFTER["lots"].items():
        assert BEFORE["lots"][name][2]==xf,name
        lots[name] = dict(evidence=evidence(siteviews(name)),transform=xf,collision=AFTER["collision"][name],
                          before=BEFORE["lots"][name][:2],after=[tris,surfaces])
    assets = [asset(k) for k in AFTER["assets"]]
    base,final = group(BEFORE),group(AFTER)
    parts = [assembly(k,base.get(k,{}),final.get(k,{})) for k in sorted(set(base)|set(final))]
    parts.append(record("berm",S+"cove_bunker.gd#_berm","bunker","earthwork","P1","exterior",
                 "Woodlands","Original terrain join and generated trimesh",dict(count=1,reference="Eidolon bunker"),
                 "Irregular surveyed face and established grass contact","Preserve grade and refine tuft geometry",
                 "already passes",evidence(["bunker","portal"]),checks("berm")))
    for text,entries in AFTER["labels"].items():
        name = "lettering/"+text
        views = list(dict.fromkeys(v for lot,_ in entries for v in siteviews(lot)))
        added = text in "BEANS CORN FEED MEAL OATS PEAS RYE SEED".split()
        existing = text in ("FEED","SEED")
        reason = "Existing awning sign and unmarked bin" if existing else "Unmarked bin"
        parts.append(record(name,S+"cove_building.gd#lettering","signage",text,"P1","sign face","Woodlands",
                        "Shaded Label3D. No interaction.",dict(count=len(entries),placements=entries),
                        reason if added else "Retain approved wording and location",
                        "Identify stock at stall and keep existing awning signs" if added else "Keep typeset sign within its original purpose",
                        "rebuild" if added else "already passes",evidence(views),checks(name,"lettering")))
    ids = {item["id"] for item in assets+parts}
    assert len(ids)==len(assets)+len(parts)
    for reviewed in [REVIEW["inspected"],REVIEW["pending"]]+[issue["ids"] for issue in REVIEW["issues"]]:
        assert set(reviewed)<=ids,set(reviewed)-ids
    for item in assets+parts:
        assert (ROOT/item["path"].split("#")[0][6:]).is_file()
    details = {"mast_northeast":"Survey_woodlands_northeast","mast_northwest":"Survey_woodlands_northwest",
               "mast_foot":"Relay Station","line_pole":"Station07","flue":"Burned Homestead","porch":"Meadow Cabin",
               "steps":"Farmhouse","shutter":"Motor Service","gutter":"General Store","mural":"General Store",
               "posting":"General Store","lashings":"Hay Barn","counter":"Small Town","dispensary":"Pharmacy",
               "landing_rail":"Farmhouse","bins":"Small Town","side_tags":"Small Town","evacuation":"Post Office",
               "loft_ties":"Hay Barn"}
    for key,place in details.items():
        rel = "after/"+key+".jpg"
        if (D/rel).is_file():
            EVIDENCE.add(rel)
            lots[place]["evidence"]["after"].append(rel)
            for item in assets+parts:
                spawn = item["spawn"]
                if (place in spawn.get("lots",[]) or place in spawn.get("by_lot",{})
                        or any(p[0]==place for p in spawn.get("placements",[]))):
                    item["evidence"]["after"].append(rel)
    for maps in AFTER["finishes"].values():
        for f in maps:
            assert not f or (ROOT/f[6:]).is_file(),f
    for item in assets:
        if item["id"]=="ground_3" and (D/"after/break_face.jpg").is_file():
            item["evidence"]["after"].append("after/break_face.jpg")
            EVIDENCE.add("after/break_face.jpg")
        if item["id"] in ANGLES:
            item["on_site_camera"] = ANGLES[item["id"]]
        if item["id"]=="car_rust":
            item["treatment"] += ". Blend paint with pitting at sills and wheel arches."
        if item["id"]=="discarded_disposable_glove":
            item["treatment"] = "Slack cuff with four uneven fingers and a curled thumb."
        if item["id"]=="sharps_container":
            item["treatment"] = "Recessed aperture, raised sliding lid, locking flange and legible disposal marking."
    assert {Path(k).stem for k in AFTER["assets"] if k.startswith("res://")}<=set(ANGLES)
    assert not [p for p in EVIDENCE if not (D/p).is_file()]
    for p in (D/"before").glob("*.jpg"):
        assert (D/"after"/p.name).is_file(),p
    doc = dict(baseline="268f09211fb547d693bae2e022ba0cd63942b5d6",
               scene="res://scenes/maps/woodlands/woodlands.tscn",builder="res://scripts/world/zone_woodlands.gd",
               scope={"review":"README.md","timings":"performance.csv","walks":"walks.txt",
                      "priority":{"P0":"high visibility, high reuse or benchmark","P1":"normal approach and room detail","P2":"small incidental dressing"},
                      "visual":"Editorial assessment of the linked frames. Views at a shared lot may show the surrounding assembly.",
                      "integration":"Static placement, source envelopes, site collision traces, sampled walks and map tests. Excludes live AI paths.",
                      "efficiency":"Asset geometry, surface and reuse review with whole-camera timings. No isolated GPU cost per prop."},
               sources=["before/census.json","after/census.json"],lots=lots,
               libraries=validate_sources(assets),maps=AFTER["finishes"],lights=AFTER["lights"],
               dependencies={"procedural_materials":[S+"cove_building.gd#PALETTE",S+"cove_station.gd#_station_finishes",S+"cove_fittings.gd#SURFACE"],
                             "local_maps":[C+k for k in "pine.jpg pine_n.jpg endgrain.jpg transfers.png hay_albedo.png hay_normal.png hay_orm.png dispatch.jpg order.jpg station_print.png bough.png crown0.png crown1.png sedge.png fern.png".split()],
                             "shaders":["res://shaders/"+k for k in "cove_foliage.gdshader cove_sill.gdshader cove_deadfall.gdshader fade_standard.gdshader distance_fade.gdshaderinc".split()]},
               asset_variants=assets,modules=parts,
               issues=[r["id"] for r in assets+parts if r["acceptance"]=="open"])
    for paths in doc["dependencies"].values():
        for path in paths:
            assert (ROOT/path.split("#")[0][6:]).is_file(),path
    (D/"manifest.json").write_text(json.dumps(doc,ensure_ascii=False,indent=1)+"\n",encoding="utf-8")
    print(len(assets),"assets",len(parts),"procedural groups and lettering",len(lots),"sites",len(EVIDENCE),"evidence files")
    print(Counter(r["disposition"] for r in assets),len(doc["issues"]),"open items")
    print(sum(v[0] for v in AFTER["collision"].values()),"unchanged site collision entries")
    performance()


if __name__=="__main__":
    main()
