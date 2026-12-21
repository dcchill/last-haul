"""Audit the deployed River Bend file, including bespoke drawings and tower.
Run with --source for a pre-bake check, or --ledger FILE for room detail.
"""
import argparse
import csv
import json
from collections import Counter, defaultdict
from math import radians, sin, cos
from pathlib import Path

import shapely as sh

import fitout
from measured import Drawing
from rooms import KIT, PROPS, ROOT, envelope

# Full width and vertical limits for fixtures in street_interiors.gd.
MOUNTS = {"notices":(.91,-.4,.4), "brief":(2.,-.92,.28),
          "mirror":(1.03,-1.55,.6), "towel":(.62,-.66,.04),
          "print":(1.24,-.36,.36), "roster":(1.18,-.34,.34)}
# Inset supports for the tower cab and the suspended Haven curtain are
# authored as part of the shell. The curtain does not touch the floor.
HANGING = {("haven","privacy_curtain")}
PORCH = {"lawn_chair","bicycle","bench"}
ROOM_RULES = {"Bedroom":{"bed_single","bed_double"},
              "Staff WC":{"toilet","scrub_sink"},
              "Bathroom":{"toilet","washer","bathroom_sink","bathtub"},
              "Living kitchen":{"dining_table","kitchen_counter","fridge","stove"},
              "Observation":{"hospital_bed","medical_cart"},
              "Examination":{"hospital_bed","exam_lamp"},
              "Briefing":{"conference_table"}, "Watch bunks":{"bed_single","military_locker"},
              "Day room":{"sofa","coffee_table"}, "Guest room":{"bed_double","nightstand"},
              "Holding":{"bed_single","toilet"}, "Radio watch":{"server_rack","office_desk"},
              "Duty office":{"office_desk"}, "File room":{"office_desk","filing_cabinet"},
              "Specimen processing":{"lab_bench","lab_fume_hood"}}


def slab(part):
    axis, pos, a,b,t = part[:5]
    return sh.box(a,pos-t/2,b,pos+t/2) if axis=="x" else sh.box(pos-t/2,a,pos+t/2,b)


def support_check(b, shapes, fail):
    for key,x,y,z,yaw in b.get("mounts",[]):
        width,lo,hi = MOUNTS[key]
        # Sample the complete back plane through the finished surface.
        ux,uz = sin(radians(yaw)),cos(radians(yaw))
        edge = sh.LineString([(x-.01*ux+s*uz*width/2,z-.01*uz-s*ux*width/2) for s in (-1,1)])
        back = sh.union_all([slab(r) for r in b["parts"] if r[5]<=y+lo and r[6]>=y+hi])
        if not back.covers(edge):
            fail("unsupported mount",key,x,z)
        for row,g in zip(b["furniture"],shapes):
            height = .4 if row[0]=="trunk" else envelope(row[0])[0][2]
            if height > y+lo and edge.distance(g)<.089 and not (
                    key=="mirror" and row[0]=="bathroom_sink"):
                fail("mount obstruction",key,row[0])
    for i,name,x,y,z,yaw in b.get("surfaces",[]):
        if not 0 <= i < len(b["furniture"]):
            fail("invalid support",name,i)
            continue
        key = b["furniture"][i][0]
        if key not in fitout.TOPS:
            fail("invalid support",name,key)
            continue
        top,w,d = fitout.TOPS[key]
        obj = Drawing("","",0,(),0,0,0)
        obj.place(name,x,z,yaw)
        if abs(y+KIT[name]["min"][1]-top)>.006 or not sh.box(-w,-d,w,d).covers(obj.bounds[0]):
            fail("floating or overhanging",key,name)


def room_views(plans):
    """Eye-height from the surveyed approach to each room centre."""
    shots = {}
    for code,b in plans.items():
        paths = sh.union_all([sh.LineString(r) for r in b["paths"]])
        for i,room in enumerate(b["rooms"]):
            area = sh.box(*room[-5:-1]).buffer(-.39)
            centre = area.centroid
            options = sh.get_coordinates(paths.intersection(area))
            if not len(options):
                raise ValueError((code,room[0],"missing approach"))
            # Prefer the first entry segment, in order from the street.
            first = next((sh.LineString(r).intersection(area) for r in b["paths"]
                          if sh.LineString(r).intersects(area)))
            x,z = sh.get_coordinates(first)[0]
            if sh.Point(x,z).distance(centre)<.9:
                x,z = max(options,key=lambda p:sh.Point(p).distance(centre))
            ang = radians(b["yaw"])
            def world(x,z):
                return (b["anchor"][0]+x*cos(ang)+z*sin(ang),
                        b["anchor"][1]-x*sin(ang)+z*cos(ang))
            u,v = world(x,z)
            tx,tz = world(centre.x,centre.y)
            shots[f"{code}_{i:02}"] = [u,b["floor_y"]+1.62,v,tx,b["floor_y"]+1.15,tz]
    return shots


def audit(plans):
    errors,ledger,layouts = [],[],defaultdict(list)
    counts = Counter()
    for code,b in plans.items():
        def fail(*issue):
            errors.append((code,*issue))
        rows = b["furniture"]
        street = "family" in b
        walls = [slab(r) for r in b["parts"] if r[5]<1.85 and r[6]>.16]
        columns = [sh.box(x-w/2,z-d/2,x+w/2,z+d/2) for x,z,w,d in b.get("columns",[])]
        cuts = [sh.box(x-w/2,z-d/2,x+w/2,z+d/2) for x,z,w,d in b.get("site_cuts",[])]
        fixed = sh.union_all(walls+columns+cuts)
        shapes = [sh.Polygon(r) for r in b["footprints"]]
        # Repair 18 includes its parked airframe and clearances first.
        obstacles,shapes = shapes[:-len(rows)],shapes[-len(rows):]
        routes = sh.union_all([sh.LineString(r) for r in b["paths"]])
        if cuts and sh.union_all(cuts).distance(routes)<.327:
            fail("blocked exterior approach")
        footprint = None
        if street:
            layouts[str(rows)].append(code)
            a,h = b["w"]/2,b["d"]/2
            interior = sh.union_all([sh.box(-a,-h,a,h)]+[sh.box(*r[-5:-1]) for r in b["rooms"]])
            footprint = interior
            # C-shaped storage corners need an actual capsule route from
            # the front threshold, not just local free area near a drawer.
            free = footprint.difference(sh.union_all([fixed,*shapes]).buffer(.327))
            entry = sh.Point(0,h-.46)
            footprint = next((g for g in sh.get_parts(free) if g.covers(entry)),sh.Polygon())
            support_check(b,shapes,fail)
            if b["family"]!="house" and not footprint.covers(sh.Point(0,-h+.45)):
                fail("blocked rear exit")
        for wall in b["walls"]:
            for mid,span,sill,_,kind in wall[-1]:
                if sill:
                    continue
                opening = slab([wall[0],wall[1],mid-span/2,mid+span/2,wall[4]+.72])
                for row,shape in zip(rows,shapes):
                    if opening.intersects(shape):
                        fail("doorway",kind,row[0])
                counts["openings"]+=1
        for wall,gap,conflicts in fitout.reveals(b):
            for *_,name in conflicts:
                fail("window",name,wall[:2],gap[0])
            counts["windows"]+=1
        for i,(row,g) in enumerate(zip(rows,shapes,strict=True)):
            key,x,z,yaw = row[:4]
            if any(o.intersection(g).area>.00001 for o in obstacles):
                fail("aircraft envelope",key,x,z)
            if fixed.intersects(g):
                fail("wall or column",key,x,z)
            if routes.distance(g)<.349:
                fail("passage",key,x,z)
            for j,other in enumerate(shapes[:i]):
                if g.intersection(other).area>.00001:
                    fail("collision",key,rows[j][0])
            if key in KIT or key in PROPS:
                obj = Drawing("","",0,(),0,0,0)
                obj.place(key,x,z,yaw)
                if obj.bounds[0].hausdorff_distance(g)>.003:
                    fail("stale footprint",key)
                base = (KIT.get(key) or PROPS[key])["min"][1]+b.get("floor_offsets",{}).get(key,0)
                if abs(base)>.012 and (code,key) not in HANGING:
                    fail("ground contact",key)
            if not street:
                continue
            if z>h and key in PORCH:
                counts["porch"]+=1
                continue
            if not interior.covers(g):
                fail("outside",key)
            if key in ("fridge","bathroom_sink","toilet","washer","wardrobe","dresser",
                       "locker","military_locker","filing_cabinet","medical_cabinet","kitchen_counter","stove"):
                depth = envelope(key)[0][1]
                pt = sh.Point(fitout.relative((x,z,yaw),0,depth/2+.48)[:2])
                if footprint.distance(pt)>.285:
                    fail("blocked front",key,round(x,2),round(z,2))
            if key=="office_desk":
                pt = sh.Point(fitout.relative((x,z,yaw),0,.91)[:2])
                if not any(r[0]=="dining_chair" and pt.distance(o)<.28 and
                           abs((r[3]-yaw)%360-180)<36 for r,o in zip(rows,shapes)):
                    fail("unpaired desk",x,z)
        if street:
            for name in b["containers"]:
                if footprint.distance(sh.Point(b["points"][name][:2]))>1.5:
                    fail("unreachable",name)
        for room in b["rooms"]:
            area = sh.box(*room[-5:-1])
            names = [r[0] for r,g in zip(rows,shapes) if area.covers(g.centroid)]
            label = room[0].rstrip(" 1234")
            if street:
                if not footprint.intersects(area.buffer(-.37)):
                    fail("room cut off",label)
                needed = ROOM_RULES.get(label,set())
                if label=="Bedroom":
                    if needed.isdisjoint(names):
                        fail("missing bed")
                elif needed.difference(names):
                    fail("missing furnishing",label,sorted(needed.difference(names)))
                if label!="Cross hall" and not names:
                    fail("empty",label)
                if label not in ("Bathroom","Holding","Staff WC") and {"toilet","bathtub"}.intersection(names):
                    fail("wrong room",label)
            ledger.append([code,b["name"],room[0],len(names),", ".join(names)])
        counts.update(buildings=1,rooms=len(b["rooms"]),furniture=len(rows),
                      mounts=len(b.get("mounts",[])),surfaces=len(b.get("surfaces",[])))
    for ids in layouts.values():
        if len(ids)>1:
            errors.append((ids[0],"duplicate arrangement",*ids[1:]))
    tower = plans["flight"]["points"]["tower"]
    cab = sh.Polygon(tower["walls"])
    route = sh.LineString(tower["route"])
    for box in tower["footprints"]:
        g = sh.box(*box)
        if not cab.contains(g) or route.distance(g)<.33:
            errors.append(("flight","tower obstruction",box))
    ledger.append(["flight","Control tower","Cab",len(tower["furniture"]),
                   ", ".join(r[0] for r in tower["furniture"])])
    counts["cab_fittings"] = len(tower["furniture"])
    return counts,ledger,errors


if __name__=="__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--source",action="store_true")
    parser.add_argument("--ledger",type=Path)
    parser.add_argument("--cameras",type=Path)
    args = parser.parse_args()
    if args.source:
        import deployment
        plans = deployment.rooms()[0] | deployment.towns.buildings()
    else:
        live = json.loads((ROOT/"data/terrain/river_bend.json").read_text(encoding="utf8"))
        plans = live["buildings"] | live["blocks"]
    counts,ledger,errors = audit(plans)
    if args.cameras:
        args.cameras.mkdir(exist_ok=True,parents=True)
        (args.cameras/"cameras.json").write_text(json.dumps(room_views(plans)))
    if args.ledger:
        with args.ledger.open("w",encoding="utf8",newline="") as out:
            writer = csv.writer(out,lineterminator="\n")
            writer.writerow(["building","name","area","count","fittings"])
            writer.writerows(ledger)
    print(dict(counts))
    print("Findings",len(errors),Counter(r[1] for r in errors))
    for error in errors:
        print(*error)
    raise SystemExit(bool(errors))

