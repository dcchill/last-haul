"""Fit partition plaster to the underside of upper floor finishes."""


def seat_partitions(plan, groups):
    """End internal plaster below the wood finish wherever a full deck covers it.

    The concrete wall still bears on the slab. Lower its visible cap inside
    the flooring by 8 mm to avoid two upward faces at the same elevation.
    Leave the stair opening, upper room bases and physics solids alone.
    """
    def intersection(a,b):
        return max(0,min(a[2],b[2])-max(a[0],b[0]))*max(0,min(a[3],b[3])-max(a[1],b[1]))

    def covered(rect, decks):
        # A partition may cross two adjacent or overlapping floorboards.
        left,back,right,front=rect
        strips=sorted({left,right}|{x for d in decks for x in d[::2] if left<x<right})
        for a,b in zip(strips,strips[1:]):
            if b-a<.00005:
                continue
            end=back
            for x,z,u,v in sorted(decks,key=lambda d:d[1]):
                if x<=a+.00005 and u>=b-.00005 and z<=end+.00005:
                    end=max(end,v)
            if end<front-.00005:
                return False
        return True

    count=0
    for level in plan["floors"]:
        top=level["y"]
        rooms=[r["rect"] for r in plan["rooms"] if r["reachable"] and r["floor"]==level["id"]]
        if top<=0 or not rooms:
            continue
        decks=[]
        walls=[]
        for name in ("Shell","Interiors"):
            for material,points,faces,_ in groups.get(name,()):
                if material not in ("wood","plaster") or len(points)!=8 or len(faces)!=6:
                    continue
                x,y,z=zip(*points)
                if abs(max(y)-top)>.00005:
                    continue
                rect=min(x),min(z),max(x),max(z)
                short=min(rect[2]-rect[0],rect[3]-rect[1])
                if material=="wood" and .009<top-min(y)<.027 and short>.25:
                    decks.append(rect)
                elif name=="Shell" and material=="plaster" and short<.215 and top-min(y)>.23:
                    walls.append((rect,points))
        for rect,points in walls:
            if any(intersection(rect,r)>.0001 for r in rooms) and covered(rect,decks):
                for point in points:
                    if abs(point.y-top)<.00005:
                        point.y=top-.008
                count+=1
    return count
