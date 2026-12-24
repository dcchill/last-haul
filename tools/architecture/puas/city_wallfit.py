"""Check wall decorations against actual glTF dimensions and aperture cuts."""
from . import furnish
from .plan import require

MOUNTS={
    "lunch_room/wall_clock","lunch_room/home","lunch_room/away","lunch_room/hills","lunch_room/menu_board",
    "homestead/landscape","homestead/sorrel","homestead/fern","homestead/pegboard","homestead/plate_shelf",
    "valley_props/paper_towel_dispenser","valley_props/lockout_station","merchants/staff_plate",
    "merchants/department0","merchants/department2","merchants/hours"
}


def check_cupboard(plan, fixture, bounds):
    """A counter's upper case needs backing even above its floor collider."""
    x, y, z = fixture["at"]
    side = fixture["yaw"] % 180 != 0
    u = z if side else x
    lo, hi = bounds
    cabinet = [u+lo[0], y+1.448, u+hi[0], y+hi[1]]
    for opening in plan["openings"]:
        if fixture["room"] not in (opening["a"], opening["b"]):
            continue
        a, sill, b = opening["at"]
        pos, depth = (b, abs(x-a)) if side else (a, abs(z-b))
        half = opening["width"] * .5 + .075
        reveal = [pos-half, sill-.075, pos+half, sill+opening["height"]+.075]
        require(depth >= .76 or not furnish._intersects(cabinet, reveal),
                plan["id"]+"/"+fixture["id"]+" overhead cupboard overlaps "+opening["id"])


def check(plan):
    rooms={r["id"]:r for r in plan["rooms"] if r["reachable"]}
    sources=furnish._sources()
    mounts=[]
    for f in plan["fixtures"]:
        if f["asset"]=="valley_props/kitchen_counter":
            check_cupboard(plan, f, sources[f["asset"]])
        if f["asset"] in MOUNTS and "size" not in f:
            lo,hi=sources[f["asset"]]
            mounts.append((f,max(-lo[0],hi[0]),lo[1],hi[1]))
    for f in plan.get("notices",[]):
        w,h=(.737,.47) if f["label"] else (.124,.19)
        mounts.append((f,w,-h,h))
    for f in plan.get("bills",[]):
        mounts.append((f,f["size"][0]*.5,-f["size"][1]*.5,f["size"][1]*.5))
    cards=[]
    for f,w,lower,upper in mounts:
        x,y,z=f["at"]
        left,back,right,front=rooms[f["room"]]["rect"]
        yaw=f["yaw"]%360
        key=plan["id"]+"/"+f["id"]
        gap={0:z-back,180:front-z,90:x-left,270:right-x}.get(yaw)
        require(gap is not None and -.005<=gap<=.165,"unsupported wall item "+key)
        side=yaw%180!=0
        axis=z if side else x
        u,v=(back,front) if side else (left,right)
        require(u-.002<=axis-w and axis+w<=v+.002,"overhang at end of partition "+key)
        item=[axis-w,y+lower,axis+w,y+upper]
        for obj in plan["openings"]:
            if f["room"] not in (obj["a"],obj["b"]):
                continue
            a,h,b=obj["at"]
            pos,depth=(b,abs(x-a)) if side else (a,abs(z-b))
            cut=[pos-obj["width"]*.5-.075,h-.075,pos+obj["width"]*.5+.075,h+obj["height"]+.075]
            require(depth>=.32 or not furnish._intersects(item,cut),key+" overlaps "+obj["id"])
        for other in plan["fixtures"]:
            if other["room"]!=f["room"] or other["asset"]!="valley_props/kitchen_counter" or other["yaw"]%360!=yaw:
                continue
            # Fitted overhead cupboard shares the base origin and spans its full run.
            a,h,b=other["at"]
            axis=b if side else a
            lo,hi=sources[other["asset"]]
            rect=[axis+lo[0],h+1.448,axis+hi[0],h+hi[1]]
            require(not furnish._intersects(item,rect),key+" intersects overhead cupboard")
        for room,angle,rect,old in cards:
            if room==f["room"] and angle==yaw:
                require(not furnish._intersects(item,rect),key+" overlaps "+old)
        cards.append((f["room"],yaw,item,key))
    return len(cards)
