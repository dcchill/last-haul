"""Eidolon. Transfer at the crest of Custody Bridge. Keep the original
09-41 paper station, courier and locked research stores independent."""
from measured import Drawing,door,window


def custody():
    d=Drawing("Site 09    /    Custody","E097",9,(1440,-1862),11.522,180,3.79)
    R=d.room
    R("Transfer","Arrival counter and cart return",(-13.84,1.18,-4.62,7.84),"controlled")
    R("Identity","Glazed security vestibule",(-4.62,1.18,4.62,5.34),"controlled")
    R("Watch","Redline monitors the approach",(4.62,1.18,8.416,7.84),"private")
    R("Archive","Custodian, voice archive and signed copy",(8.576,1.18,13.84,7.84),"private")
    R("Observation","Transfer corridor with sight through screens",(-13.84,-1.32,13.84,1.02),"staff")
    R("Isolation","Damaged extraction cabinet and inspection",(-13.84,-7.84,-5.184,-1.48),"controlled")
    R("Wash","Change, wash and hanging storage",(-5.024,-7.84,-.29,-1.48),"utility")
    R("Staff WC","Single privacy room",(-.13,-7.84,2.59,-1.48),"private")
    R("Recorders","Storage arrays and UPS",(2.75,-7.84,7.59,-1.48),"controlled")
    R("Freight","Courier handover and cold holding",(7.75,-7.84,13.84,-1.48),"controlled")
    W=d.wall
    W("x",-8,-14,14,-1,[window(-7.865,3.91,1.832,3.162),door(-2.569,"wash exit"),
        window(1.306,1.338,2.126,3.01),door(10.572,"freight",2.394,2.78)])
    W("z",-14,-8.16,8.16,-1,[window(-4.637,4.766,1.162,3.06),door(-.21,"escape",1.655),
        window(4.713,5.418,.568,3.094)])
    W("z",14,-8.16,8.16,1,[window(-4.876,3.521,2.114,3.048),door(-.21,"east",1.655),
        window(4.762,4.966,.801,3.094)])
    for s in [-1,1]:
        W("x",8,min(14*s,4.54*s),max(14*s,4.54*s),1,[window(6.553*s,2.991,.568,3.094),
            window(11.204*s,4.517,.568,3.094)])
        W("z",s*4.54,5.34,8,-s,[window(6.724,1.779,.568,3.094)])
    W("x",5.5,-4.54,4.54,1,[window(-3.064,2.145,.254,3.089),door(0,"identity",2.624,3.089),
        window(3.064,2.145,.254,3.089)])
    W("z",4.54,1.18,5.34,0,[window(3.468,2.648,1.001,2.823)])
    W("z",8.496,1.18,7.84)
    W("x",1.1,-13.84,13.84,0,[door(-11.752,"carts",1.96),window(-7.127,5.34,1.262,2.96),
        door(0,"verify",1.651),door(6.362,"watch"),door(10.439,"archive",1.49)])
    W("x",-1.4,-13.84,13.84,0,[door(-11.757,"inspect",1.886),window(-8.186,4.083,1.182,3.051),
        door(-2.569,"wash"),door(1.12,"wc"),door(5.121,"backup"),door(10.572,"return",2.353)])
    for x in [-5.104,-.21,2.67,7.67]:
        W("z",x,-7.84,-1.48)
    p=d.place
    p("reception_desk",-7.448,3.794)
    p("chair",-7.451,2.275,180)
    p("luggage_cart",-13.177,2.401,90)
    p("luggage_cart",-13.123,3.658,88)
    p("bench",-12.036,7.399,180)
    p("bench",-9.977,7.399,180)
    p("vending",-5.34,7.242,180)
    p("guard_desk",2.761,3.873)
    p("chair",2.969,2.43,180)
    p("bench",-2.725,1.693)
    p("surveillance_station",6.584,7.266,180)
    p("chair",6.569,6.268)
    p("gun_safe",7.895,2.128,-90)
    p("reader",12.371,1.674,size=(1.522,.82))
    p("desk",11.536,7.363,180)
    p("chair",11.639,6.458)
    for z in [4.09,4.666,5.241]:
        p("filing_cabinet",9.027,z,90)
    p("lab_fume_hood_damaged",-12.426,-7.248)
    p("lab_bench",-8.914,-7.226)
    p("lab_bench",-5.845,-4.661,-90)
    p("medical_cart",-7.991,-1.933,177)
    p("pharma_fridge",-13.279,-2.506,90)
    p("decon_shower",-3.78,-5.739)
    p("scrub_sink",-.761,-4.298,-90)
    p("steel_locker",-4.524,-2.353,90)
    p("toilet",1.173,-7.223)
    p("bathroom_sink",2.196,-3.688,-90)
    for j in range(4):
        p("server_rack",3.458,-6.975+j*.716,90)
    p("battery_bank",7.191,-6.525,-90)
    p("control_console",6.911,-3.968,-90)
    p("medical_cart",8.235,-6.321,90)
    p("pharma_fridge",13.309,-6.513,-90)
    p("pharma_fridge",13.309,-5.717,-90)
    p("metal_shelving",13.451,-4.331,-90)
    p("crate_mil",8.713,-2.038)
    p("crate",12.677,-2.381)
    P=d.path
    P((-14.414,-.21),(14.414,-.21))
    P((0,7.893),(0,-.21))
    P((0,2.104),(1.253,2.104),(2.023,1.783),(2.919,1.783))
    P((0,4.571),(-3.608,4.571),(-5.082,4.684),(-5.561,5.483),(-11.752,5.483),(-11.752,-.21))
    P((-11.752,2.291),(-8.487,2.291))
    P((6.362,-.21),(6.362,5.534),(7.738,5.534),(7.738,6.346))
    P((10.439,-.21),(10.439,6.803))
    P((10.439,3.216),(12.418,3.216),(12.418,2.72))
    P((10.439,5.654),(12.909,5.654))
    P((-11.757,-.21),(-11.757,-5.932),(-12.632,-5.932))
    P((-11.757,-4.466),(-7.055,-4.466))
    P((-8.616,-4.466),(-8.616,-5.947))
    P((-2.569,-.21),(-2.569,-3.241),(-1.991,-4.127),(-1.991,-6.871),(-2.569,-7.292),(-2.569,-8.398))
    P((-2.569,-3.241),(-3.731,-3.894))
    P((1.12,-.21),(1.12,-6.209))
    P((5.121,-.21),(5.121,-7.011),(6.381,-7.011))
    P((5.121,-3.719),(6.021,-3.719))
    P((10.572,-.21),(10.572,-8.398))
    P((10.572,-3.311),(8.726,-3.311),(9.721,-3.311),(9.721,-6.63))
    P((10.572,-3.852),(12.32,-3.852),(12.32,-6.264))
    d.points=dict(stores=[8.713,-2.038,0],courier=[12.677,-2.381,0],reader=[12.371,1.674,0],
                  route_name="Intake",desk="bl_site09",orders="bl_eidolon_data")
    d.save("custody")


if __name__=="__main__":
    custody()
