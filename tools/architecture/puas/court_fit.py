"""Survey studies for street apartments with two returns around an open court.

Unregistered design study. The ordinary storey bounding rectangle includes
open air. Only the three plates in each volume are occupied. See the matching
court_fit_build module for the recess through plinth, upper floors and roof.
"""
from math import ceil
import re
from .city_plan import Storey, surveyed, validate
from .plan import require
from .lunch_sites import number

# Dimensions are local metres. F and G are the outer room faces on the two
# sides of a continuous gallery. The service door is in the front face of
# each wing and the centre of its wall faces the open court.
F = -7.904
G = -9.974
BACK = G - .30
WING = 8.326
TURN = 3.312
LANDING = 1.469
TREAD = .282


def basis(frame, brief):
    q = frame["proposal"]
    site = frame["site"]
    way = frame["parcel_id"]
    w,d = frame["width"],frame["depth"]
    require(q["family"]=="court_flats" and q["group"] not in ("Main at 18th","Cary at 13th")
            and frame["review_only"] is True and site["fixture"] is False,
            "use a separate court study outside the pilots")
    require(q["proposed_access"]=="partial" and q["proposed_storeys"]==5 and
            not frame["upper_extension"]["required"] and not frame["upper_extension"]["bridge_review"]
            and not site["reversed"] and d==frame["level_depth_m"]==frame["total_depth_m"]
            and frame["radius"]==0,"different core or foundation required")
    narrow=brief.get("layout")=="narrow"
    if narrow:
        require(set(frame["issues"])=={"undercroft review","secondary mass review"} and
                brief["trade"]=="laundry" and number(w,24.51,28.8) and number(d,31.1,36.5),
                "narrow wing requires a separate rear gallery")
    else:
        require("layout" not in brief and set(frame["issues"]) <= {"undercroft review"},
                "unresolved site issue")
        require(number(w,37.,54.) and number(d,16.50,20.31),"need room for two returns and an open court")
    fields={"parcel","trade","seed","history","id","title"}
    require(isinstance(brief,dict) and fields<=brief.keys()<=fields|{"rise","unit_pitch","fit","layout"}
            and type(brief["id"]) is str and re.fullmatch("[a-z][a-z0-9_]{2,42}",brief["id"])
            and type(brief["title"]) is str and re.fullmatch("[A-Za-z][A-Za-z '&.-]{2,21}",brief["title"])
            and way==brief["parcel"] and type(brief["seed"]) is int and 0<=brief["seed"]<=2147483647
            and type(brief["history"]) is str and 12<=len(brief["history"].strip())<=450
            and brief["trade"] in ("laundry","parcel"),"expected a local caretaker brief")
    p=surveyed(brief["id"],way,site["edge"],w,d,frame["origin"][1],site["shift_m"],site["setback_m"])
    require(all(frame[k]==p[k] for k in ("origin","yaw","survey_sha256"))
            and all(site[k]==p["site"][k] for k in ("frontage","id","boundary_id","footprint")),
            "repeat survey")
    y=p["origin"][1]
    grade=frame["grade"]
    lo,hi=grade["floor_clearance_m"]
    require(.07999<=lo<=hi<=2.81 and all(abs(y-z-delta)<.00003 for z,delta in
            zip(grade["terrain_m"],(hi,lo))) and len(grade["terrain_m"])==2
            and len(grade["corners_y_m"])==4 and all(lo-.00003<=y-z<=hi+.00003 for z in grade["corners_y_m"]),
            "grade exceeds one unoccupied base")
    require((hi>1.8)==("undercroft review" in frame["issues"]),"base warning inconsistent with survey")
    e=frame["entry"]
    require(e and e["kind"]=="slab" and e["standard_slope"] and e["floor_y_m"]==y
            and e["level_depth_m"]==d and e["street"]==site["frontage"]["street"]
            and e["door_xz_m"]==[e["offset_m"],-.15]
            and 1.01<=w/2+(1 if narrow else -1)*e["offset_m"]<=4.74
            and e["max_walk_step_m"]<=.12 and e["span_m"]>=1.58 and .01<e["length_m"]<=3
            and 0<=e["drop_m"]<=.32*e["length_m"] and e["gap_m"]>=e["length_m"]+.21,
            "entry unsuitable for the vestibule")
    party={r["wall"]:r["owner"] for r in frame["party_walls"] if r["ground"] or r["full_depth"]}
    for wall,side in (("rear","rear"),("west","left"),("east","right")):
        edge=frame["returns"][side]
        if isinstance(edge,str) and edge.startswith(("blocked by ","oblique ")):
            party.setdefault(wall,edge.split()[-1])
    require("front" not in party,"no street access")
    rise=brief.get("rise",3.68)
    pitch=brief.get("unit_pitch",7.72)
    require(number(rise,3.51,3.86) and number(pitch,6.94,8.44),"incompatible residential module")
    p.update(archetype="court_flats/1",access=q["proposed_access"],seed=brief["seed"],title=brief["title"],
        spawn=[e["offset_m"],-e["drop_m"],e["length_m"]+.211],usage="residential",
        lamps=[[e["offset_m"],2.637,.432]],loot_table="office_desk",
        history=brief["history"],construction="Brick returns, stone plinth and concrete gallery slabs",
        roof="Three parapets around a rear court with internal downpipes",party=party,stairs=[],
        aprons=[dict(portal="entry",span=min(e["span_m"],1.804),length=e["length_m"],drop=e["drop_m"])],
        service=dict(trade=brief["trade"],rise=rise,pitch=pitch,entry=e["offset_m"],
                     layout="narrow" if narrow else "cross"),
        ops=dict(hold=True,issues=list(frame["issues"]),footing_depth=round(hi+.15,5),
                 corners=[round(y-z,5) for z in grade["corners_y_m"]],risers=[],vents=[]))
    return p


def shape(f):
    """Adapt the four outside walls to three slabs, two returns and a court head."""
    p=f.p
    h,d=p["width"]*.5,p["depth"]
    court=h-WING
    bbox=p["volumes"][-1]
    bbox["plates"]=[[-h,BACK,h,0.],[-h,-d,-court,BACK],[court,-d,h,BACK]]
    bbox["court"]=[-court,-d,court,BACK]
    # A single uninterrupted rear run would close the courtyard at the lot edge.
    p["walls"].remove(next(r for r in p["walls"] if r["id"]==f.key+"_rear"))
    for sign,name,face in ((-1,"left","east"),(1,"right","west")):
        f.wall(name+"_end","rear",sign*(h-WING*.5),-d,WING)
        f.wall(name+"_return",face,sign*court,(BACK-d+.30)/2,d-.30+BACK)
        f.wall(name+"_core","front",sign*(h-WING*.5),G,WING-.60)
        end=TRANSFER if p["service"]["layout"]=="narrow" else -d+.3
        f.wall(name+"_landing",face,sign*(court+.30+TURN),(BACK+end)/2,BACK-end,.16)
    f.wall("court","rear",0,BACK,2*court+.60)
    f.wall("gallery","front",0,F,2*h-.60,.16)
    return court


def street(f,ground):
    """Each dwelling has its own front light and its own gallery entrance."""
    p=f.p
    spec=p["service"]
    h=p["width"]/2-.3
    # The ground staff frontage is a different occupation from the flats above.
    staff=[]
    if ground:
        staff=[("laundry","laundry",6.361)] if spec["trade"]=="laundry" else [
               ("repair","maintenance",4.611),("parcels","parcel_room",4.282)]
        staff.extend([("office","management",5.053),("lobby","vestibule",5.627)])
    span=2*h-sum(s+.16 for _,_,s in staff)
    narrow=spec["layout"]=="narrow"
    n=1 if narrow and ground else round(span/spec["pitch"])
    width=(span-(n-1)*.16)/n
    require(n>=(1 if narrow else 2) and width>=5.81,"inadequate apartment frontage")
    bays=[(f"{f.key}_flat{j+1}","flat",width) for j in range(n)]+staff
    if narrow:bays.reverse()
    l=-h
    gallery=f.key+"_gallery"
    f.room(gallery,"gallery",[-h,G,h,F-.16],ground)
    for key,use,w in bays:
        r=l+w
        if abs(r-h)<.00001:r=h
        if l>-h:
            f.wall(key+"_divider","east",l,(F-.30)/2,-F-.30,.16)
        live=use!="flat"
        f.room(key,use,[l,F,r,-.30],live)
        f.cut(key+"_access","gallery",gallery,(l+r)/2,0.,1.43 if live else 1.16,2.245,
              "passage" if live else "door","open" if live else "sealed",key)
        if key=="lobby":
            x=spec["entry"]
            f.cut("entry","front",key,x,0.,1.209,2.287,"passage","open")
            parts=[(l,x-.924),(x+.924,r)]
        else:
            parts=[(l,r)]
        for j,(u,v) in enumerate(parts):
            if v-u<1.469:continue
            count=max(1,int((v-u)/2.46))
            step=(v-u)/count
            for i in range(count):
                sill=.85 if key!="lobby" else .598
                f.cut(f"{key}_street{j}_{i}","front",key,u+step*(.5+i),sill,
                      min(1.542,step-.674),2.658-sill)
        if l==-h and "west" not in p["party"] and not live:
            for i,z in enumerate((-2.331,-5.424)):
                f.cut(key+"_side"+str(i),"west",key,z,.924,1.36,1.638)
        l=r+.16
    require(abs(l-h-.16)<.00001,"unassigned street span")
    return gallery


TRANSFER=-16.639


def rear_flats(f,sign,side,court,stair):
    """Bridge a private rear gallery to its stair landing at each floor.

    The flats open onto the inner court, so an adjoining lot can cover the
    whole of the outside wall without leaving a dwelling blind.
    """
    p=f.p
    x=sign*(court+.30)
    end=sign*(p["width"]/2-.30)
    l,r=sorted((x,end))
    key=f.key+"_"+side
    cross=key+"_transfer"
    gallery=key+"_walk"
    b=-p["depth"]+.30
    z=TRANSFER-2.064
    f.room(cross,"gallery",[l,z,r,TRANSFER-.16],False)
    f.wall(side+"_cross","front",(l+r)/2,TRANSFER,r-l,.16)
    f.cut(cross+"_stair",side+"_cross",cross,x+sign*TURN/2,0,1.222,2.243,"door","sealed",stair)
    f.cut(cross+"_light",side+"_return",cross,z+.946,.935,1.149,1.668)
    u=end-sign*1.736
    g0,g1=sorted((u,end))
    f.room(gallery,"gallery",[g0,b,g1,z-.16],False)
    f.wall(side+"_rear","front",(l+r)/2,z,r-l,.16)
    f.cut(gallery+"_end",side+"_rear",gallery,(g0+g1)/2,0,1.176,2.241,"passage","open",cross)
    lo,hi=sorted((x,u-sign*.16))
    f.wall(side+"_rear_divider","east" if sign>0 else "west",u,(b+z-.16)/2,z-.16-b,.16)
    n=round((z-.16-b)/p["service"]["pitch"])
    step=(z-b)/n
    require(n>=2 and step>5.8 and hi-lo>5.6,"short private gallery")
    for j in range(n):
        flat=key+"_wing"+str(j)
        a=z-j*step-.16
        back=a-step+.16
        f.room(flat,"flat",[lo,back,hi,a],False)
        if j:f.wall(side+"_bay"+str(j),"front",(lo+hi)/2,a+.16,hi-lo,.16)
        f.cut(flat+"_access",side+"_rear_divider",flat,a-1.647,0,1.101,2.24,"door","sealed",gallery)
        for i,v in enumerate((.259,.741)):
            f.cut(flat+"_light"+str(i),side+"_return",flat,a+v*(back-a),.947,1.477,1.654)
        if side=="left" and "west" not in p["party"]:
            f.cut(gallery+"_light"+str(j),"west",gallery,(a+back)*.5,1.22,1.459,1.407)


def returns(f,gallery,court,ground):
    """Reserve full two-flight stair envelopes. Nothing opens through a private flat."""
    p=f.p
    h,d=p["width"]/2,p["depth"]
    a=BACK
    long=p["service"]["layout"]=="narrow"
    b=TRANSFER if long else -d+.3
    for sign,side,face in ((-1,"left","west"),(1,"right","east")):
        x=sign*(court+.30)
        l,r=sorted((x,x+sign*TURN))
        rect=[l,b,r,a]
        key=f.key+"_"+side+"_stair"
        f.room(key,"private_stair",rect,False)
        f.cut(key+"_access",side+"_core",key,(l+r)/2,0.,1.196,2.24,"door","sealed",gallery)
        f.cut(key+"_courtlight",side+"_return",key,(a+b)/2,1.334,1.579,1.201)
        if ground:
            p["stairs"].append(dict(id=side,state="sealed",rect=rect,floors=[]))
        core=next(t for t in p["stairs"] if t["id"]==side)
        require(rect==core["rect"],"misaligned stair floors")
        core["floors"].append(f.key)
        n=ceil(p["floors"][-1]["height"]/(.184*2))
        require(a-b>=2*LANDING+(n-1)*TREAD and TURN>=2*1.365+.25,"tight return stair")
        core.setdefault("reserves",[]).append(dict(floor=f.key,risers=2*n,tread=TREAD,landing=LANDING))
        if long:rear_flats(f,sign,side,court,key)
        key=f.key+"_"+side+"_store"
        x1=sign*(court+.30+TURN+.16)
        l,r=sorted((x1,sign*(h-.30)))
        live=ground and sign>0
        f.room(key,"maintenance" if live else "private_store",[l,b,r,a],live)
        f.cut(key+"_access",side+"_core",key,(l+r)/2,0.,1.202,2.24,
              "passage" if live else "door","open" if live else "sealed",gallery)
        if not long and "rear" not in p["party"]:
            f.cut(key+"_rear",side+"_end",key,(l+r)/2,1.581,1.828,1.1)
        if face not in p["party"]:
            f.cut(key+"_side",face,key,(a+b)/2,1.174,1.539,1.296)
        if ground:
            p["ops"]["risers"].append(dict(side=side,through_floor_xz=[x1+sign*.29,b+.293],
                                          shaft_size=[.398,.381]))
    count=max(2,int((2*court)/3.49))
    step=2*court/count
    for j in range(count):
        f.cut(f"{gallery}_light{j}","court",gallery,-court+step*(j+.5),.932,1.623,1.716)


def vents(p):
    """Candidate locations only. Re-clip at both edges against the DEM before modelling."""
    w=p["width"]/2
    positions=[-w+3.35,w-3.35]
    # A diagonal corner change can mask local hollows. These are holds for
    # remeasurement, never an instruction to cut a hole on interpolated grade.
    for wall,i,j in (("front",0,1),("rear",3,2)):
        if wall in p["party"]:continue
        l,r=[p["ops"]["corners"][u] for u in (i,j)]
        for x in positions:
            edge_clearance=min(l+(r-l)*(u+w)/(2*w) for u in (x-.551,x+.551))
            if edge_clearance<1.05 or wall=="front" and abs(x-p["service"]["entry"])<1.719:continue
            p["ops"]["vents"].append(dict(face=wall,x_m=round(x,5),estimated_grade_m=round(edge_clearance,5),
                                             center_y_m=-.561,size_m=[1.102,.379]))


def draft(frame,brief):
    """A checked schematic until the base, drainage, furnishings and release views are resolved."""
    p=basis(frame,brief)
    for i in range(frame["proposal"]["proposed_storeys"]):
        ground=i==0
        f=Storey(p,"street" if ground else f"lease{i}",p["service"]["rise"] if ground else 3.237)
        court=shape(f)
        gallery=street(f,ground)
        returns(f,gallery,court,ground)
    vents(p)
    return validate(p)


def program(frame,brief):
    if frame["proposal"]["proposed_access"]=="inaccessible":
        from .court_closed import build
        return build(frame,brief)
    from .court_rooms import fit
    p=draft(frame,brief)
    fit(p)
    return validate(p)


def views(p):
    if p["access"]=="inaccessible":
        from .court_closed import cameras
        return cameras(p)
    from .court_rooms import cameras
    return cameras(p)
