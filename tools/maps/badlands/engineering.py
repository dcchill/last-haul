"""Graded highway, road bridges and landing strip on the River Bend survey.

Use visit.py to build the plans first. Drawings, checks and meshes use the same
metre coordinates. The approved natural review remains independently runnable.
"""
import json

import numpy as np
from scipy.spatial import Delaunay, cKDTree
import shapely as shp

from basin import AIR, rectangle
import towns
from yards import footprint as yard_bounds
from bend import (SOURCE, DATUM, WORK, STEP, channel, rills, canyon_road, terrain,
                  triangle_height, write_mesh, formations, population)
from redrock import REPORT


def grid_vertices():
    z,x = np.mgrid[425:1055,425:1055]
    return (z.ravel(),x.ravel()), np.stack([x.ravel(),z.ravel()],-1)*STEP-6000


def field(y,repair,items):
    # A gently falling 18/36 strip with an east apron. Turnoffs curve
    # toward the parallel taxi lane. Keep a gravel verge inside clearways.
    slabs=[rectangle(AIR[key]) for key in ["runway","apron","kestrel"]]
    slabs.append(shp.box(-1302,-149,-1278,1228))
    for end in [-1,1]:
        z = 520+end*770
        slabs.append(shp.LineString([(-1416,z),(-1365,z-end*20),(-1304,z-end*94),
                                     (-1254,z-end*133)]).buffer(12,quad_segs=8))
    # A separate working stand and a one-lane delivery spur behind the shops.
    x,z=repair["anchor"]
    slabs.extend([shp.box(-1146,z-23,x+36,z+23),shp.box(x+35,z-4,-1055,z+4)])
    dispatch=json.loads((REPORT/"flight.json").read_text())
    ox,oz=dispatch["anchor"]
    slabs.append(shp.box(-1146,oz-20,ox+16,oz+20))
    canopy=json.loads((REPORT/"shade.json").read_text())
    sx,sz=canopy["anchor"]
    slabs.extend([shp.box(-1146,sz-26,sx+28,sz+26),shp.box(-1146,802,-1087,883),
                  shp.box(-1096,oz,-1086,660),shp.box(-1096,670,-1086,834)])
    for item in items:
        if item["family"]=="hangar":
            cx,cz=item["anchor"]
            w=item["w"]*.5
            slabs.append(shp.box(-1146,cz-w-1,cx,cz+w+1))
    pad=shp.union_all(slabs)
    assert len(shp.get_parts(pad))==2 and pad.is_valid
    def level(p):
        fall=.57*np.clip((p[:,0]-(x+36))/97,0,1)
        return np.where(p[:,0] > -800,7.93,8.65-.00081*p[:,1]-fall)
    ids,p = grid_vertices()
    near=(p[:,0]<-500)&(p[:,0]>-1570)&(p[:,1]<1620)&(p[:,1]>-585)
    dist=shp.distance(pad,shp.points(p[near]))
    blend=np.clip((30-dist)/18,0,1)
    v=y[ids]
    v[near] += blend*(level(p[near])-.135-v[near])
    y[ids]=v
    # Constrain the triangulation so the open areas between the exits stay unpaved.
    tris=shp.get_coordinates(shp.get_parts(shp.constrained_delaunay_triangles(pad)))
    pts=tris.reshape(-1,4,2)[:,:3].reshape(-1,2)
    vertices=np.c_[pts[:,0],level(pts),pts[:,1]]
    faces=np.arange(len(pts)).reshape(-1,3)
    a,b,c=vertices[faces].transpose(1,0,2)
    flip=np.cross(c-a,b-a)[:,1]<0
    faces[flip]=faces[flip,::-1]
    # Bed the concrete in a sloping band of compacted stone. Give the
    # band its own normal and shader region to preserve the slab arris.
    verge=pad.buffer(1.09,quad_segs=2).difference(pad)
    ring=shp.get_coordinates(shp.get_parts(shp.constrained_delaunay_triangles(verge)))
    p=ring.reshape(-1,4,2)[:,:3].reshape(-1,2)
    gravel=np.c_[p[:,0],level(p)-.215*shp.distance(pad,shp.points(p)),p[:,1]]
    links=np.arange(len(p)).reshape(-1,3)
    a,b,c=gravel[links].transpose(1,0,2)
    flip=np.cross(c-a,b-a)[:,1]<0
    links[flip]=links[flip,::-1]
    faces=np.concatenate([faces,links+len(vertices)])
    vertices=np.concatenate([vertices,gravel])
    pts=np.concatenate([pts,p+[6000,0]])
    return (vertices,faces,pts),shp.union_all([rectangle(AIR["clear"]),pad.buffer(15)])


def roads(y,wet,sections,items):
    samples=[]
    for index,(name,row) in enumerate(sections.items()):
        line=np.array(row["centreline_xyz"])
        lengths=np.hypot(*np.diff(line[:,[0,2]],axis=0).T)
        line=line[np.r_[True,lengths>.03]]
        offsets=np.r_[0,np.linalg.norm(np.diff(line[:,[0,2]],axis=0),axis=1).cumsum()]
        t=np.linspace(0,offsets[-1],int(offsets[-1]/1.4)+2)
        p=np.stack([np.interp(t,offsets,a) for a in line.T],1)
        direction=np.gradient(p[:,[0,2]],axis=0)
        direction/=np.linalg.norm(direction,axis=1)[:,None]
        bridge=name.endswith('bridge')
        # Paved crown, semi-width, chainage, section, deck flag, road normal
        # and height gradient per metre for continuous vertical interpolation.
        samples.append(np.c_[p[:,0],p[:,2],p[:,1],t*0+row["width_m"]/2,t,t*0+index,
                             t*0+bridge,-direction[:,1],direction[:,0],np.gradient(p[:,1],t)])
    source=np.concatenate(samples)
    tree=cKDTree(source[:,:2])
    ids,p=grid_vertices()
    bridge_ends=np.array([v[i,:2] for v in samples if v[0,6] for i in (0,-1)])
    distance,nearest=tree.query(p)
    s=source[nearest]
    # Exact channel heights stay protected across both bridge approaches.
    factor=np.clip((18-distance)/7,0,1)
    factor[(s[:,6]>0)|wet[ids]]=0
    ends=cKDTree(bridge_ends)
    factor[(ends.query(p)[0]<12)&~wet[ids]]=1
    v=y[ids]
    v+=(s[:,2]-v-.16)*factor
    y[ids]=v
    towns.bed_slabs(y,ids,p,distance,items)
    # Build a single continuous paved surface over forks and intersections.
    # Stagger samples across the grade to avoid long or coplanar triangles.
    sets=[]
    for k in range(-5,6):
        lane=source
        shift=np.sign(k)*lane[:,3]*min(abs(k)/3,1)+np.sign(k)*max(0,abs(k)-3)*1.25
        select=(lane[:,6]==0)|(abs(k)<=4)
        sets.append((lane[:,:2]+lane[:,7:9]*shift[:,None])[select])
    # Roll the gravel around dead ends and allow a wider turning arc
    # between connecting lanes. Include full rings so Delaunay can follow
    # the curve without a straight cut at the end of the driving surface.
    hubs={}
    for line in samples:
        for end in line[[0,-1]]:
            key=tuple(end[:2])
            hubs[key]=max(hubs.get(key,0),end[3])
    for key,w in hubs.items():
        for r in np.arange(1.,w+5.1,1.):
            a=np.arange(0,2*np.pi,1.21/r)
            sets.append(key+r*np.c_[np.cos(a),np.sin(a)])
    candidates=np.round(np.concatenate(sets),3)
    _,take=np.unique(np.rint(candidates*8),axis=0,return_index=True)
    pts=candidates[take]
    distance,id_at=tree.query(pts)
    rows=source[id_at]
    delta=pts-rows[:,:2]
    along=delta[:,0]*rows[:,8]-delta[:,1]*rows[:,7]
    across=(delta*rows[:,7:9]).sum(axis=1)
    width=rows[:,3]
    deck=rows[:,6]>0
    y_base=triangle_height(y,pts)
    level=rows[:,2]+.151+along*rows[:,9]-abs(across)*.021
    # A tapered crown at an intersection must be continuous even where
    # the nearest arm changes. Fit the finished level to the local road
    # neighbourhood before turning down the gravel shoulder.
    dist,index=cKDTree(pts).query(pts,k=48)
    weights=np.exp(-dist**2/5.8)
    level=(weights*level[index]).sum(1)/weights.sum(1)
    at_hub,hub=cKDTree(list(hubs)).query(pts)
    radii=np.array(list(hubs.values()))[hub]
    # Smooth union between a carriageway and its turning bulb. Fade the
    # crown out across the full junction instead of cutting a hard V.
    shoulder=distance-width
    bulb=at_hub-radii-1.34
    bevel=np.maximum(0,2.9-np.abs(shoulder-bulb))
    edge=np.minimum(shoulder,bulb)-bevel**2/11.6
    apron=np.clip((edge-.03)/2.28,0,1)
    near_bridge=ends.query(pts)[0]<9
    supported=deck & (at_hub>6.1) & (distance<=width+1.29) & (np.abs(across)<width+1.265)
    apron[supported]=0
    # Keep high bank vertices clear of the driving surface. Adjust only
    # supports under the new pavement. Never flatten the bridge channel.
    problem=(y_base>level-.068)&(distance<width+.4)&~deck
    ix,iz=((pts[problem]+6000)/STEP).T.astype(int)
    for a,b in [(0,0),(1,0),(0,1),(1,1)]:
        np.minimum.at(y,(iz+a,ix+b),level[problem]-.13)
    y_base=triangle_height(y,pts)
    grade=np.maximum(level,y_base+.024)
    grade[deck]=level[deck]
    grade=grade*(1-apron)+(y_base-.06)*apron
    pos=np.c_[pts[:,0],grade,pts[:,1]]
    # Keep winding consistent with the terrain and cut only the triangles
    # which span open space between otherwise unrelated road branches.
    triangulation=Delaunay(pts)
    faces=triangulation.simplices
    edges=np.linalg.norm(pts[faces]-pts[faces[:,[1,2,0]]],axis=2)
    faces=faces[(edges.max(axis=1)<3.25) | (near_bridge[faces].all(axis=1)&(edges.max(axis=1)<7.2))]
    # Seat every exposed boundary on the actual terrain triangles. Only
    # the deck between abutments has a structural bearing above the bed.
    sides=np.concatenate([faces[:,[k,(k+1)%3]] for k in range(3)])
    edge_pairs,counts=np.unique(np.sort(sides,axis=1),axis=0,return_counts=True)
    rim=edge_pairs[counts==1]
    # End rings can make an oblique edge from a deck point to the
    # outside of an abutment. Bed BOTH ends of these short edges.
    for deck_line in samples:
        if not deck_line[0,6]:
            continue
        start=deck_line[0,:2]
        direction=deck_line[-1,:2]-start
        length=np.linalg.norm(direction)
        normal=direction[::-1]*[1,-1]/length
        d=pts[rim]-start
        cross=np.abs(d@normal)
        chainage=d@(direction/length)
        bearing=(cross<deck_line[0,3]+1.35)&(chainage>6.31)&(chainage<length-6.31)
        transitions=bearing.any(axis=1)&~bearing.all(axis=1)
        supported[rim[transitions].ravel()]=False
    outside=np.unique(rim)
    soil=outside[~supported[outside]]
    pos[soil,1]=y_base[soil]-.085
    # The height difference between road and terrain is linear until
    # the edge crosses a grid line or a triangle diagonal. Check every
    # such crossing so even a narrow dip between samples is supported.
    seam=rim[~supported[rim].any(axis=1)]
    drop=np.zeros(len(pts))
    for axis in ([1,0],[0,1],[1,1]):
        u,v=(pts[seam]@axis).T/STEP
        lo=np.floor(np.minimum(u,v))
        for step in range(1,int(np.ceil(np.max(np.abs(u-v))))+1):
            take=(lo+step)<np.maximum(u,v)
            pair=seam[take]
            f=((lo[take]+step-u[take])/(v[take]-u[take]))[:,None]
            probe=pos[pair[:,0]]*(1-f)+pos[pair[:,1]]*f
            gap=np.maximum(probe[:,1]-triangle_height(y,probe[:,[0,2]])+.042,0)
            np.maximum.at(drop,pair.ravel(),np.repeat(gap,2))
    pos[:,1]-=drop
    # Split vertices at paint boundaries. Intersecting roads have a
    # single pavement, no stacked faces and no stretch of yellow across a tee.
    xyz=pos[faces].reshape(-1,3)
    xuv=across*3.8/width
    tuv=rows[:,4]+along
    uv=np.stack([xuv,tuv],1)[faces]
    junction=(np.ptp(rows[faces,5],axis=1)>0)|((at_hub-radii)[faces].min(axis=1)<4.)
    # Encode unsigned distance on the unpainted turns so interpolation
    # between opposing tangents cannot draw a dark spike in the gravel.
    uv[junction,:,0]=np.maximum(0,3.8+edge[faces[junction]])
    uv[junction,:,1]=-10
    track=(width[faces].mean(axis=1)<3.0)
    uv[track,:,1]=-20
    uv[deck[faces].all(axis=1),:,0]*=.85
    return (xyz,np.arange(len(xyz)).reshape(-1,3),uv.reshape(-1,2)),tree


def command_court(y):
    command=json.loads((REPORT/"command.json").read_text())
    x,z=command["anchor"]
    plaza=shp.box(x-24,z-16,x+24,z+22)
    ids,p=grid_vertices()
    near=(np.abs(p[:,0]-x)<60)&(np.abs(p[:,1]-z)<60)
    weight=np.clip((16-shp.distance(plaza,shp.points(p[near])))/8,0,1)
    v=y[ids]
    v[near] += (command["floor_y"]-.505-v[near])*weight
    # Sink the support mesh under the concrete path all the way to the
    # shoulder. The road routine subsequently fits the junction itself.
    path=shp.box(x-4,z+21,x+4,524)
    cut=np.clip((10-shp.distance(path,shp.points(p[near])))/7,0,1)
    v[near] -= cut*np.maximum(0,v[near]-command["floor_y"]+.61)
    y[ids]=v
    return shp.union_all([plaza.buffer(3),shp.box(x-4,z+20,x+4,526)])


def lots(y,compacted):
    ids,p=grid_vertices()
    v=y[ids]
    reserves=[]
    for name,width,depth,threshold in [("quarters",36,25,.319),
                                       ("motor",60,60,.148),
                                       ("haven",51,38,.142),
                                       ("weaver",29,29,.139),
                                       ("custody",42,33,0.321),
                                       ("intake",45,34,0.287),
                                       ("exchange",30,30,0.159)]:
        plan=json.loads((REPORT/(name+".json")).read_text())
        x,z=plan["anchor"]
        yard=rectangle((x,z,width,depth))
        near=(np.abs(p[:,0]-x)<width/2+22)&(np.abs(p[:,1]-z)<depth/2+22)
        dist=shp.distance(yard,shp.points(p[near]))
        influence=np.clip((16-dist)/9,0,1)
        v[near]+=(plan["floor_y"]-threshold-v[near])*influence
        reserves.append(yard)
        if name=="motor":
            fore=shp.box(x-54,z-18,x-12,z+17)
            access=shp.box(x-60,z-9,x-53,z+10)
            reserves.extend([fore,access])
            near=(np.abs(p[:,0]-x)<70)&(np.abs(p[:,1]-z)<37)
            weight=np.clip((12-shp.distance(fore,shp.points(p[near])))/7,0,1)
            v[near]+=(7.316-v[near])*weight
        if name=="custody":
            reserves.append(shp.box(x-18,z-26,x+18,z-10))
        if name=="weaver":
            lane=shp.LineString([(749,1408),(751,1417),(774,1423),(781,1458)])
            lane=lane.union(shp.LineString([(774,1423),(778,1411)]))
            access=lane.buffer(3.4)
            reserves.append(access)
            idx=(p[:,0]>734)&(p[:,0]<799)&(p[:,1]>1398)&(p[:,1]<1469)
            local=compacted[ids]
            local[idx]=np.maximum(local[idx],np.clip((6-shp.distance(access,shp.points(p[idx])))/7,0,1))
            compacted[ids]=local
        if name=="exchange":
            reserves.append(shp.box(x-25,z-11,x+15,z+24))
        if name=="quarters":
            pavement=shp.box(x-2,535,x+2,z-9)
            near=(np.abs(p[:,0]-x)<18)&(p[:,1]>527)&(p[:,1]<z)
            factor=np.clip((12-shp.distance(pavement,shp.points(p[near])))/7,0,1)
            v[near]+=(plan["floor_y"]-.387-v[near])*factor
            reserves.append(pavement.buffer(2.1))
    for group in json.loads((REPORT/"yards.json").read_text()):
        w,d=group["pad"]
        if not w:
            continue
        x,h,z=group["anchor"]
        slab=yard_bounds(x,z,group["yaw"],w,d)
        ext=max(w,d)+17
        near=(np.abs(p[:,0]-x)<ext)&(np.abs(p[:,1]-z)<ext)
        distance=shp.distance(slab,shp.points(p[near]))
        weight=np.clip((20-distance)/11,0,1)
        if group["gravel"]:
            # Compact the ground itself. A separate raised slab gives a
            # curb to the entire edge of a salvage yard, even at its gate.
            v[near]+=(h-v[near])*weight
            local=compacted[ids]
            local[near]=np.maximum(local[near],np.clip((6-distance)/9,0,1))
            compacted[ids]=local
        else:
            v[near]+=(h-.067-v[near])*weight
        reserves.append(slab.buffer(2.1))
    y[ids]=v
    return shp.union_all(reserves)


PARKING = [("motor_pool",-954,677,90),("commons",772,1528,83),
           ("filter",-1758,-1121,90),("fuel",-920,-310,40),
           ("crusher",1310,1672,90),("freight",-1365,-1151,90)]


def main():
    plan=json.loads((REPORT/"districts.json").read_text())
    home=json.loads((REPORT/"cottage.json").read_text())
    WORK.mkdir(parents=True,exist_ok=True)
    temp=WORK/"network.tmp"
    with np.load(SOURCE) as data,temp.open("wb") as out:
        surface,shore,y=channel(data["elevation"]-DATUM)
        wet=(shore<24)&(y<surface)
        riverbed=y[wet]
        rills(y,surface,shore,data["flow"])
        raw=y.copy()
        canyon_road(y,wet)
        # Remove the southern tail of the original trial strip.
        y[710:775,580:642]=raw[710:775,580:642]
        items=towns.parcels(plan,PARKING)
        sand=towns.relief(y,wet,shore,grid_vertices(),plan,items,PARKING)
        strip,clearing=field(y,json.loads((REPORT/"hangar.json").read_text()),items)
        compacted=np.zeros_like(y)
        blocks=towns.grade(y,grid_vertices(),compacted,items)
        court=shp.union_all([command_court(y),lots(y,compacted),blocks])
        road,tree=roads(y,wet,plan["roads"],items)
        assert np.array_equal(riverbed,y[wet])
        print("Network triangles",len(road[1]),"airfield",len(strip[1]))
        x,z=home["anchor"]
        open_areas=[shp.Point(x,z).buffer(7) for _,x,z,_ in PARKING]
        for key,r in [("spawns",8),("radios",7),("stops",3.51)]:
            open_areas.extend(shp.Point(pt).buffer(r) for pt in plan[key].values())
        clearing=shp.union_all([clearing,court,shp.box(x-4,z-6,x+19,z+16),*open_areas])
        slope,damp,dry=terrain(out,y,surface,shore,data["flow"],compacted,sand)
        write_mesh(out,*road)
        formations(out,y,slope,tree)
        population(out,y,slope,damp,dry,shore,surface,tree,clearing,sand)
        write_mesh(out,*strip)
    temp.replace(WORK/"network.bin")


if __name__=="__main__":
    main()
