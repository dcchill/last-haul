"""An owner-built solar house with a porch and a separate alterations room."""
from measured import Drawing, door, window


def weaver():
    d=Drawing("Mercy    /    South window","M322",1,(779,1407),21.395,-12,2.89)
    R=d.room
    R("Bedroom","Two night-shift workers",(-5.76,-3.76,-1.98,.92),"private")
    R("Bath","Wet wall shared with kitchen",(-1.82,-3.76,.92,.92),"private")
    R("Passage","Mudroom and yard door",(-5.76,1.08,1.,2.76),"staff")
    R("Workroom","Hems and tarpaulin repair",(-5.76,3.24,-1.24,6.76),"staff")
    R("Kitchen","Cook, wash, eat",(1.08,-3.76,5.76,0),"public")
    R("Sun room","Reading and customer fitting",(1.,0,5.76,2.76),"public")
    W=d.wall
    W("x",-4,-6,6,-1,[window(-4.05,2.02,1.39,2.38),window(-.53,1.19,1.82,2.42)],.48)
    W("z",6,-4.24,3.24,1,[window(-1.07,1.6,1.18,2.46),window(1.755,1.42,.66,2.51)],.48)
    W("z",-6,-4.24,7.24,-1,[window(-2.13,1.412,.94,2.39),door(1.91,"yard"),window(5.,1.211,1.27,2.46)],.48)
    W("x",7,-6,-1,1,[window(-3.786,3.04,.97,2.512)],.48)
    W("z",-1,3.24,7.24,1,[door(4.5,"shop"),window(6.15,.923,.966,2.513)],.48)
    W("x",3,-1,6,1,[door(.79,"court",1.414,2.41),window(3.881,3.739,.364,2.54)],.48)
    W("x",3,-5.76,-1,0,[door(-2.513,"repair")],.48)
    W("x",1,-5.76,1,0,[door(-2.917,"bed"),door(-.34,"bath")])
    W("z",-1.90,-3.76,.92)
    W("z",1,-3.76,.92)
    p=d.place
    p("bed_double",-4.003,-2.59)
    p("nightstand",-5.199,-3.337)
    p("nightstand",-2.847,-3.337)
    p("wardrobe",-5.353,.173,90)
    p("duffel_bag",-4.269,.337)
    p("bathtub",-1.31,-2.756)
    p("toilet",.381,-3.242)
    p("bathroom_sink",.586,-1.714,-90)
    p("washer",-1.391,.433,90)
    p("fridge",1.626,-3.26)
    p("kitchen_counter",3.385,-3.326)
    p("stove",5.117,-3.319)
    p("dining_table",3.992,-1.239,90)
    p("armchair",5.017,1.816,-124)
    p("sofa",3.094,2.139,180)
    p("bench",-4.487,2.417,180)
    p("workbench",-4.466,3.703)
    p("desk",-3.738,6.288,180)
    p("chair",-3.859,5.536,11)
    p("boxes",-5.367,6.169)
    p("bookshelf",-1.594,5.925,-90)
    P=d.path
    P((.79,6.228),(.79,1.777),(-5.21,1.693),(-6.47,1.915))
    P((.79,1.777),(1.49,1.643),(1.886,.581),(4.774,.581))
    P((1.886,.581),(1.886,-2.419),(4.78,-2.419))
    P((-.34,1.831),(-.34,-2.644))
    P((-2.917,1.872),(-2.917,-.924),(-2.556,-1.237),(-2.556,-2.399))
    P((-2.917,-.924),(-4.531,-.924))
    P((-2.513,1.85),(-2.513,5.602))
    P((.79,4.5),(-2.513,4.5),(-4.979,4.829))
    d.points=dict(stores=[-4.269,.337,0])
    d.save("weaver")


if __name__=="__main__":
    weaver()
