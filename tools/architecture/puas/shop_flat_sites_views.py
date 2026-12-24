"""Camera schedule derived from each sales aisle, stair and working drawer."""
from .lunch_sites import Grid
from .furnish import _point


def poses(p):
    g=Grid(p)
    x,h=g.s["entry"],g.s["rise"]
    w,d=p["width"],p["depth"]
    y=p.get("spawn",[0,-g.s["curb"][0]])[1]+1.571
    v={"street":[g.S*(w*.62+3.092),y,11.93,.13,3.932,-.143,59],
       "front":[-.163,1.562,max(10.313,w*.922),0,4.616,-.062,57],
       "threshold":[x+.211,1.341,1.967,x,1.426,-.272,67],
       "approach":[x-g.S*1.216,y,3.863,x,2.014,-.242,64],
       "rear":[w*.536,1.847,-d-max(10.214,w*.886),0,4.564,-d,62],
       "east":[w*.5+d*.641,4.514,-d*.324,0,4.053,-d*.52,61],
       "west":[-w*.5-d*.672,3.843,-d*.739,0,4.342,-d*.52,55],
       "roof":[w*.607,19.23,-d*1.308,0,9.752,-d*.563,58],
       "sign":[x,1.584,4.596,0,h-.486,.109,43],
       "crest":[1.367,6.151,6.334,0,8.605,.092,53]}
    for o in p["openings"]:
        if o["kind"]=="shopfront" and o["id"]!="stair_display":
            u=o["u"]
            v["bay_"+o["id"]]=[u-.223,1.437,1.128,u,1.234,-.425,51]
            if not p["fixtures"]:
                v["bay_"+o["id"]]=[u-.097,1.541,1.296,u,1.467,-.701,56]
    if not p["fixtures"]:
        v["lock"]=[x+.077,1.255,1.154,x+.446,1.123,-.064,36]
        v["sign"]=[.39,1.501,4.782,0,h-.456,.155,49]
        return v
    f={r["id"]:r for r in p["fixtures"]}
    x0=g.x(g.s["shop"]*.522)
    v["sales"]=[x0,1.574,-1.083,g.x(1.336),1.18,-5.567,65]
    v["hall"]=[g.x(g.width-.754),1.57,-.954,g.x(g.width-.743),3.307,-6.73,62]
    v["landing"]=[g.x(g.width-.747),h+1.597,-9.731,g.x(g.s["shop"]-.067),h+1.231,-8.784,70]
    v["living"]=[g.x(g.s["shop"]-.424),h+1.584,-8.726,g.x(1.314),h+1.216,-3.152,62]
    t=f["till"]
    cx,cz=_point(t,-.19,1.32)
    u,z=t["operator"]
    v["terminal"]=[u,1.588,z+.171*g.S,cx,1.392,cz,51]
    v["counter"]=[g.x(g.s["counter"]-.676),1.569,-9.495,g.x(1.757),1.258,t["at"][2]-.333,64]
    v["aisle"]=[g.x(g.s["counter"]-.581),1.496,g.s["split"]+.853,g.x(1.087),1.274,t["at"][2],66]
    for c in p["searches"]:
        x,y,z=c["at"]
        eye=1.394+(h if y>h else 0)
        v[c["id"]]=[c["stand"][0],eye,c["stand"][1],x,y+.175,z,67]
    for row in p["rooms"]:
        key=row["id"]
        if not row["reachable"] or key in v:continue
        l,b,u,a=row["rect"]
        mid=(l+u)*.5
        floor=h if row["floor"]=="flat" else 0
        x=mid
        z=a-.529
        tx=mid-.393
        tz=b+1.095
        if key=="bedroom":x=g.x(g.width-1.191);tx=g.x(1.24)
        if key=="bath":x=g.x(g.s["wet"]-.578);tx=g.x(g.s["wet"]*.457)
        if key=="kitchen":x=g.x(g.width-.796);tx=g.x(.922);tz=a-2.242
        if key=="reserve":x=g.x(g.s["counter"]-1.16);tx=g.x(1.343)
        v[key]=[x,floor+1.601,z,tx,floor+1.069,tz,69]
    return {k:[round(u,5) for u in val] for k,val in v.items()}
