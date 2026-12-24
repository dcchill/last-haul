"""Two-storey Richmond lunch rooms, fitted to a surveyed frame and an operator's brief.

The street normal, threshold, party walls, height above grade and permanent
access come from the site. Distances across the shop run from counter wall
toward stair. Reverse this axis when the approach requires a stair on the left.
"""
from math import ceil, isfinite
import re
from .city_plan import Storey, surveyed, validate
from .plan import require


MENU = {
    "grill":("GRILL","PLATE  LUNCH","COUNTER",[
        ["Egg   on   toast","2.10"],["Ham   biscuit","2.50"],["Meatloaf   plate","5.75"],["Sweet   tea","1.20"]]),
    "bakery":("BAKERY","BREAD  RUN","FRESH  LOAVES",[
        ["Milk   roll","1.10"],["Rye   loaf","3.50"],["Lemon   pie","2.75"],["Coffee","1.25"]]),
    "coffee":("COFFEE","HOUSE  BLEND","ROAST  HOUSE",[
        ["Morning   roast","2.10"],["Espresso","2.50"],["Biscotti","1.75"],["House   blend","7.25"]]),
    "tea":("TEA  ROOM","AFTERNOON","TABLE  SERVICE",[
        ["Black   tea","2.50"],["Lemon   cake","2.75"],["Mint   tea","3.25"],["Ham   roll","2.50"]])}


def number(n,lo,hi):
    return type(n) in (int,float) and isfinite(n) and lo<=n<=hi


def frame_plan(frame,brief):
    require(isinstance(brief,dict) and {"id","title","seed","trade","parcel"}<=brief.keys()<={
        "id","title","seed","trade","parcel","fit","rise","split","courses","history"},"incomplete lunch brief")
    key,title,seed,trade=(brief[k] for k in ("id","title","seed","trade"))
    require(type(key) is str and re.fullmatch("[a-z][a-z0-9_]{2,43}",key) and type(title) is str
            and re.fullmatch("[A-Za-z][A-Za-z '&.-]{2,24}",title) and type(seed) is int
            and 0<=seed<=2147483647 and type(trade) is str and trade in MENU,"invalid lunch identity")
    require(brief["parcel"]==frame["parcel_id"],"lunch brief belongs to another lot")
    site=frame["site"]
    proposal=frame["proposal"]
    access=proposal["proposed_access"]
    require(frame["review_only"] is True and not site["fixture"] and proposal["family"]=="lunch_room"
        and proposal["proposed_storeys"]==2 and access in ("full","partial","inaccessible")
        and frame["level_depth_m"]==frame["depth"]==frame["total_depth_m"]
        and not frame["upper_extension"]["required"] and not frame["upper_extension"]["bridge_review"]
        and not site["reversed"] and frame["radius"]==0,"lunch requires a surveyed two-floor street block")
    w,d=frame["width"],frame["depth"]
    require(number(w,6.41,17.66) and number(d,10.32,31.98),"unfitted restaurant size")
    p=surveyed(key,frame["parcel_id"],site["edge"],w,d,frame["origin"][1],site["shift_m"],site["setback_m"])
    require(all(frame[k]==p[k] for k in ("survey_sha256","yaw","origin")) and
            all(site[k]==p["site"][k] for k in ("footprint","boundary_id","id","frontage")),
            "repeat lunch frontage survey")
    grade=frame["grade"]
    delta,deep=grade["floor_clearance_m"]
    require(.07999<=delta<=deep<3.31 and all(abs(p["origin"][1]-v-t)<.00003 for v,t in
        zip(grade["terrain_m"],(deep,delta))),"unsupported street base")
    party={face:next(a["owner"] for a in frame["party_walls"] if a["wall"]==face and a["ground"])
           for face in sorted({v["wall"] for v in frame["party_walls"] if v["ground"]})}
    require("front" not in party,"street blocked by shared lot")
    # An oblique or blocked return gets no exposed opening or projecting equipment.
    for face,k in (("rear","rear"),("west","left"),("east","right")):
        ref=frame["returns"][k]
        if isinstance(ref,str) and ref.startswith(("blocked by ","oblique ")):
            party.setdefault(face,ref.split()[-1])
    ent=frame["entry"]
    active=access!="inaccessible"
    require(active==(ent is not None),"unverified entrance")
    side=1
    if active:
        x,drop,length=ent["offset_m"],ent["drop_m"],ent["length_m"]
        require(ent["kind"]=="slab" and ent["standard_slope"] and 0<=drop<=.32*length and
                ent["street"]==site["frontage"]["street"] and
                ent["floor_y_m"]==p["origin"][1] and ent["level_depth_m"]==d and
                ent["door_xz_m"]==[x,-.15] and abs(x)<=w/2-1.002 and
                length+.22<=ent["gap_m"] and ent["max_walk_step_m"]<=.12,
                "unsuitable surveyed approach")
        side=1 if x<0 else -1
        p.update(spawn=[x,-drop,length+.222],
                 aprons=[dict(portal="entry",span=min(1.783,ent["span_m"]),length=length,drop=drop)])
    else:
        require("split" not in brief,"sealed room has no service split")
        x=round(-w*.246,4)
        p.update(aprons=[])
    rise=brief.get("rise",3.78 if trade in ("grill","coffee") else 3.86)
    courses=brief.get("courses",max(3,round(w/2.54)))
    require(number(rise,3.65,3.94) and type(courses) is int and 3<=courses<=8 and
            1.714<=w/courses<=3.775,"invalid ground rise or upper window rhythm")
    history=brief.get("history",f"{title} kept a {trade} counter on {site['frontage']['street']}. "+
            {"full":"A public stair serves the neighborhood supper club.",
             "partial":"The apartment upstairs has a separate lock and stair.",
             "inaccessible":"The shutters stayed down after the last deliveries."}[access])
    require(type(history) is str and 12<=len(history.strip())<=450,"incomplete tenancy history")
    p.update(title=title,history=history,seed=seed,archetype="lunch_room/1",usage="commercial",
        access=access,construction=("Cast iron and transom lights under brick" if trade in ("grill","tea")
                                  else "Stone and plank bulkheads on bearing brick")+
                                  (" with a public stair" if access=="full" else " with a sealed upper lease"),
        roof="Rear fall behind a stepped parapet" if trade!="tea" else "Copper crown with raised pediment",
        party=party,lamps=[[x,2.734,.414]],stairs=[],loot_table="food_supply" if active else "",
        service=dict(trade=trade,entry=x,side=side,rise=rise,bays=courses,
                     foundation=round(deep+.147,4),approach=ent["gap_m"] if ent else site["frontage"]["gap_m"],
                     curb=[round(p["origin"][1]-y,5) for y in grade["corners_y_m"][:2]],
                     open_sides=[k for k in ("west","east","rear") if k not in party]))
    return p


class Grid:
    def __init__(self,p):
        self.p=p
        self.s=p["service"]
        self.S=self.s["side"]
        self.width=p["width"]-.6
        self.back=.3-p["depth"]
        self.wall="east" if self.S==1 else "west"
        self.opposite="west" if self.S==1 else "east"

    def x(self,u):
        return round(self.S*(u-self.width/2),7)

    def rect(self,l,b,r,a):
        x,y=sorted((self.x(l),self.x(r)))
        return [x,b,y,a]

    def divide(self,f,name,u,back,front):
        f.wall(name,self.wall,self.x(u),(front+back)/2,front-back,.16)

    def cross(self,f,name,z,l,r):
        f.wall(name,"front",self.x((l+r)/2),z,r-l,.16)

    def door(self,f,name,run,room,axis,src,wide=1.263,state="open"):
        f.cut(name,run,room,axis,0,wide,2.374 if src=="exterior" else 2.278,
              "passage" if state=="open" else "door",state,src)

    def frontage(self,f,room,stair,edge):
        closed=self.p["access"]=="inaccessible"
        x=self.s["entry"]
        self.door(f,"entry","front",room,x,"exterior",1.241,"sealed" if closed else "open")
        c=x*self.S+self.width/2
        for label,a,b in (("outer",.062,c-.828),("inner",c+.828,edge-.098)):
            if b-a<.909:
                continue
            n=max(1,ceil((b-a)/3.03))
            step=(b-a)/n
            for j in range(n):
                f.cut("bay_"+label+str(j),"front",room,self.x(a+(j+.5)*step),.578,
                      step-.193,2.266,"shopfront")
        mid=self.x((self.width+edge+.16)/2)
        if self.p["access"]=="full":
            f.cut("stair_glass","front",stair,mid,.86,1.02,1.96)
        else:
            self.door(f,"flat","front",stair,mid,"exterior",1.122,"sealed")

    def upper_lights(self,f,room,stair,edge):
        n=self.s["bays"]-1
        for j in range(n):
            step=edge/n
            f.cut("street_light"+str(j),"front",room,self.x((j+.5)*step),.758,
                  min(1.408,step-.546),1.813)
        if self.p["access"]=="full":return
        f.cut("landing_light","front",stair,self.x((edge+.16+self.width)/2),.894,1.031,1.715)

    def returns(self):
        # Keep furniture walls solid. Kitchen and washroom vent above cupboards,
        # while daylight reaches the table wall wherever there is a free flank.
        for f in (self.low,self.high):
            for room in self.p["rooms"]:
                if room["floor"]!=f.key:continue
                key=room["id"]
                l,b,r,a=room["rect"]
                allowed=set(self.s["open_sides"])
                if abs(b-self.back)<.001 and "rear" in allowed:
                    count=max(1,int((r-l)/2.622))
                    for k in range(count):
                        axis=l+(r-l)*(k+.5)/count
                        if min(axis-l,r-axis)<.653:continue
                        high=room["reachable"]
                        base,h=(2.377,.587) if high else (.88,1.746)
                        f.cut(key+"_rear"+str(k),"rear",key,axis,base,1.063,h)
                for face,at in (("west",l),("east",r)):
                    if face not in allowed or abs(abs(at)-self.width/2)>.001:continue
                    if room["reachable"] and key in ("hall","return"):continue
                    if key=="dining" and face==self.opposite:continue
                    if key in ("pantry_store","office","wash"):continue
                    n=max(1,int((a-b)/3.457))
                    for j in range(n):
                        axis=b+(a-b)*(j+.5)/n
                        if min(axis-b,a-axis)<.923:continue
                        high=room["reachable"] and key!="dining"
                        sill,h=(2.303,.602) if high else (.921,1.724)
                        f.cut(key+"_"+face+str(j),face,key,axis,sill,1.237,h)


def service(g,cut,upper_depth):
    f,p=g.low,g.p
    full=p["access"]=="full"
    w,d=g.width,g.back
    end=w-1.724
    upper=g.high
    # Tuck the front flight between the service counter and the party line.
    g.divide(f,"string",end+.16,-cut,-.30)
    g.cross(f,"passage",-cut,0,w)
    f.room("dining","diner",g.rect(0,-cut,end,-.30))
    f.room("hall","stair_hall",g.rect(end+.16,-cut,w,-.30),full)
    g.frontage(f,"dining","hall",end)
    stairs=dict(id="flight",floors=["street","club"],state="open" if full else "sealed",
                rect=g.rect(end+.16,-cut+.046,w,-cut+6.205))
    p["stairs"]=[stairs]
    if full:
        stairs.update(a="hall",b="return",steps=22,travel="-z")
        g.door(f,"vestibule","string","dining",-1.293,"hall",1.619)
        for j in range(3):
            x=g.x(end+.16)+.208
            if g.S<0:x=g.x(w)+.208
            p["lamps"].append([x,2.372+j*g.s["rise"]*.36,-cut+5.611-j*2.239])
    else:
        stairs["rect"]=g.rect(end+.16,-cut+.036,w,-.771)
    # A wide bay takes a side pantry. A deep bay instead uses a separate
    # cross-room store, and an exceptionally deep bay adds a prep room.
    back=-cut-.16
    far=d
    deep=full and -d-cut>=9.1
    side=full and w>=7.332 and not deep
    if deep:
        far=round(back-6.405,5)
        g.cross(f,"dry",far,0,w)
        cold=far-.16
        if far-d>8.73:
            cold=round(far-4.712,5)
            g.cross(f,"cool",cold+.16,0,w)
            f.room("prep","prep",g.rect(0,cold+.16,w,far-.16))
            g.door(f,"cold","cool","stores",g.x(.612*w),"prep",1.462)
        f.room("stores","stockroom",g.rect(0,d,w,cold))
        g.door(f,"dry","dry","prep" if cold!=far-.16 else "stores",g.x(.43*w),"kitchen",1.348)
    divider=round(w-(max(2.47,w*.329) if side else 3.107),5) if side or not full else w
    if divider<w:
        g.divide(f,"wet",divider+.16,d,back)
        if full:
            f.room("stores","stockroom",g.rect(divider+.16,d,w,back))
            g.door(f,"stock","wet","kitchen",back-1.339,"stores",1.288)
        else:
            f.room("wash","washroom",g.rect(divider+.16,d,w,back))
            g.door(f,"lavatory","passage","wash",g.x(w-2.387),"dining",1.113,"operable")
    f.room("kitchen","kitchen",g.rect(0,far,divider,back))
    g.s.update(service=-cut,galley=divider,counter_width=end,deep=deep)
    axis=min(3.688,end-.738,divider-.818)
    g.s["axis"]=axis
    g.door(f,"swing","passage","kitchen",g.x(axis),"dining",1.22)
    if axis>3.06:
        f.cut("pass","passage","kitchen",g.x(1.323),1.136,1.838,1.284,"window","glazed","dining")
    if full:
        private_floor(g,upper_depth)
    else:
        g.divide(upper,"core",end+.16,d,-.3)
        upper.room("return","private_stair",g.rect(end+.16,d,w,-.3),False)
        upper.room("lease","private_flat",g.rect(0,d,end,-.3),False)
        g.door(upper,"latch","core","lease",-cut+.592,"return",1.099,"sealed")
        g.upper_lights(upper,"lease","return",end)


def private_floor(g,depth):
    f=g.high
    w,d=g.width,g.back
    end=w-1.724
    front=-depth
    end_run=g.s["service"]+.046
    f.room("return","landing",g.rect(end+.16,front,w,end_run))
    g.divide(f,"string",end+.16,front,-.3)
    g.cross(f,"back",front,0,w)
    g.door(f,"turn","string","banquet",(front+end_run)/2,"return",1.504)
    # On deep lots, retain a smaller meeting room over the shop window.
    stop=-.30
    if depth>12.1:
        stop=-5.946
        g.cross(f,"salon",stop+.16,0,end)
        f.room("parlor","club",g.rect(0,stop+.16,end,-.30))
        g.door(f,"reading","salon","banquet",g.x(end-1.101),"parlor",1.588)
    f.room("banquet","private_dining",g.rect(0,front,end,stop))
    g.upper_lights(f,"parlor" if stop<-.31 else "banquet","return",end)
    side=min(4.762,w*.513)
    rear=front-.16
    # A working store takes the remainder of a deep upper floor.
    base=d
    if rear-d>8.629:
        base=round(rear-5.436,5)
        g.cross(f,"archive",base,0,w)
        f.room("archive","records",g.rect(0,d,w,base-.16))
        g.door(f,"archive_entry","archive","archive",g.x(w-1.273),"office",1.278)
    g.divide(f,"wash",side+.16,base,rear)
    f.room("wash","washroom",g.rect(0,base,side,rear))
    f.room("office","office",g.rect(side+.16,base,w,rear))
    g.door(f,"accounts","back","office",g.x(w-.786),"return",1.113,"operable")
    g.door(f,"lavatory","back","wash",g.x(side-.743),"banquet",1.115)
    g.s["upper_service"]=front


def closed(g):
    f,t=g.low,g.high
    w,d=g.width,g.back
    end=w-1.724
    cut=round(d*.589,4)
    for level in (f,t):
        n=level.key
        g.divide(level,"stair",end+.16,d,-.30)
        storeroom=n+"_kitchen" if level is f else n+"_store"
        g.cross(level,"partition",cut,0,end)
        level.room(n+"_lease","diner" if level is f else "private_flat",g.rect(0,cut,end,-.3),False)
        level.room(n+"_stair","private_stair",g.rect(end+.16,d,w,-.3),False)
        level.room(storeroom,"closed_store",g.rect(0,d,end,cut-.16),False)
        g.door(level,n+"_latch","stair",n+"_lease",-3.847,n+"_stair",1.114,"sealed")
        g.door(level,n+"_rear","partition",storeroom,g.x(end*.65),n+"_lease",1.144,"sealed")
    g.p["stairs"]=[dict(id="lease",state="sealed",floors=["street","club"],
                        rect=g.rect(end+.16,d,w,-.3))]
    g.frontage(f,"street_lease","street_stair",end)
    g.upper_lights(t,"club_lease","club_stair",end)


def program(frame,brief):
    """Return a deterministic city_plan from a checked SiteFrames.resolve() result."""
    p=frame_plan(frame,brief)
    g=Grid(p)
    g.low=Storey(p,"street",g.s["rise"])
    g.high=Storey(p,"club",3.512)
    if p["access"]=="inaccessible":
        closed(g)
    else:
        full=p["access"]=="full"
        width,depth=p["width"],p["depth"]
        require((full and depth>=15.21) or (not full and width>=7.31 and depth>=11.44),
                "insufficient back room for selected access")
        split=brief.get("split",min(13.75,max(9.27,depth*.587)) if full else min(11.817,depth-4.217))
        require(number(split,9.113 if full else 7.152, min(14.02,depth-(5.91 if full else 4.05))),
                "invalid kitchen split")
        service(g,round(split,5),round(split+2.094,5))
    g.returns()
    # Illuminate the first bread tray separately from the entrance canopy.
    if p["access"]=="inaccessible":
        bay=next(o for o in p["openings"] if o["kind"]=="shopfront")
        p["lamps"].append([bay["u"],2.183,-.529])
    if p["service"]["trade"] in ("coffee","bakery"):
        p["lamps"].append([0,g.s["rise"]-.324,.757])
    validate(p)
    if p["access"]!="inaccessible":
        from .lunch_sites_furnish import fit
        fit(p)
    return validate(p)


def views(plan):
    from .lunch_sites_views import poses
    return poses(plan)
