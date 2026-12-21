"""Fixed local cameras for tools/maps/badlands/review.tscn -- <directory> rooms."""
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
REPORT = ROOT / "Documentation/Architecture"
LAND = ROOT / "data/terrain/river_bend.json"
BENCH = (103, 108, 150, 161, 162, 163, 164)
# The west oblique passes through a street tree or sign at these addresses.
# Keep that record and check a second line from the other side of the path.
RETURNS = {106,109,114,118,124,126,130,132,142,150,154,156,160,162,164,166,168,170,174,176,
           178,180,188,190,192,194,196,198,202,204,210,214,216,218,220,246,252,256,258,262,
           268,272,274,276,278,280,282,284,286,288,290,292,294,296,298,300,302,304,306,308,
           310,312,314,316,318,320,322,324,328,330,334}


def frames(rollout=False):
    blocks = json.loads(LAND.read_text())["blocks"]
    shots = {}
    inspected = set()
    order = list(BENCH)+[177,293,301,305,318,335]
    if rollout:
        order.extend(int(k[6:]) for k in blocks if int(k[6:]) not in order)
    for n in order:
        p = blocks[f"block_{n}"]
        r = math.radians(p["yaw"])
        a, b, h = p["w"]/2, p["d"]/2, p["ceiling"]

        def point(x,y,z):
            return [p["anchor"][0]+x*math.cos(r)+z*math.sin(r),p["floor_y"]+y,
                    p["anchor"][1]-x*math.sin(r)+z*math.cos(r)]

        def view(label, x,y,z, u,v,w):
            shots[f"{n}_{label}"] = [round(k,4) for k in point(x,y,z)+point(u,v,w)]

        if rollout:
            if n in RETURNS:
                view("opposite",a*.44,1.73,b+7.67,0,h*.56,b)
            # Keep the oblique lot check clear of the roadside signs.
            view("lot", -.91*a,3.24,b+max(10,a*1.36),0,h*.61,b*.6)
            if p["use"] in inspected:
                continue
            inspected.add(p["use"])
            view("floor", .3,1.64,b-.92,-a*.57,1.23,.07)
            if p["family"]=="trade":
                view("delivery",.14,1.6,-2.12,a*.71,1.24,-b+.14)
                if p["use"]=="cafe":
                    view("staff",a-1.31,1.61,-3.51,a-1.17,1.21,-1.54)
                    view("pass",1.37,1.62,1.07,2.43-a,1.49,-1.51)
                    view("diner",a*.66,1.67,b+12.31,0,2.33,b)
            if p["family"]=="hall" and n!=108:
                for j,room in enumerate(p["rooms"][1:]):
                    side=math.copysign(1,room[2])
                    z=math.copysign(b*.51,room[5] if room[5] else room[3])
                    view(f"room{j}",side*1.33,1.6,z,side*a*.73,1.34,z*.83)
        view("street", .41*a,1.65,b+max(11,a*1.85), 0,2.12 if n!=161 else 4.52,b)
        view("lounge",0,1.61,b-.84, -a*.57,1.18,b*.19)
        if not rollout and n not in BENCH:
            continue
        view("front", -.71 if n==150 else 0,1.71,b+max(12,a*1.57), 0,4.87 if n==161 else h*.73,b)
        view("entry", -.81,1.63,b+3.61, 0,1.48,b)
        view("rear", -a*.38,2.,-b-max(7,a*1.45),0,h*.62,-b)
        view("flank", a+5,1.78,b-1.6,a-.1,1.85,-b*.32)
        view("oblique",-a-3.4,1.73,b+6.13,-a*.36,h*.6,b-1.26)
        view("roof",a*.73,max(15,h+1.47*a),b+max(6,a*.89),0,h*.42,.61)
        if p["family"]=="house":
            hand = math.copysign(1,next(x for kind,x,*_ in p["furniture"] if kind=="fridge"))
            view("lounge",0,1.61,b-.84,-hand*a*.57,1.18,b*.19)
            view("kitchen",hand*.14,1.61,b-1.13,hand*a*.66,1.24,.28)
            view("bed",-1.51,1.63,-1.24,-a*.68,1.03,-b+.85)
            view("bath",1.57,1.62,-1.28,a*.64,1.02,-b+.59)
            for s in p["searches"]:
                view("handle_"+s["role"],s["stand"][0],1.57,s["stand"][1],*s["at"])
        if n==108:
            view("aisle",0,1.64,b-.42,.136,1.48,-b)
            for k,r0 in enumerate(p["rooms"][1:]):
                s = 1 if r0[2]>0 else -1
                z = b*.51*(1 if r0[3]>=0 else -1)
                view(f"suite{k+1}",s*1.22,1.58,z,s*a*.67,1.32,z*.75)
        if n==150:
            view("service",0,1.63,3.88,3.18,1.17,.31)
            view("stock",0,1.62,-2.13,-a*.63,1.02,-b+.79)
        if n==161:
            view("nave",0,1.64,b-1.26,0,2.31,-b)
            view("pews",1.,1.62,-b+3.39,0,1.57,b*.56)
        if n==103:
            view("truss",.4,1.65,3.3,a*.67,h*.55,-b*.46)
        for bay in p["bays"]:
            side = bay["side"]
            view("return"+str(side),bay["x"]-side*.35,1.61,b-1.18,bay["x"],1.07,b+bay["depth"]*.74)
    return shots


if __name__=="__main__":
    if sys.argv[1:]==["--phase2"]:
        gallery=frames(rollout=True)
        for group in ("survey","opposite"):
            chosen={k:v for k,v in gallery.items() if k.endswith("_opposite")==(group=="opposite")}
            for suffix in ("before","after"):
                out=REPORT/"phase2"/"badlands"/(group+"_"+suffix)
                out.mkdir(parents=True,exist_ok=True)
                (out/"cameras.json").write_text(json.dumps(chosen,indent=1)+"\n")
                print(out.name,len(chosen))
        sys.exit(0)
    gallery = frames()
    for folder in ["day","evening","night"]:
        chosen = gallery if folder=="day" else {k:v for k,v in gallery.items()
            if int(k.split("_")[0]) in BENCH and k.split("_")[1] in ["street","lounge","entry","nave","kitchen","aisle"]}
        out = REPORT / folder
        out.mkdir(exist_ok=True)
        (out/"cameras.json").write_text(json.dumps(chosen,indent=1)+"\n")
        print(folder,len(chosen))
