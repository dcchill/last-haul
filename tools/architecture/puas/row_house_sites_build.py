"""Pitched Richmond house roofs, turned stoop rails and residential shell fittings."""
from math import atan2, ceil, hypot, pi, radians
from city_build import (SIDES,X,Y,Z,V,beam,bend,box,group,lathe,lettering,local,ring,rod,
                        rx,ry,rz,section,solid,stock)
from row_house_build import wall,chimney,wash_stand,wc,shower
from row_house_joinery import bolts,washstand
from neighborhood_hall_build import floor
from counter_sites_build import old_steps,slab
from trade_interiors import flight


def boards(p):
    w,d=p["width"]*.5,p["depth"]
    rise=p["floors"][0]["height"]
    high=rise+p["floors"][1]["height"]
    low=max(p["row"]["grade"]["floor_clearance_m"])+.337
    group("Grade")
    stock("brick",(0,-low*.5-.007,-d/2),(2*w,low,d),collision="concrete")
    group("Interiors")
    stock("wood",(0,-.003,-d/2),(2*w-.211,.009,d-.211))
    floor(p,high,-w+.05,w-.05,-d+.05,-.05)
    if p["access"]=="inaccessible":
        floor(p,rise,-w+.05,w-.05,-d+.05,-.05)
        # Closed houses retain drapes, rails and a lining to conceal vacant rooms.
        for o in p["openings"]:
            if o["kind"]!="window":
                continue
            x,y,z=o["at"]
            s=1 if o["wall"]=="front" else -1
            box("linen",(x,y+o["height"]*.5,z-s*.477),(o["width"]+.123,o["height"]+.117,.061))
        return
    a,end,b,_=p["stairs"][0]["rect"]
    lo=a if a>-w+.32 else -w+.05
    hi=b if b<w-.32 else w-.05
    for left,right in ((-w+.05,lo),(hi,w-.05)):
        if right-left>.01:
            floor(p,rise,left,right,-d+.05,-.05)
    floor(p,rise,lo,hi,-d+.05,end)
    floor(p,rise,lo,hi,-3.954,-.05)
    box("walnut",((lo+hi)*.5,rise-.157,-3.913),(hi-lo,.313,.083),.004)
    for r in p["rooms"]:
        if r["id"] not in ("kitchen","bath"):
            continue
        l,c,e,f=r["rect"]
        tile=r["floor"]=="upper"
        stock("tile" if tile else "checkers",((l+e)*.5,(rise if tile else 0)+.004,(c+f)*.5),
              (e-l,.008,f-c))
    flight(p)


def entrance(p):
    door=next(o for o in p["openings"] if o["id"]=="entry")
    info=p["row"]
    grade=dict(p,counter=info)
    if p["access"]=="inaccessible":
        old_steps(grade,door)
    else:
        slab(grade,door)
    group("Porch")
    color=info["paint"]
    with local((door["u"],0,0)):
        if p["aprons"]:
            a=p["aprons"][0]
            d,h=a["length"],a["drop"]
            for sign in SIDES:
                x=sign*(a["span"]/2-.076)
                for j in range(ceil(d/.161)):
                    t=(j+.5)/ceil(d/.161)
                    z=t*d
                    y=-t*h
                    if j%6:
                        rod("cast",(x,y+.117,z),(x,y+.916,z),.013,8)
                        ring("cast",(x,y+.683,z),X,.067,.008,16)
                    else:
                        lathe("cast",(x,y,z),Y,[(-.046,.066),(.067,.061),(.097,.045),(.145,.03),
                              (.843,.031),(.911,.052),(.977,.034),(1.014,.052),(1.07,.018)],14)
                for y in (.127,.914):
                    rod("cast",(x,y,.042),(x,y-h,d-.031),.029,14)
                rod("gilt",(x,.945,.042),(x,.945-h,d-.031),.014,10)
                for i in range(ceil(d/.381)):
                    t=(i+.5)/ceil(d/.381)
                    solid("metal",(x,.462-h*t,t*d),(.053,.932,d/ceil(d/.381)))
        for s in SIDES:
            x=s*(door["width"]*.5+.153)
            box(color,(x,1.217,.046),(.204,2.434,.109),.005)
            for j in (-1,0,1):
                rod("cream",(x+.047*j,.224,.114),(x+.047*j,2.114,.114),.017,10)
            for y in (.146,2.149):
                box("cream",(x,y,.071),(.256,.165,.171),.005)
        # The pediment hangs from wall consoles. No post through the public ramp.
        for s in SIDES:
            x=s*.698
            beam("walnut",(x,2.152,.049),(x,2.659,.656),.079,.091,.004)
            box("cream",(x,2.65,.341),(.144,.128,.747),.005)
            box(color,(s*.4535,3.003,.38),(1.002,.088,.839),.005,rz(-s*atan2(.351,.907)))
        box("cream",(0,2.738,.371),(1.865,.098,.829),.006)
        section("cream",[(-.879,2.79),(.879,2.79),(0,3.144)],(0,0,.37),.712)
        box(color,(0,2.432,.075),(1.119,.218,.161),.006)
        lettering("gilt",p["title"].upper(),(0,2.437,.157),.921,.087,"Serif",.008)
        box("cast",(0,2.671,.424),(.271,.055,.273),.005)
        box("opal",(0,2.629,.424),(.197,.055,.181),.012)


def roof(p):
    w,d=p["width"]/2,p["depth"]
    high=sum(q["height"] for q in p["floors"])
    rise=min(d*.142,2.113)
    ridge=-d*.481
    group("Roof")
    for sign in SIDES:
        section("brick",[(0,0),(0,.185),(ridge,rise+.151),(-d,.186),(-d,0)],
                (sign*(w-.084),high,0),.169,ry(-pi/2))
    for z,sign in ((.271,1),(-d-.043,-1)):
        angle=rx(atan2(sign*rise,abs(z-ridge)))
        stock("roof",(0,high+.174+rise*.5,(z+ridge)/2),(2*w+.128,.172,hypot(z-ridge,rise)),.004,angle)
        n=ceil(w*2/.541)
        for i in range(n):
            x=(i+.5-n*.5)*(2*w-.081)/n
            beam("steel",(x,high+.272,z),(x,high+.272+rise,ridge),.02,.041)
        for s in SIDES:
            beam("cast",(s*w,high+.083,z),(s*w,high+.083+rise,ridge),.113,.186)
        plane=0 if sign>0 else -d
        for height,span,h in ((-.184,.097,.161),(-.062,.147,.071),(.036,.174,.078)):
            box("cream",(0,high+height,plane+sign*(span*.5-.061)),(2*w+.036,h,span),.005)
        if sign>0:
            count=ceil(2*w/.148)
            for i in range(count):
                box("cream",((i+.5-count*.5)*(2*w-.115)/count,high-.172,.061),
                    (.084,.122,.088),.003)
            x=-(p["row"]["hand"] or 1)*(w-.126)
            rod("cast",(-w,high+.101,.342),(w,high+.101,.342),.081,16)
            bend("cast",[(x,high+.116,.342),(x,high-.211,.342),(x,high-.388,.099),
                         (x,-.152,.099),(x,-.302,.244)],.058,.079)
            for i in range(5):
                y=.271+1.316*i
                box("steel",(x,y,.039),(.117,.047,.103),.003)
                ring("steel",(x,y,.099),Y,.061,.011)
    rod("cast",(-w-.049,high+rise+.241,ridge),(w+.049,high+rise+.241,ridge),.104,20)
    chimney((w-.439)*(p["row"]["hand"] or -1),high,ridge-.515,.583,.743,rise+.795)


def build(p):
    for r in p["walls"]:
        wall(p,r)
    boards(p)
    entrance(p)
    roof(p)
    for f in p["joinery"]:
        with local(f["at"],ry(radians(f["yaw"]))):
            key=f["id"]
            if key in ("wc","shower","basin"):
                {"wc":wc,"shower":shower,"basin":wash_stand}[key](0)
                if key=="basin":
                    box("plaster",(0,1.375,-.302),(1.632,1.743,.024),.003)
            else:
                {"bolts":bolts,"washstand":washstand,"washstand_bath":washstand}[key]()
            solid(f["surface"],f["center"],f["size"])
