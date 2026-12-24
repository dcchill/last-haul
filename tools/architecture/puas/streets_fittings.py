"""Drain, cover and signal locations. Project onto the *actual* final triangles."""
from collections import defaultdict
from math import atan2

import numpy as np
import shapely as sh

from .streets_bridges import axes


def stations(ground):
    result = defaultdict(list)
    clear = ground.aoi.buffer(-1.45).difference(ground.walls.buffer(1.12))
    sh.prepare(clear)
    ramps = sh.STRtree([line for _,_,line in ground.crossings])
    previous = []
    for key,tags,line in ground.crossings:
        if tags.get("crossing") != "traffic_signals":
            continue
        for at, sign in [(0.,-1),(line.length,1)]:
            anchor, across = axes(line,np.array([at]))
            along = np.array([-across[0,1],across[0,0]])*sign
            accepted = False
            for side in (1,-1):
                for distance in (.55,1.18,1.75,2.65):
                    target = anchor[0] + along*distance + across[0]*1.8*side*sign
                    p = sh.Point(target)
                    if not clear.contains(p) or not .77 < ground.paved.distance(p) < 3.7:
                        continue
                    if any(p.distance(q) < 2.05 for q in previous):
                        continue
                    # Local +Z faces back toward the crosswalk.
                    previous.append(p)
                    result["signal"].append((target,atan2(-along[0],-along[1])))
                    accepted = True
                    break
                if accepted:
                    break
    for s in ground.urban:
        for j,d in enumerate(np.arange(15.3,s.line.length-6.,42.45)):
            center, across = axes(s.line,np.array([d]))
            center,across = center[0],across[0]
            turn = atan2(across[0],across[1])
            run = np.array([across[1],-across[0]])
            for sign in (-1,1):
                target = center + across*sign*(s.width/2-.362)
                p = sh.Point(target)
                if not clear.contains(p) or not .318 < ground.street.boundary.distance(p) < .402:
                    continue
                if len(ramps.query(p,predicate="dwithin",distance=2.)):
                    continue
                result["drain"].append((target,turn))
            if j%2:
                continue
            target = center+across*.63+run*1.5
            if clear.contains(sh.Point(target)):
                result["cover"].append((target,turn))
    return result


def fit(fixtures, pieces, tile, size):
    """Fit ironwork to a local tangent plane and reject abrupt slope changes."""
    rows = [(key,p,turn) for key,values in fixtures.items() for p,turn in values
            if tile[0]+.7 < p[0] < tile[0]+size-.7 and tile[1]+.7 < p[1] < tile[1]+size-.7]
    if not rows:
        return []
    faces = np.vstack([pos[index].reshape(-1,3,3) for _,pos,_,_,index in pieces])
    flat = faces[:,:,[0,2]]
    tree = sh.STRtree(sh.polygons(flat))
    out = []
    for key,p,turn in rows:
        radius = .16 if key == "signal" else .386
        samples = p+np.array([[0,0],[radius,0],[-radius,0],[0,radius],[0,-radius]])
        ids = tree.nearest(sh.points(samples))
        points = faces[ids]
        vectors = np.cross(points[:,2]-points[:,0],points[:,1]-points[:,0])
        y = points[:,0,1]-np.sum(vectors[:,[0,2]]*(samples-points[:,0][:,[0,2]]),axis=1)/vectors[:,1]
        if key != "signal" and (np.ptp(y) > .097 or np.max(np.abs([y[0]-np.mean(y[1:3]),
                                                                  y[0]-np.mean(y[3:])]))>.013):
            continue
        out.append([key,*[round(float(v),5) for v in [p[0],y[0],p[1],turn,
                    (y[1]-y[2])/(2*radius),(y[3]-y[4])/(2*radius)]]])
    return out
