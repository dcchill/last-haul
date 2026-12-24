"""Cross-check the opt-in Richmond review against its inputs and emitted resources."""
import csv
import json
import math
import re
import struct
from hashlib import sha256

from . import allocation, frontage, plan, review, city_check, city_sources
from .plan import require, OUT, ROOT

SCENE = "scenes/puas/wharf.tscn"
PEDS = ROOT / "addons/peds/examples/puas_wharf.res"
DOCS = ROOT / "Documentation/Architecture/Richmond"


def evidence(receipt):
    """Structural checks only. The reviewer still needs to inspect the images."""
    poses = {}
    for series, count in (("day",22), ("dusk",6), ("night",7), ("variant",9)):
        folder = DOCS/series
        record = json.loads((folder/"frames.json").read_text())
        target = receipt if series != "variant" else json.loads((folder/"result.json").read_text())
        require(record["geometry"] == target.get("geometry_sha256",target.get("geometry"))
                and record["plan"] == target.get("manifest_sha256",target.get("manifest")),
                "stale image evidence " + series)
        require(len(record["views"]) == count and record["size"] == "(1920, 1080)", "incomplete " + series)
        for view, stats in record["views"].items():
            if series == "day":
                poses[view] = stats["pose"]
            require(poses.get(view) == stats["pose"] and (folder/(view+".jpg")).stat().st_size > 10000,
                    "missing or unmatched view " + view)
    require({"sales","receiving","office","desk","counter","stock","sink","front","threshold",
             "roof","approach","west","east","rear"} <= poses.keys(), "missing wharf station")
    for name, expected in (("modes",3), ("gpu",1)):
        logs = (DOCS/"results"/(name+".txt")).read_text()
        walks = [json.loads(s.removeprefix("PUAS WALK PASS ")) for s in logs.splitlines()
                 if s.startswith("PUAS WALK PASS ")]
        require(len(walks) == expected and all(w["id"]=="wharf_17" and w["storage_views"] == 6
                and w["door_transitions"] == 4 and w["metres"] >= 100 for w in walks), "missing " + name + " run")


def geometry(binary, receipt):
    require(sha256(binary).hexdigest() == receipt["geometry_sha256"], "stale wharf mesh")
    magic, version, length, header, chunk = struct.unpack_from("<4sIII4s", binary)
    require((magic, version, length, chunk) == (b"glTF", 2, len(binary), b"JSON"), "invalid GLB")
    gltf = json.loads(binary[20:20+header])
    groups = [m["name"] for m in gltf["meshes"]]
    require(sorted(groups) == receipt["groups"] and len(groups) == len(set(groups))
            and {"Shell", "Glazing", "Grade", "Roof", "Service", "Interiors"} <= set(groups),
            "stale or missing mesh assembly")
    script = (ROOT / "scripts/world/puas/wharf.gd").read_text()
    keys = set(re.findall(r'^\s*"([a-z_]+)":\["', script, re.MULTILINE)) | {"glass"}
    for mesh in gltf["meshes"]:
        require(mesh["primitives"], "empty assembly " + mesh["name"])
        for p in mesh["primitives"]:
            require({"POSITION","TANGENT","NORMAL","TEXCOORD_0"} <= p["attributes"].keys(),
                    "missing vertex data " + mesh["name"])
            require(gltf["materials"][p["material"]]["name"] in keys, "unbound wharf material")
    for surface, position, size, axes in receipt["solids"]:
        require(surface in {"concrete","wood","metal","glass"} and len(position) == len(size) == len(axes) == 3
                and min(size) > 0 and all(math.isfinite(x) for x in position+size)
                and all(len(row) == 3 and abs(math.hypot(*row)-1) < .00001 for row in axes), "bad solid " + surface)


def verify_plan(p, receipt, manifest):
    require(receipt["inputs"] == plan.inputs(), "stale generator or site inputs")
    require(sha256(manifest).hexdigest() == receipt["manifest_sha256"]
            and plan.digest(p) == receipt["plan_sha256"] and json.loads(manifest) == p,
            "stale wharf manifest")
    require(p["fixture"] is False and p["review_only"] is True, "wharf cannot enter the release census")
    result = review.audit([p])
    require(result["remaining_city"] == review.CITY and not result["warnings"], "review changed city totals")
    return result


def verify():
    city_check.verify()
    city_sources.verify()
    frontage.verify()
    rows, reserve = allocation.allocate(*allocation.read_inputs())
    require(allocation.sheet(rows) == allocation.OUTPUT.read_text(encoding="utf-8"), "stale Richmond proposals")
    p = plan.compile_plan()
    receipt = json.loads((OUT/"assembly.json").read_text())
    result = verify_plan(p, receipt, (OUT/"wharf.json").read_bytes())
    geometry((OUT/"wharf.glb").read_bytes(), receipt)
    config = (OUT/"wharf.glb.import").read_text().splitlines()
    for flag in ("generate_lods","ensure_tangents","create_shadow_meshes"):
        require(f"meshes/{flag}=true" in config, "check wharf import " + flag)
    for file in [ROOT/SCENE, PEDS, *(OUT/f"wharf_{stem}.res" for stem in ("nav","plan","grade"))]:
        require(file.is_file() and file.stat().st_size > 0, "missing deployment asset " + str(file))
    report = json.loads(PEDS.with_suffix(".res.json").read_text())
    require(report["digest"] == sha256(PEDS.read_bytes()).hexdigest() and report["config"]["seed"] == p["seed"]
            and not report["errors"] and not report["skipped"] and report["hits"] == 1
            and set(report["buildings"]["."]["rooms"]) == {r["use"] for r in p["rooms"] if r["reachable"]},
            "PEDS receipt mismatch")
    evidence(receipt)
    print(f'Richmond review only: {p["id"]}, {len(p["openings"])} openings, '
          f'{len(p["fixtures"])} fittings, {len(rows)} proposals, {len(reserve)} reserves. City count 0.')
    return result


def extend_coverage(rows):
    p = plan.compile_plan()
    searches = p["searches"]
    record = dict(map="puas_wharf", instance=p["id"], title=p["title"], archetype=p["archetype"],
                  access=p["access"], program=" | ".join(r["use"] for r in p["rooms"] if r["reachable"]),
                  after_search=len(searches), after_loose=0, locks=0, supports=len(searches),
                  status="review only", scope="One retained lot. One shared pharmacy allocation. No city credit.",
                  source=SCENE, position=[round(x,4) for x in p["origin"]],
                  installed_storage=" | ".join(s["room"]+" / "+s["kind"] for s in searches),
                  regional_work="Surveyed approaches, iron front, pharmacy, private print offices",
                  regional_evidence="Richmond/README.md",
                  regional_review="Open. Isolated parcel, no adjacent street wall or pilot.")
    require(record.keys() <= set(rows[0]), "unrecognized coverage column")
    rows.append([record.get(col,"") for col in rows[0]])
    city_check.extend_coverage(rows)
    road = dict(map="puas_downtown", instance="east_main_asphalt", title="East Main at North 18th",
                archetype="road", status="review only", scope="Richmond asphalt material review",
                source="scripts/world/puas/streets.gd", position=[243.605,8.79,294.582],
                regional_work="Fine asphalt with cracked patches and gutter wear",
                regional_evidence="Richmond/Streets.md#east-main-asphalt",
                regional_review="Open. Full route and adverse lighting checks pending.")
    rows.append([road.get(col,"") for col in rows[0]])
    # Review placements in the smaller eastern scene have their own transforms.
    district = json.loads((ROOT/"data/puas/richmond/east.json").read_text())
    folder = ROOT/"assets/puas/downtown"
    placement = json.loads((ROOT/"data/puas/woodlands/district.json").read_text())
    built = ROOT/"assets/puas/woodlands"
    for name in ("grade.res", "streets.scn", "routes.res"):
        require((built/name).is_file(), "Missing West End resource "+name)
    with (DOCS/"woodlands/manifest.csv").open() as source:
        records = list(csv.DictReader(source))
    receipt = json.loads((DOCS/"woodlands/runtime.json").read_text())
    require(set(receipt["buildings"]) == set(placement["properties"])
            and set(receipt["charts"]) == {"res://"+p.relative_to(ROOT).as_posix()
                                           for p in built.glob("*_plan.res")},
            "Recheck the Woodlands deployment with district-report")
    require(placement["properties"] == district["properties"] == [r["id"] for r in records]
            and len(set(placement["properties"])) == len(records), "West End census mismatch")
    angle = math.radians(placement["yaw"])
    def placed(x, y, z):
        a, b, c = (v-o for v, o in zip((x,y,z), placement["source"]))
        return [round(t+v,4) for t,v in zip(placement["anchor"],
                (a*math.cos(angle)+c*math.sin(angle),b,c*math.cos(angle)-a*math.sin(angle)))]

    def deployed(row, position):
        spec = dict(row, map="woodlands", instance="WestEnd/"+row["instance"],
                    source="scripts/world/terrain/cove_district.gd", position=position, after_search=0,
                    scope="Woodlands exploration. Storage and Deane mission active only in disposable practice.",
                    status="open", regional_evidence="Richmond/woodlands/README.md",
                    regional_review="Review individual approaches, rooms, terrain seams and streaming tails.")
        rows.append([spec.get(col,"") for col in rows[0]])

    for record in records:
        key = record["id"]
        path = folder/("east" if key.startswith("east_") else "")/(key+".json")
        parcel = json.loads(path.read_text())
        require(parcel["id"] == key, "Mismatched eastern placement "+key)
        sockets = parcel["searches"]
        east = dict(map="puas_east", instance=key, title=parcel["title"], archetype=parcel["archetype"],
                    access=parcel["access"], after_search=len(sockets), after_loose=0,
                    program=" | ".join(r["use"] for r in parcel["rooms"] if r["reachable"]),
                    locks=int(bool(parcel["condition"])), supports=len(sockets), status="review only",
                    scope="Eastern Downtown condition review. No production credit.",
                    source="scenes/puas/east.tscn", position=[round(x,4) for x in parcel["origin"]],
                    installed_storage=" | ".join(s["room"]+" / "+s["kind"] for s in sockets),
                    regional_work=parcel["construction"], regional_evidence="Richmond/east/condition/README.md",
                    regional_review="Open. See parcel and room condition register.")
        rows.append([east.get(col,"") for col in rows[0]])
        position = placed(*parcel["origin"])
        observed = receipt["buildings"][key]
        require(observed["access"]==parcel["access"]
                and set(observed["rooms"])=={r["id"] for r in parcel["rooms"] if r["reachable"]}
                and len(observed["rooms"])==int(record["rooms"])
                and observed["searches"]==[s["id"] for s in sockets]
                and set(observed["doors"])=={"Door_"+o["id"] for o in parcel["openings"]
                                             if o["state"] in ("operable","conditional")}
                and observed["history"] in ("flight","searched","secured","growth","breached")
                and all(abs(x-y)<.001 for x,y in zip(position,map(float,observed["origin"].strip("()").split(",")),strict=True)),
                "Stale Woodlands deployment evidence "+key)
        assembly = json.loads(path.with_suffix(".assembly.json").read_text())
        model = folder/(key+".glb")
        require(record["model"]==model.relative_to(ROOT).as_posix()
                and record["deployment"]=="WestEnd/Blocks/"+key
                and record["use"]==parcel["archetype"] and record["title"]==parcel["title"]
                and json.loads(record["groups"])==assembly["groups"]
                and sha256(model.read_bytes()).hexdigest()==assembly["geometry_sha256"]
                and sha256(path.read_bytes()).hexdigest()==assembly["manifest_sha256"],
                "Stale Woodlands source "+key)
        require(record["access"]==parcel["access"] and int(record["searches"])==len(sockets)
                and int(record["seed"])==parcel["seed"] and record["plan"]==path.relative_to(ROOT).as_posix()
                and abs(float(record["turn"])-placement["yaw"]-parcel["yaw"])<.0001
                and all(abs(x-y)<.0001 for x,y in zip(position,json.loads(record["destination"]),strict=True)),
                "Stale Woodlands placement "+key)
        for level in parcel["floors"]:
            if not any(r["reachable"] and r["floor"]==level["id"] for r in parcel["rooms"]):
                continue
            if any(f["id"]=="till" or "terminal" in f for f in parcel["fixtures"]):
                suffix = "" if level==parcel["floors"][0] else "_floor_"+level["id"]
                require((ROOT/"assets/puas/woodlands"/(key+suffix+"_plan.res")).is_file(), "Missing chart "+key)
        deployed(east,position)
    for site in json.loads((ROOT/"data/puas/richmond/blasts.json").read_text()):
        ruin = dict(map="puas_east", instance="blast_"+site["id"], title=site["title"],
                    archetype="blast_ruin", access="inaccessible", after_search=0, after_loose=0,
                    locks=0, supports=0, status="review only", scope="Exterior obstruction, no parcel credit",
                    source="scenes/puas/east.tscn", position=[site["x"],site["z"]],
                    regional_work=site["detail"], regional_evidence="Richmond/east/blasts/README.md",
                    regional_review="Open. Static ruins, no interiors or loot.")
        rows.append([ruin.get(col,"") for col in rows[0]])
        deployed(ruin, placement["ruins"].get(site["id"].capitalize(),placed(site["x"],0,site["z"])[::2]))


if __name__ == "__main__":
    verify()
