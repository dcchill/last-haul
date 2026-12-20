"""Earthworks, structural shells and walkable roads for the fictional blockout."""
import json, gzip
import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from shapely.ops import nearest_points
import shapely as shp

from layout import AXIS, EXITS, SITES, STOPS, PLAY, design, footprint, rect, field, offset, local
from rooms import HOMES, design_rooms, cutouts
from grounds import stop_scene
from build import X0,Z0,X1,Z1,STEP,at,burn,OUT,block

UNITS, PATHS, APRONS, STRIPS = design()
PADS = [
    (0,0,0,452,365),(1,0,0,316,345),(2,0,0,306,305),(3,0,-10,342,225),
    (4,0,15,358,290),(5,0,-51,394,304),(6,0,0,290,258),(7,0,0,280,221),
    (8,0,-43,290,145),(9,-26,15,244,166),(10,0,-10,154,100),(11,0,0,320,260),
    (12,0,-20,300,244),(13,0,0,320,300)]
def platform(i,u,v,w,d):
    _,x,z,_=SITES[i]
    return rect(x+u,z+v,w,d)
PLATS=[platform(*p) for p in PADS]
BOX = X0-4,Z0-4,X1+4,Z1+4

# Covers remain separate from buildings. Coordinates are also used by the
# navigation cutouts so enemies can path around vehicles and through lanes.
def obstacles():
    out=[]
    def put(kind,x,z,w,d,h,a=0):
        out.append((kind,x,z,w,d,h,a))
    for i,(_,x,z,_) in enumerate(SITES):
        for j,(u,v) in enumerate([(-21,10),(18,-11),(48,12)]):
            if i in (9,10) and j==2:continue
            put(["divider","salvage","wreck"][(i+j)%3],x+u,z+v,4.6,2,1.8,j*9-12)
    for i,(label,x,z) in enumerate(STOPS):
        put(["wreck","salvage","divider"][i%3],x,z,4.6,2,1.8,(i*47)%180)
        put("outcrop",x+8,z-7,8,6,3,(i*41)%180)
    for u in (-134,-66,62,128):
        for v in (55,119):
            put("airframe",*local(4,u,v),43,36,10,7 if v==55 else -8)
    for u in (-92,92):
        for v in range(-165,-20,16):
            put("solar",*local(5,u,v),139,5,4)
    for u in (52,112):
        put("lagoon",*local(6,u,-59),44,57,1)
    for site,u,v in [(10,-10,21),(10,25,22),(0,-85,101),(9,60,-42)]:
        put("mast",*local(site,u,v),5,5,48)
    for x,z in [(-690,264),(1466,-332),(-1225,624),(-496,-1022),(1492,237)]:
        put("checkpoint",x,z,10,4,4)
    # Staging cover is offset from each through lane. The beacon sits on
    # a level shoulder with at least two exits to the county circuit.
    for kind,x,z,a in [("outcrop",-1862,-300,27),("divider",-1820,-290,78),
            ("salvage",-1033,-1812,20),("wreck",-1005,-1843,12),
            ("divider",1584,-696,10),("outcrop",1621,-660,46),
            ("wreck",-144,1856,34),("salvage",-182,1829,-12)]:
        put(kind,x,z,10 if kind=="outcrop" else 5,6 if kind=="outcrop" else 2,3 if kind=="outcrop" else 1.8,a)
    for x,z in [(-780,1370),(-810,1544),(-235,1624),(1365,167),(1447,183),(1592,401),
                (935,720),(-119,691),(-1092,1081),(1629,-1111),(1120,-1338),(-1005,681)]:
        put("outcrop",x,z,14,8,5,(x+z)%180)
    for z,gate in [(-176,-12),(142,0)]:
        for a,b in [(-225,gate-10),(gate+10,225)]:
            put("rampart",*local(0,(a+b)/2,z),b-a,1.4,5.4)
    for x,gate in [(-225,0),(225,3)]:
        for a,b in [(-176,gate-10),(gate+10,142)]:
            put("rampart",*local(0,x,(a+b)/2),b-a,1.4,5.4,90)
    for x in (38,57,76,95):
        put("target",*local(12,x,-95),2.4,1.1,2.4)
    put("backstop",*local(12,66,-118),95,3,5)
    # A sheltered holding position before the exposed last few metres.
    # Leave a vehicle turning circle and both sides of each beacon open.
    put("divider",*local(0,-28,112),5,2,1.1,28)
    put("salvage",*local(6,-28,111),5,2,1.8,18)
    put("wreck",*local(1,-28,124),5,2,1.8,-21)
    return out
COVER=obstacles()

def works(y,developed):
    z,x=np.mgrid[Z0:Z1+1:STEP,X0:X1+1:STEP]
    # Preserve surveyed relief beyond the work limits.
    qx,qz = local(8,31,310)
    # A terraced extraction pit with an uncut side for the haul ramp.
    r = np.hypot((x-qx)*.82,z-qz)+7*np.sin(x*.046)+6*np.cos(z*.025)
    ramp = np.clip((np.abs(x-qx+82)+np.maximum(z-qz,0)-24)/70,0,1)
    y -= sum(np.clip((edge-r)/22,0,1) for edge in [249,186,126,67])*4.8*ramp
    developed[r<255]=255
    sites = []
    targets = []
    for i,pad in enumerate(PLATS):
        _,cx,cz,_ = SITES[i]
        h = float(at(y,np.array([[cx,cz]]))[0])
        targets.append(h)
        sites.append(pad)
    # One plane through the hangars, apron and foundations, not the entire valley.
    sites.append(shp.union_all([rect(*field(0,0),2110,144,AXIS),
        rect(*field(0,-176),980,328,AXIS),
        *(p.buffer(22) for p,_,_ in PATHS if p.distance(rect(*field(0,0),1980,46,AXIS))<1)]))
    targets.append(float(at(y,np.array([field(0,0)]))[0]))
    for _,_,sx,sz,_ in EXITS:
        sites.append(shp.Point(sx,sz).buffer(26))
        targets.append(float(at(y,np.array([[sx,sz]]))[0]))
    for _,sx,sz in STOPS:
        sites.append(shp.Point(sx,sz).buffer(8))
        targets.append(float(at(y,np.array([[sx,sz]]))[0]))
    def flatten():
        for i,(h,pad) in enumerate(zip(targets,sites)):
            blend = 90 if i<=len(PLATS) else 36
            u,v,w,d=pad.bounds
            sub = np.s_[int((v-Z0-blend-32)/8):int((d-Z0+blend+40)/8),
                        int((u-X0-blend-32)/8):int((w-X0+blend+40)/8)]
            mask=shp.contains_xy(pad.buffer(10),x[sub],z[sub])
            dist=ndi.distance_transform_edt(~mask)*8
            weight=np.clip(1-dist/blend,0,1)
            weight=weight**2*(3-2*weight)
            y[sub]+=(h-y[sub])*weight
            if i<len(PLATS):
                developed[sub][mask]=255
    flatten()
    # Filter elevations along the centreline. Carry them across both shoulders.
    road_seed=np.zeros_like(developed)
    road_h=np.zeros_like(y)
    for line,w,dirt in PATHS:
        pts=np.array(shp.segmentize(line,3).coords)
        vals=ndi.gaussian_filter1d(at(y,pts),19,mode="nearest")
        ix,iz=np.rint((pts-[X0,Z0])/8).astype(int).T
        road_seed[iz,ix]=1
        road_h[iz,ix]=vals
    dist,indices=ndi.distance_transform_edt(1-road_seed,return_indices=True)
    target=ndi.gaussian_filter(road_h[tuple(indices)],1.35)
    weight=np.clip((6.2-dist)/4,0,1)
    y+=(target-y)*weight**2*(3-2*weight)
    flatten()
    # Blend the longitudinal profile where roads leave level courts. Keep
    # the decks fixed so the street and entrance stay at exactly one height.
    decks = burn([p.buffer(9) for p in sites], BOX, y.shape)>0
    shoulders = np.where(decks, 0., np.clip((6-dist)/3,0,1)).astype("f")
    for _ in range(6):
        y += (ndi.gaussian_filter(y,2.2)-y)*shoulders
    developed[dist<1.6]=255
    # Keep a narrow worn footpath to the roadside supplies. No paving.
    lines=shp.union_all([line for line,w,_ in PATHS])
    for _,sx,sz in STOPS:
        p=shp.Point(sx-4,sz+2)
        spur=shp.LineString([p,nearest_points(p,lines)[1]]).buffer(5)
        developed[burn([spur],BOX,y.shape,True)>0]=255
    developed[burn([rect(x,z,w,d,a) for kind,x,z,w,d,h,a in COVER],BOX,y.shape,True)>0]=255
    # Remove elevation seams in the airfield pavement and close the door thresholds.
    return y

def walls(unit):
    _,role,x,z,w,d,h,a,enter=unit
    if not enter:
        return [(footprint(unit),h)]
    gap = min(w*.64,29 if role in ("Hangar","Maintenance") else 8 if h>=8 else 3.6)
    if role in HOMES:
        gap = 1.55
    def part(u,v,l,t):
        return rect(*offset(x,z,u,v,a),l,t,a)
    parts = [part(u,0,.44,d) for u in (-w/2+.22,w/2-.22)]
    for sign in (-1,1):
        for side in (-1,1):
            parts.append(part(side*(w+gap)/4,sign*(d/2-.22),(w-gap)/2,.44))
    return [(p,h) for p in parts]

def solids():
    blocks=[]
    for b in UNITS:
        _,role,x,z,w,d,h,a,enter=b
        for g,height in walls(b):
            blocks.append((g,height,True))
        if enter:
            blocks.append((footprint(b),h+.37,True,h))
    return blocks

def navigation(heights, rooms):
    # The wilderness stays off the AI graph. Courtyards, streets and both
    # entrances of the open shells are traversable, with clearance for an agent.
    corridors = [p.buffer(w*.5-1,quad_segs=3) for p,w,_ in PATHS]
    lanes = shp.union_all([line for line,w,_ in PATHS])
    for _,x,z in STOPS:
        foot=shp.Point(x-4,z+2)
        near=nearest_points(foot,lanes)[1]
        corridors.append(shp.LineString([foot,near]).buffer(5,quad_segs=4))
        corridors.append(foot.buffer(8,quad_segs=6))
    surface=shp.union_all(corridors+PLATS+APRONS+[rect(*field(0,-217),901,211,AXIS),
        *(shp.Point(x,z).buffer(14) for _,_,x,z,_ in EXITS)])
    cut=[p for b in UNITS for p,h in walls(b)]
    cut.extend(rect(x,z,w,d,a) for kind,x,z,w,d,h,a in COVER)
    for unit,room,boxes in rooms:
        cut.extend(cutouts(unit,boxes))
        for _,x,z,w,d in room.get("approach",{}).get("plots",[]):
            cut.extend(cutouts(unit,[(x,z+unit[5]/2,w/2,d/2)]))
    scenes = staging()
    for name,x,z in STOPS:
        if name in scenes:
            for _,a,b,w,d,*yaw in [scenes[name][:5],*scenes[name][5:]]:
                cut.append(rect(x-4+a,z+2+b,w,d))
    # Leave the 1.55 m domestic doors passable after agent clearance.
    surface=surface.difference(shp.union_all(cut).buffer(.41,join_style="mitre"))
    # Remove slivers near overlapping shoulders. Subdivide long road edges so
    # the navmesh can follow the grade of the switchback and main approaches.
    surface=shp.set_precision(surface.buffer(-.26,quad_segs=1).buffer(.26,quad_segs=1),.1)
    surface=shp.segmentize(surface.simplify(.24),12)
    triangles=shp.constrained_delaunay_triangles(surface)
    coords=shp.get_coordinates(shp.orient_polygons(triangles)).reshape(-1,4,2)[:,:3]
    pts,idx=np.unique(coords.reshape(-1,2),axis=0,return_inverse=True)
    vs=np.c_[pts[:,0],heights(pts),pts[:,1]].astype('<f4')
    with gzip.GzipFile(str(OUT/'badlands_nav.gz'),'wb',mtime=0) as f:
        block(f,vs)
        block(f,idx.astype('<i4'))
    return len(coords)

def staging():
    return {STOPS[i][0]:stop_scene(i) for i in range(len(STOPS))}

def export(mesh,layers):
    height=mesh[-1]
    def point(x,z):
        return [x,round(float(height(np.array([[x,z]]))[0]),3),z]
    def paved(l):
        return round(shp.union_all([p.intersection(PLAY) for k in ['road','concrete'] for p in l[k] if p.intersects(PLAY)]).area)
    units=[[i,role,*point(x,z),w,d,h,a,enter] for i,role,x,z,w,d,h,a,enter in UNITS]
    sites=[[name,*point(x,z),sign] for name,x,z,sign in SITES]
    cover=[[kind,*point(x,z),w,d,h,a] for kind,x,z,w,d,h,a in COVER]
    exits=[[key,name,*point(x,z),vehicle] for key,name,x,z,vehicle in EXITS]
    stops=[[name,*point(x-4,z+2)] for name,x,z in STOPS]
    perimeter=[point(*p) for p in np.array(shp.segmentize(PLAY,95).exterior.coords)[:-1].round(2)]
    routes = [np.array(shp.segmentize(p,4).coords) for p,_,_ in PATHS]
    grades = [np.max(np.abs(np.diff(height(r)))/np.linalg.norm(np.diff(r,axis=0),axis=1)) for r in routes]
    report = dict(paved_m2=paved(layers),
        road_m=round(sum(p.length for p,_,dirt in PATHS if not dirt)),
        track_m=round(sum(p.length for p,_,dirt in PATHS if dirt)),
        peak_grade=round(float(max(grades)),4),nearest_site_m=np.rint(cKDTree(
        [[r[1],r[3]] for r in sites]).query([[r[1],r[3]] for r in sites],k=2)[0][:,1]).astype(int).tolist())
    print("Grades",[(i,round(float(g),3)) for i,g in enumerate(grades) if g>.095],report,flush=True)
    rooms = list(design_rooms())
    count = navigation(height, rooms)
    from verges import margins
    verges = margins(height,layers,PATHS,PLATS,COVER)
    (OUT/'badlands_plan.json').write_text(json.dumps(dict(sites=sites,units=units,cover=cover,
        verges=verges,exits=exits,stops=stops,staging=staging(),markers=perimeter,metrics=report,rooms=[r for _,r,_ in rooms]),
        separators=(',',':'))+'\n')
    return count
