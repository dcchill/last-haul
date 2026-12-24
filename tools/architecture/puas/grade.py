"""Triangulate the measured parcel, retained aprons and two adjacent imported street strips.

The curb edge is shared with the apron. Generate the physical surface from the
same triangles in Godot. No road synthesis, rescaling or modification of the DEM.
"""
from itertools import pairwise
from math import floor, ceil, radians, sin, cos, dist


def to_world(lot, xyz):
    x,y,z = xyz
    ox,oy,oz = lot["origin"]
    yaw = radians(lot["yaw"])
    return [ox+x*cos(yaw)+z*sin(yaw),oy+y,oz-x*sin(yaw)+z*cos(yaw)]


def height(terrain, x, z):
    i = (x - terrain["x0"])/terrain["step"]
    j = (z - terrain["z0"])/terrain["step"]
    rows = terrain["heights"]
    if not (0 <= i <= len(rows[0])-1 and 0 <= j <= len(rows)-1):
        raise ValueError(f"outside elevation patch {x}, {z}")
    u = min(floor(i),len(rows[0])-2)
    v = min(floor(j),len(rows)-2)

    def row(k):
        return rows[k][u]*(u+1-i)+rows[k][u+1]*(i-u)
    return row(v)*(v+1-j)+row(v+1)*(j-v)


def sample(stations, x, key):
    for a,b in pairwise(stations):
        if a["x"]-1e-6 <= x <= b["x"]+1e-6:
            t = (x-a["x"])/(b["x"]-a["x"])
            return tuple(p+(q-p)*t for p,q in zip(a[key],b[key]))
    raise ValueError(f"missing {key} coverage at {x}")


def panels(lot):
    """Yield material, local triangle vertices. Author in Godot coordinates, Y up."""
    strips = lot["extended_road"]
    near = lot["aprons"]
    x0 = max(stations[0]["x"] for stations in strips.values())
    x1 = min(stations[-1]["x"] for stations in strips.values())
    if x0 > -9 or x1 < 9:
        raise ValueError("insufficient road coverage for inspection")
    xs = {i*.5 for i in range(ceil(2*x0),floor(2*x1)+1)}
    for stations in [*strips.values(), *near.values()]:
        xs.update(s["x"] for s in stations if x0 <= s["x"] <= x1 and
                  abs(s["x"]-round(s["x"]*2)*.5)>.01)
    terrain = lot["terrain"]

    def ground(x, z):
        return x, height(terrain,x,z), z

    def segment(mat, a, b, c, d):
        for tri in ((a,b,c),(a,c,d)):
            # Up-facing even on the reverse (north) run. Keep vertical nosings.
            p,q,r = tri
            area = (q[2]-p[2])*(r[0]-p[0])-(q[0]-p[0])*(r[2]-p[2])
            if min(dist(p,q),dist(q,r),dist(r,p)) < .0001:
                continue
            yield mat, tri if area >= 0 else tri[::-1]

    def patch(a, b, c, d, steps):
        start,end = (a,b)
        for n in range(1,steps+1):
            def mix(p,q):
                return p[2] + (q[2]-p[2])*n/steps
            left = ground(a[0],mix(a,d)) if n<steps else d
            right = ground(b[0],mix(b,c)) if n<steps else c
            yield from segment("lot_grit",start,end,right,left)
            start,end = left,right

    for a,b in pairwise(sorted(xs)):
        private = a >= -6.5 and b <= 6.5
        for side, z, limit in (("front",3.8,29),("rear",-19,-49)):
            s = near[side] if private else strips[side]
            g,h = [sample(s,u,"ground") for u in (a,b)]
            k,l = [sample(s,u,"center") for u in (a,b)]
            m,n = [sample(s,u,"far") for u in (a,b)]
            yield from segment("asphalt",g,h,l,k)
            yield from segment("asphalt",k,l,n,m)
            yield from patch(m,n,ground(b,limit),ground(a,limit),12)
            if not private:
                yield from patch(ground(a,z),ground(b,z),h,g,12)
                continue
            p,q = [sample(s,u,"curb") for u in (a,b)]
            # Rear carriage opening has a rolled lip. The apron meets the
            # measured road surface at the truck path, without a raised step.
            if side=="rear":
                def lowered(edge, foot):
                    amount = min(1,max(0,(edge[0]+.5)*2),max(0,(5.5-edge[0])*2))
                    return edge[0], edge[1]*(1-amount)+foot[1]*amount, edge[2]
                p,q = lowered(p,g),lowered(q,h)
            if side=="front":
                yield from segment("granite",g,p,q,h)
            else:
                yield from segment("granite",h,q,p,g)
            # Cap and tightly jointed pours share vertices with the walk.
            t = .027 if side=="front" else .013
            a0,b0 = (a,-.03,z),(b,-.03,z)
            for portion in (.235, .5, .755, 1-t, 1):
                def edge(pt):
                    return pt[0], -.03+(pt[1]+.03)*portion, z+(pt[2]-z)*portion
                a1,b1 = edge(p),edge(q)
                yield from segment("granite" if portion==1 else "paving",a0,b0,b1,a1)
                a0,b0 = a1,b1
        if not private:
            yield from patch(ground(a,-19),ground(b,-19),ground(b,3.8),ground(a,3.8),24)

    # Exposed sides of the stem wall run into soil. Keep both sides at grade,
    # without a floating pad when the envelope meets the downhill verge.
    for x in (-6.5,6.5):
        profile = []
        for side,z in (("rear",-19),("front",3.8)):
            curb = sample(near[side],x,"curb")
            profile.append((x,curb[1],curb[2]))
            profile.append((x,-.03,z))
        profile.sort(key=lambda p:p[2])
        for a,b in pairwise(profile):
            points = [a,(x,-1.64,a[2]),(x,-1.64,b[2]),b]
            if x>0:
                points.reverse()
            yield from segment("granite",*points)
