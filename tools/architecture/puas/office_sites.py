"""Richmond counting houses. Virginia Fire & Marine 01–03, Mutual 45 and Bank 38.

The door follows the walk, independent of the upper sash rhythm. Deep plots
carry a sequence of offices, broad sites a public hall and cross suites.
Keep the rear fire compartment blind where the next lease abuts the wall.
"""
from copy import deepcopy
from math import ceil
import re
from .city_plan import Storey
from .counting_house import check_desks
from .city_furnish import put
from .lunch_furnish import LevelRoom
from .plan import require

USES = {
    "exchange": ("REMITTANCES", "BILLS", "A teller sorted foreign bills into the evening settlements. One payment is still awaiting a witness."),
    "leases": ("LEASE OFFICE", "DEEDS", "Short leases secured warehouse space above the flood line. The back office retained the original deeds."),
    "assay": ("ASSAY OFFICE", "WEIGHTS", "An inspector signed out bonded samples in the public hall. The scale tickets disagree with the warehouse tally."),
    "freight": ("CONSIGNMENTS", "CARGO", "A dispatch clerk kept the last westbound waybills here. Papers for a consignment of flour were set aside."),
    "pensions": ("PENSIONS", "CLAIMS", "A clerk from the relief office kept a second copy of each application. Several crew numbers recur.")
}

# A wicket is identified from both sides by the letters on its trays.
# The same operation appears on the clerk's intake slips and the public board.
DESKS = {
    "exchange": ("BUY","SELL","DRAFT","COIN","RATE"),
    "leases": ("RENT","DEED","TERM","LOT","FEE"),
    "assay": ("ORE","SCALE","COAL","COKE","IRON"),
    "freight": ("IN","OUT","BAY 1","BAY 2","RETURN"),
    "pensions": ("SIGN","PAY","WIDOW","CREW","CLAIM"),
}


def grid(left,right,interval,minimum=1.86):
    span=right-left
    if span<minimum:
        return []
    count=max(1,round(span/interval))
    pitch=span/count
    return [[round(left+pitch*(j+.5),5),round(min(pitch*.603,1.76),5)] for j in range(count)]


def street(p, floor, entry):
    x=entry["offset_m"]
    state="conditional" if p["condition"] else "operable"
    floor.cut("shop","front","lobby",x,0,1.30,2.36,"door",state)
    inward=1 if x<=0 else -1
    if p["condition"]:
        p["openings"][-1].update(condition=p["condition"],reader=[x+inward*.864,1.313,.228])
    p["lamps"]=[[x,3.091,.643]]
    p["aprons"]=[dict(portal="shop",span=entry["span_m"],length=entry["length_m"],drop=entry["drop_m"])]
    p["spawn"]=[x,-entry["drop_m"],round(entry["length_m"]+.217,5)]
    half=p["width"]/2-.257
    banks=grid(max(-half,p["rooms"][0]["rect"][0]+.191),x-1.214,p["pitch"])+grid(x+1.214,half,p["pitch"])
    require(banks, "no teller light beside the entrance")
    for i,(u,width) in enumerate(banks):
        floor.cut(f"teller_{i}","front","lobby",u,.778,width,2.556)
    p["portal_at"]=x


def side_lights(p, floor):
    for face,sign in (("west",-1),("east",1)):
        if face in p["party"] or face not in p["returns"]:
            continue
        for r in p["rooms"]:
            if r["floor"]!=floor.key:
                continue
            a,b,c,d=r["rect"]
            if abs((a if sign<0 else c)-sign*(p["width"]/2-.30))>.001:
                continue
            bank=grid(b+.42,d-.41,p["pitch"]+.361)
            for i,(z,w) in enumerate(bank):
                # Leave niches for the mechanical clock, licence display and desk.
                high=floor.key=="street"
                floor.cut(f"{r['id']}_{face}_{i}",face,r["id"],z,
                          2.62 if high else .965,w,1.01 if high else 1.917)


def suites(p, shaft, hinge):
    half,deep=p["width"]/2-.30,p["depth"]-.30
    for i in range(1,p["levels"]):
        key="suite_"+str(i)
        smoke=key+"_stair"
        rise=3.785 if i==1 else (3.463 if i+1==p["levels"] else 3.618)
        f=Storey(p,key,rise)
        f.room(key,"office" if i%2 else "plan_room",[-half,shaft,half,-.30],False)
        f.room(smoke,"private_stair",[-half,-deep,half,shaft-.17],False)
        f.wall("smoke","front",0,shaft,half*2,.17)
        f.cut(key+"_latch","smoke",smoke,hinge,0,1.14,2.26,"door","sealed",key)
        for j,(u,w) in enumerate(p["axes"]):
            h=2.08 if i==1 else 1.827
            f.cut(f"{key}_upper_{j}","front",key,u,.81,w*(1.0 if i==1 else .87),h)
            if "rear" not in p["party"] and j%2==0:
                f.cut(f"{key}_alley_{j}","rear",smoke,u,1.05,w*.833,1.631)
        side_lights(p,f)
    p["stairs"]=[dict(id="shaft",floors=[f["id"] for f in p["floors"]],state="sealed",
                      rect=[hinge-1.135,-deep+.042,hinge+1.135,shaft-.209])]


def plan(frame,brief):
    require(frame["parcel_id"]==brief["parcel"] and frame["proposal"]["family"]=="counting_house"
            and set(brief)<={"id","title","parcel","seed","trade","history","fit","credential","pitch"}
            and re.fullmatch("[A-Za-z][A-Za-z &'.-]{2,25}",brief["title"]), "invalid office commission")
    trade=brief["trade"]
    a=frame["proposal"]["proposed_access"]
    e=frame["entry"]
    require(trade in USES and a in ("partial","conditional") and e and e["kind"]=="slab"
            and e["landing_m"]==0 and e["standard_slope"],"public office requires a graded entry")
    require((a=="conditional")==("credential" in brief),"wrong claim authority")
    w,d=frame["width"],frame["depth"]
    require(6.73<=w<=36 and (11.68<=d<=46 or (7.94<=d<11.68 and w>=14.08 and e["offset_m"]>2.1)) and 3<=frame["proposal"]["proposed_storeys"]<=8,
            "office section requires an alternative plan")
    pitch=brief.get("pitch",2.676 if trade in ("pensions","leases") else 3.064)
    require(type(pitch) in (float,int) and 2.41<=pitch<=3.404,"office bay pitch")
    p={k:deepcopy(frame[k]) for k in ("site","origin","yaw","parcel_id","survey_sha256","width","depth","radius")}
    party={r["wall"]:r["owner"] for r in frame["party_walls"]
           if r["ground"] and min(r["ground"]["end_gaps_m"])<1.5}
    returns=[face for face,side in (("east","right"),("west","left")) if isinstance(frame["returns"][side],dict)]
    p.update(id=brief["id"],title=brief["title"],seed=brief["seed"],schema="puas/2",fixture=False,
             review_only=True,usage="commercial",archetype="counting_house/1",access=a,trade=trade,
             condition=brief["id"]+"_accounts" if a=="conditional" else "",site_label=USES[trade][0],
             history=brief.get("history",USES[trade][2]),construction="Ashlar portal, masonry spandrels and bronze counter",
             roof="Fire compartment monitor and raised copper coping",party=party,returns=returns,
             wickets=list(DESKS[trade][:2]),rear_drop=[round(frame["origin"][1]-y,4)
                 for y in frame["grade"]["corners_y_m"][2:]],
             levels=frame["proposal"]["proposed_storeys"],foundation=round(frame["grade"]["floor_clearance_m"][1]+.367,3),
             rooms=[],volumes=[],floors=[],openings=[],walls=[],fixtures=[],searches=[],objectives=[],
             overrides={},pitch=pitch,axes=grid(-w/2+.274,w/2-.274,pitch),loot_table="office_desk")
    if a=="conditional":
        p["credential"]=deepcopy(brief["credential"])
    return p


def divide(p,entry):
    """Solve cut positions before drawing walls. Reserve one clear route past the counter."""
    width,depth=p["width"],p["depth"]
    w,d=width/2-.3,depth-.30
    broad = width>=10.3 or depth<18.5
    p["section"]="cross" if broad else "through"
    p["queue"]=1 if entry["offset_m"]>=0 else -1
    rise=4.687 if p["trade"] in ("leases","freight") else 4.456
    f=Storey(p,"street",rise)
    service=min(4.96,max(2.555,depth*.174))
    shaft=round(-d+service+.17,5)
    bank=round(max(shaft+(4.144 if broad else 8.275),-min(10.644,.44*depth)),4)
    if depth<11.68:
        # Cross the three suites parallel to the street. Clerks have their
        # own front lights and the fire stairs occupy the full back wall.
        p["section"]="row"
        shaft=round(-d+2.358,5)
        vault=-w+3.291
        public=vault+4.012
        f.room("lobby","banking_hall",[public,shaft,w,-.30])
        f.room("clerks","office",[vault,shaft,public-.17,-.30])
        f.room("files","records",[-w,shaft,vault-.17,-.30])
        f.room("riser","private_stair",[-w,-d,w,shaft-.17],False)
        for run,x in (("public",public),("vault",vault)):
            f.wall(run,"east",x,(shaft-.30)/2,-shaft-.30,.17)
        f.wall("fire","front",0,shaft,2*w,.17)
        f.cut("office","public","clerks",shaft+1.012,0,1.362,2.3,"passage","open","lobby")
        f.cut("filing","vault","files",-1.343,0,1.322,2.306,"passage","open","clerks")
        f.cut("private","fire","riser",-w+1.427,0,1.152,2.335,"door","sealed","files")
        f.cut("fees","front","clerks",(vault+public-.17)/2,.778,1.82,2.556)
        f.cut("safe","front","files",(-w+vault-.17)/2,1.22,1.452,1.926)
        street(p,f,entry)
        side_lights(p,f)
        suites(p,shaft,-w+1.427)
        return
    require(-bank>=4.707,"no public circulation in front of ledger")
    f.room("lobby","banking_hall",[-w,bank,w,-.3])
    street(p,f,entry)
    f.wall("public","front",0,bank,2*w,.17)
    f.wall("fire","front",0,shaft,2*w,.17)
    f.room("riser","private_stair",[-w,-d,w,shaft-.17],False)
    if broad:
        divide_at=round(w-min(6.92,max(3.536,(width-.77)*.413)),4)
        f.room("clerks","office",[-w,shaft,divide_at-.17,bank-.17])
        f.room("files","records",[divide_at,shaft,w,bank-.17])
        f.wall("vault","east",divide_at,(bank-.17+shaft)/2,bank-.17-shaft,.17)
        f.cut("office","public","clerks",max(-w+2.291,divide_at-1.427),0,1.438,2.36,"passage","open","lobby")
        f.cut("filing","vault","clerks",(shaft+bank-.17)*.5,0,1.43,2.297,"passage","open","files")
        hinge=divide_at+1.294
        if divide_at+w>7.345:
            f.cut("service","public","clerks",-w+2.54,1.132,2.715,1.174,src="lobby")
    else:
        middle=round(shaft+(bank-shaft)*.49,5)
        f.room("clerks","office",[-w,middle,w,bank-.17])
        f.room("files","records",[-w,shaft,w,middle-.17])
        f.wall("vault","front",0,middle,2*w,.17)
        # Enter between the desk chair and the sample bench. In a short
        # through suite the old left-hand door faced the back of the chair.
        arrival=p["queue"]*(w-1.363)
        if p["queue"]<0 and bank-.17-middle<4.91:
            arrival=-w+3.251
        f.cut("office","public","clerks",arrival,0,1.465,2.322,"passage","open","lobby")
        f.cut("filing","vault","files",.372,0,1.492,2.305,"passage","open","clerks")
        hinge=-.147
    f.cut("private","fire","riser",hinge,0,1.152,2.335,"door","sealed","files")
    if "rear" not in p["party"]:
        for i,(x,wid) in enumerate(p["axes"][::2]):
            f.cut("vent_"+str(i),"rear","riser",x,1.478,wid*.853,1.704)
    side_lights(p,f)
    suites(p,shaft,hinge)


def lighting(room, warm=False):
    l,b,r,f=room.rect
    nx,nz=max(1,ceil((r-l)/4.562)),max(1,ceil((f-b)/4.562))
    for i in range(nx):
        for j in range(nz):
            room.light(l+(i+.5)*(r-l)/nx,b+(j+.5)*(f-b)/nz,
                       warm=warm and j%2==0,shadow=(i==nx//2 and j==nz//2))


def counter(p,hall):
    l,b,r,f=hall.rect
    q=p["queue"]
    cx=(l+r)*.5-q*min((r-l)*.119,max(0,(r-l)*.5-2.672))
    cz=max(-4.568,b*.513)
    desk=hall.add("claims_window","joinery/cashiers",cx,cz,kind="desk",solid=("wood",3.957,2.141,.916))
    desk.update(terminal=[.113,1.36,.151],operator=[cx+.113,cz+1.517])
    if cz-b>1.97 and p["section"]!="row":
        for i in range(2):
            hall.add("scribe_"+str(i),"valley_props/chair",cx-.859+1.732*i,cz-1.158,167+21*i,
                     solid=("wood",.534,.982,.598,-.008))
    # Keep the door jamb and inside turning circle free. Seat groups face
    # the counter, and the side opposite the queue holds the day's calls.
    spare=r-abs(cx)-2.14
    if spare>1.427 and p["section"]!="row":
        for j in range(max(1,int((-b-.85)/2.47))):
            hall.add("bench_"+str(j),"valley_props/bench",-q*(r-.428),-1.61-2.47*j,q*90,
                     solid=("wood",1.8,.87,.568,-.018))
    if p["section"]!="row" and -b>6.04:
        # Waiting at the intake hatch, well away from the public passage.
        seat_x=l+2.526 if p["section"]=="cross" else -q*(r-1.865)
        if abs(seat_x-next(o for o in p["openings"] if o["id"]=="office")["at"][0])>2.1 and cz-b>3.655:
            hall.add("visitors","valley_props/bench",seat_x,b+.51,0,
                     solid=("wood",1.8,.87,.568,-.018))
    if r>7.1 and p["section"]!="row":
        for side in (-1,1):
            for j in range(min(2,int((r-5.994)/2.432))):
                if side<0 and cz-b>3.655 and abs(-5.984-2.432*j-(l+2.526))<2.4:
                    continue
                hall.add(f"queue_{side}_{j}","valley_props/bench",side*(5.984+2.432*j),b+1.022,0,
                         solid=("wood",1.8,.87,.568,-.018))
    hall.add("clock","lunch_room/wall_clock",q*(r-.034),b*.627,-90*q,y=2.051)
    left,right,first,second,last=DESKS[p["trade"]]
    hall.post("orders",l+.012 if q>0 else r-.012,-1.588 if p["section"]=="row" else b*.506,q*90,y=1.799,label=p["site_label"],
              cards=[[str(10+(p["seed"]+i)%88),word,state] for i,(word,state) in enumerate(
                  ((USES[p["trade"]][1],left),(first,"CALL"),(second,right),(last,"4 PM")))])
    hall.add("docket","valley_props/torn_shipping_envelope",cx+.696,cz+.885,13,y=.004)
    # Public tariff and witness desk. The passage to the records room
    # stays free on the entrance side, including at the widest corner bays.
    if -b>7.895 and r>4.359 and p["section"]!="row":
        x=l+2.741 if p["section"]=="cross" else -q*(r-2.389)
        if cz-b<=3.655:
            x=l+2.689
            book=hall.add("witness","valley_props/shopbench",x,b+.614,0,solid=("wood",2.45,.90,.82))
            put(book,"homestead/loose_pages",.075,.900,.154,7)
            put(book,"valley_props/torn_shipping_envelope",.613,.901,-.054,18)
        elif p["section"]=="through":
            hall.post("tariff",x,b+.012,y=1.719,label="SAMPLES    /    SCALES" if p["trade"]=="assay" else "SERVICE    /    PAYMENT",
                      cards=[[str(30+i),u,"SEALED"] for i,u in enumerate(("GRAIN","TEA","SALT","SUGAR"))])
    lighting(hall,True)


def front_office(p,office):
    l,b,r,f=office.rect
    x=(l+r)/2
    desk=office.add("ledger","kit/office_desk",x,b+.623,0,solid=("metal",2,.7875,.9472))
    put(desk,"homestead/loose_pages",-.193,.7875,.116,8)
    put(desk,"valley_props/portable_radio",.749,.788,-.272,-8)
    office.add("chair","valley_props/chair",x-.341,b+1.741,141,solid=("wood",.534,.982,.598,-.008))
    office.post("file",x,b+.01,y=1.782,label=USES[p["trade"]][1]+"   /   OPEN",
                cards=[["BAY "+str(i+1),"HOLD","FILES"] for i in range(4)])
    lighting(office)


def fit_office(p,office):
    l,b,r,f=office.rect
    if p["section"]=="row":
        return front_office(p,office)
    z=(b+f)*.5
    desk=office.add("ledger","kit/office_desk",l+.649,z,90,solid=("metal",2,.7875,.9472))
    if p["trade"]=="assay":
        put(desk,"homestead/loose_pages",-.19,.7875,.149,-8)
        for i in range(3):
            put(desk,"merchants/paper_bag",.407+.216*i,.7875,-.222+.11*(i%2),-4+i*6)
        put(desk,"valley_props/torn_shipping_envelope",.581,.79,.256,17)
    elif p["trade"]=="pensions":
        put(desk,"homestead/loose_pages",.133,.7875,.2,21)
        put(desk,"valley_props/torn_shipping_envelope",.694,.79,.171,-11)
        put(desk,"valley_props/chipped_ceramic_mug",.815,.7875,-.214,-131)
    else:
        put(desk,"homestead/loose_pages",-.096,.7875,.085,9)
        put(desk,"valley_props/chipped_ceramic_mug",-.634,.7875,.259,-19)
        put(desk,"valley_props/portable_radio",.681,.788,-.236,8)
    office.add("seat","valley_props/chair",l+1.836,z+.521,-87,
               solid=("wood",.534,.982,.598,-.008))
    office.post("ledger_notice",l+.012,z,90,y=1.878,label=USES[p["trade"]][1]+"   /   OPEN",
                cards=[[str(p["seed"]%173+j),"TALLY",v] for j,v in enumerate(("HOLD","DUE","VOID","IN"))])
    door=next(o for o in p["openings"] if o["id"]=="filing")
    # Use one fitted work bay per three metres. A long clerks' room
    # contains separate survey, filing and intake stations.
    if r-l>10.56:
        for i in range(int((r-l-3.53)/3.276)):
            u=l+3.64+3.276*i
            if i%3==0:
                desk=office.add(f"posting_{i}","valley_props/shopbench",u,b+.603,0,solid=("wood",2.45,.90,.82))
                put(desk,"homestead/loose_pages",.264,.900,.139,9)
                if p["trade"]=="assay":
                    put(desk,"merchants/paper_bag",.944,.90,-.189,13)
                    desk["instrument"]="spring_scale"
                else:
                    put(desk,"valley_props/torn_shipping_envelope",-.592,.901,-.055,-19)
                office.add(f"typist_{i}","valley_props/chair",u-.309,b+1.55,187,
                           solid=("wood",.534,.982,.598,-.008))
                weighing=p["trade"]=="assay"
                office.post(f"casebook_{i}",u,b+.011,y=1.783,label="WEIGH    /    ORE" if weighing else "TITLE    /    DISTRICT "+str(i+2),
                            cards=[[str(p["seed"]%37+j+i),"TARE" if weighing else "LOT",str(j*11+124)] for j in range(4)])
            elif i%3==1:
                rack=office.add(f"bay_{i}","valley_props/shelf_metal",u,b+.437,
                                solid=("metal",1.964,2,.627))
                put(rack,"merchants/supply_carton",.325,1.9435,.016,-5)
                put(rack,"merchants/supply_carton",-.285,1.9435,.006,11)
            else:
                for side in (-1,1):
                    office.add(f"cases_{i}_{side}","valley_props/steel_locker"+("_damaged" if side>0 else ""),
                               u+side*.497,b+.421,solid=("metal",.9,1.95,.582,.041))
        count=0
    else:
        count=max(0,int((r-l-4.131)/1.18))
    for i in range(count):
        u=l+1.867+i*1.079
        # In a through suite the vault is directly behind the clerks.
        # Preserve the full opening plus the casing and a hand's clearance.
        if p["section"]=="through" and abs(u-door["at"][0]) < .45+door["width"]/2+.191:
            continue
        office.add("safes_"+str(i),"valley_props/steel_locker",u,b+.426,
                   solid=("metal",.9,1.95,.582,.041))
    if p["section"]=="through" and r>4.225:
        # Instruments at the measuring bench travel with the physical assembly.
        scale=office.add("sample_desk","valley_props/shopbench",r-.546,z,-90,
                         solid=("wood",2.45,.90,.82))
        put(scale,"homestead/loose_pages",.739,.90,-.048,13)
        office.post("docket_copy",r-.009,z,-90,y=1.724,label="BOND    /    INTAKE",
                    cards=[[str(i+41),"LOT "+str(i+197),"TARE"] for i in range(4)])
    if f-b>7.519:
        office.add("waiting","valley_props/bench",l+.44,b+1.211,90,solid=("wood",1.8,.87,.568,-.018))
        office.add("drawing","homestead/sorrel",l+.065,b+1.201,90,y=1.861)
    if p["trade"]=="exchange" and r-l>6.36 and f-b>6.17:
        office.add("client","parlor/mid_century_lounge_chair",l+3.312,z+.798,102,
                   solid=("wood",.862,1.045,.896))
        office.add("bag","valley_props/suitcase",l+3.029,z-.297,-72,
                   solid=("wood",.468,.962,.272))
    if p["trade"]=="pensions" and p["section"]=="cross" and 7.6<r-l<10.56 and f-b>8.95:
        # An interview desk faces the claimants, clear of the records
        # passage and the chair at the public clerk's window.
        x=l+3.567
        a=office.add("witnesses","valley_props/shopbench",x,b+3.082,0,solid=("wood",2.45,.90,.82))
        put(a,"homestead/loose_pages",.218,.9,.071,7)
        put(a,"valley_props/torn_shipping_envelope",-.741,.901,-.128,-23)
        put(a,"valley_props/portable_radio",.856,.901,-.197,17)
        office.add("interviewer","valley_props/chair",x+.271,b+2.239,-6,solid=("wood",.534,.982,.598,-.008))
        for s in (-1,1):
            office.add("witness_"+str(s),"parlor/mid_century_lounge_chair",x+.626*s,b+4.246,180+s*6,
                       solid=("wood",.862,1.045,.896))
    lighting(office)


def records(p,files):
    l,b,r,f=files.rect
    count=max(1,int((f-b-.61)/2.28))
    for side in ([1] if p["section"]=="row" else range(1+(p["section"]=="through"))):
        for j in range(count):
            z=f-(j+.5)*(f-b)/count
            rack=files.add("cartons" if side+j==0 else f"rack_{side}_{j}","valley_props/shelf_metal",
                           l+.421 if side else r-.421,z,-90+side*180,solid=("metal",1.964,2,.627))
            for k in range(1+(j+p["seed"]+side)%2):
                put(rack,"merchants/supply_carton",.447-.817*k,1.9435,.017,3-6*k)
    if p["section"]=="cross":
        for j in range(max(0,int((r-l-2.101)/1.16))):
            files.add("file_"+str(j),"valley_props/steel_locker",l+.818+j*1.087,f-.445,
                      180,solid=("metal",.9,1.95,.582,.041))
    files.add("returns","valley_props/papers_caught_against_obstacles",r-1.338,f-1.392,22,y=.004)
    lighting(files)


def program(frame,brief):
    p=plan(frame,brief)
    divide(p,frame["entry"])
    rooms={r["id"]:LevelRoom(p,r) for r in p["rooms"] if r["reachable"]}
    counter(p,rooms["lobby"])
    fit_office(p,rooms["clerks"])
    records(p,rooms["files"])
    return check_desks(p)


def views(p):
    w,d,x=p["width"]/2,p["depth"],p["portal_at"]
    h=sum(f["height"] for f in p["floors"])
    q=p["queue"]
    cx,_,cz=next(f["at"] for f in p["fixtures"] if f["id"]=="claims_window")
    a,b,c,f=[next(r["rect"] for r in p["rooms"] if r["id"]==n) for n in ("lobby","clerks","files","riser")]
    rear=-sum(p["rear_drop"])/2
    reach=max(2*w,h+2.14)*1.034
    length=p["aprons"][0]["length"]
    drop=p["aprons"][0]["drop"]
    poses={
        "street":[q*(w+reach*.623),1.54-drop,reach*.632,0,h*.39,-1.19,68],
        "front":[.45,1.6-drop,reach,0,h*.377,-.2,63],
        "approach":[x-q*2.59,1.6-drop,length+1.249,x,1.771,.016,68],
        "threshold":[x,1.639-drop*.63,min(2.47,length+.25),x,1.737,.023,72],
        "rear":[1.953,rear+2.418,-d-reach,0,h*.373,-d,65],
        "east":[w+max(h+3,d)*1.032,h*.673,-d*.323,w,h*.444,-d*.5,65],
        "west":[-w-max(h+3,d)*1.032,h*.69,-d*.663,-w,h*.444,-d*.5,65],
        "roof":[w+.782,h+max(d,2*w)*.937,1.264,0,h,-d*.46,64],
        "portal":[x-q*.39,2.016,1.549,x,2.796,.116,71],
        "lobby":[x,1.613,-1.523,cx,1.35,cz,72],
        "counter":[cx+.621,1.558,cz+1.219,cx-.275,1.346,cz+.136,66],
        "drawers":[cx-.477,1.326,cz-1.081,cx+.37,.726,cz-.29,64],
        "clerks":[b[2]-1.012,1.58,b[3]-1.024,b[0]+.581,1.191,(b[1]+b[3])*.5,69],
        "ledger":[b[0]+2.293,1.423,(b[1]+b[3])*.5-.831,b[0]+.592,1.108,(b[1]+b[3])*.5,67],
        "files":[c[0]+min(1.372,(c[2]-c[0])*.48),1.619,c[1]+.89,c[2]-.688,1.16,c[3]-.92,71],
    }
    if p["section"]=="row":
        poses["ledger"]=[b[0]+1.427,1.53,b[3]-1.326,b[0]+1.839,1.214,b[1]+.412,63]
        poses["files"]=[c[2]-.763,1.554,c[1]+.741,c[0]+.396,1.233,c[3]-1.281,67]
    if p["condition"]:
        rx=next(o["reader"][0] for o in p["openings"] if o["id"]=="shop")
        poses["reader"]=[rx+.375*q,1.469,.951,rx,1.336,.227,51]
    if "rear" not in p["party"] and max(p["rear_drop"])>.81:
        s=1 if p["rear_drop"][0]>=p["rear_drop"][1] else -1
        poses["drain"]=[s*(w-2.102),1.356-max(p["rear_drop"]),-d-2.449,
                        s*(w-.338),-.426,-d-.112,65]
    for o in p["fixtures"]:
        if o["id"]=="sample_desk":
            a,_,z=o["at"]
            poses["sample"]=[a-1.561,1.542,z+.174,a,1.203,z-.118,62]
        if o["id"]=="witnesses":
            a,_,z=o["at"]
            poses["interview"]=[a+2.45,1.622,z+2.097,a,1.107,z,65]
        if o["id"]=="posting_0":
            a,_,z=o["at"]
            poses["deeds"]=[a+2.205,1.675,z+1.95,a+.539,1.084,z,63]
            if o.get("instrument"):
                poses["assay"]=[a-.825,1.58,z+1.165,a-.473,1.201,z,58]
    return poses
