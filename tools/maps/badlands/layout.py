"""Fictional district plan, in the local GeoWorld metre grid. North is -Z.
Front doors face local +Z. Roads, atlas, navigation and runtime use the same plan.
"""
from collections import defaultdict
from math import cos, sin, radians
import numpy as np
import shapely as shp
from survey import PLAY, SKY

SITES = [
    ("Ellis AFB",-320,180,"WEST JCC   /   ELLIS AFB"),
    ("Mercy Springs",-1350,-560,"MERCY SPRINGS"),
    ("Orchard Exchange",-1350,140,"ORCHARD EXCHANGE"),
    ("Freight Depot",-1070,-1510,"FREIGHT   /   04"),
    ("The Boneyard",1190,1000,"AIRFRAME RECOVERY"),
    ("Sunfield",0,-1740,"SUNFIELD   /   PV"),
    ("Water Treatment",-420,-1330,"MUNICIPAL WATER"),
    ("Last Chance",-465,-555,"LAST CHANCE   /   FUEL"),
    ("Blackrock Quarry",-580,1290,"BLACKROCK   /   CRUSHER"),
    ("Eidolon Site 09",1630,260,"09    /    ISOLATION"),
    ("Summit Relay",1590,-835,"RELAY   /   C"),
    ("Quarantine Processing",1130,-260,"PROCESSING   /   EAST"),
    ("Proving Grounds",850,-920,"JCC   /   RANGE CONTROL"),
    ("Camp Haven",-1190,840,"HAVEN   /   EVACUATION"),
]
# District-relative coordinates keep gameplay fixtures aligned with the plan.
def local(i, u=0, v=0):
    return SITES[i][1]+u, SITES[i][2]+v

SPAWNS = [(*local(0,0,118),0),(*local(6,0,125),0),
          (*local(9,-140,0),-90),(*local(1,0,112),0)]
# The original four returns stay first in the raid list. These four are
# through stations on the county circuit, outside the runway safety strip.
EXITS = [
    ("wash_gate","Wash Crossing",-1840,-290,False),
    ("north_freight","North Freight",-1030,-1830,False),
    ("relay_spur","Relay Spur",1600,-678,False),
    ("haul_gate","South Haul",-160,1840,True),
]
STOPS = [
    ("Flood gauge",-1830,-378),("Crash cart",-880,225),("West roadblock",-1672,-126),
    ("Cut fence",-880,1460),("Radio van",1250,-935),("Aid convoy",-1209,-1050),
    ("Survey cairn",1630,-535),("Line crew",1570,747),("Pump bypass",-499,-1140),
    ("Haul wreck",150,1755),("Salvage camp",794,1245),("Mile 17",116,-622),
    ("Mail route",-1420,-205),("Crash tender",-186,808),("Forward observer",758,-1280),
    ("Array service",335,-1660),("Dust sampler",1240,462),("Convoy tail",-574,1880),
    ("Signal team",1696,-860),("Medevac halt",-1306,520),
]
AXIS = -90
def offset(x,z,u,v,a=0):
    c,s = cos(radians(a)),sin(radians(a))
    return round(x+c*u-s*v,3),round(z+s*u+c*v,3)

def rect(x,z,w,d,a=0):
    return shp.Polygon([offset(x,z,i*w/2,j*d/2,a) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]])

def field(u,v):
    return offset(500,400,u,v,AXIS)

def design():
    units,paths,aprons = [],[],[]
    def b(i,role,u,v,w,d,h,a=0):
        _,x,z,_ = SITES[i]
        units.append((i,role,round(x+u,3),round(z+v,3),w,d,h,a,True))
    def way(width,*points,track=False):
        paths.append((shp.LineString(points),width,track))
    def lane(i,*points,width=8,track=False):
        _,x,z,_ = SITES[i]
        way(width,*[(x+u,z+v) for u,v in points],track=track)
    def pad(i,u,v,w,d,a=0):
        _,x,z,_ = SITES[i]
        aprons.append(rect(x+u,z+v,w,d,a))

    # A split parade court. The west service core faces the civil gate.
    b(0,"Headquarters",0,-49,50,24,12,0)
    b(0,"Records",-49,-53,22,38,7)
    b(0,"Briefing",48,-46,24,33,7)
    b(0,"Field hospital",-104,-38,48,26,6,0)
    b(0,"Triage",-109,-79,32,18,4)
    b(0,"Exchange",-177,-36,46,24,5)
    b(0,"Mess",-85,49,32,24,6,180)
    b(0,"Laundry",-138,47,24,15,4)
    b(0,"Transport",94,52,45,25,7,180)
    for j in range(3):
        b(0,"Barracks",-169+j*62,-147,46,19,7,0)
    for j in range(3):
        b(0,"Supply",74+j*57,-127,40,54 if j==1 else 42,9,0)
    b(0,"Motor pool",125,-44,69,28,8,0)
    b(0,"Dispatch",189,-37,16,22,5)
    b(0,"Gatehouse",-216,16,14,11,4)
    lane(0,(-250,0),(0,0),(221,0),(295,57),width=12)
    lane(0,(-211,0),(-211,-111),(-12,-111),(14,-88),(215,-88),(215,0))
    lane(0,(-12,-111),(-12,-185))
    lane(0,(0,0),(0,147))
    lane(0,(-189,0),(-189,87),(-22,87),(0,110))
    pad(0,0,-15,127,49)
    pad(0,131,-72,164,24)
    pad(0,149,89,48,48)
    # Single 1.98 km strip, offset apron, maintenance loop and an isolated tower.
    runway = [*field(-990,0),*field(990,0),46]
    aprons.extend([rect(*field(0,0),1980,46,AXIS),rect(*field(0,-157),872,125,AXIS)])
    for t in [-740,740]:
        way(22,field(t,0),field(t-np.sign(t)*128,-126),field(np.sign(t)*423,-126))
    for j,u in enumerate([-305,-172,-61,114,239,368]):
        x,z=field(u,-245)
        b(0,"Hangar" if j in (0,1,3,4) else "Maintenance",x-SITES[0][1],z-SITES[0][2],
          [87,96,60,93,84,50][j],61 if j%2==0 else 70,17 if j%3==0 else 13,AXIS)
    x,z=field(21,-244)
    b(0,"Control tower",x-SITES[0][1],z-SITES[0][2],14,14,32,AXIS)
    way(9,field(-452,-299),field(449,-299),field(465,-184),field(431,-184))
    way(9,local(0,295,57),field(163,-299))
    way(8,local(0,0,147),(-302,484),(-92,641),field(-254,-299))

    # Duplex court and the older, staggered hillside cottages around the commons.
    lane(1,(0,-188),(0,125),width=10)
    lane(1,(-138,0),(0,0),(152,0))
    lane(1,(-133,0),(-133,-86),(-94,-104),(0,-104),(119,-104),(146,-66),(146,0))
    lane(1,(-118,0),(-118,79),(-82,93),(0,93))
    for j,u in enumerate([-96,-57,-24,35,78,113]):
        b(1,"Cottage",u,-24-j%2*6,18+j%3*2,14,4.4,[0,5,-3][j%3])
        b(1,"Duplex",u,-73,23,14,5,180)
    for j,u in enumerate([-87,-48,-23,40,76,111]):
        b(1,"Home",u,26+j%3*4,18,13,4,180+j%3*4)
    for j in range(3):
        b(1,"Trailer",-82+25*j,66,10,19,3.5,8)
    b(1,"Chapel",65,90,27,34,9,180)
    b(1,"Day care",65,-135,54,19,5)
    b(1,"Community hall",-57,-141,47,26,5,0)

    lane(2,(0,-110),(0,120),width=11)
    lane(2,(-129,0),(139,0),width=11)
    lane(2,(-129,0),(-129,-111),(0,-111),(0,-110))
    for j,u in enumerate([-94,-58,-26,40,84,117]):
        b(2,["Bakery","Clinic","Post","Market","Cafe","Office"][j],u,-31,30 if j in (0,3) else 23,
          28,5+j%3,0)
    for j,u in enumerate([-91,-44,44,99]):
        b(2,"Shops",u,39,36,30,6,180)
    b(2,"Motel",-64,-84,87,15,7,0)
    b(2,"Supermarket",68,-106,78,43,8)
    pad(2,68,-67,91,29)

    # Railhead, stripped aircraft storage and the north solar field.
    lane(3,(-177,0),(180,0),width=13)
    lane(3,(0,0),(0,160))
    for j,u in enumerate([-115,-47,52,124]):
        b(3,"Freight",u,-57,47,69,10+j%2*4,0)
        b(3,"Cold store",u,53,49,41,8,180)
    b(3,"Weigh office",-151,92,21,13,4)
    pad(3,0,0,312,54)
    lane(4,(-183,0),(166,0),track=True)
    lane(4,(0,-136),(0,0),(0,190),track=True)
    for j in range(4):
        b(4,"Stripping bay",-145+j*36,-54,30,48,10,0)
    b(4,"Salvage",58,-42,59,31,7,0)
    b(4,"Parts",121,-32,33,23,5)
    lane(5,(-162,0),(192,0),track=True)
    lane(5,(0,-181),(0,145))
    for j in range(3):
        b(5,"Inverter",45+j*46,41,29,24,5,180)
    b(5,"Substation",-60,40,69,37,8,180)
    b(5,"Metering",-116,32,21,24,4)
    # Water, fuel, crusher, isolation, radio and processing each have a different approach.
    lane(6,(-140,0),(160,0),width=10)
    lane(6,(0,-151),(0,158))
    for j in range(3):
        b(6,"Filter hall",-54-j*33,-53,26,58,8,0)
    b(6,"Testing lab",-54,42,39,28,6,180)
    b(6,"Pumps",54,49,50,25,6)
    b(6,"Metering",121,42,39,22,5)
    lane(7,(-130,0),(128,0),width=13)
    lane(7,(0,-136),(0,155))
    for j,(u,v,w,d) in enumerate([(-65,-63,63,28),(51,-35,41,21),(108,-36,36,32),
                                     (66,44,74,20),(-50,42,34,28),(-105,53,36,35)]):
        b(7,["Fuel","Diner","Tow","Lodge","Wash","Tires"][j],u,v,w,d,5+j%2,180 if v>0 else 0)
    pad(7,-64,-29,86,40)
    lane(8,(-133,0),(118,0),track=True,width=12)
    lane(8,(0,-115),(0,0),track=True,width=10)
    b(8,"Crusher",-65,-51,44,48,16,0)
    b(8,"Scale",34,-30,28,16,5)
    b(8,"Tool crib",86,-38,43,25,6,0)
    b(8,"Kiln",-120,-37,24,22,11)
    lane(9,(-194,0),(30,0),width=9)
    lane(9,(-79,0),(-79,79),(31,79),width=7)
    b(9,"Intake",61,0,54,50,11,90)
    b(9,"Lab",-31,-46,62,26,7,0)
    b(9,"Isolation",-21,51,46,21,5)
    b(9,"Guard",-112,-22,16,14,4)
    b(9,"Exhaust",57,68,25,22,11)
    lane(10,(-83,0),(47,0),track=True)
    b(10,"Radio shack",0,-25,26,17,5,0)
    b(10,"Generators",39,-24,21,16,4)
    b(10,"Battery",-48,-24,27,13,4)
    lane(11,(-153,0),(166,0),width=14)
    lane(11,(0,-136),(0,140))
    for j,u in enumerate([-115,-64,52,100]):
        b(11,"Screening",u,-48,34,55,7,0)
        b(11,"Holding",u,46,32,41,5,180)
    b(11,"Admissions",-70,-108,69,21,5,0)
    pad(11,-5,0,266,45)

    # The firing lanes face north into a closed stop butt. The test workshops
    # straddle the access road, with a separate approach from Sunfield.
    lane(12,(-136,0),(145,0))
    lane(12,(0,-130),(0,90),width=10)
    b(12,"Range control",-41,-32,31,20,5,0)
    b(12,"Diagnostics",-87,39,47,26,6,180)
    b(12,"Firing line",66,-34,76,19,5,0)
    b(12,"Prototypes",55,51,51,45,9,180)
    pad(12,65,-78,82,69)
    # Haven was a drive-through aid post. A second road circles the overflow
    # tents so the ambulances could leave without reversing into the queue.
    lane(13,(0,-188),(0,134),width=11)
    lane(13,(-141,0),(152,0),width=12)
    lane(13,(-120,0),(-120,97),(0,97),track=True)
    b(13,"Evacuation ward",-58,-48,50,22,5,0)
    b(13,"Dispensary",-53,45,25,18,4,180)
    b(13,"Ambulance bay",66,57,51,36,8,180)
    for j in range(3):
        b(13,"Screening tent",34+j*38,-44,22,36,4,0)
    pad(13,0,4,220,40)

    # Evacuation spine with a second wash crossing behind the housing.
    way(10,(-1350,-435),(-1390,-233),(-1350,30))
    way(10,(-1350,260),(-1315,404),(-1190,652))
    way(12,(-1198,-560),(-1010,-492),(-870,-250),(-856,134),(-700,235),(-570,180))
    way(11,(-1211,140),(-1045,140),(-856,134))
    way(8,(-1488,-560),(-1710,-481),(-1840,-290),(-1650,-142),(-1479,140),track=True)
    way(8,(-1479,140),(-1500,332),(-1408,660),(-1331,840),track=True)
    way(9,(-1350,-748),(-1260,-1000),(-1070,-1350))
    way(8,(-1488,-560),(-1620,-974),(-1550,-1294),(-1247,-1510),track=True)
    # Depot loading loop, water works, solar supply, range and relief road.
    way(9,(-1247,-1510),(-1290,-1660),(-1030,-1830),(-770,-1770),(-626,-1510),(-560,-1330))
    way(12,(-890,-1510),(-626,-1510),(-420,-1481))
    way(9,(-770,-1770),(-452,-1838),(-162,-1740))
    way(8,(-260,-1330),(-68,-1427),(0,-1595))
    way(9,(192,-1740),(485,-1670),(745,-1470),(850,-1050))
    way(11,(-420,-1172),(-471,-947),(-465,-691))
    way(10,(-595,-555),(-815,-567),(-1010,-492))
    way(12,(-465,-400),(-437,-244),(-332,-5))
    way(10,(-337,-555),(60,-590),(236,-797),(494,-870),(714,-920))
    way(8,(-260,-1330),(32,-1140),(236,-797),track=True)
    way(8,(-25,237),(49,22),(60,-590))
    way(9,(995,-920),(1270,-896),(1507,-835))
    way(10,(850,-830),(858,-560),(977,-260))
    way(9,(1130,-396),(1222,-622),(1270,-896))
    way(9,(1296,-260),(1500,-316),(1600,-678),(1637,-810),(1637,-835),track=True)
    way(8,(1500,-316),(1550,-36),(1436,260))
    way(9,(1130,-120),(1100,55),(1230,260),(1436,260))
    way(8,(1661,339),(1684,550),(1510,790),(1356,1000),track=True)
    way(10,(1230,260),(1190,590),(1190,864))
    # Keep the only southern through road well beyond the threshold lights.
    way(11,(-1038,840),(-819,888),(-580,1175))
    way(9,(-302,484),(-318,793),(-410,942),(-580,1175))
    way(9,(-1190,974),(-1060,1217),(-713,1290),track=True)
    way(10,(-462,1290),(-285,1333),(-128,1560),(-160,1840))
    way(8,(-1060,1217),(-934,1540),(-898,1820),(-542,1920),(-160,1840),track=True)
    way(11,(-160,1840),(137,1721),(549,1744),(974,1503),(1190,1190))
    way(8,(1007,1000),(830,1165),(832,1380),(974,1503),track=True)
    return units,paths,aprons,[runway]

def footprint(b):
    return rect(*b[2:6],b[7])

def plan_layers(original):
    layers = defaultdict(list)
    units,paths,aprons,strips = design()
    layers['concrete'] = aprons
    layers['buildings'] = [footprint(b) for b in units]
    assert 91<=len(units)<=150
    for line,width,dirt in paths:
        layers['track' if dirt else 'road'].append(line.buffer(width*.5,quad_segs=4))
    layers['basin'] = original['basin']
    layers['water'] = original['water'] + [rect(*local(6,u,-59),43,56) for u in [52,112]]
    roads = shp.union_all(layers['road']+layers['track'])
    for i,g in enumerate(layers['buildings']):
        assert PLAY.contains(g) and not roads.intersects(g),units[i]
        assert not any(g.intersects(q) for q in layers['buildings'][:i]),units[i]
    assert PLAY.contains(roads),roads.difference(PLAY).bounds
    clear = shp.union_all([roads,*layers['buildings'],*aprons,*layers['water']]).buffer(3)
    shp.prepare(clear)
    layers['wash'] = [g.difference(clear) if clear.intersects(g) else g for g in original['wash']]
    layers['wash']=[g for g in layers['wash'] if not g.is_empty]
    layers['sediment'] = layers['wash']+layers['track']
    return layers,[],strips

if __name__=="__main__":
    units,paths,_,_ = design()
    print("Buildings",len(units),"km of road and track",sum(p.length for p,*_ in paths)/1000)
    print("Skyline",len(plan_layers(defaultdict(list))[1]))
