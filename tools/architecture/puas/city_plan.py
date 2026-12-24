"""Local, metre-scale plans for the surveyed street scene. No random runtime decisions."""
from collections import defaultdict
from math import atan2, cos, degrees, isfinite, pi, radians, sin
from itertools import combinations
import json

from . import review
from .plan import digest, point, require, SURVEY, ROOT

OUT = ROOT / "assets/puas/downtown"


def world(p, x, z):
    a = radians(p["yaw"])
    ox, _, oz = p["origin"]
    return [round(ox+x*cos(a)+z*sin(a), 6), round(oz-x*sin(a)+z*cos(a), 6)]


def surveyed(key, way, edge, width, depth, y, shift, setback, radius=0):
    """Anchor the local +Z facade to the actual surveyed segment, +X to viewer right."""
    survey = json.loads((SURVEY/"sites.json").read_text())
    site = next(r for r in survey["sites"] if r["osm_id"] == way)
    require(not (site["holes"] or site["exclude"] or site["conflicts"]), "unresolved site")
    outline = site["footprint_xz"]
    (x, z), (x1, z1) = outline[edge:edge+2]
    angle = atan2(z1-z, x1-x)
    origin = [round((x+x1)*.5+cos(angle)*shift+sin(angle)*setback, 6), y,
              round((z+z1)*.5+sin(angle)*shift-cos(angle)*setback, 6)]
    p = dict(id=key, parcel_id=way, schema="puas/2", fixture=False, review_only=True,
             origin=origin, yaw=round(-degrees(angle), 7), survey_sha256=digest(site),
             width=width, depth=depth, radius=radius, rooms=[], volumes=[], floors=[],
             openings=[], walls=[], fixtures=[], searches=[], objectives=[], condition="",
             overrides={}, site=dict(boundary_id=survey["boundary_id"], id=way,
                                     fixture=False, frontage=site["front"], edge=edge))
    w = width/2
    corner = [(w,0)] if not radius else [
        (w-radius+radius*sin(i*pi/48), -radius+radius*cos(i*pi/48)) for i in range(25)]
    p["site"]["footprint"] = [world(p,x,z) for x,z in [(-w,0), *corner, (w,-depth), (-w,-depth)]]
    return p


class Storey:
    def __init__(self, plan, key, height):
        self.p, self.key = plan, key
        self.y = round(sum(f["height"] for f in plan["floors"]), 5)
        w, d = plan["width"]/2, plan["depth"]
        plan["floors"].append(dict(id=key, y=self.y, height=height, clear=round(height-.3,4)))
        plan["volumes"].append(dict(id=key, rect=[-w,-d,w,0], height=height))
        r = plan["radius"]
        self.wall("front","front",-r/2,0,2*w-r)
        self.wall("rear","rear",0,-d,2*w)
        self.wall("east","east",w,-(d-.3+r)/2,d-.3-r if r else d-.6)
        if not r:
            plan["walls"][-1]["z"] = -d/2
        self.wall("west","west",-w,-d/2,d-.6)

    def wall(self, name, face, x, z, span, thickness=.30):
        self.p["walls"].append(dict(id=self.key+"_"+name, floor=self.key, face=face, x=x,
                                    z=z, span=span, thickness=thickness))

    def room(self, key, use, rect, accessible=True):
        self.p["rooms"].append(dict(id=key, floor=self.key, use=use, rect=rect, reachable=accessible))

    def cut(self, name, wall, room, axis, base, width, height, kind="window", state="glazed", src="exterior"):
        """Axis is local building x or z. Store opening position relative to its own run too."""
        row = next(w for w in self.p["walls"] if w["id"] == self.key+"_"+wall)
        u = round({"front":axis-row["x"], "rear":row["x"]-axis,
                   "east":row["z"]-axis, "west":axis-row["z"]}[row["face"]],5)
        x,z = point(row,u,row["thickness"]/2)
        self.p["openings"].append(dict(id=name, floor=self.key, run=row["id"], wall=row["face"],
            a=src, b=room, at=[x, round(self.y+base,4), z], u=u, width=width,
            height=height, kind=kind, state=state))


def market():
    p = surveyed("main_1801","way/207706411",3,14.4,15.48,8.86,.018,.05,2.1)
    verge = json.loads((SURVEY/"market_ground.json").read_text())
    require(verge["site"] == p["parcel_id"] and verge["boundary"]==p["site"]["boundary_id"],
            "streetscape survey mismatch")
    p["streetscape"] = verge["items"]
    p.update(title="Deane Market", seed=180104, archetype="corner_store/1", access="partial",
        history="Coffee importer converted to a grocer. Former packing lofts closed behind the yard grille.",
        roof="Rear drains, tin cornice, parapet with rounded southeast return",
        construction="Bearing brick party wall, lime render and riveted steel transfer girders",
        party={"west":"way/207703626"}, spawn=[1.15,-.50,2.85],
        stairs=[dict(id="yard", floors=["street","loft","garret"], state="sealed",
                     rect=[-7.09,-16.80,7.09,-15.49])],
        aprons=[dict(portal="shop", span=2.30, length=1.97, drop=.39),
                dict(portal="delivery", span=1.87, length=1.68, drop=.25)])
    f = Storey(p,"street",4.35)
    f.room("sales","market",[-6.9,-9.80,6.9,-.3])
    f.room("office","office",[-6.9,-15.18,-3.42,-9.96])
    f.room("prep","kitchen",[-3.26,-15.18,1.1,-9.96])
    f.room("receiving","stockroom",[1.26,-15.18,6.9,-9.96])
    f.wall("backshop","front",0,-9.80,13.8,.16)
    for name,x in (("clerk",-3.26),("pantry",1.26)):
        f.wall(name,"east",x,-12.57,5.22,.16)
    f.cut("shop","front","sales",1.15,0,1.9,2.3,"passage","open")
    f.cut("staff","backshop","office",-5.25,0,1.12,2.3,"door","operable","sales")
    f.cut("prep_entry","backshop","prep",-1.08,0,1.4,2.3,"passage","open","sales")
    f.cut("stock","backshop","receiving",3.20,0,1.5,2.3,"passage","open","sales")
    f.cut("delivery","east","receiving",-12.32,0,1.4,2.3,"door","operable")
    for wall, spans in (("front",[(-5.02,3.10),(-1.72,3.12),(3.76,2.42)]),
                        ("east",[(-3.89,3.32),(-7.39,3.32)])):
        for i,(at,span) in enumerate(spans):
            f.cut(f"display_{wall}_{i}",wall,"sales",at,.52,span,3.1,"shopfront")
    # Bent plate glass in four lights on the same radius as the upper masonry.
    for i in range(4):
        theta = (i+.5)*pi/8
        p["openings"].append(dict(id=f"bow_{i}", floor="street",run="street_bow",wall="bow",
            a="exterior",b="sales",at=[round(5.1+1.95*sin(theta),5),.52,round(-2.1+1.95*cos(theta),5)],
            u=i, width=round(1.95*pi/8,5),height=3.1,kind="shopfront",state="glazed",
            angle=degrees(theta)))
    for room,at in (("office",-5.25),("prep",-1.12),("receiving",3.32)):
        f.cut(room+"_light","rear",room,at,1.45,1.55,1.45)
    for key,use in (("loft","packing_loft"),("garret","coffee_archive")):
        f = Storey(p,key,3.52)
        f.room(key,use,[-6.9,-11.6,6.9,-.3],False)
        service = key+"_service"
        f.room(service,"private_hall",[-6.9,-15.18,6.9,-11.76],False)
        f.wall("hall","front",0,-11.6,13.8,.16)
        f.cut(key+"_link","hall",service,.82,0,1.48,2.3,"passage","open",key)
        f.cut(key+"_exit","rear",service,-1.12 if key=="loft" else -6.12,0,1.04,2.26,"door","sealed")
        for wall, positions in (("front",[-5.80,-3.28,-.76,1.76,4.01]),
                                ("east",[-3.43,-5.96,-8.49,-10.83,-13.76]),
                                ("rear",[-5.31,-2.75,1.64,4.65] if key=="loft" else [-3.52,-.68,2.16,5.0])):
            for i,axis in enumerate(positions):
                dest = service if wall=="rear" or wall=="east" and axis<-11.6 else key
                kind = "arch" if key=="loft" and wall!="rear" else "sash"
                f.cut(f"{key}_{wall}_{kind}_{i}",wall,dest,axis,.69,1.27,2.14)
    return p


def validate(p):
    review.audit([p])
    require(p["schema"]=="puas/2" and not p["fixture"] and not p["site"]["fixture"]
            and p["parcel_id"]==p["site"]["id"] and type(p["seed"]) is int and 0<=p["seed"]<=2147483647
            and all(isfinite(n) for n in [*p["origin"],p["yaw"]]), "invalid plan, seed or placement")
    require(p["site"]["boundary_id"]==json.loads((SURVEY/"boundary.json").read_text())["id"],
            "stale scene boundary")
    w,d,r = p["width"]/2,p["depth"],p["radius"]
    require(w>1.5 and d>3 and 0<=r<min(w,d), "invalid building dimensions")
    corner = [(w,0)] if r==0 else [(w-r+r*sin(i*pi/48),-r+r*cos(i*pi/48)) for i in range(25)]
    expected = [world(p,x,z) for x,z in [(-w,0),*corner,(w,-d),(-w,-d)]]
    require(p["site"]["footprint"]==expected, "footprint disagrees with placement")
    volumes = {v["id"]:v for v in p["volumes"]}
    rooms = {row["id"]:row for row in p["rooms"]}
    for room in rooms.values():
        left,back,right,front = room["rect"]
        l,b,e,f = volumes[room["floor"]]["rect"]
        require(l<=left<right<=e and b<=back<front<=f, "invalid room bounds "+room["id"])
    for first,other in combinations(rooms.values(),2):
        if first["floor"]!=other["floor"]:
            continue
        a,b,c,e = first["rect"]
        left,back,right,front = other["rect"]
        require(right<=a or front<=b or left>=c or back>=e, "rooms overlap "+first["id"])
    entries = {o["id"]:o for o in p["openings"] if o["a"]=="exterior"}
    for apron in p.get("aprons",[]):
        o = entries[apron["portal"]]
        length=apron["length"]
        drop=apron["drop"]
        steps=apron.get("steps")
        landing=apron.get("landing",0.)
        if steps is not None:
            require(type(steps) is int and 2<=steps<=18 and .9<=landing<length
                    and 0<drop<=min(steps*.18,(length-landing)*.55)
                    and (length-landing)/steps>=.263, "invalid entry flight "+o["id"])
        else:
            require(landing==0 and length>0 and 0<=drop<=length*.32,
                    "invalid threshold "+o["id"])
        require(o["kind"] in ("door","passage") and o["state"]!="sealed" and
                apron["span"]>=o["width"],
                "invalid threshold "+o["id"])
    levels = {row["id"]:row for row in p["floors"]}
    runs = {row["id"]:row for row in p["walls"]}
    cuts = defaultdict(list)
    for o in p["openings"]:
        if o["wall"] == "bow":
            theta = radians(o["angle"])
            r = p["radius"]
            require(o["run"]=="street_bow" and o["kind"]=="shopfront" and o["at"]==
                    [round(p["width"]/2-r+(r-.15)*sin(theta),5),.52,round(-r+(r-.15)*cos(theta),5)],
                    "off-radius corner glazing")
            continue
        r = runs[o["run"]]
        level = levels[r["floor"]]
        require(r["floor"]==o["floor"] and r["face"]==o["wall"] and
                point(r,o["u"],r["thickness"]/2)==o["at"][::2], "misplaced opening "+o["id"])
        require(o["height"]>0 and o["width"]>0 and level["y"] <= o["at"][1] and
                o["at"][1]+o["height"]<=level["y"]+level["clear"], "invalid head or sill "+o["id"])
        half = o["width"]/2 + (.052 if o["kind"] in ("passage","door") else 0)
        if o["kind"] in ("passage","door"):
            require(o["width"]>=1.0 and o["height"]>=2.0 and o["at"][1]==level["y"],
                    "infeasible passage "+o["id"])
        for room,offset in ((o["a"],-.01),(o["b"],r["thickness"]+.01)):
            if room=="exterior":
                require(r["thickness"]>=.25, "exterior door on partition")
                continue
            left,back,right,front = rooms[room]["rect"]
            # A fixed vitrine can extend in front of closed proxy room bounds.
            if o["kind"]=="shopfront" and not rooms[room]["reachable"]:
                continue
            for side in (-1,1):
                x,z = point(r,o["u"]+side*o["width"]/2,offset)
                require(left<=x<=right and back<=z<=front, f"opening {o['id']} misses {room}")
        cuts[r["id"]].append((o["u"]-half,o["u"]+half))
    for key, spans in cuts.items():
        half = runs[key]["span"]/2
        left = -half
        for a,b in sorted(spans):
            require(a>=left and b<=half,"opening collision on "+key)
            left = b
    return p


def compile_plan():
    from .city_furnish import fit
    p = market()
    fit(p)
    return validate(p)


if __name__ == "__main__":
    p = compile_plan()
    (OUT/(p["id"]+".json")).write_text(json.dumps(p,indent=2,allow_nan=False)+"\n")
    print(p["id"],digest(p))
