"""Aircraft repair at West JCC. Local +Z faces the apron, +X points south."""
import json
import numpy as np
import shapely as shp
from PIL import Image, ImageDraw, ImageFont

from redrock import REPORT
from rooms import envelope

# One light transport, a spare engine shop, stores, a small office with
# direct sight of the aircraft and a separate service side for deliveries.
POSE=(-1113,660,-90)
FLOOR=8.65-.00081*POSE[1]+.031
ROOMS=[
    ("High bay",-17.8,-14.8,17.8,14.8,"controlled"),
    ("Precision repair",-11.9,-20.9,-4.1,-15.15,"shop"),
    ("Release office",-3.9,-20.9,3.9,-15.15,"records"),
    ("Parts issue",4.1,-20.9,11.9,-15.15,"stores"),
]
# Direction, fixed coordinate, min, max, thickness, height, openings.
# Rough openings have centre, width, sill, head and function.
WALLS=[
    ("x",15,-18,18,.26,10.5,[(0,26,0,8.4,"slider")]),
    ("x",-15,-18,18,.26,10.5,[(-8.6,2.8,0,2.74,"parts"),(-2.48,1.19,0,2.18,"crew"),
        (1.01,4.16,1.03,2.61,"observation"),(7.1,3.4,.984,2.4,"counter"),(10.39,1.38,0,2.28,"stores")]),
    *[("z",x,-14.87,14.87,.24,10.5,
        [(-12.2,1.23,0,2.25,"escape")]+[(z,4.5,6.02,8.22,"lights") for z in (-7.5,-2.5,2.5,7.5)]+
        [(12.36,1.23,0,2.25,"entry")]) for x in (-18,18)],
    ("x",-21,-12.12,12.12,.24,3.54,[(-8,5.2,1.34,2.78,"shop"),(-2.27,1.26,0,2.25,"dispatch"),
        (1.43,2.78,1.1,2.61,"office"),(7.7,3.3,0,3.0,"delivery")]),
    *[("z",x,-20.88,-15.13,.24 if abs(x)==12 else .18,3.54,[]) for x in (-12,-4,4,12)]
]
POSTS=[(s*17.52,z,.56,.39) for s in (-1,1) for z in (-14.6,-10,-5,0,5,10,14.6)]
AIRCRAFT=[
    ("courier",0,-.85,0,2.44,14.3),
    ("engine",-3.42,-.85,0,1.76,4.10),("engine",3.42,-.85,0,1.76,4.10),
    ("stairs",2.16,3.02,0,1.48,3.15),("power",4.82,4.47,0,1.57,2.67),
    ("engine_stand",-12.2,-2.6,0,1.82,3.25),
    ("engine_stand",-8.65,-17.72,180,1.82,3.25),
]
FURNITURE=[
    ("industrial_workbench",-16.97,-7.26,90),("tool_chest",-16.93,-5.64,90),
    ("industrial_fan",-16.19,-3.97,70),("engine_hoist",-14.35,-2.53,75),
    ("oxygen_rack",-16.97,2,90),("work_light_tripod",-10.67,-4.32,-23),
    ("steel_locker",-16.99,6.3,90),("steel_locker",-16.99,7.29,90),
    ("steel_locker",-16.99,8.28,90),("bench",-15.24,7.48,-90),
    ("tool_trolley",-2.82,3.98,17),("work_light_tripod",-4.9,5.22,154),
    ("oil_drain_pan",3.3,-4.11,0),("work_light_tripod",5.21,-5.73,-22),
    ("rack_pallet",16.57,-7.39,-90),("rack_pallet",16.57,-2.48,-90),
    ("rack_pallet",16.57,2.38,-90),("compressor_unit",16.91,6.78,-90),
    ("tool_trolley",13.12,1.93,-60),("jack_stands",12.67,2.88,0),
    ("floor_jack",11.64,2.6,-30),("industrial_workbench",16.88,8.62,-90),
    ("industrial_lathe",-11.31,-18.91,90),("industrial_workbench",-4.63,-17.25,-90),
    ("tool_chest",-4.6,-19.06,-90),("compressor_unit",-5.59,-20.52,0),
    ("office_desk",1.15,-16.35,180),("chair",1.12,-17.34,0),
    ("filing_cabinet",3.36,-20.41,0),("filing_cabinet",2.79,-20.41,0),
    ("radio_cabinet",-3.45,-17.22,90),("bench",.33,-20.39,0),
    ("shelf_metal",4.54,-19.53,90),("shelf_metal",4.54,-17.39,90),
    ("metal_shelving",11.5,-19.86,-90),("metal_shelving",11.5,-18.64,-90),
    ("issue_counter",7.1,-15.56,180,2.94,.73),("tool_trolley",8.56,-16.72,152),
]
PATHS=[
    [(-18.32,12.36),(18.32,12.36)],
    [(-18.32,-12.2),(18.32,-12.2)],
    [(-8.6,-12.2),(-8.6,-15.57),(-6.45,-15.75),(-6.97,-19.96),(-10.07,-19.97),(-10.07,-16.16)],
    [(-2.48,-12.2),(-2.48,-17.69),(-2.27,-21.36)],
    [(-2.38,-18.73),(2.84,-18.73),(2.84,-16.14)],
    [(10.39,-12.2),(10.39,-18.04),(6.01,-18.04),(6.01,-19.4),(7.7,-19.4),(7.7,-21.36)],
    [(-13.2,12.36),(-13.2,5.53),(-9.41,3.47),(-9.41,-7.13),(-13.9,-7.13),(-13.9,-12.2)],
    [(-9.41,2.68),(-5.24,2.68),(-3.38,2.61)],
    [(9.8,12.36),(9.8,-12.2)],[(9.8,6.97),(2.61,6.97),(2.61,5.47)],
    [(9.8,-5),(14.06,-5),(14.06,-9)],
    [(-9.41,-8.97),(9.8,-8.97)],
]
# Only fixed equipment limits towing. Chocks, mobile stairs, power cart
# and inspection lamps clear before release. No occupied crossing is assumed.
TOW=(-9.4,-8.02,9.4,15.4)
MOVABLE={"stairs","power","oil_drain_pan","work_light_tripod","tool_trolley"}


def parts():
    for axis,at,a,b,t,h,openings in WALLS:
        for u,w,low,high,kind in openings:
            assert a<u-w/2<u+w/2<b and 0<=low<high<h,kind
            yield axis,at,a,u-w/2,t,0, h
            if low:
                yield axis,at,u-w/2,u+w/2,t,0,low
            yield axis,at,u-w/2,u+w/2,t,high,h
            a=u+w/2
        yield axis,at,a,b,t,0,h


def plan():
    fixed=[]
    for axis,at,a,b,t,low,high in parts():
        if low>1.9:
            continue
        fixed.append(shp.box(a,at-t/2,b,at+t/2) if axis=="x" else shp.box(at-t/2,a,at+t/2,b))
    fixed.extend(shp.box(x-w/2,z-d/2,x+w/2,z+d/2) for x,z,w,d in POSTS)
    footprints=[]
    tow=shp.box(*TOW)
    assert all(tow.disjoint(p) for p in fixed)
    for name,x,z,yaw,*dims in AIRCRAFT+FURNITURE:
        (w,d,_),(dx,dz)=([*dims,0],(0,0)) if dims else envelope(name)
        a=np.radians(yaw)
        local=np.array([[-w,-d],[-w,d],[w,d],[w,-d]])*.5+[dx,dz]
        p=shp.Polygon(np.round(local@[[np.cos(a),-np.sin(a)],[np.sin(a),np.cos(a)]]+[x,z],4))
        for i,o in enumerate(fixed+footprints):
            assert p.disjoint(o),(name,x,z,i,o)
        if name not in MOVABLE|{"courier","engine"}:
            assert p.disjoint(tow),(name,x,z)
        footprints.append(p)
    distance=[]
    for path in PATHS:
        line=shp.LineString(path)
        for i,p in enumerate(fixed+footprints):
            distance.append(p.distance(line))
            assert distance[-1]>.34,(path,i,p,distance[-1])
    print("Tow clearance width",tow.bounds[2]*2,"route margin",min(distance))
    data=dict(name="Repair 18",id="B018",site=0,anchor=POSE[:2],yaw=POSE[2],floor_y=FLOOR,
              walls=WALLS,parts=list(parts()),columns=POSTS,rooms=ROOMS,ceiling=11.1,duty=AIRCRAFT,
              furniture=FURNITURE,paths=PATHS,tow=TOW,remove_before_tow=sorted(MOVABLE),
              footprints=[list(p.exterior.coords)[:4] for p in footprints])
    return data,fixed,footprints


def draw(fixed,footprints):
    sheet=Image.new("RGB",(2060,1520),"#f4efe0")
    d=ImageDraw.Draw(sheet,"RGBA")
    ink="#1b3135"
    def label(at,title,pt=21,color=ink,anchor="la"):
        try:
            font=ImageFont.truetype("segoeui.ttf",pt)
        except OSError:
            font=ImageFont.load_default(pt)
        d.text(at,title,fill=color,font=font,anchor=anchor)
    def xy(x,z):
        return round(743+x*35),round(895+z*35)
    def poly(shape,fill,line=None):
        d.polygon([xy(x,z) for x,z in shape.exterior.coords],fill,line,width=2)
    label((44,25),"ELLIS    /    REPAIR 18     +     LIGHT TRANSPORT",37)
    label((46,82),"West at bottom   /   36 x 30 m clear span hall   /   24 x 6 m shop   /   one level   /   east service lane")
    for i,(name,x,z,x1,z1,use) in enumerate(ROOMS):
        poly(shp.box(x,z,x1,z1),["#e4dcc5","#dad9ce","#d3dcd1","#e9d3ba"][i])
        label(xy((x+x1)/2,z+1 if not i else z-0.52),name,19,ink,"mm")
    for p in fixed:
        poly(p,ink)
    for axis,at,a,b,t,h,openings in WALLS:
        for u,w,sill,top,kind in openings:
            if not sill:
                continue
            def point(s):
                return xy(s,at) if axis=="x" else xy(at,s)
            d.line([point(u-w/2),point(u+w/2)],"#50a4aa",7)
    poly(shp.box(*TOW),(193,139,46,36),"#c19a55")
    poly(shp.box(-8.41,-2.09,8.41,.33),(72,88,106,65))
    for i,(p,row) in enumerate(zip(footprints,AIRCRAFT+FURNITURE)):
        color="#486269" if i<7 else "#a45537" if row[0] in MOVABLE else "#89745a"
        poly(p,color,ink)
        label(xy(p.centroid.x,p.centroid.y),str(i+1),14,"white","mm")
    entries={}
    for i,row in enumerate(AIRCRAFT+FURNITURE):
        entries.setdefault(row[0],[]).append(i+1)
    for path in PATHS:
        d.line([xy(*p) for p in path],"#1d877c",5)
    label((1450,135),"FITTINGS    /    KEY",26)
    for j,(name,ids) in enumerate(entries.items()):
        label((1450,202+j*35),name.replace("_"," ").title())
        label((1988,202+j*35),", ".join(map(str,ids)),19,ink,"ra")
    for j,title in enumerate(["Teal     +    staff circulation","Ochre    +    clear for tow","Blue     +    upper glazing / lights","Rust     +    remove before towing","Door     +    26 x 8.4 m","Span     +    16.82 m transport","Centre   +    15.7 m vault"]):
        label((1450,1140+j*39),title,21,"#874532")
    label((743,1470),"APRON    /    AIRCRAFT RELEASE",22,ink,"mm")
    sheet.save(REPORT/"hangar.png")


if __name__=="__main__":
    data,fixed,items=plan()
    (REPORT/"hangar.json").write_text(json.dumps(data,indent=1)+"\n",encoding="utf8",newline="\n")
    draw(fixed,items)
