"""Verify fitted wall goods have space in front, including tall loose furniture."""
from . import furnish, city_wallfit
from .plan import require


def check(plan):
    bounds=furnish._sources()
    panels=[]
    for f in plan["fixtures"]:
        if f["asset"] in city_wallfit.MOUNTS and "size" not in f:
            lo,hi=bounds[f["asset"]]
            panels.append((f,lo[0],hi[0],lo[1],hi[1]))
    for n in plan.get("notices",[]):
        w,h=(.737,.47) if n["label"] else (.124,.19)
        panels.append((n,-w,w,-h,h))
    for n in plan.get("bills",[]):
        w,h=(k/2 for k in n["size"][:2])
        panels.append((n,-w,w,-h,h))
    for item,left,right,bot,top in panels:
        x,y,z=item["at"]
        points=[furnish._point(item,u,d) for u in (left,right) for d in (0.,.286)]
        rect=[min(a for a,b in points),min(b for a,b in points),
              max(a for a,b in points),max(b for a,b in points)]
        for support in plan["fixtures"]:
            if support["room"]!=item["room"] or "size" not in support:
                continue
            center=support["at"][1]+support["center"][1]
            half=support["size"][1]*.5
            if center-half>=y+top or center+half<=y+bot:
                continue
            require(not furnish._intersects(rect,furnish._bounds(support)),
                    f"{plan['id']}/{item['id']} masked by {support['id']}")
    return len(panels)
