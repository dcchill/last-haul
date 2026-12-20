"""Open work sites. Keep surface levels, real equipment, and access
reservations in the same frame used to grade the approach roads."""
import json
import numpy as np
import shapely as shp
from shapely.affinity import rotate,translate

from basin import AIR, rectangle, SPAWNS, RETURNS, WAYSIDE
from rooms import envelope
from redrock import REPORT


def footprint(x,z,yaw,width,depth):
    return rotate(rectangle((x,z,width,depth)),-yaw)


class Yards:
    sizes={"field_desk":(2.14,.96),"stores":(1.34,1.03),"cargo":(1.27,1.08),
           "airframe":(43,36),"solar":(16.91,4.05),"iso":(2.44,6.06),"crusher":(29.75,10.85),
           "target":(2.7,1.84),"island":(14.05,7.11),"tower_light":(1.328,1.328),"jet_store":(8.216,8.216),
           "barrier":(3.182,.691),"mast":(4.616,4.616),
           "gas_pipe":(.752,6.671),"flood_bank":(2.16,1.198),
           "jet_valve":(1.157,2.373),"tow_stairs":(1.48,3.15),
           "tow_cart":(1.57,2.674),"gate_arm":(.568,1.036),
           "wind":(.768,.768),"sign":(4.114,.503)}

    def __init__(self,plan):
        self.groups=[]
        self.polys=[]
        self.aisles=[]
        obstacles=[rectangle(AIR["clear"]),rectangle(AIR["kestrel"])]
        obstacles.extend(shp.Point(p).buffer(4.26) for p in (*SPAWNS.values(),*RETURNS.values(),*WAYSIDE))
        for way in plan["roads"].values():
            points=np.array(way["centreline_xyz"])
            obstacles.append(shp.LineString(points[:,[0,2]]).buffer(way["width_m"]/2+.67))
        self.protected=shp.union_all(obstacles)
        shp.prepare(self.protected)

    def start(self,site,title,x,y,z,yaw=0,width=0,depth=0,gravel=False):
        self.x=x
        self.z=z
        self.yaw=yaw
        self.items=[]
        self.groups.append(dict(site=site,name=title,anchor=[x,y,z],yaw=yaw,
                                pad=[width,depth],items=self.items,gravel=gravel))

    def pose(self,shape):
        return translate(rotate(shape,-self.yaw,origin=(0,0)),self.x,self.z)

    def item(self,key,x,z,angle=0,label=""):
        if key in self.sizes:
            width,depth=self.sizes[key]
            dx,dz=0,0
        else:
            (width,depth,_),(dx,dz)=envelope(key)
        hull=self.pose(rotate(rectangle((x+dx,z+dz,width,depth)),-angle,origin=(x,z)))
        self.polys.append(hull)
        self.items.append([key,x,z,angle,label,np.round(hull.exterior.coords,4)[:4].tolist()])

    def lane(self,width,*points):
        self.aisles.append(self.pose(shp.LineString(points).buffer(width/2)))

    def check(self):
        keys=[(g["name"],i[:3]) for g in self.groups for i in g["items"]]
        lanes=shp.union_all(self.aisles)
        for i,h in enumerate(self.polys):
            assert not self.protected.intersects(h),("reservation",keys[i])
            assert not lanes.intersects(h),("lane",keys[i])
            for j,b in enumerate(self.polys[:i]):
                assert not h.intersects(b),("equipment",keys[i],keys[j])
        print("Work areas",len(self.groups),"equipment",len(keys),"clear lanes",len(self.aisles))
        (REPORT/"yards.json").write_text(json.dumps(self.groups,indent=1)+"\n",encoding="utf8",newline="\n")


def ellis(yards):
    p=yards.item
    # Ground power and boarding steps park against the eastern limit of
    # the apron. Keep the tow line to 24, Repair 18 and the taxi lane open.
    for j,z in enumerate([211,339,441,589,736,921,1068]):
        yards.start(0,"Flight line %d"%(j+1),-1151,8.65-.00081*z,z,-90)
        p("tower_light",0,0)
        if j==1:
            p("tow_cart",5.116,1.26,12)
            p("tow_stairs",8.511,2.67,8)
        if j==3:
            p("utility_trailer",-6.314,.617,7)
            p("cable_spool",-2.301,.798)
        if j==4:
            p("military_truck",-8.431,1.611,-2)
            p("ammo_pallet",-2.593,.535)
            p("forklift",5.831,.358,31)
        if j==5:
            p("wind",15.71,1.37)
    # Two bunded tank pads and a metered loading island at the far stand.
    yards.start(0,"South fuel stand",-1117,8.65-.00081*841,841,-90)
    p("jet_store",-19.72,-13.61,0,"JP   /   1")
    p("jet_store",-8.57,-13.61,0,"JP   /   2")
    p("jet_valve",-3.57,-7.877)
    p("fuel_tanker",-12.42,-4.21,-1)
    p("valve_assembly",-1.977,-11.764)
    p("generator",5.25,-17.354)
    p("switchgear_cab",8.727,-17.914)
    p("shipping_container",17.602,-15.141,90)
    p("forklift",18.147,-9.713,12)
    p("spill_kit",14.085,-13.836)
    p("tower_light",22.764,1.546)
    p("sign",-28.446,-10.867,61,"FUEL   /   03")
    for x in [-25.821,4.74,12.377,21.818]:
        p("barrier",x,-7.421)
    yards.lane(6.,(-32.,1.726),(13.,1.726))
    # Power from Sunfield terminates in the west utility yard. Distribution
    # gear on one side, duty generator and the reserve truck on the other.
    yards.start(0,"West substation",-866,7.803,609,0,42,34)
    p("transformer",-13.512,-9.96)
    p("transformer",-8.802,-9.96)
    p("switchgear_cab",-12.013,-6.461)
    p("switchgear_cab",-9.318,-6.461)
    p("generator",11.46,-10.273)
    p("generator",14.711,-10.271)
    p("fuel_tank",17.915,-8.52)
    p("mast",2.776,-11.564)
    p("shipping_container",-16.732,8.413,2)
    p("cable_spool",-12.481,7.622)
    p("cable_spool",-10.023,7.632)
    p("utility_trailer",-11.256,11.426,-5)
    p("military_truck",11.22,8.578,-12)
    p("sign",8.681,14.027,0,"LINE    /    03")
    p("tower_light",-18.207,-12.171)
    yards.lane(6.,(-20.,0.),(20.,0.))
    yards.lane(5.,(0.,16.),(0.,0.))
    # Duty watch and passing place east of command. Gate stays raised.
    for s in [-1,1]:
        yards.start(0,"Airside approach" if s<0 else "Outbound check",-722,7.697,530+s*11.838,90,10,24)
        p("gate_arm",-s*3.805,6.659)
        p("streetlight_lit",-3.932*s,-9.729)
        p("sandbags",-.083,8.611)
        p("sandbags",-s*1.711,7.516,-90)
        p("barrier",4.13*s,.174,90)
        p("barrier",4.13*s,-3.077,90)
        if s<0:
            p("sign",-.287,10.509,0,"WEST   JCC")
            p("ammo_box",.313,7.281)
        else:
            p("floodlight",.031,-6.721,21)
            p("pickup_truck",-.341,.956,90)
    yards.lane(8.6,(11.838,-17.),(11.838,15.))


def service(yards):
    p=yards.item
    # Broken recovery line. Leave a full 9 m lane across the four airframes
    # for the crane, and a turn off Flight Service for the salvage van.
    yards.start(4,"Stripping bay",-1045,7.32,1310,0,104,137,True)
    for i,(x,z,t) in enumerate([(-26,-43,-4),(25,-44,1),(-26,39,-7),(25,44,0)]):
        p("airframe",x,z,t,str(i))
    p("sign",43,13,90,"RECOVERY")
    p("tower_light",45,-16)
    p("forklift",33,-14,-25)
    p("utility_trailer",27,-14)
    p("shipping_container",14,14,90)
    p("shipping_container",5.5,14,90)
    p("tool_trolley",7,11)
    p("field_desk",13.4,11.7,180,"bl_boneyard")
    p("stores",17,11.8,180)
    p("cargo",10,11.5,180)
    p("fuel_tank",-39,11,90)
    p("spill_kit",-36,13.4)
    p("delivery_van",-14,-10,6)
    p("tire_stack",-19,-11)
    p("helicopter_wreck",-40,-12,177)
    yards.lane(9,(-48,0),(52,0))
    # Sunfield, split into three stepping grades to avoid a level PV sea.
    for i,(z,y) in enumerate([(402,8.222),(485,8.433),(568,8.599)]):
        yards.start(5,["North string","Inverter","South string"][i],-1743,y,z,0,70,80,True)
        for x in [-16,3]:
            for j in range(-4,5):
                if (i==1 and abs(j)<=1) or (i==2 and x>0 and j in [2,3]):
                    continue
                p("solar",x,8.61*j,0,str(int(i==2 and j==1 and x>0)))
        if i==1:
            p("sign",31,-16,90,"SUNFIELD")
            p("transformer",23,-29)
            p("transformer",23,-24)
            p("switchgear_cab",19,-17)
            p("switchgear_cab",22,-17)
            p("generator",24,-10)
            p("military_truck",13,-9,6)
            p("cable_spool",20,-7)
            p("field_desk",19,9,180,"bl_sunfield")
            p("stores",16,9,180)
            p("cargo",22,9,180)
            p("floodlight",14,8.3,152)
            p("shipping_container",19,12,90)
            p("fuel_tank",23,22)
            yards.lane(7,(-32,0),(35,0))
        if i==2:
            p("pickup_truck",5,17,12)
            p("cable_spool_unwound",-2,15,64)
            p("tool_box",2,20)
    # Freight transfer island. Stagger loaded boxes around a 12 m turn.
    yards.start(3,"Freight 04",-1371,11.525,-1152,0,68,62)
    p("sign",-28,8,-90,"FREIGHT  04")
    p("tower_light",29,-25)
    p("tower_light",-27,26,180)
    for x in [-26,-23,-20,-13,-10,9,12,15,18]:
        p("iso" if x not in [-23,9,18] else "shipping_container",x,-22,0,"F%03d"%(234+2*x))
    for j,z in enumerate([12,19,26]):
        p("iso",13+j*2,z,90,"R%03d"%(874+j*27))
        p("shipping_container",6+j*2,z,90)
    p("forklift",-20,-13,44)
    p("military_truck",14,-10)
    p("pallet_stack",21,-13)
    p("pallet_stack",23,-13)
    p("delivery_van",-8,18,90)
    p("cargo",-14,12)
    p("stores",-17,12)
    p("water_tank",27,22)
    p("dumpster",26,15)
    yards.lane(9,(-34,0),(31,0))
    # Restricted relay platform and two stage isolation checkpoint.
    yards.start(10,"Relay C",1722,52.694,-2173,0,32,26)
    p("mast",-8,-7)
    p("switchgear_cab",-6,-2)
    p("radio_cabinet",-9,-2)
    p("generator",9,-7)
    p("fuel_tank",12,-6)
    p("sign",7,10,0,"RELAY   /   C")
    p("pickup_truck",9,3,-22)
    p("cable_bundle",6,-4)
    p("stores",-5,1)
    p("cargo",-10,1)
    yards.lane(4,(0,12),(0,-9))
    yards.start(11,"East screening",692,10.555,-1922,0,34,52,True)
    p("sign",-11.5,-17,-90,"ISOLATION")
    p("gate_arm",-14,12,90)
    p("tent_mil",6,-14,-90)
    p("ambulance",7,14,9)
    p("gurney_tipped",3,11,45)
    p("chemical_tank",12,-19)
    p("medical_cart",5,-8)
    p("cargo",4,-19)
    p("stores",6,-19)
    for j in range(5):
        p("barrier",-9,9.8+3.19*j,90)
        p("barrier",-9,-9.8-3.19*j,90)
    p("floodlight",-9,7,23)
    p("wheelchair",3,-16)
    p("trash_bags",10,11)
    yards.lane(5,(-16,0),(13,0))
    # Emergency fuel island on the last stretch to Ellis. Remnant of a
    # roadside gas business. Only the tank, pump slab and canopy survived.
    yards.start(7,"Last Chance",-912,8.067,-314,0,54,41)
    p("sign",22,-13,90,"LAST CHANCE")
    p("island",7,0,90)
    p("car_rust",13,3,4)
    p("fuel_tank",-19,-11,90)
    p("fuel_tank",-19,-14,90)
    p("spill_kit",-15,-9)
    p("fuel_tanker",-9,-13,-33)
    p("dumpster",-18,13)
    p("cargo",-14,14)
    p("stores",-10,14)
    p("tire_stack",-11,16)
    p("streetlight",20,13,90)
    yards.lane(5,(17,19),(0,10),(0,-18))
    # East spur ends in the range timing line. Backstops toward +X.
    yards.start(12,"Range control",1624,35.927,2020,-90,58,69,True)
    p("sign",-10,27,0,"RANGE  07")
    p("tower_light",24,8,180)
    p("field_desk",11,19,0,"bl_range")
    p("stores",14,19)
    p("cargo",8,19)
    p("iso",11,15,90,"JCC 07")
    p("military_truck",-15,22,-11)
    p("ammo_pallet",-10,14)
    p("ammo_box",-7,14)
    p("floodlight",-23,9,163)
    for i in range(-2,3):
        p("target",8*i,-28,0,str(i+4))
        for s in [-1,1]:
            p("sandbags",8*i+1.3*s,5)
    yards.lane(5,(0,32),(0,12))
    # Crusher line, access down its sheltered side.
    yards.start(8,"Blackrock crusher",1298,29.837,1674,0,66,57,True)
    p("crusher",6,-8)
    p("sign",-26,-15,-90,"BLACKROCK")
    p("tower_light",23,-19)
    p("fuel_tank",-22,-17)
    p("generator",-17,-17)
    p("iso",22,17,90,"BC 508")
    p("field_desk",22,14,180,"bl_quarry")
    p("cargo",19,14,180)
    p("stores",25,14,180)
    p("forklift",18,10.4,32)
    p("pickup_truck",9,11,-5)
    p("workbench",20,22)
    p("tool_chest",22,22)
    p("utility_trailer",26,21)
    p("cable_spool",28,14)
    yards.lane(6,(-33,4),(26,4))


def island():
    # Two traffic lanes pass the island. The former shop is gone.
    from measured import Drawing
    d=Drawing("Last Chance    /    pump island","F03",7,(-905,-314),8.067,90,4.32)
    d.room("West lane","Unobstructed refill lane",(-7,-3.5,7,-.88),"public")
    d.room("East lane","Abandoned pump",(-7,.88,7,3.5),"public")
    for s in [-1,1]:
        x=s*4.931
        d.wall("x",0,x-.207,x+.207,0,(),.414)
        d.place("pump",s*2.831,0,size=(1.493,.711))
        d.place("guard",s*5.651,0,size=(.217,1.297))
        d.path((-6.81,2.351*s),(6.81,2.351*s))
        d.path((2.831,s*2.351),(2.831,s*1.32))
        d.path((-2.831,s*2.351),(-2.831,s*1.32))
    d.path((-6.81,-2.351),(-6.81,2.351))
    d.points=dict(canopy=[14,7],curb=[12.3,1.728])
    d.save("island")


def main():
    yards=Yards(json.loads((REPORT/"districts.json").read_text()))
    ellis(yards)
    service(yards)
    yards.check()
    island()


if __name__=="__main__":
    main()
