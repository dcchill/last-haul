"""West JCC air operations. The apron is local +Z. Distances are metres."""
from math import cos, sin, radians, sqrt

import shapely as shp
from measured import Drawing, door, window, REPORT
from rooms import envelope

CAB=(-10,7)
FLIGHTS=10
STEPS=10
RISE=.168
HEIGHT=FLIGHTS*STEPS*RISE


def tower():
    # Keep the last return and landing open. Two outward-facing desks,
    # chart rack and strip cabinet leave a circulation loop to the cab.
    desks=[
        ("controller",-1.28,5.49,180),("chair",-1.26,4.55,0),
        ("controller",1.41,5.49,180),("chair",1.37,4.55,0),
        ("radio_cabinet",-5.55,.96,90),("electronics_case",-5.71,-1.64,90),
        ("filing_cabinet",5.58,-1.49,-90),("filing_cabinet",5.58,-.97,-90),
    ]
    half=6.31
    corner=half*(sqrt(2)-1)
    cab=shp.Polygon([(a,b) for a,b in [
        (-corner,-half),(corner,-half),(half,-corner),(half,corner),
        (corner,half),(-corner,half),(-half,corner),(-half,-corner)]])
    # Include the complete penultimate landing for standing headroom.
    hatch=shp.box(-2.54,-1.6,2.54,3.44)
    route=[(1.23,-2.36),(-3.35,-2.36),(-3.35,3.914),(-1.29,3.914),
           (-3.35,3.914),(-3.35,-2.36),(3.35,-2.36),(3.35,3.914),(1.26,3.914)]
    blocks=[hatch]
    for key,x,z,yaw in desks:
        (w,d,h),(u,v)=([2.,.946,1.27],(0,0)) if key=="controller" else envelope(key)
        c,s=cos(radians(yaw)),sin(radians(yaw))
        xx,zz=x+c*u+s*v,z-s*u+c*v
        if yaw%180:
            w,d=d,w
        block=shp.box(xx-w/2,zz-d/2,xx+w/2,zz+d/2)
        assert cab.buffer(-.26).contains(block),(key,x,z)
        assert all(block.disjoint(b) for b in blocks)
        blocks.append(block)
    for b in blocks:
        assert b.distance(shp.LineString(route))>.354,(b,b.distance(shp.LineString(route)))
    # Switchback run is 3.2 m. Landing centres are 2.36 m from the axis.
    path=[(-1.23,-2.36)]
    for n in range(FLIGHTS):
        s=(-1)**n
        path.extend([(-1.23*s,2.36*s),(1.23*s,2.36*s)])
    return dict(centre=CAB,level=HEIGHT,walls=list(cab.exterior.coords),opening=list(hatch.bounds),
                flights=FLIGHTS,treads=STEPS,rise=RISE,going=.32,stair_path=path[:-1],
                furniture=desks,footprints=[list(b.bounds) for b in blocks[1:]],route=route)


def tower_drawing(plan):
    from PIL import Image, ImageDraw, ImageFont
    sheet=Image.new("RGB",(1792,1030),"#f3eddb")
    d=ImageDraw.Draw(sheet)
    ink="#132932"
    def txt(x,y,t,size=20,c=ink):
        try:
            font=ImageFont.truetype("segoeui.ttf",size)
        except OSError:
            font=ImageFont.load_default(size)
        d.text((x,y),t,font=font,fill=c)
    def pt(x,z):
        return round(488+63*x),round(535+63*z)
    def box(row,fill):
        x,z,a,b=row
        d.rectangle([pt(x,z),pt(a,b)],fill,ink,width=2)
    txt(61,29,"ELLIS   /   TOWER     +     OBSERVATION FLOOR",32)
    d.polygon([pt(*p) for p in plan["walls"]],"#dfdac8",ink,width=7)
    box(plan["opening"],"#adbaae")
    for s in [-1,1]:
        for k in range(10):
            x=s*1.23
            z=-1.6+k*.32
            box((x-1.04,z,x+1.04,z+.32),"#a9afa6" if s<0 else "#d2d5c6")
        p=pt(s*1.23,1.03*s)
        d.line([p,pt(s*1.23,-1.03*s)],"#b5563a",5)
        d.polygon([pt(s*1.23,-1.34*s),pt(s*1.23-.19,-.83*s),pt(s*1.23+.19,-.83*s)],"#b5563a")
    for i,part in enumerate(plan["footprints"]):
        box(part,"#92725b")
        key=plan["furniture"][i][0].replace("_"," ")
        x,y=pt((part[0]+part[2])*.5,(part[1]+part[3])*.5)
        txt(x-5,y-12,str(i+1),16,"white")
        txt(1057+305*(i%2),513+27*(i//2),str(i+1)+"    "+key)
    d.line([pt(*p) for p in plan["route"]],"#17695e",6)
    txt(402,953,"WEST   /   RUNWAY")
    txt(1057,137,"CLEARANCES    /    m",29)
    for i,t in enumerate(["12.62 across flats    +    5.23 per face","Control floor +16.80    /    clear to 3.49","Canted glass    +0.82 to +3.34","Glazing line flares 0.51 at the head","5.08 x 5.04 opening to return stair","10 flights of 10 steps   /   0.168 rise, 0.32 going","1.84 deep landings to both sides","Service and emergency egress at ground level"]):
        txt(1057,210+i*31,t)
    txt(1057,684,"SECTION   /   RETURN STAIR",25)
    for k in range(10):
        y=934-k*20
        x=1122 if k%2==0 else 1422
        xx=2544-x
        d.line([(x,y),(xx,y-20)],ink,3)
        d.line([(x,y),(x+(-89 if x<1400 else 89),y)],ink,4)
    txt(1531,726,"+16.80")
    txt(1531,916,"+0.00")
    sheet.save(REPORT/"tower.png")


def flight():
    d=Drawing("Flight operations    /    Ellis tower","B002",0,(-1113,379),8.39,-90,3.41)
    room=d.room
    room("Briefing","Weather and fuel brief, flight authorisations",(-14.84,-6.84,-5.08,-.28),"staff")
    room("Crew room","Hot meals and a cold bunk between shifts",(-4.92,-6.84,2.52,-.28),"staff")
    room("Changing","Crew lockers and stores",(2.68,-6.84,5.92,-.28),"staff")
    room("WC","Crew facilities",(6.08,-6.84,8.72,-.28),"staff")
    room("Radio shop","Spare radio stocks and standby supply",(8.88,-6.84,13.84,-.28),"utility")
    room("Crew circulation","Connect staff and apron entrances",(-14.84,-.12,13.84,3.24),"staff")
    room("Flight release","Visibility and readiness checks",(-3.84,3.48,6.42,9.14),"controlled")
    room("Line room","Ground crew check-in and logs",(6.58,3.48,13.84,9.14),"controlled")
    room("Stair","Two protected flights between landings",(-12.54,3.56,-7.46,10.44),"controlled")
    W=d.wall
    W("x",-7,-15,14,-1,[window(-12.72),window(-8.18),window(-3.76,1.58),
        window(.17,2.38),window(4.27,1.34,1.96,2.87),window(7.33,1.46,1.92,2.81),door(11.24,"shop",1.67)])
    W("z",-15,-7.16,3.56,-1,[window(-3.55,3.96,1.14,2.66),door(1.4,"exit",1.68)])
    W("z",14,-7.16,9.46,1,[window(-3.45,2.08,1.45),door(1.54,"crew",1.76),window(6.28,3.62,.97)])
    W("x",-.2,-14.84,13.84,0,[door(-7.04,"brief",1.39),door(.86,"lounge"),door(4.27,"kit"),
        door(7.26,"wc"),door(10.25,"radio")])
    for x in [-5,2.6,6,8.8]:
        W("z",x,-6.84,-.28)
    W("x",3.4,-15,-4,1,[door(-11.22,"tower",1.55),window(-5.72,2.03,.86,2.89)])
    W("x",3.4,-4,13.84,0,[door(-1.66,"dispatch"),window(2.68,4.14,1.15,2.46),door(11.38,"line",1.41)])
    W("z",-4,3.24,9.46,-1,[window(6.55,4.32,.83,2.76)])
    W("z",6.5,3.48,9.14)
    W("x",9.3,-4,14,1,[window(1.11,9.21,.83,2.83),window(8.17,2.24,.99,2.78),door(11.36,"apron",1.54)])
    W("x",10.6,-12.7,-7.3,1,[window(-10,2.12,1.68,2.87)])
    for x,s in [(-12.7,-1),(-7.3,1)]:
        W("z",x,3.56,10.76,s)
    p=d.place
    p("conference_table",-10.61,-3.59)
    p("radio_cabinet",-14.24,-6.3)
    p("filing_cabinet",-5.72,-6.39)
    p("water_cooler",-14.41,-.97)
    p("kitchen_counter",-4.49,-4.29,90)
    p("fridge",-4.39,-6.29,90)
    p("sofa",-1.16,-6.24)
    p("coffee_table",-1.13,-5.04)
    p("bed_single",1.82,-5.56)
    p("duffel_bag",1.87,-3.85,-90)
    p("armchair",-3.25,-1.13,159)
    for z in [-5.91,-4.89,-3.87,-2.85]:
        p("steel_locker",3.07,z,90)
    p("bench",5.51,-4.23,-90)
    p("toilet",6.97,-6.37)
    p("bathroom_sink",8.33,-3.44,-90)
    p("bathroom_cabinet",6.49,-2.2,90)
    p("server_rack",9.53,-5.94,90)
    p("server_rack",9.53,-5.12,90)
    p("industrial_workbench",13.29,-4.62,-90)
    p("metal_shelving",13.49,-2.14,-90)
    p("battery_bank",9.56,-3.19,90)
    p("bench",-11.34,.336,0)
    p("bench",-2.57,.36,0)
    for x in [-1.84,1.51,4.56]:
        p("office_desk",x,7.92,180)
        p("chair",x,6.89)
    p("filing_cabinet",5.94,4.04,-90)
    p("radio_cabinet",-3.31,4.18)
    p("office_desk",7.34,6.25,90)
    p("chair",8.33,6.24,-90)
    p("steel_locker",13.43,4.17,-90)
    p("steel_locker",13.43,8.41,-90)
    p("duffel_bag",7.67,8.53)
    P=d.path
    P((-15.32,1.47),(14.33,1.47))
    P((-11.23,1.47),(-11.23,4.64))
    P((-7.04,1.47),(-7.04,-5.94),(-13.48,-5.94),(-13.48,-1.39),(-7.04,-1.39))
    P((.86,1.47),(.86,-2.81),(-2.83,-2.81),(-2.83,-5.8))
    P((4.27,1.47),(4.27,-6.09))
    P((7.26,1.47),(7.26,-5.45))
    P((10.25,1.47),(10.25,-1.64),(11.24,-1.64),(11.24,-7.34))
    P((11.24,-3.51),(12.26,-3.51))
    P((-1.66,1.47),(-1.66,5.62),(-2.91,5.62),(5.85,5.62))
    P((11.38,1.47),(11.38,9.63))
    P((11.38,5.07),(8.32,5.07))
    d.points=dict(tower=tower(),stores=[-6.29,-4.14,0],route_name="Briefing")
    d.save("flight")
    tower_drawing(d.points["tower"])


if __name__=="__main__":
    flight()
