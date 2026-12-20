"""The closest object accompanies the case. Other objects sit outside
the immediate opening arc. Turns in degrees follow Godot's Y rotation."""
import re

import shapely as shp
from shapely.affinity import rotate

from redrock import ROOT
from rooms import PROPS, envelope


# Each entry places an optional work station and then the outer equipment.
# For aid points the shaded opening faces +Z. Leave 1 m behind the leaf.
SETS={
    "Flood gauge":[("feeder",-1.61,-1.48),("highway_guardrail",.49,-3.04,3)],
    "Crash cart":[("relief",-.13,-1.989),("ambulance",.62,-5.158,90),("gurney",2.627,-1.324,-16)],
    "West roadblock":[("survey",-2.361,-1.63),("road_barrier",.535,-2.106,-9),("road_barrier",3.27,-2.119,7)],
    "Cut fence":[("salvage",-2.167,-.79),("fence_cut",.43,-2.336,-2),("fence",3.539,-2.222,-2),("fence",-2.681,-2.435,-2)],
    "Radio van":[("survey",-1.24,-1.627),("delivery_van",.65,-4.397,2),("portable_generator",2.13,-1.864,-14)],
    "Aid convoy":[("relief",-2.369,-1.41),("military_truck",-.4,-4.225,4),("traffic_cone",-4.789,-2.119,15)],
    "Survey cairn":[("survey",-1.834,-1.374),("sandbags",1.224,-1.817,4)],
    "Line crew":[("feeder",-.972,-1.879),("utility_trailer",-.475,-3.964,-4),("traffic_cone",2.763,-2.088,0)],
    "Pump bypass":[("feeder",-2.311,-.628),("generator",1.44,2.147,14)],
    "Haul wreck":[("salvage",-3.94,-1.653),("traffic_cone",-2.981,.392,0),("traffic_cone",-3.953,1.782,0)],
    "Salvage camp":[("salvage",-2.63,-2.99),("campfire",-.322,-1.972,26),("scavenger_tent",-4.578,.935,66),("backpack",2.63,-1.144,25),("car_rust",3.438,-3.98,73)],
    "Mile 17":[("salvage",-2.36,-1.037),("highway_guardrail",.382,-2.581,9)],
    "Mail route":[("salvage",-3.431,-.38),("delivery_van",-1.481,3.9,-27)],
    "Crash tender":[("feeder",-1.137,-1.744),("pickup_truck",1.236,-4.034,7),("traffic_cone",3.91,-1.278,0)],
    "Forward observer":[("survey",-1.751,-1.52),("sandbags",.581,-2.68,6),("sandbags",3.118,-2.206,-32)],
    "Array service":[("feeder",-1.132,-1.865),("generator",1.615,-2.439,-7)],
    "Dust sampler":[("survey",-1.314,-1.87),("portable_generator",1.22,-2.569,18)],
    "Convoy tail":[("relief",2.704,-1.815),("car_burnt",-1.025,3.918,52),("traffic_cone",3.998,-.523,0)],
    "Signal team":[("feeder",-1.746,-1.718),("portable_generator",1.063,-2.079,12)],
    "Medevac halt":[("relief",-.533,-1.953),("ambulance",-4.411,-.319,-12),("gurney_tipped",2.36,1.334,47)],
}
BODIES={"survey":(1.72,.83),"feeder":(1.37,.77),"relief":(2.21,1.53),"salvage":(1.88,1.532)}


def placement(name,x,z,yaw):
    (w,d,_),(dx,dz)=envelope(name)
    q=shp.box(x+dx-w/2,z+dz-d/2,x+dx+w/2,z+dz+d/2)
    return rotate(q,-yaw,origin=(x,z))


def clearances(stops,roads):
    source=(ROOT/"scripts/world/badlands/records.gd").read_text(encoding="utf8")
    items={name:(case,gear) for name,case,gear in re.findall(
        r'"([^"]+)": \["([^"]+)","[^"]+","([^"]+)"\]',source)}
    assert SETS.keys()==stops.keys()==items.keys()
    occupied=[]
    result={}
    for name,(x,z) in stops.items():
        case,gear=items[name]
        dx,dz=(2.037,-.305) if name in ["Flood gauge","Pump bypass","Mile 17"] else (1.3,-.2)
        if name=="Haul wreck":
            dx,dz=2.503,-1.037
        (kind,u,v),*extra=SETS[name]
        w,d=BODIES[kind]
        data=[kind,u,v,w,d]
        shapes=[placement(case,x,z,15),placement(gear,x+dx,z+dz,-7),
                shp.box(x+u-w/2,z+v-d/2,x+u+w/2,z+v+d/2)]
        for key,a,b,yaw in extra:
            assert key in PROPS,key
            shapes.append(placement(key,x+a,z+b,yaw))
            data.append([key,a,b,yaw])
        for i,q in enumerate(shapes):
            assert q.distance(roads)>.2,(name,i,"road")
            for j,k in enumerate(shapes[:i]):
                assert q.distance(k)>.025,(name,i,j)
        occupied.extend(shapes)
        result[name]=[dx,dz,data]
    return result,occupied
