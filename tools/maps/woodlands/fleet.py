"""Woodlands static fleet. Blender background, metres, +Z radiators.
The pickup and van follow the survey's longitudinal X axis.
blender --background --factory-startup --python tools/maps/woodlands/fleet.py
"""
import sys
from pathlib import Path
sys.dont_write_bytecode = True
sys.path.insert(0,str(Path(__file__).parent/'fidelity'))
from forms import X,Y,Z,V,pi,ry,group,groups,box,beam,bridge,rod,bend,sweep,save,SIDES
from farm_tractor import tractor
from road_fleet import sedan, cab, lower, running, bumper, label, RIM, FRAME, TRIM

STEEL = 'fleet_steel'


def radiator(w,h,r,L,heavy):
    if heavy:
        box(TRIM,(0,h-.69,L+.022),(1.128,.202,.052),.017)
        for j in range(4):
            box('zinc',(0,h-.768+j*.046,L+.047),(1.072,.017,.057),.004)
    box(TRIM,(0,h-.318,L+.007),(1.813*w,.453,.094),.041)
    for i in range(8):
        box(STEEL,(0,h-.504+i*.053,L+.067),(.921*w,.028,.063),.008)
    for s in SIDES:
        point = V((s*.687*w,h-.277,L+.042))
        box(STEEL,point,(.426*w,.267,.069),.031)
        box('ivory',point+Z*.029,(.386*w,.223,.061),.021)
        box('fleet_amber',point-Y*.187,(.39*w,.097,.055),.018)
        for i in range(8):
            box('zinc',point+Z*.061+X*(i-3.5)*.041,(.004,.183,.005),.001)
        beam(RIM,(s*.48*w,h-.542,L+.086),(s*.48*w,h-.106,L+.086),.039,.049)
        sweep(TRIM,[(s*.719*w,h+.016,L-.731),(s*.719*w,h+.013,L-.146),
                    (s*.689*w,h-.042,L-.023)],.006,6)
        box(RIM,(s*.27*w,h-.317,L+.094),(.017,.39,.021),.005)
        if heavy:
            for j in range(2):
                box('road_blue',(s*(w+.011),1.109+j*.063,2.019),(.017,.043,1.471),.002)
            bend(RIM,[(s*.927,.894,1.672),(s*1.216,.914,1.672),(s*1.216,2.117,1.793),
                      (s*.926,2.137,1.793)],.018)
            box(TRIM,(s*1.184,1.737,1.782),(.168,.47,.094),.035)
            box('mirror',(s*1.184,1.737,1.74),(.132,.43,.021),.01)
    box('navy',(0,h-.296,L+.106),(.228,.089,.034),.014)
    box(RIM,(0,h-.296,L+.125),(.157,.019,.014))
    bumper(STEEL,w,r,L,1)


def pickup(w,L,r):
    # Open load bed, wheel tubs, pressed floor channels and recessed gate hardware.
    bed = -1.66
    for s in SIDES:
        x = s*(w-.079)
        box('road_red',(x,1.058,bed),(.153,.383,2.088),.039)
        box(TRIM,(x,1.254,bed),(.156,.029,2.094),.011)
        box('road_red',(x-s*.134,.931,-1.704),(.307,.352,.861),.077)
        box('road_red',(s*w,.978,bed),(.021,.067,1.97),.011)
        box('fleet_tail',(s*(w-.124),.871,-L-.018),(.164,.441,.098),.036)
        box('ivory',(s*(w-.124),.816,-L-.074),(.131,.094,.022),.009)
        for j in range(5):
            box('fleet_tail',(s*(w-.124),.893+j*.033,-L-.068),(.136,.011,.011))
        box('zinc',(s*.789,.989,-L-.016),(.057,.156,.041),.005)
        bend(STEEL,[(s*(w-.038),.34,-.619),(s*(w+.052),.216,-.601),
                    (s*(w+.052),.216,.854),(s*(w-.038),.34,.871)],.036,.067)
        box('iron',(s*(w-.061),1.246,-.629),(.039,.025,.066),.004)
        box('zinc',(s*(w+.011),.993,1.217),(.019,.077,.251),.006)
        box('fleet_amber',(s*(w+.022),.995,1.225),(.009,.043,.223),.003)
        sweep(TRIM,[(s*(w+.012),.917,z) for z in (-2.606,-.639)],.008,6)
    box('fleet_frame',(0,.945,bed),(1.683,.024,1.991),.009)
    for i in range(-8,9):
        box(TRIM,(i*.091,.963,bed),(.041,.019,1.913),.005)
    box('road_red',(0,1.057,-L+.041),(1.671,.369,.142),.026)
    box(TRIM,(0,1.116,-L-.038),(.317,.089,.037),.012)
    box(STEEL,(0,1.139,-L-.058),(.213,.024,.027),.006)
    box(TRIM,(0,.728,-L-.018),(1.561,.184,.051),.016)
    box('road_red',(0,.727,-L-.042),(1.515,.14,.018),.008)
    bumper(STEEL,w,r,L,-1)


def van(w,h,L,r):
    # Folded cargo shell, split rear doors and a sliding side door on a lower track.
    rows=[]
    for z,f in [(-L,.134),(-L+.062,.041),(-L+.187,0),(.087,0),(.189,.071),(.246,.099)]:
        side = [(w-.029-f,h-.084),(w-.004-f,h+.062),(w-.034-f,1.868),
                (w-.092-f,2.224),(w-.124-f,2.294),(w-.219-f,2.337)]
        rows.append([(x,y,z) for x,y in side+[(0,2.356)]+[(-x,y) for x,y in side[::-1]]])
    bridge('road_white',rows)
    for s in SIDES:
        box(TRIM,(s*.384,1.692,-L-.021),(.683,.802,.056),.024)
        box('fleet_glass',(s*.384,1.692,-L-.055),(.632,.746,.048),.02)
        box('fleet_tail',(s*.875,1.041,-L+.021),(.158,.444,.116),.043)
        box('fleet_amber',(s*.875,1.141,-L-.037),(.113,.126,.024),.011)
        for y in (.774,1.943):
            box('zinc',(s*.798,y,-L-.058),(.121,.105,.071),.009)
        box('fleet_frame',(s*.371,.708,-L-.021),(.664,.046,.033))
        for y in (.934,1.216):
            box('road_blue',(s*(w+.012),y,-1.223),(.023,.036,2.42),.008)
        for z in (-1.161,.053):
            bend(TRIM,[(s*(w+.014),.389,z),(s*(w+.012),.731,z),
                       (s*w,1.24,z),(s*(w-.036),1.869,z),(s*(w-.084),2.177,z)],.008)
        box(TRIM,(s*w,1.142,-.107),(.051,.061,.251),.018)
        # Raised channel for the sliding panel and twin roof bows.
        box(STEEL,(s*(w-.059),2.14,-1.184),(.048,.061,2.233),.013)
        for z in (-1.892,.507):
            beam('zinc',(s*.747,2.261,z),(s*.807,2.501,z),.054,.069)
            box(TRIM,(s*.778,2.387,z),(.118,.079,.085),.008)
        box('iron',(s*.805,2.497,-.691),(.038,.043,2.849),.009)
    for z in (-1.892,.507):
        box('zinc',(0,2.433,z),(1.771,.081,.071),.014)
    box(TRIM,(0,1.379,-L-.021),(.017,1.779,.024))
    box(STEEL,(.122,1.047,-L-.036),(.191,.044,.04),.009)
    bumper(TRIM,w,r,L,-1)


def box_truck():
    # Riveted corner angles, roll-up slats, latches, mudflaps and sill underride guard.
    z = -1.352
    box('road_white',(0,2.196,z),(2.381,2.342,4.861),.066)
    for s in SIDES:
        x = s*1.196
        box(FRAME,(s*.602,.863,z),(.143,.272,4.841),.018)
        for i in range(9):
            k = z+(i-4)*.581
            box('zinc',(x,2.217,k),(.021,2.227,.039),.005)
            for j in range(6):
                rod(RIM,(x,1.258+j*.37,k),(x+s*.019,1.258+j*.37,k),.012,7)
        for y in (1.08,3.30):
            box('zinc',(x,y,z),(.058,.14,4.885),.019)
            for j in range(9):
                box('fleet_tail' if j%2 else 'ivory',(x+s*.031,y,z+(j-4)*.527),(.013,.056,.505),.005)
        box(STEEL,(s*1.114,2.163,-3.797),(.163,2.38,.104),.021)
        for y in (1.226,2.403,3.063):
            box(TRIM,(s*.84,y,-3.827),(.274,.079,.047),.009)
        rod('zinc',(s*.846,1.108,-3.865),(s*.846,3.245,-3.865),.023)
        box('fleet_tail',(s*.938,.899,-3.797),(.303,.14,.106),.018)
        box('rubber',(s*.89,.493,-3.016),(.381,.705,.029),.009)
        box(FRAME,(s*.912,.623,.87),(.427,.481,1.277),.053)
        for y in (.295,.499):
            box('zinc',(s*1.065,y,1.684),(.331,.046,1.062),.009)
        for i in range(1 if s<0 else 0,3):
            box('fleet_amber',(s*i*.297,2.427,2.639),(.137,.059,.168),.024)
        box(STEEL,(s*.673,.518,-3.684),(.12,.831,.112),.009)
    box('zinc',(0,.238,-3.706),(2.16,.141,.164),.012)
    for j in range(11):
        box('zinc',(0,1.146+j*.209,-3.793),(2.043,.026,.046))
    box('iron',(0,1.114,-3.813),(2.082,.122,.093),.01)
    bend(RIM,[(-.154,1.232,-3.793),(-.154,1.247,-3.927),(.154,1.247,-3.927),(.154,1.232,-3.793)],.018)


def commercial(kind,paint,w,h,r,L,axles,roof,back,front,tail,slope,plate):
    group(kind)
    truck = kind=='truck_box'
    running(w,r,axles,truck)
    lower(paint,w,h,r,1.104 if truck else -L,L,axles[1:] if truck else axles,False)
    cab(paint,w,h,roof,back,front,tail,slope,False)
    radiator(w,h,r,L,truck)
    if truck:
        box_truck()
    elif kind=='pickup_truck':
        pickup(w,L,r)
    else:
        van(w,h,L,r)
    for s in SIDES:
        p = V((0,r+.038,s*(L+.173))) if not truck or s>0 else V((0,.873,-3.791))
        box('zinc',p,(.339,.181,.026),.009)
        label(plate,p+s*.014*Z,.311,.154,ry(pi if s<0 else 0))
    if not truck:
        for _,verts,_,_ in groups[kind]:
            for i,v in enumerate(verts):
                verts[i] = ry(pi/2)@v


if __name__=='__main__':
    sedan('car_green','road_pine')
    sedan('car_rust','road_oxide',True)
    commercial('pickup_truck','road_red',.977,1.192,.389,2.721,(-1.704,1.749),1.936,-.557,1.307,.093,.51,2)
    commercial('delivery_van','road_white',.993,1.173,.38,2.581,(-1.621,1.746),2.33,.134,2.092,.063,.659,3)
    commercial('truck_box','road_white',1.057,1.418,.46,3.69,(-2.458,2.61),2.427,1.259,3.161,.083,.453,4)
    tractor()
    save('fleet.glb')
