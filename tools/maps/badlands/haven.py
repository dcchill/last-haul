"""Transfer pavilion. Separate clean and dirty returns, an open transfer bay,
an exit to the relief bus, and a quiet room behind registration."""
from measured import Drawing,door,window


def haven():
    d=Drawing("Camp Haven    /    Evacuation ward","B118",13,(-142,1478),12.543,0,3.35)
    R=d.room
    R("Arrival","Tag passengers and retain bags",(-5.1,1.51,5.1,9.84),"public")
    R("Transfer","Ambulance to east exit",(-14.84,-1.35,14.84,1.35),"public")
    R("Ward","Three occupied places and a screened return",(-14.84,1.35,-5.26,5.84),"staff")
    R("Rest","Cots assigned to the bus queue",(5.26,1.35,14.84,5.84),"public")
    R("Exam","Curtain, exam light and trolley",(-14.84,-5.84,-6.51,-1.51),"staff")
    R("Wash","Toilet and basin",(-6.35,-5.84,-3.44,-1.51),"private")
    R("Chart room","Original receipt and the duty copy",(-3.28,-5.84,3.55,-1.51),"staff")
    R("Linen","Shelves and supply boxes",(3.71,-5.84,8.31,-1.51),"utility")
    R("Isolation","A bed apart from the waiting hall",(8.47,-5.84,14.84,-1.51),"controlled")
    W=d.wall
    W("x",-6,-15,15,-1,[window(-12.41,2.53),window(-8.74,1.317),window(-4.9,1.34,1.912),
        window(-1.69,1.761),window(1.362,1.657),door(5.457,"linen",1.41),window(11.09,2.64,1.29)])
    for s in [-1,1]:
        W("z",15*s,-6.16,6.16,s,[window(-3.71,1.89),door(0,"bus" if s>0 else "ambulance",2.36,2.481),window(3.68,1.98)])
        W("x",6,min(15*s,5.18*s),max(15*s,5.18*s),1,[window(7.871*s,2.142),window(12.091*s,2.159)])
        W("z",5.18*s,1.43,6)
        W("z",5.18*s,6,10.16,s,[window(8.18,2.034)])
    W("x",10,-5.18,5.18,1,[window(-3.17,1.91),door(0,"check in",2.161,2.427),window(3.17,1.91)])
    W("x",1.43,-5.18,5.18,0,[door(0,"transfer",3.115,2.486)])
    W("x",-1.43,-14.84,14.84,0,[door(-10.12,"exam",1.971),door(-4.83,"wash"),
        door(.3,"receipt",1.365),door(5.457,"linen",1.41),door(11.876,"isolation",1.896)])
    for x in [-6.43,-3.36,3.63,8.39]:
        W("z",x,-5.84,-1.51)
    p=d.place
    p("reception_desk",-3.367,4.7,90)
    p("chair",-4.679,4.379,-90)
    p("filing_cabinet",-4.57,2.138)
    p("luggage_cart",-3.369,8.951,-6)
    p("duffel_bag",-4.242,7.849,17)
    p("wheelchair",3.545,8.549,173)
    p("bench",4.578,6.316,-90)
    p("bench",4.578,3.483,-90)
    p("water_cooler",3.598,1.983)
    p("gurney",1.938,4.84,8)
    for x in [-13.493,-10.683,-7.743]:
        p("hospital_bed",x,4.435,180)
        p("nightstand",x+.907,5.414,180)
    p("privacy_screen",-12.079,4.546,90)
    p("medical_cart",-6.397,3.646,90)
    p("exam_lamp",-9.418,4.063,180)
    for j,x in enumerate([6.36,8.733,11.127,13.718]):
        p("cot",x,4.519,180)
        if j!=2:
            p("suitcase",x+.691,4.632,5)
    p("duffel_bag",12.119,3.227,-21)
    p("luggage_cart",6.52,2.029)
    p("hospital_bed",-13.311,-4.361)
    p("exam_lamp",-12.251,-4.625)
    p("medical_cart",-13.574,-2.21)
    p("medical_cabinet",-10.83,-5.472)
    p("scrub_sink",-8.12,-5.433)
    p("privacy_screen",-7.428,-2.617,85)
    p("toilet",-5.592,-5.422)
    p("bathroom_sink",-3.847,-4.194,-90)
    p("reader",-1.329,-5.327,size=(1.73,.814))
    p("filing_cabinet",-2.701,-5.322)
    p("crate",2.188,-5.14)
    p("metal_crate",2.15,-2.417)
    p("chair",-2.356,-2.406,124)
    p("metal_shelving",7.768,-4.625,-90)
    p("metal_shelving",7.768,-2.487,-90)
    p("laundry_basket",4.269,-4.17)
    p("hospital_bed",13.678,-4.379)
    p("privacy_curtain",12.61,-4.269,90)
    p("medical_cart",13.56,-2.411)
    p("gurney",9.34,-3.689)
    p("med_cabinet",10.562,-5.511)
    p("scrub_sink",11.884,-5.45)
    P=d.path
    P((0,12.3),(0,0),(.3,0),(.3,-3.762),(-1.28,-3.762))
    P((.3,-3.762),(2.195,-3.762))
    P((-16.349,0),(16.464,0))
    P((0,7.15),(3.112,7.15),(3.112,3.187))
    P((0,4.436),(-1.974,4.436))
    P((-13.52,0),(-13.52,2.455),(-6.627,2.455))
    P((8.73,0),(8.73,2.368),(13.596,2.368))
    P((-10.12,0),(-10.12,-3.644),(-8.562,-3.644))
    P((-4.83,0),(-4.83,-4.139))
    P((5.457,0),(5.457,-6.935))
    P((11.876,0),(11.876,-3.812),(10.689,-3.812))
    d.points=dict(route_name="Evacuation ward",reader=[-1.329,-5.327,0],
                  courier=[2.188,-5.14,0],stores=[2.15,-2.417,0])
    d.save("haven")


if __name__=="__main__":
    haven()
