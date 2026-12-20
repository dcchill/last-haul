"""Mercy fruit cooperative. Crate return east, recessed shop entrance south."""
from measured import Drawing, door, window


def exchange():
    d=Drawing("Orchard    /    Exchange","C201",2,(410,1186),15.55,-44,3.42)
    R=d.room
    R("Trading floor","Evacuation rations and boxed goods",(-8.84,-1.22,2.97,5.84),"public")
    R("Front counter","Weighing and produce return",(2.97,-1.22,8.84,5.84),"public")
    R("Receiving","Daily delivery from the orchard",(-8.84,-5.84,-1.98,-1.38),"staff")
    R("Packing","Scales, boxes and cooler",(-1.82,-5.84,2.93,-1.38),"utility")
    R("Staff WC","Hand basin and toilet",(3.09,-5.84,5.44,-1.38),"private")
    R("Books","Grower accounts and cash reconciliation",(5.6,-5.84,8.84,-1.38),"private")
    W=d.wall
    W("x",-6,-9,9,-1,[door(-5.11,"shutter",2.93,2.88),window(.44,1.75,1.42,2.61),
        window(4.29,1.21,1.89,2.61),window(7.28,1.81,1.14,2.61)])
    W("z",-9,-6.16,6.16,-1,[window(-3.53,2.41,2.08,2.86),window(3.71,2.58,.59,2.78)])
    W("z",9,-6.16,6.16,1,[door(.203,"return",1.45),window(3.85,2.63,.59,2.78)])
    W("x",6,-9,1.32,1,[window(-6.17,4.24,.56,2.78),window(-1.59,4.22,.56,2.78)])
    W("x",6,4.62,9,1,[window(6.77,3.29,.56,2.78)])
    W("x",4.6,1.32,4.62,1,[door(2.97,"market",1.98,2.59)])
    for x,s in [(1.32,1),(4.62,-1)]:
        W("z",x,4.44,6.16,s,[window(5.29,.924,.56,2.78)])
    W("x",-1.3,-8.84,8.84,0,[door(-5.11,"stock",1.96,2.49),door(.84,"cold"),
        door(4.28,"wc"),door(7.17,"office")])
    W("z",-1.9,-5.84,-1.38,0,[door(-3.614,"prep",1.48)])
    W("z",3.01,-5.84,-1.38)
    W("z",5.52,-5.84,-1.38)
    p=d.place
    for x in [-7.23,-4.29,-1.34]:
        p("store_shelf",x,2.45,90)
    p("shopping_cart",-8.37,4.92,6)
    p("seed_packet_display",-6.73,5.39,166)
    p("checkout",.899,2.439,90)
    p("display_case",6.376,2.19,180)
    p("produce",7.131,4.746,size=(2.47,1.26))
    p("food_cooler",8.401,2.183,-90)
    p("bench",-2.181,5.338,180)
    p("metal_shelving",-8.39,-5.024,90)
    p("metal_shelving",-8.39,-3.839,90)
    p("pallet",-7.367,-2.138)
    p("crate",-2.844,-2.103)
    p("boxes",-3.032,-5.32)
    p("kitchen_counter",.463,-5.444)
    p("fridge",2.329,-5.31,-90)
    p("fridge",2.329,-4.542,-90)
    p("food_box",-1.116,-2.116)
    p("toilet",4.327,-5.371)
    p("bathroom_sink",3.449,-3.855,90)
    p("desk",7.531,-5.421)
    p("filing_cabinet",6.198,-5.419)
    p("chair",7.418,-4.594,180)
    p("water_cooler",8.522,-1.719)
    P=d.path
    P((2.97,6.5),(2.97,0),(-8.151,0))
    P((2.97,0),(9.42,.203))
    P((2.97,4.022),(.586,4.013),(-.23,4.555),(-5.231,4.555),(-5.71,4.2),(-5.71,0))
    P((-.269,4.555),(-.269,0))
    P((-2.753,4.555),(-2.753,0))
    P((2.97,3.617),(4.889,3.617),(5.525,3.33),(8.039,3.33))
    P((4.889,3.617),(4.889,.07))
    P((-5.11,0),(-5.11,-6.419))
    P((-7.373,-3.614),(.84,-3.614),(.84,0))
    P((.84,-3.614),(.84,-4.471))
    P((4.28,.04),(4.28,-4.59))
    P((7.17,.131),(7.17,-3.877),(6.239,-3.877),(6.239,-4.636))
    d.points=dict(stores=[-2.844,-2.103,0],route_name="Exchange")
    d.save("exchange")


if __name__=="__main__":
    exchange()
