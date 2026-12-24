"""North 10th lease administration. Financial District section study."""
from copy import deepcopy
from itertools import pairwise
import json
import re

from . import city_credentials, financial_sections as sections, site_program
from .city_plan import Storey
from .city_furnish import parts, put
from .lunch_furnish import LevelRoom
from .plan import digest, require
from .row_house_sites import built, check


BRIEF=dict(id="n10_byrd",title="Byrd Exchange",seed=308117,parcel=sections.OFFICE,
           fit=dict(upper_rise=sections.RISE),
           credential=dict(source="main_foster",fixture="till",**{"pass":"Exchange pass"}))


def measured(frame):
    evidence=json.loads(sections.OUTPUT.read_text())
    require(evidence["schema"]=="puas-financial-sections/1" and evidence["review_only"]
        and evidence["production_credit"]==0 and evidence["boundary"]==frame["site"]["boundary_id"]
        and evidence["sites_sha256"]==digest(evidence["sites"]),
        "wrong survey section")
    section=evidence["sites"][sections.OFFICE]["section"]
    require(section["frame_sha256"]==digest(frame) and section["entry"]==frame["entry"]
        and section["blind_walls"]==["rear"],"moved lease or party wall")
    require(any(v["clear_m"] for v in section["downhill_bands"])
        and all(v["hill_y_m"]+.31<=v["sill_y_m"]+.0001 and v["wall"]!="rear"
                for v in section["possible_vent_bays"]),"unsupported service louver")
    return section


def program(frame,brief):
    if frame["parcel_id"]!=sections.OFFICE:
        from . import retained_blocks
        require(frame["proposal"]["family"]=="office_slab","wrong tower family")
        return retained_blocks.program(frame,brief)
    site_program.check_brief(brief)
    require(brief.keys()==BRIEF.keys() and brief["parcel"]==frame["parcel_id"]==sections.OFFICE
            and brief["fit"]==BRIEF["fit"] and re.fullmatch("[A-Za-z][A-Za-z &'.-]{2,22}",brief["title"]),
            "unknown tower or approach")
    section=measured(frame)
    e=frame["entry"]
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    p.update(schema="puas/2",fixture=False,review_only=True,site=deepcopy(frame["site"]),
        id=brief["id"],seed=brief["seed"],title=brief["title"],usage="commercial",
        access="conditional",credential=deepcopy(brief["credential"]),condition=brief["id"]+"_access",
        history="A locksmith logged returned office keys while the upper floors were being vacated.",
        archetype="office_slab/1",roof="Recessed louvered lift overrun and twin extract fans on a membrane deck",
        construction="Cast frame, precast fins, anodized curtain wall and stepped retaining plinth.",
        party={("rear" if not i else "rear_"+str(i)):v["owner"]
               for i,v in enumerate(frame["party_walls"])},
        rooms=[],walls=[],openings=[],floors=[],volumes=[],stairs=[],fixtures=[],joinery=[],searches=[],
        objectives=[],overrides={},loot_table="office_desk",
        spawn=[e["offset_m"],-e["drop_m"],e["length_m"]+.28],
        aprons=[dict(portal="exchange",length=e["length_m"],drop=e["drop_m"],span=e["span_m"],landing=0)],
        lamps=[[e["offset_m"],2.762,.752]],
        tower=dict(grade=deepcopy(frame["grade"]),returns=deepcopy(frame["returns"]),section=section))
    # The duct may be exposed at the front of a bay that has only solid
    # fill beneath the floor. Restrict working louvers to the air rooms.
    air=[i for i,b in enumerate(section["downhill_bands"]) if b["clear_m"]]
    require(air and air==list(range(len(air))),"service wing separated by a grade step")
    p["tower"]["intakes"]=[v for v in section["possible_vent_bays"]
        if v["wall"]=="west" or (v["wall"]=="front" and v["bay"] in air)]
    require(p["tower"]["intakes"],"sealed lower plant floor")
    layout(p)
    city_credentials.route(p)
    fit(p)
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views(p))
    return p


def layout(p):
    s=p["tower"]["section"]
    x,d=s["x_axis_m"],s["inward_m"]
    e=s["entry"]
    w,z=x[8]-.30,.30-d[7]
    a,b,c=x[5],x[6],x[7]
    t,v,h=-d[1],-d[2],-d[3]
    rear=h-.16
    # Service doors are locked. The only customer route is on the high side,
    # from the public rail to the key shop and back through the records desk.
    f=Storey(p,"street",sections.RISE)
    f.room("lobby","reception",[a,t,w,-.30])
    f.room("lifts","stair_hall",[a,h,b-.16,t-.16])
    f.room("keys","office",[b,v,c-.16,t-.16])
    f.room("records","records_office",[c,v,w,t-.16])
    f.room("wash","washroom",[b,h,b+3.276,v-.16])
    f.room("board","meeting_room",[b+3.436,h,w,v-.16])
    f.room("management","office",[-w,h,a-.16,-.30],False)
    f.room("dispatch","warehouse",[-w,z,w,rear],False)
    f.wall("west_return","east",a,(h-.30)/2,-h-.30,.16)
    f.wall("balustrade","front",(a+w)/2,t,w-a,.16)
    f.wall("bank","west",b-.16,(h+t-.16)/2,t-.16-h,.16)
    f.wall("files","west",c-.16,(v+t-.16)/2,t-.16-v,.16)
    f.wall("pipes","east",b+3.436,(v+h-.16)/2,v-.16-h,.16)
    f.wall("staff","front",(b+w)/2,v,w-b,.16)
    f.wall("behind","front",0,h,2*w,.16)
    f.cut("exchange","front","lobby",e["offset_m"],0,1.161,2.471,"door","conditional")
    p["openings"][-1].update(condition=p["condition"],reader=[e["offset_m"]-1.029,1.419,.108])
    f.cut("to_lifts","balustrade","lifts",9.172,0,2.32,2.615,"passage","open","lobby")
    f.cut("counter","balustrade","keys",15.057,1.079,2.769,1.608,"window","glazed","lobby")
    f.cut("staff_in","bank","keys",-8.952,0,1.354,2.315,"door","operable","lifts")
    f.cut("to_files","files","records",-10.034,0,1.714,2.49,"passage","open","keys")
    f.cut("conference","staff","board",20.159,0,1.524,2.419,"passage","open","records")
    f.cut("bath","bank","wash",-15.266,0,1.284,2.265,"door","operable","lifts")
    f.cut("fire","west_return","management",-10.434,0,1.194,2.241,"door","sealed","lifts")
    f.cut("freight","behind","dispatch",9.865,0,1.591,2.421,"door","sealed","lifts")
    for i in (1,2):
        f.cut("lift_"+str(i),"west_return","management",-12.032-i*2.848,0,1.471,2.379,
              "door","sealed","lifts")
    # A separate fire stair and two cars share the core at each level.
    l,back,r,front=s["reserved_core_rect_m"]
    p["stairs"].append(dict(id="service",rect=[l,back,0,front],state="sealed",
                            floors=["street",*["floor_"+str(i) for i in range(2,9)]]))
    windows(f,s)
    for j,(y,high) in enumerate(pairwise(s["levels_and_roof_y_m"][1:]),2):
        tag="floor_"+str(j)
        u=Storey(p,tag,round(high-y,4))
        u.room(tag,"office",[-w,z,w,-.30],False)
        windows(u,s,tag)


def windows(f,s,tag=None):
    for wall,axis in (("front",s["x_axis_m"]),("west",s["inward_m"]),("east",s["inward_m"])):
        for i,(a,b) in enumerate(pairwise(axis)):
            if not i or (wall=="west" and i==6):
                # The corner has a full-height shear wall.
                continue
            if wall=="front":
                room="management" if i<5 else "lobby"
                if not tag and i==7:
                    continue
            elif wall=="west":
                room="management" if i<3 else "dispatch"
            else:
                room=("lobby","records","board")[i] if i<3 else "dispatch"
            u=(a+b)*(.5 if wall=="front" else -.5)
            f.cut(f"{f.key}_{wall}_{i}",wall,tag or room,u,.864 if tag else .681,
                  b-a-(1.157 if tag else 1.317),2.213 if tag else 2.866)


def fit(p):
    rooms={r["id"]:LevelRoom(p,r) for r in p["rooms"] if r["reachable"]}
    r=rooms["lobby"]
    l,b,e,f=r.rect
    # An intake rail with four turned stanchions separates collection from
    # visitors queueing at the pass terminal. Both aisles clear the passage.
    built(r,"rail",15.79,-4.157,0,(3.233,1.027,.193),"metal")
    r.add("mat","main_street/entry_mat",22.83,-1.137)
    r.add("clock","lunch_room/wall_clock",17.952,b+.018,y=2.391)
    r.post("claim",12.459,b+.004,y=1.848,label="KEY RETURN",
           cards=[["DESK","9 TO 4","M TO F"],["LEASE","PROOF","ID"],["DUPLICATE","10","CASH"],["STAIRS","STAFF","ONLY"]])
    desk=r.add("directory","kit/office_desk",20.618,b+.638,solid=("metal",2,.7875,.9472))
    desk.update(terminal=[.212,1.1225,.053],operator=parts._point(desk,.212,1.387))
    put(desk,"valley_props/chipped_ceramic_mug",-.82,.7875,.279,16)
    put(desk,"homestead/loose_pages",-.538,.7875,-.014,17)
    r.post("hours",20.618,b+.004,y=1.972,cards=[["UPPER","FLOORS","CLOSED"]])
    for i in range(3):
        r.add("seat_"+str(i),"parlor/mid_century_lounge_chair",l+.754,-1.343-1.334*i,87+4*i,
              solid=("wood",.862,1.045,.896))
    r.add("exhibit","homestead/landscape",l+.025,-3.024,90,y=2.018)
    r=rooms["lifts"]
    l,b,e,f=r.rect
    r.add("waiting","valley_props/bench",e-.409,-11.773,-90,solid=("wood",1.8,.87,.568,-.018))
    r.post("monitor",e-.004,-11.773,-90,y=1.713,label="SERVICE CALLS",
           cards=[["CAR A","TEST","MAY 9"],["FIRE","RETURN","1"],["BOTH","STOP","6 PM"],["CARD","STAFF","ONLY"]])
    r.add("staff","merchants/staff_plate",l+.004,-9.345,90,y=1.661)
    r=rooms["keys"]
    l,b,e,f=r.rect
    built(r,"keyboard",15.223,b+.271,0,(4.495,2.19,.491))
    r.add("scribe","valley_props/chair",14.587,f-1.454,12,solid=("wood",.534,.982,.598,-.008))
    built(r,"counter",15.057,f-.421,0,(3.611,1.074,.816))
    r.post("notice",e-.004,-8.062,-90,y=1.731,cards=[["SPARE","LOCK","71"]])
    r=rooms["records"]
    l,b,e,f=r.rect
    writer=r.add("ledger","kit/office_desk",20.446,f-.598,180,solid=("metal",2,.7875,.9472))
    put(writer,"valley_props/portable_radio",.683,.7875,-.121,3)
    put(writer,"homestead/loose_pages",-.088,.7875,.017,12)
    put(writer,"valley_props/chipped_ceramic_mug",-.78,.7875,.231,-17)
    r.add("clerk","valley_props/chair",20.839,f-1.72,11,solid=("wood",.534,.982,.598,-.008))
    r.post("due",20.446,f-.004,180,y=1.836,label="TENANTS",
           cards=[["SUITE","311","DUE"],["SUITE","416","DUE"],["SUITE","718","VACANT"],["ERROR","CABINET","E"]])
    # One office allocation shared between the clerk's files and the shelf
    # of replacement cylinders. Target the tagged carton behind the lip.
    shelf=r.add("cartons","valley_props/shelf_metal",22.516,b+.431,
                solid=("metal",1.964,2,.627))
    put(shelf,"valley_props/tool_box",-.482,1.9441,.008,3)
    put(shelf,"merchants/supply_carton",.546,1.9435,.003,-8)
    put(shelf,"merchants/supply_carton",.172,1.9435,-.038,3)
    r.post("pins",23.799,b+.004,y=1.715,cards=[["SPARES","DUPES","417"]])
    r=rooms["board"]
    l,b,e,f=r.rect
    built(r,"table",19.913,-16.395,90,(1.59,.782,4.124))
    for i in range(3):
        for sign in (-1,1):
            r.add(f"seat_{i}_{sign}","valley_props/chair",18.674+1.244*i,-16.395+sign*1.242,
                  (180 if sign>0 else 0)+i*4,solid=("wood",.534,.982,.598,-.008))
    r.add("observer","parlor/mid_century_lounge_chair",l+.816,-16.351,83,solid=("wood",.862,1.045,.896))
    r.add("plans","homestead/sorrel",l+.059,-16.345,90,y=1.793)
    r=rooms["wash"]
    l,b,e,f=r.rect
    built(r,"wc",l+.841,b+.429,0,(.461,.827,.795),"concrete")
    built(r,"basin",e-.313,-15.557,-90,(1.636,.901,.594),"concrete")
    r.add("towels","valley_props/paper_towel_dispenser",e-.055,-16.983,-90,y=1.331)
    for r in rooms.values():
        l,b,e,f=r.rect
        nx,nz=max(1,round((e-l)/3.707)),max(1,round((f-b)/3.707))
        for i in range(nx):
            for j in range(nz):
                r.light(l+(i+.5)*(e-l)/nx,b+(j+.5)*(f-b)/nz,shadow=i==j==0)
    check(p)


def views(p):
    x=p["spawn"][0]
    v=dict(front=[-2.114,7.817,35.611,0,13.345,-.231,64],
           street=[-26.691,-2.635,11.172,-12.131,6.841,-3.498,81],
           east=[41.227,28.886,-5.211,23.972,14.063,-21.131,77],
           west=[-41.271,23.416,-34.396,-24.131,14.115,-23.818,83],
           rear=[11.218,37.561,-66.394,0,14.785,-45.131,74],
           roof=[-16.54,72.615,-17.531,0,32.415,-22.153,72],
           plinth=[-26.561,-2.578,-5.181,-24.44,-1.407,-8.741,69],
           approach=[x-1.103,.441,4.416,x,1.533,.015,71],
           reader=[x-.418,1.332,1.361,x-1.029,1.419,.108,59],
           lobby=[x-.236,1.654,-2.254,10.308,1.565,-4.161,74],
           directory=[20.527,1.501,-4.478,20.752,1.071,-5.88,54],
           returns=[15.171,1.579,-4.972,15.057,1.245,-6.626,63],
           lifts=[9.893,1.615,-8.268,7.771,1.547,-17.225,70],
           button=[7.251,1.561,-16.223,6.158,1.147,-16.306,54],
           keys=[13.143,1.667,-8.997,15.046,1.478,-12.764,74],
           hook=[15.104,1.453,-11.479,15.414,1.357,-12.579,51],
           records=[22.165,1.563,-11.601,20.625,1.268,-7.175,72],
           ledger=[19.522,1.406,-8.861,19.714,.812,-7.569,55],
           spares=[22.698,1.459,-10.713,22.932,1.104,-12.39,57],
           wash=[13.121,1.616,-14.554,13.608,1.052,-18.266,81],
           board=[17.437,1.631,-14.422,20.567,1.141,-17.415,72])
    return v
