"""Bake the River Bend deployment from the approved network and room plans.

Run with the GeoWorld interpreter after engineering.py. The terrain chunks
stream from the same bytes read by the inspection scene. They are divided at
fixed offsets so a checkout or export never needs a very large single file.
"""
import argparse
import gzip
import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial import cKDTree, Delaunay
import shapely as shp
from shapely.affinity import rotate, translate
from shapely.ops import nearest_points

from basin import LIMIT, SITES, LOTS, AIR, rectangle
from bend import WORK, ROOT, triangle_height, block
from engineering import PARKING
from laybys import clearances
import towns
import fitout
from frontages import streets
from redrock import REPORT

DATA=ROOT/"data/terrain"
NETWORK=WORK/"network.bin"
BOUNDS=shp.Polygon(LIMIT)
ROLES={"command":(0,"Headquarters"), "cottage":(1,"Cottage"), "hangar":(0,"Hangar"),
       "flight":(0,"Briefing"), "quarters":(0,"Barracks"), "exchange":(2,"Exchange"),
       "intake":(6,"Lift 2"), "custody":(9,"Intake"), "shade":(0,"Dispatch shade"),
       "motor":(0,"Motor pool"), "haven":(13,"Evacuation ward"), "weaver":(1,"South window")}


def read(key):
    return json.loads((REPORT/(key+".json")).read_text(encoding="utf8"))


def put(file,data):
    with gzip.GzipFile(str(file),"wb",compresslevel=5,mtime=0) as f:
        f.write(data)


def pack():
    with NETWORK.open("rb") as f:
        i=0
        while data:=f.read(72*1024*1024):
            target=DATA/f"river_bend_{i}.gz"
            put(target,data)
            i+=1
            print(target.name,target.stat().st_size)
    return i


def array(f,kind="<f4"):
    return np.fromfile(f,kind,count=int.from_bytes(f.read(4),"little")//4)


def surface(f):
    xyz=array(f).reshape(-1,3)
    normal=array(f)
    uv=array(f).reshape(-1,2)
    faces=array(f,"<i4").reshape(-1,3)
    return xyz,uv,faces


class Heights:
    def __init__(self):
        with NETWORK.open("rb") as f:
            a=surface(f)[0]
            self.grid=np.zeros((1501,1501))
            self.grid[(a[:,2]/8+750).astype(int),(a[:,0]/8+750).astype(int)]=a[:,1]
            water,uv,faces=surface(f)
            self.wet=np.zeros_like(self.grid)
            self.wet[(water[:,2]/8+750).astype(int),(water[:,0]/8+750).astype(int)]=uv[:,0]
            road=surface(f)
            self.road=road[0][road[2]]
            self.index=shp.STRtree(shp.polygons(self.road[:,:,[0,2]]))
            for _ in range(int.from_bytes(f.read(4),"little")):
                surface(f)
            self.rocks=[]
            while kind:=f.read(1)[0]:
                data=array(f).reshape(-1,12)
                if kind>=7:
                    self.rocks.append(data)
            strip,_,idx=surface(f)
            self.paving=strip[idx]
            self.stands=shp.STRtree(shp.polygons(self.paving[:,:,[0,2]]))
            assert not f.read(1)
        self.pads=[]
        for g in read("yards"):
            x,y,z=g["anchor"]
            w,d=g["pad"]
            if w and not g["gravel"]:
                self.pads.append((rotate(rectangle([x,z,w,d]),-g["yaw"]),y))

    def __call__(self,pts):
        pts=np.asarray(pts,dtype=float).reshape(-1,2)
        y=triangle_height(self.grid,pts)
        for tree,xyz in [(self.index,self.road),(self.stands,self.paving)]:
            i,j=tree.query(shp.points(pts),predicate="intersects")
            a,b,c=xyz[j].transpose(1,0,2).astype(float)
            normal=np.cross(b-a,c-a)
            assert (abs(normal[:,1])>1e-12).all()
            level=a[:,1]-((pts[i]-a[:,[0,2]])*normal[:,[0,2]]).sum(1)/normal[:,1]
            np.maximum.at(y,i,level)
        for pad,h in self.pads:
            y[shp.contains_xy(pad,*pts.T)]=h
        return y

    def point(self,xz):
        return [float(xz[0]),round(float(self([xz])[0]),4),float(xz[1])]


def local(plan,hull):
    return translate(rotate(hull,-plan.get("yaw",0),origin=(0,0)),*plan["anchor"])


def rooms():
    plans={}
    cut=[]
    for key,(site,role) in ROLES.items():
        p=read(key)
        fitout.daylight(p)
        p["floor_offsets"]=fitout.floor_offsets(p["furniture"])
        p.update(site=site,role=role,yaw=p.get("yaw",0))
        points=p.setdefault("points",{})
        if key=="cottage":
            points.update(reader=[5.132,6.96,90],stores=[11.71,7.2,0],courier=[13.63,1.69,-90])
        if key=="hangar":
            points.update(stores=[-16.93,-5.64,90])
        if key=="flight":
            points.update(stores=[1.87,-3.85,-90])
        # Use each selected real prop as the search target, avoiding a
        # duplicate skinned prop at precisely the same coordinates.
        p["containers"]={}
        for name in ["stores","courier"]:
            if name in points:
                at=points[name]
                match=[row[0] for row in p["furniture"] if row[1:3]==at[:2]]
                assert len(match)==1,(name,key,match)
                p["containers"][name]=match[0]
        # Retain the mission cases and secured Site 09 crate. Other
        # supplies use the occupied room drawing, including the cottages.
        if "stores" in p["containers"] and key!="custody":
            del p["containers"]["stores"]
            towns.properties.sockets(p)
        shapes=[shp.Polygon(a) for a in p["footprints"]]
        if "reader" in points and key in ["command","cottage"]:
            x,z,yaw=points["reader"]
            shapes.append(rotate(rectangle([x,z,1.445,.689]),-yaw))
        for axis,pos,start,end,t,lo,hi,*_ in p["parts"]:
            if lo>1.87 or hi<.22:
                continue
            span=shp.box(start,pos-t/2,end,pos+t/2)
            shapes.append(span if axis=="x" else shp.box(pos-t/2,start,pos+t/2,end))
        if key=="weaver":
            shapes.extend([shp.box(-12.1,-9.72,-11.9,.94),shp.box(-12.1,2.91,-11.9,9.44),
                           shp.box(10.9,-9.72,11.1,9.44),shp.box(6.96,2.74,10.46,6.81),
                           shp.box(3.77,-6.38,5.85,-4.31),shp.box(3.88,6.89,6.16,7.16),
                           shp.box(1.69,6.9,1.91,7.16)])
        for col in p.get("columns",[]):
            shapes.append(rectangle(col))
        cut.extend(local(p,a) for a in shapes)
        plans[key]=p
    return plans,cut


def blocks(height,cut):
    units=towns.buildings()
    for p in units.values():
        a,b=p["w"]*.5,p["d"]*.5
        # Account for the complete slab on a stepped street, including
        # vertex peaks and seams between the prepared plots.
        edges=local(p,shp.box(-a,-b,a,b+2.67))
        x,z=p["anchor"]
        u,v=np.mgrid[round(x/8)-5:round(x/8)+6,round(z/8)-5:round(z/8)+6]*8
        inner=shp.contains_xy(edges,u,v)
        pts=np.concatenate([shp.get_coordinates(shp.segmentize(edges,.35)),np.c_[u[inner],v[inner]]])
        p["floor_y"]=round(max(p["floor_y"],float(height(pts).max())+.037),4)
        # Finish each concrete walk under the gravel, even on the lower side.
        pos=shp.get_coordinates(local(p,shp.Point(0,b+7.6)))
        p["drop"]=round(max(.13,p["floor_y"]-float(height(pos)[0])+.1),4)
        rear=shp.get_coordinates(local(p,shp.Point(0,-b-3.6)))
        p["rear_drop"]=round(max(.125,p["floor_y"]-float(height(rear)[0])+.044),4)
        for axis,at,start,end,t,lo,hi,*_ in p["parts"]:
            if lo>1.88 or hi<.22:
                continue
            rect=(start,at-t/2,end,at+t/2) if axis=="x" else (at-t/2,start,at+t/2,end)
            cut.append(local(p,shp.box(*rect)))
        cut.extend(local(p,shp.Polygon(r)) for r in p["footprints"])
        cut.extend(local(p,rectangle(r)) for r in p["columns"])
        cut.extend(local(p,rectangle(r)) for r in p["site_cuts"])
    print("Street buildings",len(units),"rooms",sum(len(p["rooms"]) for p in units.values()))
    return units


def navigation(plan,height,cut):
    # The bounded AI graph follows roads, assembly areas, the parking
    # apron and the interiors. No planar patch extends across open water.
    roads=[]
    turf=[]
    verges=[]
    for key,row in plan["roads"].items():
        line=shp.LineString(np.array(row["centreline_xyz"])[:,[0,2]])
        roads.append(line)
        verges.append(line.buffer(row["width_m"]*.5+.62))
        turf.append(line.buffer(row["width_m"]*.5-.68,quad_segs=3))
    lanes=shp.union_all(roads)
    for b in plan["blocks"].values():
        # Bring each front door to its own street rather than crossing
        # a rear fence towards a geometrically closer parallel lane.
        lot=towns.yard(b,2)
        street=b["road"]
        streetline=roads[list(plan["roads"]).index(street)] if street!="Apron" else rectangle(AIR["apron"])
        porch=local(b,shp.Point(0,b["d"]*.5+2))
        curb=nearest_points(porch,streetline)[1]
        turf.extend([lot,shp.LineString([porch,curb]).buffer(4.,quad_segs=2)])
    plan["laybys"],stops=clearances(plan["stops"],shp.union_all(verges))
    cut.extend(stops)
    for name,(x,z) in plan["stops"].items():
        station=plan["laybys"][name][2]
        for prop in station[5:]:
            prop.append(height.point([x+prop[1],z+prop[2]])[1])
    for j,(x,z,w,d) in enumerate(LOTS):
        # Avoid the gorge wall beyond screening and the relay approach.
        if j==0:
            turf.append(shp.box(-1005,367,-579,724))
        elif j==11:
            turf.append(shp.box(640,-1966,714,-1888))
        elif j==9:
            turf.append(shp.box(1385,-1955,1487,-1842))
        else:
            turf.append(rectangle((x,z,w,d)))
    turf.extend([rectangle(AIR["apron"]),rectangle(AIR["runway"]),
                 shp.box(-1151,306,-990,1104),shp.box(-1299,-138,-1281,1213)])
    for s in [-1,1]:
        z=520+770*s
        turf.append(shp.LineString([(-1416,z),(-1365,z-s*20),(-1304,z-s*94),
                                    (-1254,z-s*133)]).buffer(8,quad_segs=3))
    for g in plan["yards"]:
        x,h,z=g["anchor"]
        w,d=g["pad"]
        if w:
            turf.append(rotate(rectangle((x,z,w,d)), -g["yaw"]).buffer(3))
        for key,*_,hull in g["items"]:
            cut.append(shp.Polygon(hull))
    for k in ("radios","stops","spawns"):
        for name,(x,z) in plan[k].items():
            p=shp.Point(x,z)
            dest=nearest_points(p,lanes)[1]
            turf.extend([p.buffer(7.9,quad_segs=4),shp.LineString([p,dest]).buffer(3.86,quad_segs=3)])
    # Ground obstruction from vehicles, wheel stops, porch and utility works.
    cut.extend([rectangle((-163.45,1483.125,4.28,6.2)),rectangle((-1791.311,-1139.112,3.4,3.4))])
    area=shp.union_all(turf).intersection(BOUNDS.buffer(-4))
    # Keep terrain collision and navigation on the same footprint. The
    # two highest cliff types have a larger source radius than loose talus.
    shp.prepare(area)
    for pieces in height.rocks:
        xz=pieces[:,[3,11]]
        for r in pieces[shp.contains_xy(area,*xz.T)]:
            cut.append(shp.Point(r[3],r[11]).buffer(float(r[5])*.82,quad_segs=2))
    area=area.difference(shp.union_all(cut).buffer(.37,join_style="mitre",mitre_limit=1.75))
    area=shp.set_precision(area.buffer(-.098,quad_segs=1).buffer(.098,quad_segs=1),.05)
    area=max(shp.get_parts(area),key=lambda a:a.area)
    print("Patrol area",round(area.area))
    for k in ("radios","spawns","stops"):
        for name,p in plan[k].items():
            err=area.distance(shp.Point(p))
            assert err<(2.5 if k=="stops" else .01),(k,name,err)
    # Split the graph at regular grid lines before triangulating. This keeps
    # long triangles from spanning relief in a courtyard. Intersections on
    # both sides of each artificial split have identical (x,z) coordinates.
    a=shp.segmentize(area.simplify(.112),9)
    # Split by rows first to avoid intersecting thousands of cells with
    # the entire valley. Maintain a common precision grid throughout.
    a=shp.set_precision(a,.05)
    panels=[]
    for z in range(-2432,2272,32):
        strip=shp.intersection(a,shp.box(-2200,z,2200,z+32))
        strip=shp.union_all([p for p in shp.get_parts(strip) if p.area>0])
        if not strip.is_empty:
            cells=shp.box(np.arange(-2112,2112,32),z,np.arange(-2080,2144,32),z+32)
            panels.extend(shp.get_parts(shp.intersection(strip,cells,grid_size=.05)))
    panels=np.array(panels)
    panels=panels[shp.area(panels)>.001]
    triangles=shp.constrained_delaunay_triangles(panels)
    coords=shp.get_coordinates(shp.orient_polygons(triangles)).reshape(-1,4,2)[:,:3]
    # In a broad turning circle a triangle can span both verges below
    # the crown. Pin the standing space at each radio without introducing
    # unmatched edges between the surrounding panels.
    triangles=shp.polygons(coords)
    index=shp.STRtree(triangles)
    local_points=[]
    for x,z in plan["radios"].values():
        for dx in [-2.,0.,2.]:
            for dz in [-2.,0.,2.]:
                local_points.append((x+dx,z+dz))
    points=shp.points(local_points)
    i,j=index.query(points,predicate="within")
    edited=[]
    skip=np.zeros(len(coords),bool)
    for face in np.unique(j):
        chosen=i[j==face]
        chosen=chosen[shp.distance(points[chosen],triangles[face].boundary)>.07]
        if not len(chosen):
            continue
        vertices=np.concatenate([coords[face],np.asarray(local_points)[chosen]])
        edited.append(vertices[Delaunay(vertices).simplices])
        skip[face]=True
    coords=np.concatenate([coords[~skip],*edited])
    pts,idx=np.unique(np.round(coords.reshape(-1,2),3),axis=0,return_inverse=True)
    y=height(pts)
    nav_points=shp.points(pts)
    index=shp.STRtree(nav_points)
    for b in [*plan["buildings"].values(),*plan["blocks"].values()]:
        for room in b["rooms"]:
            hull=local(b,shp.box(*room[-5:-1]))
            y[index.query(hull.buffer(.19),predicate="contains")]=b["floor_y"]
    vs=np.c_[pts[:,0],y,pts[:,1]].astype("<f4")
    with gzip.GzipFile(str(DATA/"river_bend_nav.gz"),"wb",mtime=0) as f:
        block(f,vs)
        block(f,idx.astype("<i4"))
    print("Navigation",len(vs),"vertices",len(coords),"triangles")
    return vs,area,roads


def patrols(plan,height,area):
    # Use real measured grades for every patrol rather than adding metre
    # offsets to one flat yard height. Patrol pairs stay on connected land.
    markers={}
    safe=area.buffer(-.57,quad_segs=2)
    for j,(x,z,_,_) in enumerate(LOTS):
        station={}
        for dx,dz in [(-78,0),(67,0),(0,-67),(-50,0),(-5,0),(-106,0),(-37,0),(94,0),
                      (42,0),(-20,0),(82,0),(32,0),(-87,0),(-25,0),(48,0),(-13,0),
                      (65,0),(5,0),(4,0),(-30,0),(19,0),(-14,0),(-34,0),(24,0),
                      (-31,-19),(31,-19),(-11,-22),(11,-22)]:
            pos=shp.Point(x+dx,z+dz)
            if j==0 and dz in [-19,-22]:
                pos=shp.Point(-795+dx,506 if dz==-19 else 503)
            if not safe.contains(pos):
                pos=nearest_points(pos,safe)[1]
            station[f"{dx},{dz}"]=height.point(pos.coords[0])
        markers[str(j)]=station
    return markers


def chart(height,roads,units):
    # FIELD OS translates this north-up image with the same bounds as
    # the operating polygon. Leave unvisited locations unlabelled.
    x0,z0,x1,z1=BOUNDS.bounds
    z,x=np.mgrid[z0:z1:1408j,x0:x1:1280j]
    pts=np.c_[x.ravel(),z.ravel()]
    y=triangle_height(height.grid,pts).reshape(x.shape)
    wet=triangle_height(height.wet,pts).reshape(x.shape)>.01
    a,b=np.gradient(y,3.32)
    light=(1+.91*a+.57*b)/np.sqrt(1+a*a+b*b)
    rgb=np.array([136.,108.,79.])+(light-1)[:,:,None]*75
    rgb+=np.minimum(y-8,205)[:,:,None]*.23
    rgb[(y%12)<.46]*=.837
    rgb[wet]=[42,72,83]
    rgb[~shp.contains_xy(BOUNDS,x,z)]*=.49
    image=Image.fromarray(np.clip(rgb,0,255).astype("uint8"))
    draw=ImageDraw.Draw(image)
    def uv(p):
        return ((p[0]-x0)*1279/(x1-x0),(p[1]-z0)*1407/(z1-z0))
    for r in roads:
        draw.line([uv(q) for q in r.coords],(213,196,160),2)
    for k in ["runway","apron","kestrel"]:
        draw.rectangle([uv(v) for v in np.array(rectangle(AIR[k]).bounds).reshape(2,2)],(65,62,53))
    for p in units.values():
        a,b=p["w"]*.5,p["d"]*.5
        draw.polygon([uv(q) for q in shp.get_coordinates(local(p,shp.box(-a,-b,a,b)))],(78,62,52))
    image.save(WORK/"river_bend.png")


def regions(plan,roads,height):
    lines=list(roads)
    lanes=shp.union_all(lines)
    rows=[]
    anchors=np.array([[r[1],r[3]] for r in plan["sites"]]).tolist()
    def point(name,pos,kind):
        x,y,z=height.point(pos)
        anchors.append([x,z])
        rows.append(f'{{"name": "{name}", "center": Vector3({x:.2f}, {y:.2f}, {z:.2f}), "kind": "{kind}"}}')
    for name,x,y,z in plan["stops"]:
        q=shp.Point(x,z)
        lines.append(shp.LineString([q,nearest_points(q,lanes)[1]]))
        point(name,(x-1.61,z),"camp")
    lines.extend(shp.LineString(pts) for pts in [[(-1416,-415),(-1416,1466)],
                 [(-1289,-129),(-1289,1183)],[(-1155,188),(-1155,1064)],
                 [(-1120,663),(-920,663),(-813,532),(-607,533)]])
    # The intake offices sit near the climb in plan but are separated
    # by a steep cut. Give the ridge its own intermediate patrol points.
    climb=roads[list(plan["roads"]).index("Relay climb")]
    for d in (76,146,214,310,376):
        point("Relay switch "+str(d),climb.interpolate(d).coords[0],"trail")
    for line in lines:
        for d in np.linspace(0,line.length,int(np.ceil(line.length/138))+1):
            x,z=line.interpolate(d).coords[0]
            if all((x-u)**2+(z-v)**2>82**2 for u,v in anchors):
                point("Road "+str(len(rows)),(x,z),"trail")
    file=ROOT/"data/scav_ai/maps/badlands.tres"
    header=file.read_text(encoding="utf8").split("regions = Array[Dictionary](")[0]
    header=header.replace("badlands/regions.py","badlands/deployment.py")
    file.write_text(header+"regions = Array[Dictionary]([\n"+",\n".join(rows)+"\n])\n",encoding="utf8",newline="\n")
    print("Patrol regions",len(rows))


def build():
    parser=argparse.ArgumentParser()
    parser.add_argument("--reuse",action="store_true",help="Reuse the terrain chunks when only fixtures change")
    parser.add_argument("--regions",action="store_true",help="Also switch the live Badlands scavenger region list")
    args=parser.parse_args()
    chunks=pack() if not args.reuse else (NETWORK.stat().st_size+72*1024*1024-1)//(72*1024*1024)
    assert all((DATA/f"river_bend_{i}.gz").exists() for i in range(chunks))
    h=Heights()
    plan=read("districts")
    plan["yards"]=read("yards")
    plan["buildings"],cut=rooms()
    plan["blocks"]=blocks(h,cut)
    plan["frontages"]=streets(plan,h,cut)
    _,area,roads=navigation(plan,h,cut)
    chart(h,roads,plan["blocks"])
    plan["markers"]=patrols(plan,h,area)
    plan["sites"]=[[site[0],*h.point(lot[:2]),site[3]] for site,lot in zip(SITES,LOTS,strict=True)]
    plan["stops"]=[[name,*h.point(p)] for name,p in plan["stops"].items()]
    facing=[30,-7,-137,7]
    plan["spawns"]=[[*h.point(p),yaw] for p,yaw in zip(plan["spawns"].values(),facing,strict=True)]
    plan["edge"].append(plan["edge"][0])
    plan["bounds"]=BOUNDS.bounds
    plan["chunks"]=chunks
    plan["parking"]={k:[*h.point((x,z)),angle] for k,x,z,angle in PARKING}
    plan["helipad"]=h.point(AIR["kestrel"][:2])
    plan["exits"]=[[key,title,*h.point(p),key=="haul_gate"] for (key,p),title in zip(
        list(plan["radios"].items())[4:],["Wash Crossing","North Freight","Relay Spur","South Haul"],strict=True)]
    if args.regions:
        regions(plan,roads,h)
    print("Parking",plan["parking"],plan["helipad"])
    (DATA/"river_bend.json").write_text(json.dumps(plan,separators=(",",":"))+"\n",encoding="utf8",newline="\n")


if __name__=="__main__":
    build()


