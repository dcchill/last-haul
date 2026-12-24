"""Survey-relative inspection cameras. Drawer views start at their stand."""
from .lunch_sites import Grid
from .furnish import _point


def poses(p):
    g=Grid(p)
    w,d=p["width"],p["depth"]
    h=g.s["rise"]
    x=g.s["entry"]
    height=p.get("spawn",[0,-g.s["curb"][0]])[1]+1.64
    cams={
        "street":[-g.S*(w*.72+2.2),height,9.82,0,2.844,-.316,57],
        "front":[-.164,1.54,max(8.648,w*.752),0,3.752,-.12,56],
        "threshold":[x+.182,1.398,2.056,x,1.514,-.322,69],
        "approach":[x-.497*g.S,height,3.602,x,1.992,-.329,68],
        "rear":[w*.383,1.724,-d-max(w*.767,8.582),0,3.551,-d,59],
        "roof":[w*.58,14.423,-d-4.27,0,6.328,-d*.514,61],
        "east":[w/2+d*.633,3.05,-d*.419,0,3.603,-d*.518,54],
        "west":[-w/2-d*.646,3.784,-d*.689,0,3.81,-d*.469,54],
        "sign":[x,1.53,4.28,.13,3.418,.039,41],
        "crown":[.82,6.013,5.448,-.09,6.974,.046,54],
    }
    if p["access"]=="inaccessible":
        o=next(o for o in p["openings"] if o["kind"]=="shopfront")
        u=o["u"]
        cams["cabinet"]=[u-.401,1.419,.923,u,.941,-.586,46]
        cams["lock"]=[x+.202,1.242,.922,x+.441,1.028,-.065,34]
        return cams
    items={f["id"]:f for f in p["fixtures"]}
    r={v["id"]:v["rect"] for v in p["rooms"] if v["reachable"]}
    A,end=g.s["counter_width"],g.s["service"]
    tilt=min(A-.534,4.121)
    till=items["till"]
    t,y,z=till["at"]
    cx,cz=_point(till,-.19,1.32)
    ax,az=till["operator"]
    cams.update(
        dining=[g.x(min(A-.62,3.85)),1.598,-1.112,g.x(2.5),1.137,z-.644,66],
        aisle=[g.x(tilt),1.567,end+.726,g.x(1.947),1.466,z+1.14,68],
        terminal=[ax,1.575,az+.178*g.S,cx,1.376,cz,49],
        menu=[g.x(.912),1.796,z+.125,g.x(.014),1.935,z,84],
        counter=[g.x(3.421),1.55,z-.893*g.S,g.x(1.602),1.113,z-.413*g.S,45])
    if "booth_0" in items:
        x,_,z=items["booth_0"]["at"]
        cams["booth"]=[x-g.S*1.774,1.446,z+.742,x,1.03,z,56]
    for row in p["searches"]:
        x,y,z=row["at"]
        u,v=row["stand"]
        cams[{"ledger":"ledgers","cartons":"stock","pantry":"cupboard"}[row["id"]]]=[
            u,y+1.418-(y%h),v,x,y+.271,z,66]
    for key,(l,b,u,a) in r.items():
        if key=="dining":continue
        floor=next(i["floor"] for i in p["rooms"] if i["id"]==key)
        y=h if floor=="club" else 0
        def look(x,z,tx,tz,ty=1.147,angle=69):
            cams[key]=[x,y+1.611,z,tx,y+ty,tz,angle]
        if key=="kitchen":
            look(g.x(g.s["axis"]),a-.521,(l+u)/2,b+1.285)
        elif key=="stores":
            look((l+u)/2,a-.396,items["cartons"]["at"][0],b+.723)
        elif key=="hall":
            look((l+u)/2,-.979,(l+u)/2,end+2.946,3.386,62)
        elif key=="return":
            look((l+u)/2,b+.569,g.x(A-.138),a-.723,1.206)
        elif key=="banquet":
            look(g.x(A-.518),b+1.054,g.x(min(2.145,A*.5)),a-2.95)
            if "reception" in items:
                cams["place_setting"]=[g.x(3.771),y+1.548,b+2.203,g.x(1.989),y+.796,b+3.293,58]
                cams["tea_service"]=[g.x(2.011),y+1.584,a-3.011,g.x(A-.656),y+1.261,b+4.553,68]
        elif key=="parlor":
            look(g.x(A-1.131),b+.34,g.x(1.44),-1.978)
        elif key=="office":
            look(g.x(g.width-.728),a-.527,items["ledger"]["at"][0],b+.723)
        elif key=="wash":
            look((l+u)/2,a-.536,(l+u)/2,b+.842,.992)
        else:look((l+u)*.5,a-.504,l+.784,b+.767)
    return {k:[round(x,5) for x in v] for k,v in cams.items()}
