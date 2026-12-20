"""Street fixtures, water towers and footways. Work in the finished
terrain frame and reserve occupied ground before baking the AI graph.
"""
import numpy as np
import shapely as shp
from shapely.ops import substring
from laybys import placement
from towns import hull, yard, TANKS


def streets(plan,height,cut):
    units=list(plan["blocks"].values())
    roads={key:shp.LineString(np.array(v["centreline_xyz"])[:,[0,2]]) for key,v in plan["roads"].items()}
    avoid=[line.buffer(plan["roads"][k]["width_m"]*.5+3.55) for k,line in roads.items()]
    avoid.extend(shp.Point(xz).buffer(10) for key in ("stops","radios","spawns") for xz in plan[key].values())
    avoid.extend(shp.Point(xz).buffer(7) for xz in TANKS)
    avoid.extend(shp.Point(v).buffer(7) for v in [(-954,677),(772,1528),(-1758,-1121),
                                                   (-920,-310),(1310,1672),(-1365,-1151)])
    avoid.extend(shp.Polygon(p[-1]).buffer(1.) for g in plan["yards"] for p in g["items"])
    for info in plan["buildings"].values():
        avoid.extend(hull(info,shp.box(*room[-5:-1])).buffer(3) for room in info["rooms"])
    prior=shp.union_all(avoid)
    shp.prepare(prior)
    occupied=shp.union_all([yard(unit) for unit in units])
    shp.prepare(occupied)
    stops=[]
    props=[]
    shade=[]
    lines=[]
    walks=[]
    def reserve(shape):
        if prior.intersects(shape) or occupied.intersects(shape) or any(s.intersects(shape) for s in stops):
            return False
        stops.append(shape.buffer(.38))
        cut.append(shape)
        return True
    for i,unit in enumerate(units):
        if unit["family"]=="hangar":
            continue
        side=1 if i%2 else -1
        a,b=unit["w"]*.5,unit["d"]*.5
        kind=unit["family"]
        def locate(dx,dz):
            return hull(unit,shp.Point(dx,b+dz)).coords[0]
        # Parking is perpendicular or oblique to the frontage, clear of
        # the central loading aisle. Reject steep terrain under the tyres.
        if i%4!=2:
            x,z=locate(side*max(a*.66,3.66),8.71)
            choices=["car_red","car_rust","car_white","car_green","pickup_truck"]
            if unit["site"]==0:
                choices=["pickup_truck","car_white","military_truck"]
            elif kind=="shed":
                choices=["delivery_van","pickup_truck","car_burnt"]
            vehicle=choices[(3*i+int(a*10))%len(choices)]
            yaw=unit["yaw"]+(90 if vehicle in ["delivery_van","pickup_truck","military_truck"] else 0)+i%11-5
            footprint=placement(vehicle,x,z,yaw)
            levels=height(shp.get_coordinates(footprint)[:4])
            if np.ptp(levels)<.21 and reserve(footprint):
                props.append([vehicle,*height.point((x,z)),yaw])
        if unit["site"] in (0,1,2,3,13):
            home=kind=="house"
            if kind not in ("depot","shed") and (home or i%3):
                for j in range(1+(i%2 if home else 0)):
                    q=locate(-side*(a-.79-j*2.81),7.74+j*3.36)
                    scale=.97+.2*((i*3+j)%6)
                    if reserve(shp.Point(q).buffer(scale*.21,quad_segs=3)):
                        shade.append([*height.point(q),scale,i*1.73+j])
            key="mailbox" if home else ["bench","electrical_box","trash_can","barrel"][i%4]
            x,z=locate(-side*a*.65,5.9)
            shape=placement(key,x,z,unit["yaw"])
            if np.ptp(height(shp.get_coordinates(shape)))<.124 and reserve(shape):
                props.append([key,*height.point((x,z)),unit["yaw"]])
    # Pavement runs stop before each crossing. The longitudinal blocks
    # share their corners so the stepped kerb never opens on a bend.
    for name,lo,hi in [("Medical row",20,543),("Billet street",22,451),("Parade avenue",22,211),
                      ("Quarry grade",18,232),("Orchard lane",47,220),("Basin terrace",61,253),
                      ("Mercy commons",20,225),("Haven row",86,189),("Mill street",47,252),
                      ("Juniper drive",28,384),("Schoolhouse lane",15,103),("Mesa circle",45,327),
                      ("Cider street",18,137),("Packinghouse lane",20,155),("Cottonwood road",35,316),
                      ("South quarters",21,251),("Officers row",18,273)]:
        line=substring(roads[name],lo,hi)
        width=plan["roads"][name]["width_m"]*.5
        for side in (-1,1):
            path=line.offset_curve(side*(width+3.67)).simplify(.042)
            t=np.linspace(0,path.length,int(path.length/2.14)+1)
            p=shp.get_coordinates(shp.line_interpolate_point(path,t))
            n=np.gradient(p,axis=0)
            n=side*np.c_[-n[:,1],n[:,0]]/np.linalg.norm(n,axis=1)[:,None]
            left,right=p+n*.96,p-n*.96
            y=np.maximum(height(left),height(right))+.104
            # Interrupt a run where a prior worksite, radio, or side road
            # was already surveyed. A footway never cuts the driving lane.
            here=~shp.contains_xy(prior,*(p+n*1.26).T)
            lane=shp.union_all([v.buffer(plan["roads"][k]["width_m"]*.5+1.94) for k,v in roads.items() if k!=name])
            here &= ~shp.contains_xy(lane,*p.T)
            strip=[]
            poles=[]
            for j in range(len(p)):
                if here[j]:
                    strip.append([*left[j],*right[j],y[j]])
                if not here[j] or j==len(p)-1:
                    if len(strip)>3:
                        walks.append(np.round(strip,4).tolist())
                    strip=[]
                if j%15==6 and (side>0 or name in ["Medical row","Billet street","Quarry grade"]):
                    q=p[j]+n[j]*1.61
                    if here[j] and reserve(shp.Point(q).buffer(.273,quad_segs=3)):
                        poles.append([*height.point(q),float(np.degrees(np.arctan2(*(-n[j]))))])
            if poles:
                lines.append([name,side,poles])
    towers=[]
    for q,word in TANKS.items():
        towers.append([*height.point(q),word])
        cut.append(shp.Point(q).buffer(5.25,quad_segs=6))
    print("Frontages",len(props),"props",len(shade),"trees",sum(len(s[2]) for s in lines),"poles",
          sum(len(s)-1 for s in walks),"pavement panels")
    return dict(trees=shade,props=props,walks=walks,lines=lines,towers=towers)
