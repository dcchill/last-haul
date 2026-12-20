"""Water Treatment. Parallel floor-fed pumps sit under a removable roof bay."""
from measured import Drawing, door, window


def intake():
    d=Drawing("Water    /    Lift 2","I602",6,(-1776,-1134),9.512,0,5.83)
    R=d.room
    R("Motor hall","Two vertical pumps with a bypass line",(-11.84,-5.84,1.84,5.84),"utility")
    R("Switch room","Breakers, backup bank and switchboard",(2.16,-3.34,6.22,5.84),"controlled")
    R("Filter shop","Bench, cartridge rack and spare filters",(6.38,-3.34,11.84,1.84),"utility")
    R("Meter desk","Sampling, pressure checks and log book",(6.38,2,11.84,7.84),"staff")
    W=d.wall
    W("x",-6,-12,2,-1,[window(x,2.368,2.76,5.31) for x in [-9.54,-5,-.46]])
    W("x",6,-12,2,1,[window(-9.66,2.528,1.55,5.28),door(-5,"motors",3.99,4.02),
        window(-.386,2.528,1.55,5.28)])
    W("z",-12,-6.16,6.16,-1,[window(-2.41,4.53,2.31,5.344),door(3.24,"egress",1.33)])
    W("z",2,-6.16,6.16,1,[door(4.306,"electrical",1.59),window(1.042,2.848,1.05,2.526)])
    W("x",-3.5,2.16,12,-1,[door(4.12,"switch"),window(9.41,3.12,1.23,2.651)])
    W("x",6,2.16,6.3,1,[window(4.17,2.32,1.047,2.486)])
    W("z",6.3,-3.34,6.16,0,[door(.412,"filters"),door(4.306,"control",1.41)])
    W("z",6.3,6.16,8,-1)
    W("x",1.92,6.38,11.84,0,[door(7.626,"shop")])
    W("x",8,6.3,12,1,[door(7.91,"water",1.389),window(10.403,2.178,1.036,2.616)])
    W("z",12,-3.66,8.16,1,[door(-.553,"delivery",2.016,2.61),window(5.55,2.946,.998,2.621)])
    p=d.place
    for x in [-8.771,-1.217]:
        p("turbine",x,-1.107,size=(2.126,4.756))
        p("valve_assembly",x,-5.27)
    p("tool_trolley",-11.398,.713,90)
    p("workbench",-10.185,5.311,180)
    p("welding_station",-8.41,5.17,180)
    p("tool_chest",.362,5.364,180)
    p("metal_shelving",-11.432,-4.616,90)
    p("switchgear_cab",2.623,-1.851,90)
    p("battery_bank",5.842,-2.168,-90)
    p("control_console",2.715,1.522,90)
    p("filter_cartridge_rack",6.817,-1.983,90)
    p("water_filtration",8.357,-2.759)
    p("water_filtration",10.276,-2.759)
    p("workbench",10.107,1.385,180)
    p("filter_cartridge_rack",9.665,.681,180)
    p("spill_kit",11.522,1.138,180)
    p("lab_bench",10.289,2.596)
    p("desk",10.091,7.354,180)
    p("chair",10.11,6.533)
    p("filing_cabinet",11.389,7.364,180)
    p("steel_locker",6.912,6.34,90)
    P=d.path
    P((-5,6.414),(-5,-4.925))
    P((-11.445,-2.71),(-10.633,-1.17),(-10.633,1.513),(-10.633,3.24),(-12.392,3.24))
    P((-10.633,3.24),(-5,3.24),(-2.534,4.306),(7.91,4.306),(7.91,8.354))
    P((-10.294,3.24),(-10.294,4.267),(-8.636,4.267))
    P((-5,-3.941),(-10.462,-3.941),(-10.462,3.24))
    P((-5,-3.941),(.834,-3.941),(.834,4.306))
    P((-6.797,-3.941),(-6.797,3.24))
    P((-3.258,-3.941),(-3.258,3.997))
    P((4.12,-3.966),(4.12,4.306))
    P((4.12,.412),(8.369,.412),(8.86,-.553),(12.361,-.553))
    P((7.626,4.306),(7.626,-1.48),(10.732,-1.48))
    P((7.91,4.306),(11.135,4.306),(11.135,5.813),(8.933,5.813),(8.933,6.913))
    d.points=dict(stores=[.362,5.364,180],route_name="Lift 2")
    d.points["annex_ceiling"]=3.24
    d.save("intake")


if __name__=="__main__":
    intake()
