"""Occupied blocks in the valley. Coordinates and dimensions in metres.
Street chainage is measured from each named road's first point. Local +Z
faces the entrance. The same lots control grading, brush, patrol and rooms.
"""
import json
import numpy as np
import shapely as shp
from shapely.affinity import rotate,translate
from scipy.spatial import cKDTree
from scipy import ndimage as ndi

from bend import triangle_height, STEP
from redrock import REPORT
from basin import AIR,rectangle
from measured import Drawing
import fitout
import properties

# Number, street, start station, side, list of actual tenants on that frontage.
# A break in a row marks an alley, a forecourt or a secondary street.
FRONTS=[
    (0,"Medical row",32,1,"dental ward pharmacy"),
    (0,"Medical row",34,-1,"records laundry reserve"),
    (0,"Medical row",198,-1,"clinic ward lab mess"),
    (0,"Medical row",210,1,"training comms dorm pay"),
    (0,"Medical row",422,-1,"rescue stores"),
    (0,"Medical row",406,1,"police cells admin"),
    (0,"Billet street",58,-1,"signals dorm dorm"),
    (0,"Billet street",198,1,"gym mess laundry"),
    (0,"Billet street",198,-1,"dorm dorm rec"),
    (0,"Billet street",355,-1,"depot garage plant"),
    (0,"Billet street",351,1,"stores supply"),
    (0,"Flight north",55,1,"brakes toolroom parts"),
    (0,"Flight north",273,1,"repair records rescue"),
    (0,"Hangar south",49,-1,"avionics depot"),
    (0,"Flight service",600,1,"salvage garage"),
    (0,"Command road",70,1,"motors parts"),
    (1,"Quarry grade",39,-1,"cafe market post office motel"),
    (1,"Quarry grade",32,1,"barber laundry pharmacy outfitter"),
    (1,"Quarry grade",211,-1,"garage tire"),
    (1,"Mercy commons",58,1,"chapel ranch adobe bungalow"),
    (1,"Mercy commons",65,-1,"ranch bungalow adobe ranch"),
    (1,"Mesa circle",63,1,"ranch adobe bungalow"),
    (1,"South window",153,-1,"garage ranch adobe bungalow"),
    (1,"Juniper drive",135,1,"adobe bungalow ranch"),
    (1,"Civic loop",43,1,"post cafe"),
    (2,"Orchard lane",79,1,"cafe office"),
    (2,"Packinghouse lane",51,1,"market"),
    (2,"Orchard lane",84,-1,"garage shed depot"),
    (2,"Orchard lane",198,-1,"adobe bungalow adobe ranch"),
    (2,"Orchard lane",261,1,"ranch"),
    (2,"Orchard lane",316,-1,"clinic"),
    (2,"Packinghouse lane",90,-1,"chapel"),
    (2,"Orchard lane",408,-1,"ranch shed"),
    (2,"Old fuel road",2234,-1,"ranch bungalow adobe"),
    (2,"Old fuel road",2253,1,"motel tire"),
    (2,"Grove road",42,1,"bungalow adobe ranch adobe"),
    (2,"Grove road",88,-1,"shed market post"),
    (13,"Basin terrace",73,-1,"shed ranch bungalow adobe"),
    (13,"Basin terrace",116,1,"motel market cafe"),
    (13,"Basin terrace",271,-1,"chapel bungalow adobe"),
    (13,"Haven row",68,1,"ranch adobe bungalow"),
    (13,"Haven row",104,-1,"rescue ward clinic"),
    (3,"Mill street",45,-1,"depot garage"),
    (3,"Mill street",149,-1,"plant parts supply"),
    (3,"Mill street",154,1,"cafe motel office"),
    (3,"Filter road",43,-1,"stores garage"),
    (6,"Filter road",284,-1,"plant toolroom"),
    (4,"South salvage",308,1,"salvage shed"),
    (8,"Quarry grade",361,1,"depot toolroom"),
    (12,"Wash return",90,1,"stores rescue"),
    (9,"Intake road",264,-1,"records lab"),
    (7,"Command road",169,-1,"reserve supply"),
    (0,"Haven road",50,1,"police garage rescue"),
    (0,"Haven road",172,1,"stores repair depot"),
    (0,"Haven road",143,-1,"records reserve"),
    (0,"Command road",760,-1,"toolroom depot"),
    (2,"Old fuel road",2032,1,"bungalow ranch adobe"),
    (2,"Orchard lane",379,1,"barber pharmacy"),
    (13,"Ambulance cut",477,1,"laundry bungalow ranch"),
    (13,"Ambulance cut",475,-1,"depot clinic"),
    (13,"South haul",63,-1,"parts tire cafe"),
    (3,"Mill street",83,1,"shed pharmacy"),
    (3,"Tank spur",53,1,"garage"),
    # Secondary streets face the interior of each block. Leave the
    # through routes and the outer shoulders clear at the bends.
    (1,"Juniper drive",49,1,"ranch bungalow adobe"),
    (1,"Juniper drive",125,-1,"bungalow adobe ranch"),
    (1,"Juniper drive",247,1,"ranch adobe bungalow"),
    (1,"Juniper drive",286,-1,"bungalow ranch"),
    (1,"Schoolhouse lane",47,1,"adobe ranch"),
    (1,"Schoolhouse lane",47,-1,"bungalow adobe"),
    (1,"Mesa circle",89,-1,"ranch adobe bungalow"),
    (1,"Mesa circle",112,1,"bungalow ranch adobe ranch"),
    (1,"Mesa circle",227,1,"adobe bungalow ranch"),
    (1,"Mesa circle",266,-1,"garage bungalow adobe"),
    (2,"Cider street",44,1,"adobe ranch"),
    (2,"Cider street",52,-1,"bungalow ranch"),
    (2,"Packinghouse lane",49,-1,"ranch bungalow"),
    (2,"Packinghouse lane",98,1,"adobe"),
    (13,"Cottonwood road",56,-1,"bungalow adobe ranch"),
    (13,"Cottonwood road",86,1,"ranch adobe bungalow"),
    (13,"Cottonwood road",218,-1,"ranch bungalow"),
    (13,"Cottonwood road",245,1,"adobe ranch"),
    (13,"School court",34,1,"bungalow"),
    (0,"Officers row",42,1,"ranch bungalow adobe"),
    (0,"Officers row",121,-1,"ranch bungalow ranch"),
    (0,"Officers row",153,1,"bungalow ranch adobe ranch"),
    (0,"South quarters",48,-1,"dorm rec"),
    (0,"South quarters",53,1,"ranch bungalow ranch"),
    (0,"South quarters",180,1,"mess laundry"),
    (0,"South quarters",169,-1,"ranch adobe bungalow"),
]
USES={
    "house":"adobe ranch bungalow",
    "trade":"cafe market pharmacy barber tire office post laundry outfitter parts",
    "hall":"training comms admin clinic dental ward police dorm pay lab records signals rec cells motel",
    "shed":"rescue garage brakes toolroom repair stores plant avionics motors shed salvage",
    "depot":"supply depot reserve",
    "assembly":"gym chapel mess",
    "hangar":"airlift rotors testbay cargo",
}
TYPES={tenant:kind for kind,uses in USES.items() for tenant in uses.split()}
SIZE={"house":(11.4,10.2,2.89),"trade":(13.5,11,3.68),"hall":(23,13,3.46),
      "shed":(18,15,5.5),"depot":(30,22,7.2),"assembly":(18,19,5.7),"hangar":(44,34,9.2)}
SIGNS={
    "airlift":"21   /   AIRLIFT", "rotors":"06   /   ROTARY WING", "testbay":"14   /   FLIGHT TEST",
    "cargo":"24   /   AIR FREIGHT","rescue":"FIRE   +   RESCUE","comms":"COMMUNICATIONS",
    "motel":"MOTOR COURT","repair":"LINE MAINTENANCE","clinic":"WALK-IN CLINIC",
    "dorm":"BILLETS","cells":"PROVOST","toolroom":"TOOLS   /   RETURN", "rec":"RECREATION",
    "cafe":"COFFEE   &   PIE","post":"POST OFFICE","ward":"INFIRMARY","tire":"TIRES   +   OIL",
    "shed":"FEED   &   SEED","lab":"PATHOLOGY","motors":"AUTO ELECTRIC","pay":"PAY OFFICE",
}
TOWN={1:"MERCY",2:"ORCHARD",13:"HAVEN",3:"FREIGHT",4:"ELLIS",6:"FILTER",7:"NORTH",8:"QUARRY",12:"RANGE",9:"09"}


def hull(item,box):
    return translate(rotate(box,-item["yaw"],origin=(0,0)),*item["anchor"])


def yard(item,extra=0):
    x,z=item["w"]*.5,item["d"]*.5
    return hull(item,shp.box(-x-2-extra,-z-2-extra,x+2+extra,z+5+extra))


def parcels(plan,parking):
    avoid=[rectangle(AIR[k]) for k in ("apron","clear","kestrel")]
    for key,r in (("spawns",11),("radios",9),("stops",10)):
        avoid.extend(shp.Point(p).buffer(r) for p in plan[key].values())
    avoid.extend(shp.Point(x,z).buffer(8) for _,x,z,_ in parking)
    avoid.extend(shp.Point(pt).buffer(7.) for pt in TANKS)
    for key,r in [("command",29),("quarters",23),("intake",25),("custody",29),("cottage",24),
                  ("weaver",23),("exchange",26),("flight",24),("shade",32),("hangar",38),
                  ("motor",38),("haven",34)]:
        a=json.loads((REPORT/(key+".json")).read_text())
        avoid.append(shp.Point(*a["anchor"]).buffer(r))
    for a in json.loads((REPORT/"yards.json").read_text()):
        x,_,z=a["anchor"]
        avoid.append(rotate(rectangle((x,z,*a['pad'])),-a["yaw"]).buffer(2))
        avoid.extend(shp.Polygon(p[-1]).buffer(1) for p in a["items"])
    # Apron service lanes, the fuel stand, the Kestrel recovery and cut-through.
    avoid.extend([shp.box(-1100,374,-1082,845),shp.box(-1144,799,-1082,885),
                  shp.box(-1146,651,-977,669),shp.box(-981,658,-940,694)])
    lines={name:shp.LineString(np.array(r['centreline_xyz'])[:,[0,2]]) for name,r in plan['roads'].items()}
    avoid.extend(line.buffer(plan['roads'][name]['width_m']*.5+3.6) for name,line in lines.items())
    fixed=shp.union_all(avoid)
    shp.prepare(fixed)
    built=[]
    used=[]
    def propose(site,tenant,x,z,yaw,width,depth,height,road):
        item=dict(site=site,use=tenant,family=TYPES[tenant],w=width,d=depth,ceiling=height,
                  road=road,anchor=[round(x,3),round(z,3)],yaw=round(yaw,3))
        lot=yard(item)
        if fixed.intersects(lot) or any(b.intersects(lot) for b in used):
            return False
        used.append(lot.buffer(1.9,quad_segs=2))
        built.append(item)
        return True
    for tenant,z,w,d in [("rotors",303,37,29),("testbay",464,43,31),("airlift",966,51,41),("cargo",757,47,31)]:
        assert propose(0,tenant,-1121 if z!=966 else -1116,z,-90,w,d,9.6 if w>44 else 8.4,"Apron"),tenant
    for site,key,start,side,uses in FRONTS:
        line=lines[key]
        station=start
        for tenant in uses.split():
            w,d,h=SIZE[TYPES[tenant]]
            variant=(len(built)*29+site*3+int(station))%7
            w=round(w*(.95+.024*variant),2)
            d=round(d*(1.06-.029*(variant%4)),2)
            for shift in range(0,48,4):
                t=station+shift
                if t>=line.length-8:
                    break
                a,b=[np.array(line.interpolate(t+dt).coords[0]) for dt in [-5,5]]
                n=(b-a)/np.linalg.norm(b-a)
                front=side*np.array([n[1],-n[0]])
                facing=np.degrees(np.arctan2(*front))
                setback=15.8+variant*.68+(4 if TYPES[tenant]=="house" else 0)
                pos=np.array(line.interpolate(t).coords[0])-front*(setback+d*.5)
                if propose(site,tenant,*pos,facing,w,d,h,key):
                    station=t+w+10+variant%4
                    break
    return built


def relief(y,wet,shore,grid,plan,parcels,parking):
    # Long, broken hill chains, with lower spurs trailing into each wash.
    # The dune fields have a long windward climb and a steeper slip face.
    # Preserve the river bed, road cuts, instrument approach and every pad.
    ids,p=grid
    x,z=p.T
    hills=np.zeros(len(x))
    sand=hills.copy()
    depth=hills.copy()
    for j,(a,b,w,d,rise,angle) in enumerate([
        (-797,1086,211,122,27,-20),(-616,1184,165,88,17,34),(-273,1170,82,171,19,-26),
        (-166,236,185,100,23,28),(-373,69,135,84,19,36),(-781,177,154,73,21,-10),
        (-630,-221,232,128,27,33),(-64,768,154,91,17,41),(321,733,260,103,41,17),
        (692,990,237,116,33,26),(908,1182,232,81,21,17),(1192,1358,138,81,22,49),
        (1266,1828,89,177,22,-20),(562,1813,250,91,27,-15),(404,1890,207,90,28,32),
        (121,1788,207,79,24,11),(-92,1951,188,128,31,-27),(-675,1710,261,81,23,-23),
        (-1863,699,113,256,32,9),(-1803,1169,108,252,26,-6),(-1902,-460,111,279,26,3),
        (-1276,-535,124,76,15,-33),(90,1256,155,76,15,6),(-279,539,125,85,12,42)
    ]):
        dx,dz=x-a,z-b
        k=np.radians(angle)
        u=(dx*np.cos(k)+dz*np.sin(k))/w
        v=(dz*np.cos(k)-dx*np.sin(k))/d
        radius=(u+.088*np.sin(7*v+j))**2+(v+.146*np.sin(4.7*u+j))**2
        fin=np.clip(1-radius,0,1)**1.65
        ribs=.78+.18*np.sin(u*9-v*3+j)+.08*np.cos(15*u+v*4)
        hills=np.maximum(hills,rise*fin*ribs)
    for j,(a,b,w,d,rise) in enumerate([
        (-234,864,249,336,11.4),(-692,976,228,142,7.7),(214,1510,258,134,8.3),
        (524,2042,448,167,10.3),(911,1830,293,210,12.8),(-950,1638,332,191,9.6),
        (638,794,327,199,10.5),(-1828,-45,171,312,8.4),(202,528,183,144,6.8)
    ]):
        q=(x-a)*.886+(z-b)*.464
        v=(z-b)*.886-(x-a)*.464
        patch=np.clip((1-((x-a)/w)**2-((z-b)/d)**2+.085*np.cos(v*.057+j))*1.68,0,1)
        phase=(q+13*np.cos(v*.023+j)+6*np.sin(.031*v+q*.024)+.00019*v*v)/(72+j%4*6)
        wave=phase+.066*np.sin(phase*3.8+j)
        # Crest lines fork and die across the interdune flats.
        u=wave%1
        profile=np.where(u<.715,u/.715,(1-u)/.285)
        size=(.78+.2*np.sin(.039*v-.016*q+j))*(.16+.84*profile**1.35)
        depth=np.maximum(depth,rise*patch*size)
        sand=np.maximum(sand,patch*(.73+.27*profile))
    lines=np.concatenate([np.array(r["centreline_xyz"])[:,[0,2]] for r in plan["roads"].values()])
    blocked=[rectangle(AIR[k]).buffer(26) for k in ("clear","apron","kestrel")]
    blocked.extend([shp.box(-1493,-770,-1341,1850),shp.box(-1150,175,-965,1210)])
    blocked.extend(rectangle(site["reservation"]).buffer(3) for site in plan["sites"].values())
    blocked.extend(yard(item,5) for item in parcels)
    blocked.extend(shp.Point(p).buffer(9) for p in TANKS)
    blocked.extend(shp.Point(x,z).buffer(14) for _,x,z,_ in parking)
    for key in ("stops","radios","spawns"):
        blocked.extend(shp.Point(pt).buffer(16) for pt in plan[key].values())
    reserve=shp.union_all(blocked)
    dist=np.minimum(cKDTree(lines).query(p)[0]-16,shore[ids]-58)
    exclude=shp.contains_xy(reserve,x,z)|wet[ids]
    dist=np.minimum(dist,ndi.distance_transform_edt(~exclude.reshape(630,630)).ravel()*STEP-10)
    ramp=np.clip(dist/57,0,1)
    ramp=ramp*ramp*(3-2*ramp)
    dz,dx=np.gradient(y,STEP)
    belt=np.clip((.24-np.hypot(dx[ids],dz[ids]))/.15,0,1)
    depth*=belt
    sand*=np.clip(ramp*2,0,1)*np.clip(1-hills/6,0,1)*belt
    add=ndi.gaussian_filter(((hills+depth)*ramp).reshape(630,630),.57).ravel()
    add[dist<=0]=0
    y[ids]+=add
    dunes=np.zeros_like(y)
    dunes[ids]=sand
    print("Relief over 1 m",round(np.sum(add>1)*64/1e6,3),"sq km. Peak",round(add.max(),1),
          "Dune belt",round(np.sum(sand>.3)*64/1e6,3),"sq km")
    return dunes


TANKS={(-697,745):"ELLIS", (857,1533):"MERCY", (371,1121):"ORCHARD", (-199,1380):"HAVEN"}


def grade(y,grid,compacted,items):
    ids,p=grid
    original=y[ids]
    pavement=compacted[ids]
    flat=original.copy()
    applied=np.zeros(len(p))
    plots=[]
    for item in items:
        x,z=item["anchor"]
        apron=item["family"]=="hangar"
        h=8.65-.00081*z-.14 if apron else float(triangle_height(y,np.array([[x,z]]))[0])
        if item["road"]=="Mill street":
            # Cut the loading pads into the bank rather than leaving a
            # whole storey of exposed foundation beside the road.
            probe=hull(item,shp.Point(0,item["d"]*.5+10))
            h=.36*h+.64*float(triangle_height(y,shp.get_coordinates(probe))[0])
        item["floor_y"]=round(h+.146,4)
        lot=yard(item)
        plots.append(lot.buffer(1))
        if not apron:
            width=item["w"]*.5
            front=item["d"]*.5
            plots.append(hull(item,shp.box(-width-1,front,width+1,front+12.6)))
        # Gravel access out to the public shoulder. Only the slab pad is
        # level. The rest falls with the approach and takes the tyre wear.
        wide=item["family"] in ["hangar","shed","depot"]
        half=item["w"]*.46 if apron else 4.1 if wide else 1.93
        path=hull(item,shp.box(-half,item["d"]*.5,half,item["d"]*.5+18))
        plots.append(path.buffer(.7))
        near=(abs(p[:,0]-x)<59)&(abs(p[:,1]-z)<59)
        q=shp.points(p[near])
        dist=shp.distance(lot,q)
        weight=np.clip((15-dist)/10,0,1)
        # Pick the closest pad where two falloffs meet in an alley.
        idx=np.where(near)[0]
        take=weight>applied[idx]
        flat[idx[take]]=original[idx[take]]+(h-original[idx[take]])*weight[take]
        applied[idx[take]]=weight[take]
        wear=np.clip((6-np.minimum(shp.distance(path,q),dist))/6,0,1)
        pavement[idx]=np.maximum(pavement[idx],wear*.84)
    y[ids]=flat
    compacted[ids]=pavement
    (REPORT/"parcels.json").write_text(json.dumps(items,indent=1)+"\n",newline="\n")
    print("Graded building pads",len(items))
    for tx,tz in TANKS:
        plots.append(shp.Point(tx,tz).buffer(8))
    return shp.union_all(plots)


def bed_slabs(y,ids,p,distance,items):
    # An 8 m vertex can support two foundations along a back alley. Use
    # the lower bearing there. Lock a wider sill at the public entrance.
    level=np.full(len(p),np.inf)
    for item in items:
        x,z=item["anchor"]
        near=(abs(p[:,0]-x)<52)&(abs(p[:,1]-z)<52)&(distance>11.75)
        q=np.where(near)[0]
        dist=shp.distance(yard(item),shp.points(p[q]))
        idx=q[dist<6.9]
        level[idx]=np.minimum(level[idx],item["floor_y"]-.146)
    v=y[ids]
    pinned=np.isfinite(level)
    v[pinned]=level[pinned]
    y[ids]=v


def floorplan(item,index,departures=None):
    a,b=item["w"]*.5,item["d"]*.5
    kind=item["family"]
    use=item["use"]
    site=item["site"]
    number=str(101+index)
    sign=SIGNS.get(use,use.upper())
    if kind=="house":
        sign=number
    elif site==0:
        sign="JCC   /   "+sign+"   "+number
    elif kind in ("trade","hall","assembly"):
        sign=TOWN[site]+"   "+sign
    title=use.title()+" "+number
    drawing=Drawing(title,"block_"+number,site,item["anchor"],item["floor_y"],item["yaw"],item["ceiling"])
    place,wall,room,path=drawing.place,drawing.wall,drawing.room,drawing.path
    large=kind in ("hangar","shed","depot")
    gap=a*1.42 if kind=="hangar" else a*.87 if large else 1.76 if kind!="house" else 1.26
    head=item["ceiling"]*.81 if large else 2.26
    entry=(0,gap,0,head,"slider" if large else "entry")
    glass=.52 if kind=="trade" else 1.01
    bays = properties.frontage(use,kind,index,a,b)
    wings = {p["side"]:p for p in bays}
    front=[entry]
    back=[]
    if kind!="house":
        back.append((0,1.45,0,2.25,"exit"))
    if not large:
        for side in [-1,1]:
            if side in wings:
                wing = wings[side]
                front.append((wing["x"],wing["width"]-.48,0,item["ceiling"]-.31,"bay"))
            elif use=="chapel":
                for pier in (.41,.69):
                    front.append((side*a*pier,1.29,1.37,4.16,"glass"))
            elif use=="bungalow":
                for pier in (.452,.708):
                    front.append((side*a*pier,a*.214,1.01,2.31,"glass"))
            elif kind=="hall":
                # The public suites have ribbon lights either side of a
                # masonry pier. Sleeping rooms get individual punched lights.
                private = use in fitout.BEDS
                for pier in (.471,.689):
                    front.append((side*a*pier,a*(.132 if private else .185),
                                  1.24 if private else 1.02,2.54,"glass"))
            else:
                front.append((side*a*.58,a*(.627 if kind=="trade" else .414),glass,2.31,"glass"))
            if use=="cafe" and side==-1:
                back.append((-a+2.58,2.36,2.25,3.12,"glass"))
            elif use=="cafe":
                back.append((2.43,1.47,1.22,2.41,"glass"))
            else:
                back.append((side*a*.54,a*.31,1.3 if kind=="house" else 2.225 if use=="mess" else 1.,3.33 if use=="mess" else 2.24,"glass"))
    wall("x",b,-a,a,1,front)
    wall("x",-b,-a,a,-1,back)
    for side in [-1,1]:
        openings=[(b*f,b*.42,1.1,2.29,"glass") for f in [-.53,.54]]
        if kind=="house" and side==-1 and (use=="bungalow" or index%5==0):
            openings[0]=(-b*.53,b*.42,1.34,2.29,"glass")
        if use=="chapel":
            openings=[(b*f,1.22,1.44,4.25,"glass") for f in (-.72,-.36,0,.36,.72)]
        if kind=="house":
            if side==1:
                openings[0]=(-b*.48,1.28,1.68,2.29,"glass")
            if use=="adobe":
                openings[1]=(b*.55,b*.268,1.34,2.26,"glass")
            elif use=="ranch":
                openings[1]=(b*.56,b*.55,1.1,2.31,"glass")
        if use=="cafe":
            # A high light clears the west wall splashback and range hood.
            rear=(-b*.49,1.22,2.55,3.29,"glass") if side<0 else (-b*.49,1.22,1.82,2.54,"glass")
            openings=[rear,
                      (b*.407,b*1.035,1.04,2.68,"glass")]
        if large:
            openings=[(b*f,b*.32,head*.68,head*.91,"glass") for f in [-.65,0,.65]]
        wall("z",side*a,-b+.16,b-.16,side,openings)
    if kind!="house":
        path((0,b+3),(0,0),(0,-b-2))
    if kind=="house":
        # Kitchen and living room face the porch. The two quieter rooms
        # share a wet wall and the open passage between the front windows.
        cut=.44 if use=="adobe" else -.16 if use=="ranch" else -.59
        # Leave the full return at the fridge, including the jamb trim.
        hand,divider = fitout.domestic_plan(use,index)
        close = min(1.58,round(a-4.13,3))
        bed_door,bath_door = (-1.49,close) if hand==1 else (-close,close)
        if bed_door+.665>=cut:
            bed_door = cut-.685
        wall("x",divider,-a+.16,a-.16,gaps=[(bed_door,1.17,0,2.14,"arch"),(bath_door,1.16,0,2.14,"arch")])
        wall("z",cut,-b+.16,divider-.08)
        # Separate the WC from the utility aisle. The return ends before
        # the approach to the washer, clear of the rear privacy light.
        wall("z",a-1.23,-b+.16,-b+(1.65 if use=="bungalow" else 1.42),t=.108)
        if use=="adobe" and a>=5.69:
            # Short return hides the refrigerator from the bedroom passage.
            wall("z",hand*(a-3.60),divider+.08,divider+1.37)
        room("Living kitchen","Public entrance",(-a,divider,a,b),"public")
        room("Bedroom","Overnight",(-a,-b,cut,divider),"private")
        room("Bathroom","Laundry",(cut,-b,a,divider),"utility")
        path((0,b+3),(0,divider+.87))
        for x in [bed_door,bath_door]:
            path((0,divider+.87),(x,divider+.87),(x,-2.19))
        fitout.home(drawing, a, b, cut, use, index)
        if -1 not in wings and index%3!=2:
            place("lawn_chair",-a*.53,b+1.18,12)
        if 1 not in wings and index%4:
            place("bicycle",a*.54,b+1.09,0)
        table="bl_mercy" if use=="adobe" else "quick_bag"
    elif kind=="hall":
        # Two rooms either side of the through hall. Front and rear
        # exits stay in line for gurneys, carts and luggage.
        room("Cross hall","Through circulation",(-1.52,-b,1.52,b),"public")
        for s in [-1,1]:
            # Open reception suites to the lobby, private rooms retain a
            # narrow jamb. The rear delivery route stays in a straight line.
            public = use in ("clinic","dental","admin","pay","records","police")
            # Roll a gurney straight through the ward, open the public
            # lobby across both front suites, or shield service bedrooms.
            opening = 1.93 if use in ("ward","lab") else 1.27 if use in fitout.BEDS else 1.48
            gaps = [(t*b*.51,3.96 if public and t==1 else opening,0,
                     2.73 if public and t==1 else 2.26,"arch") for t in (-1,1)]
            wall("z",1.52*s,-b+.16,b-.16,gaps=gaps)
            lo,hi=(1.6,a-.16) if s>0 else (-a+.16,-1.6)
            wall("x",0,lo,hi)
            for t in [-1,1]:
                z=t*b*.51
                n=(s+1)+(t+1)//2
                path((0,z),(s*4,z))
                purpose = fitout.suite(drawing, a, b, use, s, t, n, index)
                room(f"{purpose} {n+1}", use.title(), (lo,min(0,t*b),hi,max(0,t*b)),
                     "public" if public and t==1 else "staff")
        table="medical_case" if use in fitout.MEDICAL else "locker"
    elif kind=="trade":
        openings=[(0,1.61,0,2.21,"arch")]
        if use=="cafe":
            openings.append((-a+2.43,2.14,1.13,2.22,"pass"))
        wall("x",-1.51,-a+.16,a-.16,gaps=openings)
        room("Street counter","Customers",(-a,-1.51,a,b),"public")
        if use=="cafe":
            # Washroom against the plumbing riser, with its own high light.
            wall("z",a-2.24,-b+.16,-1.59,gaps=[(-3.38,1.09,0,2.14,"arch")])
            room("Back shop","Deliveries",(-a,-b,a-2.24,-1.51),"staff")
            room("Staff WC","Washroom",(a-2.24,-b,a,-1.51),"staff")
            path((0,-3.38),(a-1.14,-3.38))
        else:
            room("Back shop","Deliveries",(-a,-b,a,-1.51),"staff")
        fitout.shop(place, a, b, use, index)
        if use=="cafe":
            place("toilet",a-.88,-b+.57)
            place("scrub_sink",a-1.17,-2.01,180)
        table="food_supply" if use in ("cafe","market") else "tool_kit"
    elif kind=="assembly":
        room({"mess":"Dining hall", "gym":"Evacuation shelter","chapel":"Chapel"}[use],
             "Public hall",(-a,-b,a,b),"public")
        fitout.assembly(place, a, b, use, index)
        table="food_supply"
    else:
        room(use.title()+" bay","Clear marshalling lane",(-a,-b,a,b),"utility")
        fitout.bay(place, a, b, kind, use, index)
        table="bl_flightline" if kind=="hangar" else "tool_cabinet"
    # Rotate occupancy through repeated floor drawings. Compare primary
    # groups before adding personal property or the search target.
    event = (index*37//11 + index//7) % 5
    if departures is not None:
        used = departures.setdefault(tuple(drawing.furniture),set())
        event = next(((event+j)%5 for j in range(5) if (event+j)%5 not in used),event)
        used.add(event)
    fitout.history(place,kind,use,a,b,index,event)
    mounts=fitout.mounts(drawing,kind,use,a,b)
    properties.extensions(drawing,bays,kind,use,index,b,hand if kind=="house" else 1)
    if kind=="house":
        fitout.dressing_corner(place,use,cut,b)
    parts=list(drawing.parts())
    obstacles=[]
    for axis,pos,start,end,t,lo,hi,*_ in parts:
        if lo<1.91 and hi>.19:
            obstacles.append(shp.box(start,pos-t/2,end,pos+t/2) if axis=="x" else shp.box(pos-t/2,start,pos+t/2,end))
    columns=[]
    if not large:
        for s in [-1,1]:
            if s in wings:
                continue
            if use=="chapel":
                col=[s*1.88,round(b+1.46,3),.883,2.697]
            else:
                post=.52 if use=="bungalow" else .19
                col=[round(s*(a-.59),3),round(b+2.34,3),post,post]
            columns.append(col)
            obstacles.append(rectangle(col))
    # The two arcade piers sit on the porch, outside both the doorway
    # and the ramp. The side aisles remain open between the piers.
    if kind=="hall" and use not in fitout.BEDS:
        for s in (-1,1):
            col=[s*2.16,round(b+2.25,3),.46,.72]
            columns.append(col)
            obstacles.append(rectangle(col))
    # Keep the additions within the original reserved five metre forecourt.
    # The rear service slab, cistern and porch guards also obstruct a walker.
    site_cuts=[]
    if kind=="house":
        site_cuts.append([a-.67,-b-1.08,1.21,1.21])
        if use=="adobe":
            # Low enclosed garden with a return facing the front path.
            for s in (-1,1):
                reach=1.58 if s==1 else 2.08
                site_cuts.append([s*(a-.24),b+2.69+reach*.5,.31,reach])
                site_cuts.append([s*((a+1.67)*.5),b+2.69+reach,(a-1.53),.31])
            for s in (-1,1):
                site_cuts.append([s*(a+.26),-b+.24,.47,.69])
        else:
            for s in (-1,1):
                if s not in wings:
                    site_cuts.append([s*((a-2.47)*.5+1.89),b+2.32,a-2.47,.122])
        if use=="ranch":
            hand=-bays[0]["side"] if bays else (1 if index%2 else -1)
            for x in (1.93,a-.49):
                site_cuts.append([hand*x,b+4.76,.206,.206])
    for i,obj in enumerate(drawing.bounds):
        for obstacle in obstacles:
            assert obj.disjoint(obstacle),(index,use,i,drawing.furniture[i],obstacle.bounds)
        obstacles.append(obj)
    for bay in bays:
        # Place the inspection path on the clear side of the actual chairs.
        x = bay["x"]
        for shift in (0, -.67, .67, -1, 1, -.4, .4, -1.3, 1.3):
            route = [(x+shift, b-.03), (x+shift, b+.41)]
            if min(shp.LineString(route).distance(g) for g in obstacles) > .36:
                drawing.path(*route)
                break
        else:
            raise ValueError((index, use, "No access into front bay"))
    for route in drawing.paths:
        line=shp.LineString(route)
        assert min(line.distance(g) for g in obstacles)>.36,(index,route)
    plan = dict(**item,role=title,name=title,sign=sign,serial=index,rooms=drawing.rooms,
                walls=drawing.walls,parts=parts,furniture=drawing.furniture,paths=drawing.paths,
                floor_offsets=fitout.floor_offsets(drawing.furniture),
                mounts=mounts,surfaces=fitout.belongings(drawing,index),
                points={},containers={},stock=table,columns=columns,bays=bays,site_cuts=site_cuts,
                footprints=[list(g.exterior.coords)[:4] for g in drawing.bounds])
    properties.sockets(plan)
    return plan


def buildings():
    rows=json.loads((REPORT/"parcels.json").read_text())
    departures = {}
    return {"block_"+str(101+i):floorplan(row,i,departures) for i,row in enumerate(rows)}


if __name__=="__main__":
    plans=buildings()
    print("Buildings",len(plans),"rooms",sum(len(p["rooms"]) for p in plans.values()),
          "furnishings",sum(len(p["furniture"]) for p in plans.values()))
