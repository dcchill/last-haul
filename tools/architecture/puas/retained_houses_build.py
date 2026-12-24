"""Two-storey split street blocks on N 17th and N 19th."""
from math import ceil,pi,radians
from city_build import (SIDES,X,Y,Z,beam,bend,box,group,lathe,lettering,local,
                        ring,rod,rx,ry,rz,section,solid,stock)
from neighborhood_hall_build import floor
from neighborhood_hall_furnish_build import archive, council, seat
from neighborhood_hall_sites_build import approach, catalogue, gable, rostrum
from office_slab_sites_build import directory
from retained_blocks_build import documents, vent
from row_house_build import wall as house_wall, wc, shower
from row_house_sites_build import roof as house_roof, entrance
from row_house_joinery import bolts,washstand
from trade_interiors import flight,wash_stand


def service(p):
    """Two disconnected levels meet against a continuous return wall.
    Only the public survey rectangle carries the first floor. The rear
    extension is deliberately inaccessible below the landing slab.
    """
    s=p["slope"]
    w,d=p["width"]/2,p["depth"]
    rise=p["floors"][1]["y"]
    high=rise+p["floors"][1]["height"]
    full=s["full"]
    low=-max(s["grade"]["floor_clearance_m"])-.437
    group("Grade")
    stock("brick",(0,low/2-.005,-d/2),(2*w,-low-.01,d),collision="concrete")
    stock("wood",(0,-.004,-d/2),(2*w-.156,.012,d-.144))
    stock("brick",(0,(rise-.30+low)*.5,-(full+d)*.5),(2*w,rise-.30-low,full-d),collision="concrete")
    l,end,r,start=p["stairs"][0]["rect"]
    # Header over the bottom treads. Preserve at least 2.1 m headroom
    # between a tread and the header at the upper front room.
    floor(p,high,-w+.048,w-.048,-full+.048,-.048)
    x1,x2=(l,w-.048) if s["side"]>0 else (-w+.048,r)
    floor(p,rise,-w+.048 if l>0 else r,l if l>0 else w-.048,-full+.048,-.048)
    floor(p,rise,x1,x2,-full+.048,end)
    floor(p,rise,x1,x2,s["header"],-.048)
    box("walnut",((x1+x2)/2,rise-.147,s["header"]+.051),(x2-x1,.33,.109),.004)
    for level in p["rooms"]:
        if level["id"] in ("bath","kitchen"):
            a,b,c,e=level["rect"]
            bath=level["floor"]=="upper"
            stock("tile" if bath else "checkers",((a+c)*.5,(rise if bath else 0)+.004,(b+e)*.5),(c-a,.008,e-b))
    if "rear" not in p["party"]:
        group("Returns")
        with local((0,0,-full),ry(pi)):
            box("granite",(0,rise-.226,.037),(w*2,.238,.146),.006)
            for sign in SIDES:
                u=sign*w*.515
                vent(u,rise-1.012,min(1.467,w*.375))
                u=sign*(w-.157)
                rod("cast",(u,-.69,.089),(u,high+.014,.089),.064,14)
                for y in (.351,rise-.131,rise+.147,high-.339):
                    ring("steel",(u,y,.089),Y,.067,.014,16)
                    box("cast",(u,y,.036),(.183,.053,.071))
    for sign,face in ((-1,"west"),(1,"east")):
        if face in p["party"]:
            continue
        length=full-d
        with local((sign*w,0,-(d+full)*.5),ry(sign*pi/2)):
            box("granite",(0,rise-.214,.03),(length,.227,.131))
            for j in range(ceil(length/3.817)):
                x=(j+.5)*length/ceil(length/3.817)-length*.5
                box("umber_stone",(x,(rise-.38+low)*.5,.029),(.216,rise-.38-low,.143),.002)
                if j%2:
                    vent(x+.819,rise-.938,1.195)
    flight(p)


def reading_roof(p,y):
    """The paper exchange occupied a converted bindery. A membrane and
    capped returns sit behind the deeper lettered front parapet.
    """
    group("Roof")
    w,d=p["width"]*.5,p["slope"]["full"]
    stock("roof",(0,y+.017,-d*.5),(2*w-.074,.041,d-.076),.003,collision="concrete")
    for i in range(1,ceil(d/1.178)):
        box("soot",(0,y+.04,-i*d/ceil(d/1.178)),(w*2-.31,.009,.064))
    for side in SIDES:
        x=side*(w-.104)
        stock("brick",(x,y+.191,-d*.5),(.208,.416,d),collision="concrete")
        box("granite",(x,y+.434,-d*.5),(.227,.081,d+.012),.006)
        for z in (-1.219,-d+1.38):
            u=side*(w-.819)
            box("cast",(u,y+.086,z),(.739,.099,.787),.009)
            lathe("steel",(u,y+.123,z),Y,[(0,.297),(.047,.298),(.077,.216),(.39,.212),(.463,.246)],26)
            for h in (.307,.389,.475,.559):
                ring("cast",(u,y+h,z),Y,.221,.013,26)
            for j in (-1,1):
                rod("cast",(u+j*.189,y+.537,z),(u+j*.189,y+.697,z),.023,12)
            lathe("pine",(u,y+.644,z),Y,[(0,.311),(.021,.349),(.053,.351),(.141,.209),(.211,.012)],26)
    stock("brick",(0,y+.162,.104-d),(2*w-.416,.366,.208),collision="concrete")
    box("granite",(0,y+.382,.104-d),(2*w-.411,.077,.261),.006)
    stock("brick",(0,y+.413,-.128),(2*w,.83,.257),collision="concrete")
    for h,t,m in ((-.154,.092,"granite"),(.061,.074,"redstone"),(.737,.081,"redstone"),(.884,.128,"granite")):
        box(m,(0,y+h,-.071),(w*2+.011,t,.413),.007)
    for side in SIDES:
        for x in (w-.287,.508):
            box("brick",(side*x,y+.491,-.077),(.394,.989,.322),.005)
            box("granite",(side*x,y+.991,-.057),(.453,.123,.429),.006)
        # A small corbel and fluted block sit on the centre web between
        # each pair of reading lights.
        box("granite",(side*2.35,y-.389,.092),(3.254,.151,.203),.004)
        rod("cast",(side*2.35,y-.479,.04),(side*2.35,y-.231,.04),.043,10)
        for i in range(4):
            box("granite",(side*2.35+.051*(i-1.5),y-.247,.089),(.038,.12,.073),.004)
    box("pine",(0,y+.399,.086),(6.457,.593,.113),.006)
    for sign in SIDES:
        rod("gilt",(-3.172,y+.399+sign*.253,.147),(3.172,y+.399+sign*.253,.147),.011,10)
        for row in SIDES:
            rod("gilt",(sign*3.129,y+.399+row*.181,.138),(sign*3.129,y+.399+row*.181,.175),.022,6)
    lettering("cream",p["title"].upper(),(0,y+.408,.148),5.774,.286,"Serif",.008)


def buildings(p):
    name=p["title"].upper()
    rise=p["floors"][1]["y"]
    height=rise+p["floors"][1]["height"]
    s=p["slope"]
    w,d=p["width"]/2,s["full"]
    for r in p["walls"]:
        house_wall(p,r)
    service(p)
    o=next(o for o in p["openings"] if o["id"]=="entry")
    if s["house"]:
        entrance(p)
        house_roof(dict(p,depth=d))
        group("DoorTrim")
        with local(o["reader"]):
            box("umber",(0,0,-.053),(.251,.462,.151),.006)
            box("gilt",(0,0,.021),(.231,.433,.014),.004)
            box("pine",(0,.123,.034),(.213,.143,.017),.004)
            lettering("cream","ROOM",(0,.123,.046),.157,.064,"Sans",.004)
            for i in (-1,0,1):
                for j in range(3):
                    rod("cast",(.062*i,.003-.068*j,.023),(.062*i,.003-.068*j,.06),.027,12)
            rod("steel",(0,.21,-.081),(0,1.107,-.081),.014,14)
    else:
        group("Trim")
        for sign in SIDES:
            u=sign*(w-.188)
            for q in range(3):
                box("cream",(u+.077*(q-1),height*.5,.058),(.064,height,.147),.005)
            for y in (.212,rise-.174,height-.359):
                box("granite",(u,y,.072),(.37,.367,.206),.006)
            u=sign*(w-.474)
            bend("cast",[(u,height,.031),(u,height-.284,.114),(u,-.659,.114),(u,-.773,.269)],.052,.077)
            for j in range(5):
                y=j*1.497+.478
                ring("steel",(u,y,.114),Y,.06,.013,16)
                box("cast",(u,y,.039),(.173,.063,.124),.004)
        box("cream",(0,rise-.045,.061),(2*w,.151,.172),.005)
        approach(p,o)
        if s["relief"]:
            gable(dict(p,depth=d),height)
        else:
            reading_roof(p,height)
        # Punches for service-yard ventilators. The intake is blind above
        # the adjacent roof line at the book exchange.
        for side,label in ((-1,"west"),(1,"east")):
            if label in p["party"]:
                continue
            for i in range(ceil(d/2.85)):
                z=-(i+.5)*d/ceil(d/2.85)
                with local((side*w,0,z),ry(side*pi/2)):
                    for y in (rise-.311,height-.414):
                        box("cast",(0,y,.011),(.231,.283,.029),.004)
                        for k in (-1,0,1):
                            rod("steel",(0,y+.088*k,.003),(0,y+.088*k,.062),.031 if k else .042,6)


def build(p):
    buildings(p)
    t=next(f for f in p["fixtures"] if f["id"]=="directory")
    with local(t["at"],ry(radians(t["yaw"]))):
        directory()
    for item in p["joinery"]:
        with local(item["at"],ry(radians(item["yaw"]))):
            group("Interiors" if p["slope"]["house"] else "HallJoinery")
            key=item["id"]
            if key in ("bolts","washstand","periodicals"):
                {"bolts":bolts,"washstand":washstand,"periodicals":documents}[key]()
            elif key in ("shower","basin","wc"):
                {"shower":shower,"basin":wash_stand,"wc":wc}[key](0)
                if key=="basin":
                    box("plaster",(0,1.374,-.301),(1.642,1.742,.038),.003)
            elif key=="rostrum":
                rostrum(p["hall"])
            elif key.startswith("pew_"):
                seat((p["hall"]["duty"],key))
            elif key=="council":
                council((p["hall"]["duty"],))
            elif p["slope"]["relief"]:
                group("Register")
                archive((p["hall"]["duty"],key))
            else:
                catalogue((p["hall"]["duty"],"shelf" if key.startswith("stack") else key))
            solid(item["surface"],item["center"],item["size"])
