"""Terrain-following cover and distribution lines outside the navigation network."""
import numpy as np
import shapely as shp
from shapely.ops import nearest_points

from layout import AXIS, PLAY, STOPS, EXITS, field, rect


def margins(height, layers, paths, pads, cover):
    # Preserve driveable shoulders, stop approaches and a clear surface below
    # the approach fans. None of this detail is needed to traverse a path.
    rng = np.random.default_rng(932)
    lanes = shp.union_all([line for line,_,_ in paths])
    stops = [shp.Point(x-4,z+2) for _,x,z in STOPS]
    strips = [shp.LineString([field(-2060,0),field(2490,0)]).buffer(107)]
    protected = shp.union_all([
        *pads, *layers["concrete"], *strips, *layers["water"],
        rect(*field(0,-217),930,240,AXIS),
        *(p.buffer(w*.5+6) for p,w,_ in paths),
        *(p.buffer(25) for p in stops),
        *(shp.LineString([p,nearest_points(p,lanes)[1]]).buffer(9) for p in stops),
        *(shp.Point(x,z).buffer(36) for _,_,x,z,_ in EXITS),
        *(rect(x,z,w,d,a).buffer(3) for _,x,z,w,d,h,a in cover)
    ])
    shp.prepare(protected)
    # Street poles on the old filter supply, the evacuation road, and the
    # surviving span from the crusher round the southern side of the pit.
    feeders = []
    for alignment in [
        [(-178,-1685),(-238,-1595),(-312,-1497)],
        [(-633,-1327),(-795,-1204),(-1040,-1078),(-1215,-877),(-1300,-755)],
        [(-1503,-502),(-1530,-248),(-1552,73),(-1552,285),(-1460,517),(-1347,691)],
        [(-990,-445),(-916,-235),(-903,93),(-773,195),(-607,172)],
        [(-695,1355),(-811,1380),(-894,1544),(-857,1785),(-601,1877),(-299,1857)],
        [(-45,1833),(167,1781),(332,1795)],
        [(674,1752),(958,1585),(1188,1360),(1243,1194)],
        [(1388,875),(1511,748),(1620,570),(1622,431)]
    ]:
        chain=[]
        for x,z in shp.segmentize(shp.LineString(alignment),48).coords:
            pt = shp.Point(x,z)
            if protected.intersects(pt.buffer(1.5)) or not PLAY.contains(pt.buffer(15)):
                if len(chain)>1:
                    feeders.append(chain)
                chain=[]
            else:
                chain.append((x,z))
        if len(chain)>1:
            feeders.append(chain)
    wires = shp.union_all([shp.LineString(line).buffer(6) for line in feeders])
    # Sample drainage deposits, western jointed tors and quarry spoil in groups
    # with related strike directions. The collar only gets visual distant rocks.
    banks = shp.union_all(layers["wash"]).buffer(28)
    shp.prepare(banks)
    outer = PLAY.buffer(198)
    candidate = rng.uniform([-2210,-2210],[2210,2210],(4400,2))
    x,z = candidate.T
    wetted = shp.contains_xy(banks,x,z)
    west = (x < -1430) & (z > -1380)
    rim = (x > 1630) | (z < -1710)
    cut = (np.abs(x+550)<345) & (np.abs(z-1600)<256)
    pick = west | cut | (wetted & (rng.random(len(x))<.39)) | (rim & (rng.random(len(x))<.17))
    groups = []
    occupied = []
    for i in np.flatnonzero(pick):
        p = candidate[i]
        if any((p[0]-a)**2+(p[1]-b)**2<58**2 for a,b in occupied):
            continue
        heading = rng.normal(-29 if west[i] else 34,24)
        accepted = False
        for j in range(int(rng.integers(2,6))):
            at = p if j==0 else p+rng.normal(0,[18,12])
            u,v = at.round(2)
            large = j==0 and west[i]
            size = (18,11,10) if large else (10,6,4) if j==0 or (j==1 and west[i]) else (5,3,2)
            az = round(heading+rng.normal(0,19))
            footprint = rect(u,v,size[0]+3,size[1]+3,az)
            if protected.intersects(footprint) or wires.intersects(footprint) or not outer.contains(footprint):
                continue
            inside = PLAY.contains(footprint)
            if not inside and (PLAY.intersects(footprint) or not large):
                continue
            groups.append([u,v,*size,az,inside])
            accepted=True
        if accepted:
            occupied.append(p)
    def seated(points):
        return [[round(x,3),round(float(y),3),round(z,3)] for (x,z),y in zip(points,height(np.array(points)))]
    bases = seated([g[:2] for g in groups])
    return dict(lines=[seated(line) for line in feeders],
                tors=[[*base,*g[2:]] for base,g in zip(bases,groups)])
