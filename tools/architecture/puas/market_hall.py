"""Millrace Market, a detached truss hall and a separately tenanted scale house.

A Phase B study on one surveyed site. Keep the second pilot out of this recipe.
The full-width street level stops at the apron datum. The separate office stack
carries the smaller leases. Keep the street counters below the clear truss span.
"""
from copy import deepcopy
from .city_plan import Storey, surveyed, validate
from .plan import require

WAY = "way/207703636"
SOURCE = "1a425a09fe3322688cfdda59ab7e498ce4a95181fa6fe20d3bb54c8195b04b56"
KEY = "main_market"


def placement(frame):
    """Default values replay the original screening using only the standard library."""
    if frame is None:
        frame = dict(parcel_id=WAY,width=38.87753,depth=29.80443,level_depth_m=29.80443,
                     total_depth_m=29.80443,survey_sha256=SOURCE,review_only=True,party_walls=[],
                     grade=dict(floor_clearance_m=[.08055,2.73557]),
                     entry=dict(offset_m=-17.44936,length_m=1.5,drop_m=.145,span_m=1.84,
                                road="way/699605460",kind="slab",floor_y_m=6.246))
    w,d,e = frame["width"],frame["depth"],frame["entry"]
    require(frame["parcel_id"]==WAY and frame["survey_sha256"]==SOURCE and
            frame["review_only"] is True and not frame["party_walls"] and
            ((34<=w<=38.87753 and 26<=d<=29.80443) or (19<=w<=24 and 18.5<=d<=24))
            and d==frame["level_depth_m"]==frame["total_depth_m"]
            and e["kind"]=="slab" and e["road"]=="way/699605460" and
            1.0<=w/2+e["offset_m"]<=2.8 and .07999<=frame["grade"]["floor_clearance_m"][0],
            "market needs its reviewed detached span, grade and left entrance")
    p=surveyed(KEY,WAY,3,w,d,e["floor_y_m"],.055335,.25)
    require(p["survey_sha256"]==SOURCE,"repeat Millrace terrain checks")
    for k in ("origin","yaw","site"):
        if k in frame:
            if k=="site":
                require(all(p[k][v]==frame[k][v] for v in p[k]),"wrong market frontage")
            else:
                require(p[k]==frame[k],"shifted market survey")
    p.update(aprons=[dict(portal="entry",span=e["span_m"],length=e["length_m"],drop=e["drop_m"])],
             spawn=[e["offset_m"],-e["drop_m"],e["length_m"]+.26])
    return p,deepcopy(frame["grade"]["floor_clearance_m"])


def room(f,key,use,rect,clear,reachable=True):
    f.room(key,use,rect,reachable)
    f.p["rooms"][-1]["clear"]=clear


def street(p):
    m=p["market"]
    w,d,a,mid,bays=p["width"]/2,p["depth"],m["side"],m["aisle"],m["bays"]
    z=m["service"]
    f=Storey(p,"street",4.16)
    room(f,"market","market",[-w+.30,z,a,-.30],8.30)
    left,back=-w+.30,-d+.30
    room(f,"stock","stockroom",[left,back,mid-6.12,z-.22],4.04)
    room(f,"cart","warehouse",[mid-5.90,back,mid+5.68,z-.22],4.04)
    room(f,"wash","kitchen",[mid+5.90,back,a,z-.22],4.04)
    room(f,"dispatch","office",[a+.24,-9.5,w-.30,-.30],3.86)
    room(f,"stair","private_lobby",[a+.24,-15.4,w-.30,-9.72],3.86,False)
    room(f,"cold","stockroom",[a+.24,back,w-.30,-15.62],3.86)
    f.wall("demise","east",a+.24,-d/2,d-.60,.24)
    f.wall("service","front",(left+a)/2,z,a-left,.22)
    for name,x in (("bins",mid-5.90),("taps",mid+5.90)):
        f.wall(name,"east",x,(back+z-.22)/2,z-.22-back,.22)
    for name,line in (("private",-9.5),("insulated",-15.4)):
        f.wall(name,"front",(a+w-.06)/2,line,w-.54-a,.22)
    f.cut("entry","front","market",p["spawn"][0],0,min(1.65,round((w+p["spawn"][0]-.4)*2,4)),2.63,"passage","open")
    f.cut("cart_gate","rear","cart",mid,0,4.20,3.49,"door","sealed")
    f.cut("rent","east","stair",-12.51,0,1.42,2.53,"door","sealed")
    for name,x,width in (("stock",mid-10.21,1.84),("cart",mid,3.6),("wash",mid+10.59,1.8)):
        f.cut(name+"_in","service",name,x,0,width,3.28 if name=="cart" else 2.54,
              "passage","open","market")
    f.cut("weigh","demise","market",-3.48,0,1.70,2.56,"passage","open","dispatch")
    f.cut("chill","demise","market",-18.75,0,2.0,2.90,"passage","open","cold")
    start=p["spawn"][0]+1.44
    n=m["front_bays"]
    pitch=(a-start)/n
    for i in range(n):
        f.cut(f"arcade_{i}","front","market",start+(i+.5)*pitch,.92,pitch-.77,2.40)
    for i in range(bays):
        pitch=(-z-.30)/bays
        f.cut(f"shade_{i}","west","market",-.30-(i+.5)*pitch,1.129,pitch-.92,2.18)
    for i in range(2):
        f.cut(f"clerks_{i}","front","dispatch",a+2.23+3.41*i,2.02,1.88,1.31)
    for i,x in enumerate((mid-10.21,mid+10.59)):
        f.cut(f"scullery_{i}","rear","wash" if i else "stock",x,2.12,3.12,1.238)
    f.cut("bins_vent","west","stock",(z-d)/2,2.12,2.178,1.228)
    for i,t in enumerate((-2.97,-6.76,-17.64,-21.62,-24.38)):
        f.cut(f"side_{i}","east","dispatch" if i<2 else "cold",t,2.04,1.42,1.18)


def lease(p,key,h):
    """Offset upper wings retain their own width, height and service lobby."""
    w,d,a=p["width"]/2,p["depth"],p["market"]["side"]
    f=Storey(p,key,h)
    p["volumes"][-1]["rect"][0]=a
    for wall in p["walls"][-4:]:
        if wall["face"] in ("front","rear"):
            wall.update(x=(a+w)/2,span=w-a)
        elif wall["face"]=="west":
            wall["x"]=a
    for name,lo,hi,use in (("front",-9.5,-.30,"office"),("landing",-15.4,-9.72,"landing"),
                          ("rear",-d+.30,-15.62,"office" if key=="trade" else "studio")):
        f.room(key+"_"+name,use,[a+.3,lo,w-.3,hi],False)
    for name,z,entry,dest in (("foyer",-9.5,"front","landing"),("rear_lease",-15.4,"landing","rear")):
        f.wall(name,"front",(a+w)/2,z,w-a-.60,.22)
        f.cut(key+"_"+name,name,key+"_"+dest,a+1.27,0,1.214,2.218,"door","sealed",key+"_"+entry)
    for face in ("front","rear"):
        for i in range(3):
            x=a+1.55+i*(w-a-3.1)*.5
            f.cut(f"{key}_{face}_{i}",face,key+"_"+face,x,1.01,1.23,1.918)
    for i,z in enumerate((-2.01,-5.03,-8.04,-12.41,-17.83,-21.20,-24.47)):
        target="front" if i<3 else "landing" if i==3 else "rear"
        f.cut(f"{key}_east_{i}","east",key+"_"+target,z,1.108,1.306,1.782)


def exchange(p,bays,fills):
    """Compact trading floor with rear cart passage and a raised broker's floor."""
    w,d=p["width"]/2,p["depth"]
    service=round(7.5-d,5)
    if bays is None:
        bays=1 if d<20 or w<10.25 else 2
    require(type(bays) is int and bays in (1,2) and (bays==1 or (d>=20 and w>=10.25)),
            "unsupported exchange bays")
    x=(-w-2.91)/2
    trusses=[round(-.30+(service+.40)*j/(bays+1),5) for j in range(bays+2)]
    lamps=[[u,3.905,k] for k in trusses[1:-1] for u in (-6.1,0.,6.1)]
    p.update(title="Millrace Exchange",seed=176131,archetype="market_hall/1",
             access="partial",usage="commercial",loot_table="food_supply",party={},
             construction="Brick side walls under exposed steel lattice, shallow independent rear office wing",
             roof="Stepped brick arcade, sheet metal pitched span, louvered gables and broker's flat",
             history="An indoor produce exchange packs the west cart lane between deliveries. "
                     "The trade floor above the wash house has been closed since the last auction.",
             lamps=lamps+[[p["spawn"][0],2.86,.471],[x,3.48,-d-.417]],
             market=dict(layout="exchange",aisle=0.,side=w,service=service,bays=bays,
                         cart=x,trusses=trusses,fills=fills,front_bays=5 if bays==2 else 4),
             stairs=[dict(id="rear_flight",floors=["street","auction"],state="sealed",
                          rect=[w-2.15,-d+1.71,w-.33,service-.24])])
    f=Storey(p,"street",4.16)
    room(f,"market","market",[-w+.3,service,w-.3,-.3],6.25)
    for name,left,right,use in (("cart",-w+.30,-3.21,"warehouse"),("wash",-2.99,2.03,"kitchen"),
                                 ("dispatch",2.25,w-2.40,"office"),("stair",w-2.18,w-.3,"private_lobby")):
        room(f,name,use,[left,-d+.30,right,service-.22],3.86,name!="stair")
        if name!="cart":
            f.wall(name,"east",left,(-d+.30+service-.22)/2,6.98,.22)
    f.wall("counter","front",0,service,2*w-.60,.22)
    x0=p["spawn"][0]
    f.cut("entry","front","market",x0,0,1.24,2.54,"passage","open")
    f.cut("cart_gate","rear","cart",x,0,3.54,3.45,"door","sealed")
    for name,u,width in (("cart",x,2.82),("wash",.04,1.68),("dispatch",4.38,1.43),("stair",w-1.24,1.18)):
        state=name=="stair"
        f.cut(name+"_in","counter",name,u,0,width,3.23 if name=="cart" else 2.41,
              "door" if state else "passage","sealed" if state else "open","market")
    n=p["market"]["front_bays"]
    # Draw the arcade on the longer side of the surveyed entrance.
    start,end=(x0+1.21,w-.30) if x0<=0 else (-w+.30,x0-1.21)
    pitch=(end-start)/n
    require(pitch>2.13,"market entrance needs a clear arcade return")
    for i in range(n):
        f.cut(f"arcade_{i}","front","market",start+pitch*(i+.5),.913,pitch-.904,2.14)
    for face in ("east","west"):
        for i in range(bays+1):
            f.cut(f"{face}_{i}",face,"market",(trusses[i]+trusses[i+1])/2,1.23,
                  min(3.73,(trusses[i]-trusses[i+1])-.932),1.863)
    f.cut("wash_light","rear","wash",-.33,2.12,2.11,1.21)
    f.cut("clerks_light","rear","dispatch",(w-.15)/2,2.12,2.07,1.21)
    f.cut("baskets","west","cart",-d+3.79,2.12,2.87,1.21)
    p["depth"]=7.50
    u=Storey(p,"auction",3.55)
    p["depth"]=d
    p["volumes"][-1]["rect"][1::2]=[-d,service]
    for r in p["walls"][-4:]:
        r["z"]+=service
    u.room("auction","office",[-w+.3,-d+.3,1.9,service-.3],False)
    u.room("records","archive",[2.12,-d+.3,w-2.4,service-.3],False)
    u.room("landing","landing",[w-2.18,-d+.3,w-.3,service-.3],False)
    for name,at,src,dst in (("registry",2.12,"records","auction"),("access",w-2.18,"landing","records")):
        u.wall(name,"east",at,service-3.75,6.90,.22)
        u.cut(name,name,dst,-d+1.05,0,1.13,2.16,"door","sealed",src)
    for j in range(3):
        u.cut(f"bids_{j}","rear","auction",-w+2.12+j*(w-1.52)/2,.86,1.841,1.927)
    u.cut("record_light","rear","records",w-4.61,.942,1.68,1.722)
    u.cut("landing_light","east","landing",service-6.,1.338,1.21,1.441)
    u.cut("auction_light","west","auction",service-3.69,.973,2.211,1.61)
    return validate(p)


def program(frame=None,*,bays=None):
    p,fills=placement(frame)
    w,d=p["width"]/2,p["depth"]
    if w<=12:
        return exchange(p,bays,fills)
    if bays is None:
        bays=4 if d>=28 else 3
    require(type(bays) is int and 3<=bays<=5,"unsupported vendor count")
    side=round(w-7.888765,6)
    aisle=-3.75
    service=min(-20.18,round(-d+7.88443,5))
    require(service<-20.15,"increase depth to maintain a clear chill room approach")
    trusses=[round(-.30+(service+.30)*j/bays,5) for j in range(bays+1)]
    lamps=[[x,4.484,z] for z in trusses[1:-1] for x in (aisle-9.76,aisle,aisle+9.76)]
    p.update(title="Millrace Market",seed=176131,archetype="market_hall/1",
             access="partial",usage="commercial",loot_table="food_supply",
             construction="Riveted steel lattice on brick piers, east scale house with a side stair",
             roof="Raised glazed monitor, standing seams and stepped flanking roofs",
             history="A fruit exchange moved its cart service into the train yard. The weighing office "
                     "still takes orders. The upper brokers' suites are bolted from the separate stair.",
             party={},lamps=lamps+[[p["spawn"][0],2.908,.59],[aisle,3.51,-d-.54]],
             stairs=[dict(id="closed",floors=["street","trade","loft"],state="sealed",
                          rect=[side+2.448,-15.25,side+5.82,-9.9])],
             market=dict(layout="hall",side=side,aisle=aisle,service=service,bays=bays,trusses=trusses,
                         fills=fills,front_bays=round((side-p["spawn"][0]-1.44)/3.91)))
    street(p)
    lease(p,"trade",3.67)
    lease(p,"loft",3.59)
    return validate(p)


def compiled(frame=None,**settings):
    from .market_furnish import fit
    p=program(frame,**settings)
    fit(p)
    return validate(p)
