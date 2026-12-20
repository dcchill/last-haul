"""West shop. Through bay for the tanker. Stores and tool cages share a
receiving door on the north side. The release desk overlooks both lines."""
from measured import Drawing, door, window


def motor():
    d=Drawing("Ellis    /    Motor transport","M014",0,(-916,676),7.536,-90,5.37)
    R=d.room
    R("Distribution","Two pallet runs and a forklift",(-17.84,-8.84,-6.08,8.84),"controlled")
    R("Tyre bench","Hoist, press and welding gear",(-5.92,-8.84,3.834,-4.477),"utility")
    R("Light bay","Crew pickup lift and pit trolley",(-5.92,-4.477,3.834,8.84),"staff")
    R("Heavy bay","Drive through service lane",(3.834,-8.84,10.84,8.84),"staff")
    R("Dispatch","Vehicle log and crew keys",(11.16,1.566,17.84,8.84),"staff")
    R("Electrical","Auxiliary supply and tools",(11.16,-4.84,17.84,1.406),"utility")
    W=d.wall
    W("z",-18,-9.16,9.16,-1,[window(-5.638,3.974,2.81,4.61),door(-.363,"stock",3.49,4.233),window(5.227,4.697,2.81,4.61)])
    W("x",-9,-18,11,-1,[door(-15.808,"exit"),window(-9.632,5.75,3.12,4.656),
        window(-1.167,6.678,2.71,4.476),door(7,"return",5.316,4.314)])
    W("x",9,-18,18,1,[door(-12.019,"receive",5.227,4.346),door(-1.454,"lift",5.735,4.346),
        door(7,"through",5.316,4.314),window(13.372,3.614,.965,2.646),door(16.47,"desk")])
    W("z",-6,-8.84,8.84,0,[door(.316,"stores",2.576,3.454),door(7.051,"tools",1.376)])
    W("z",11,-9.16,8.84,1,[door(-2.18,"power",1.338),door(3.321,"release"),window(6.39,3.436,1.12,2.666)])
    W("x",-5,11.16,18,-1,[door(16.471,"utility")])
    W("x",1.486,11.16,17.84,0,[door(16.471,"manuals")])
    W("z",18,-5.16,9.16,1,[window(-1.634,3.92,2.231,2.936),window(5.133,4.628,1.107,2.86)])
    p=d.place
    for z in [-6.522,-3.214,3.454]:
        p("rack_pallet",-7.116,z,-90)
    p("rack_pallet",-12.447,-7.881)
    p("forklift",-15.956,3.511,14)
    p("pallet_stack",-15.945,6.861)
    p("ammo_pallet",-14.642,6.878)
    p("crate_mil",-8.967,-7.721)
    p("pallet_stack",-14.116,-4.042)
    p("crate",-12.769,-4.138)
    p("pallet",-11.381,-4.114)
    p("workbench",-4.543,-8.33)
    p("hydraulic_press",-1.653,-8.311)
    p("industrial_lathe",1.498,-8.301)
    p("welding_station",3.373,-7.952)
    p("tire_stack",-5.417,-6.823)
    p("tire_stack",-5.435,-6.091)
    p("tool_chest",-5.413,-3.979,90)
    p("engine_hoist",1.927,-5.663)
    p("tool_trolley",1.802,2.776,90)
    p("vehicle_chassis",-1.456,1.302,90)
    for x in [-3.331,.419]:
        p("vehicle_lift",x,1.281,size=(.571,.852))
    p("oil_drain_pan",-5.269,4.496)
    p("steel_locker",11.696,7.332,90)
    p("desk",13.736,8.392,180)
    p("chair",13.747,7.488)
    p("filing_cabinet",14.853,8.396,180)
    p("bench",12.822,2.024)
    p("switchgear_cab",13.449,-4.358)
    p("battery_bank",11.577,-3.882,90)
    p("generator",13.157,.627,180)
    p("metal_shelving",17.416,.175,-90)
    P=d.path
    P((7,9.482),(7,-9.482))
    P((-12.019,9.482),(-12.019,.316),(-4.741,.316),(-4.741,-2.31),(7,-2.31))
    P((-18.452,-.363),(-12.019,-.363),(-12.019,.316))
    P((-15.808,-9.436),(-15.808,-6.264),(-16.954,-6.264),(-16.954,-.363))
    P((-8.611,-6.648),(-8.611,6.996))
    P((-13.875,5.67),(-10.572,5.67),(-10.572,7.051),(-8.611,7.051))
    P((-8.611,7.051),(7,7.051))
    P((-4.741,.316),(-4.741,3.136),(-4.356,5.323),(-4.356,7.051))
    P((-1.454,9.34),(-1.454,4.17),(3.048,4.17),(3.048,-5.996))
    P((-3.816,-2.31),(-3.816,-7.126),(.631,-7.126),(.631,-2.31))
    P((7,3.321),(16.471,3.321),(16.471,9.42))
    P((16.471,6.663),(12.886,6.663),(12.886,7.521))
    P((16.471,3.321),(16.471,-5.458))
    P((7,-2.18),(16.471,-2.18))
    P((13.516,-3.385),(13.516,-.524))
    d.points=dict(stores=[-8.967,-7.721,0],route_name="Motor pool",annex_ceiling=3.34)
    d.save("motor")


if __name__=="__main__":
    motor()
