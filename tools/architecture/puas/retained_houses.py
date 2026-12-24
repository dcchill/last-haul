"""North 17th and 19th, ascending lots with upper floors over a deep service plinth.

The street-floor rectangle ends at the stair head. No rooms are projected
into the hill. The landing and rear wing sit on the surveyed second plate.
"""
from copy import deepcopy
from math import ceil

from . import city_credentials, site_program
from .city_plan import Storey
from .freight_depot_sites import sign_in, table, stores
from .lunch_furnish import LevelRoom
from .plan import require
from .row_house_furnish import pull
from .row_house_sites import built, check, kitchen

HOUSE="way/207711425"
RELIEF="way/371544509"
LIBRARY="way/371544507"


def program(frame,brief):
    site_program.check_brief(brief)
    key=frame["parcel_id"]
    home,relief=key==HOUSE,key==RELIEF
    e=frame["entry"]
    prop=frame["proposal"]
    upper=frame["upper_extension"]
    family="row_house" if home else "neighborhood_hall"
    width=frame["width"]
    rise=round(upper["rise_m"],4)
    require(key in (HOUSE,RELIEF,LIBRARY) and frame["review_only"] and not frame["site"]["fixture"]
            and frame["parcel_id"]==brief["parcel"] and prop["family"]==family
            and prop["proposed_storeys"]==2 and prop["proposed_access"]=="conditional"
            and upper["required"] and upper["feasible"] and not upper["bridge_review"]
            and not frame["radius"] and upper["clearance_under_slab_m"]>.33
            and set(brief)-({"radio_door_m"} if key==LIBRARY else set())=={"id","title","parcel","seed","credential","fit",
                               "paint" if home else "association"}
            and frame["depth"]==frame["level_depth_m"]==(12 if home else 8)
            and (width,frame["total_depth_m"],rise)==
                ((5.46022,20.05799,3.478) if home else (10.32446,21.75435,4.262) if relief else (9.13821,24.88444,4.112))
            and e["kind"]=="slab" and e["gap_m"]>e["length_m"]+.35
            and (e["offset_m"]==brief.get("radio_door_m")==1.378 if key==LIBRARY else abs(e["offset_m"])<.26),
            "recheck retained home, council floor or access")
    require(brief.get("paint")=="cream" if home else brief["association"]==("relief" if relief else "library"),
            "unreviewed street or committee program")
    hand=-1 if relief else 1
    x=e["offset_m"]
    party={a["wall"]:a["owner"] for a in frame["party_walls"]}
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    p.update(schema="puas/2",fixture=False,review_only=True,site=deepcopy(frame["site"]),usage="residential" if home else "civic",
        id=brief["id"],title=brief["title"],seed=brief["seed"],access="conditional",
        credential=deepcopy(brief["credential"]),condition=brief["id"]+"_access",
        history=("Cord's tenants worked in the front room. The family used the return over the old coal store."
            if home else "River stewards stored relief supplies behind the long meeting floor." if relief else
            "Readers exchanged papers upstairs. The librarian held duplicates below for rebinding."),
        construction="Raised brick front, exposed iron restraint plates, timber stair and retained upper return.",
        archetype=family+"/1",roof="Metal seams above a masonry return with lateral chimneys." if home else
            "Cross gable with louvered high vent." if relief else
            "Rubber roof over the reading floor with a brick parapet and metal exhaust cowls.",
        party=party,rooms=[],walls=[],openings=[],floors=[],volumes=[],stairs=[],fixtures=[],joinery=[],
        searches=[],objectives=[],overrides={},loot_table="house_kitchen" if home else "filing_drawer",
        aprons=[dict(portal="entry",length=e["length_m"],drop=e["drop_m"],landing=0,span=e["span_m"])],
        spawn=[x,-e["drop_m"],e["length_m"]+.274],lamps=[[x,2.596,.424]],
        slope=dict(grade=deepcopy(frame["grade"]),returns=deepcopy(frame["returns"]),extension=deepcopy(upper),
                   full=frame["total_depth_m"],house=home,relief=relief,side=hand))
    if home:
        p["row"]=dict(grade=deepcopy(frame["grade"]),hand=1,deep=True,paint=brief["paint"],axis=x)
    else:
        p["hall"]=dict(grade=deepcopy(frame["grade"]),hand=hand,association=brief["association"],
                axis=x,paint="wine" if relief else "pine",label="RELIEF" if relief else "READERS",
                duty="SUPPLY" if relief else "MEMBERS")
    c=width/2-.3
    low=Storey(p,"street",rise)
    high=Storey(p,"upper",3.214 if home else 3.74 if relief else 3.493)
    d=p["slope"]["full"]
    p["volumes"][-1]["rect"]=[-width/2,-d,width/2,0]
    for row in p["walls"][-4:]:
        if row["face"]=="rear":
            row["z"]=-d
        elif row["face"] in ("east","west"):
            row.update(z=-d*.5,span=d-.6)
    start=-2.314 if home else -1.561
    end=-7.695
    # The newspaper archive takes broad folio carts to the reading room.
    # The two associations occupy opposite sides of their respective wells.
    a,b=sorted((hand*c,hand*(c-(1.592 if home else 1.709 if relief else 1.921))))
    p["stairs"].append(dict(id="flight",state="open",a="hall",b="landing",floors=["street","upper"],
        rect=[a,end,b,start],steps=ceil(rise/.184),travel="-z"))
    p["lamps"] += [[a+.326,2.544+rise*.36*i,start-.594+(end-start)*.3635*i] for i in range(3)]
    l,r=(-c,a-.16) if hand>0 else (b+.16,c)
    turn=-10.273 if home else -11.593
    stop=-3.521 if home else -3.628
    p["slope"]["header"]=stop-.16
    low.room("hall","stair_hall",[a,end,b,-.3])
    high.room("landing","landing",[a,turn,b,end])
    for f,lo,hi in ((low,end,-.3),(high,turn,stop-.16)):
        f.wall("string","east" if hand>0 else "west",a if hand>0 else b,(hi+lo)*.5,hi-lo,.16)
    low.cut("entry","front","foyer",x,0,1.093 if home else 1.298,2.207 if home else 2.412,"door","conditional")
    reader=([x+hand*(.961 if home else 1.102),1.471,.128] if home or relief else
            [x+.996,1.222,.128])
    p["openings"][-1].update(condition=p["condition"],reader=reader)
    low.cut("stair_in","string","foyer",-1.151 if home else -.911,0,1.279 if home else 1.078,
            2.275,"passage","open","hall")
    upper_room="studio" if home else "office"
    high.cut("landing_in","string",upper_room,end-1.173,0,1.338,2.289,"passage","open","landing")
    high.wall("night","front",0,stop,c*2,.16)
    high.wall("rear_rooms","front",0,turn,c*2,.16)
    high.room(upper_room,"office",[l,turn,r,stop-.16])
    high.room("front_room","bedroom" if home else "reading_room",[-c,stop,c,-.30])
    high.cut("front_in","night",upper_room,(l+r)/2 if home else (l+r)/2+hand*1.849,0,1.166,2.194,"door","operable","front_room")
    if key==LIBRARY:
        # Paired study lights on each side of a wide masonry pier.
        for j,u in enumerate((-3.161,-1.539,1.539,3.161)):
            high.cut("upper_"+str(j),"front","front_room",u,.843,1.361,2.016)
    else:
        for j in range(2 if home else 3):
            u=(j-.5)*2.261 if home else (j-1)*2.712
            high.cut("upper_"+str(j),"front","front_room",u,.888,1.011 if home else 1.176,1.736)
    if home:
        house(p,low,high,c,l,r,turn,.3-d,a,b,end)
    else:
        meeting(p,low,high,c,l,r,turn,.3-d,hand)
    city_credentials.route(p)
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views(p))
    return p


def house(p,low,high,c,l,r,turn,back,a,b,end):
    low.room("foyer","living_room",[l,end,r,-.3])
    low.room("kitchen","kitchen",[-c,-11.7,c,end-.16])
    low.wall("dining","front",0,end,c*2,.16)
    low.cut("kitchen_in","dining","kitchen",-.443,0,1.289,2.218,"passage","open","foyer")
    # The street shutter nearest the door would swing into the bracket.
    low.cut("room_2","front","foyer",-1.717,.867,.801,1.686)
    wet=.084
    high.wall("dividing","east",wet,(back+turn-.16)*.5,turn-.16-back,.16)
    high.room("bath","bathroom",[wet,back,c,turn-.16])
    high.room("rear_room","guest_room",[-c,back,wet-.16,turn-.16])
    high.cut("wash","rear_rooms","bath",(a+b)*.5,0,1.101,2.217,"door","operable","landing")
    high.cut("tailor","rear_rooms","rear_room",-1.013,0,1.179,2.301,"door","operable","studio")
    high.cut("rear_light","rear","rear_room",-1.295,.91,1.056,1.687)
    high.cut("bath_light","rear","bath",.631,1.501,.716,.827)
    rooms={item["id"]:LevelRoom(p,item) for item in p["rooms"]}
    q=rooms["foyer"]
    sign_in(q,l+.598,-3.279,90)
    q.post("rates",l+.004,-3.219,90,y=1.799,cards=[["RENT","WEEK","FRI"]])
    q.add("sofa","valley_props/sofa",l+.565,-5.673,90,solid=("wood",2.014,.931,.946,-.013))
    q.add("portrait","homestead/sorrel",l+.064,-5.674,90,y=1.638)
    q.add("mat","main_street/entry_mat",-.256,-1.571)
    kitchen(rooms["kitchen"],1)
    q=rooms["studio"]
    table(q,l+.589,-6.287,90)
    q.add("work","valley_props/chair",l+1.681,-5.796,-81,solid=("wood",.534,.982,.598,-.008))
    built(q,"bolts",l+.383,-8.576,90,(1.694,1.942,.642))
    q.post("hems",l+.004,-8.576,90,y=2.417,label="CORD ROOMS",cards=[
        ["HEM","18","BLUE"],["COAT","19","GREY"],["PICKUP","PAID","FRI"],["BACK","ORDER","21"]])
    q=rooms["front_room"]
    q.add("double","valley_props/bed_double",-c+1.187,-1.581,90,solid=("wood",1.644,.684,2.06))
    q.add("quilt","homestead/double",-c+1.187,-1.581,90)
    q.add("linen","valley_props/dresser",c-.348,-1.861,-90,solid=("wood",1.2,1.728,.578,.018))
    q.add("botany","homestead/fern",-c+.041,-1.581,90,y=1.731)
    p["searches"].append(pull(next(f for f in p["fixtures"] if f["id"]=="linen")))
    q=rooms["rear_room"]
    q.add("single","valley_props/bed_single",-1.612,back+1.98,solid=("wood",1.044,.686,2.06))
    q.add("single_quilt","homestead/single",-1.612,back+1.98)
    q.add("radio","valley_props/portable_radio",-.668,back+1.025,2,y=.564)
    q.add("end","valley_props/nightstand",-.668,back+1.025,solid=("wood",.5,.564,.556,.018))
    q.add("chair","parlor/mid_century_lounge_chair",-1.675,back+4.392,132,solid=("wood",.862,1.045,.896))
    q.add("spare","valley_props/dresser",-c+.387,back+6.491,90,solid=("wood",1.2,1.728,.578,.018))
    q.add("print","homestead/landscape",-c+.02,back+4.372,90,y=1.738)
    q=rooms["bath"]
    built(q,"shower",c-.663,back+.623,0,(1.181,2.109,1.098),"concrete")
    built(q,"wc",wet+.569,back+.427,0,(.461,.827,.795),"concrete")
    built(q,"basin",wet+.319,back+3.779,90,(1.636,.901,.594),"concrete")
    built(q,"washstand",c-.431,back+6.062,-90,(1.398,.872,.709))
    q.add("soap","valley_props/paper_towel_dispenser",wet+.052,back+4.983,90,y=1.279)
    q.post("fold",c-.004,back+6.053,-90,y=1.559,cards=[["SHEETS","SHIRTS","WASH"]])
    lights(p,rooms)


def meeting(p,low,high,c,l,r,turn,back,hand):
    relief=p["slope"]["relief"]
    low.room("foyer","reception",[l,-3.839,r,-.3])
    low.room("archive","records_office",[l,-7.7,r,-3.999])
    low.wall("office","front",(l+r)/2,-3.839,r-l,.16)
    low.cut("archive_entry","office","archive",hand*.211,0,1.204,2.315,"passage","open","foyer")
    low.cut("foyer_lamp","front","foyer",-hand*(c-1.172),.913,1.197,1.792)
    high.room("assembly" if relief else "library","meeting_room" if relief else "reading_room",
              [-c,back,c,turn-.16])
    lib="assembly" if relief else "library"
    high.cut("assembled","rear_rooms",lib,(l+r)*.5,0,1.49,2.371,"passage","open","office")
    high.cut("side_rear","rear_rooms",lib,(c-(.855 if relief else .961))*hand,0,1.212,2.348,"door","operable","landing")
    for j in range(3):
        high.cut("high_"+str(j),"east" if relief else "west",lib,
                 turn-2.658-j*(2.381 if relief else 3.532),1.021,1.296,1.769)
    if "rear" not in p["party"]:
        for sign in (-1,1):
            high.cut("rear_lamp_"+str(sign+1),"rear",lib,sign*2.769,1.137,1.239,1.745)
    rooms={item["id"]:LevelRoom(p,item) for item in p["rooms"]}
    q=rooms["foyer"]
    if relief:
        sign_in(q,-hand*(c-1.728),-3.225,0)
    else:
        q.add("visitor","parlor/mid_century_lounge_chair",-2.932,-2.813,23,
              solid=("wood",.862,1.045,.896))
    q.add("mat","main_street/entry_mat",p["spawn"][0],-1.524)
    q.post("admission",-hand*(c-1.731),-3.835,y=1.847,label="STEWARDS" if relief else "NEWSROOM",cards=[
        ["SIGN","BEFORE","NOON"],["BOOKS","CALL","AHEAD"],["FORMS","DESK","14"],["NIGHT","CHAIR","5 PM"]])
    q=rooms["archive"]
    table(q,-hand*(c-1.914),-7.096,0)
    q.add("clerk","valley_props/chair",-hand*(c-1.914)-.412,-5.941,147,solid=("wood",.534,.982,.598,-.008))
    stores(q,hand*(c-3.226),-7.276,0)
    q.post("petition",-hand*(c-1.831),-7.696,y=1.789,cards=[["CALL","SECRETARY","MAIL"]])
    q=rooms["front_room"]
    if not relief:
        sign_in(q,2.771,-3.027,0)
    for i in range(3 if relief else 2):
        u=-hand*(c-1.32-i*1.876)
        q.add("reader_"+str(i),"parlor/mid_century_lounge_chair",u,-1.389,175+6*i,solid=("wood",.862,1.045,.896))
    q.add("reading","homestead/reading",-hand*(c-2.276),-2.257,7,solid=("wood",1.098,.44,.598))
    q.add("paper","homestead/loose_pages",-hand*(c-2.253),-2.239,14,y=.441)
    q=rooms["office"]
    mid=(l+r)/2
    built(q,"council",mid,-7.301,0,(1.59,.782,4.124))
    for i in range(3):
        for s in (-1,1):
            q.add(f"member_{i}_{s+1}","valley_props/chair",mid+1.269*s,-6.043-i*1.316,
                  -s*90+i,solid=("wood",.534,.982,.598,-.008))
    built(q,"bookcase",-hand*(c-.406),-7.574,90*hand,(2.19,2.13,.592))
    q.add("clock","lunch_room/wall_clock",-hand*(c-.017),-5.539,90*hand,y=2.081)
    q=rooms[lib]
    if relief:
        for i in range(4):
            for side in (-1,1):
                built(q,f"pew_{i}_{side+1}",1.735*side,-13.561-1.377*i,180,(1.958,.963,.601))
        built(q,"rostrum",0,back+1.356,0,(.877,1.27,.61))
        q.post("motions",0,back+.004,y=1.837,label="WATER LINE",cards=[
            ["HIGH","MAY","12"],["SOUTH","LEVEE","HOLD"],["CREW","NEED","8"],["DROP","HERE","AM"]])
        for s in (-1,1):
            q.add("leader_"+str(s+1),"valley_props/chair",s*1.467,back+.842,-21*s,
                  solid=("wood",.534,.982,.598,-.008))
    else:
        for j in range(2):
            built(q,"stack_"+str(j),3.864,-14.673-3.078*j,-90,(2.19,2.13,.592))
            built(q,"files_"+str(j),(j-.5)*2.738,back+.423,0,(2.19,2.13,.592))
        for i in range(4):
            z=-14.185-i*2.673
            q.add("armchair_"+str(i),"parlor/mid_century_lounge_chair",-3.501,z,92-i*6,solid=("wood",.862,1.045,.896))
            q.add("stand_"+str(i),"homestead/reading",-2.466,z,87,solid=("wood",1.098,.44,.598))
            q.add("pages_"+str(i),"homestead/loose_pages",-2.461,z,21+i*6,y=.441)
        built(q,"periodicals",1.058,-18.681,-90,(3.552,2.427,.578))
    lights(p,rooms)


def lights(p,rooms):
    for key,r in rooms.items():
        if key=="kitchen":
            continue
        a,b,c,d=r.rect
        if key=="hall":
            r.light((a+c)/2,-1.057,warm=True)
            continue
        nx,nz=max(1,round((c-a)/4)),max(1,round((d-b)/3.821))
        for i in range(nx):
            for j in range(nz):
                r.light(a+(c-a)*(i+.5)/nx,b+(d-b)*(j+.5)/nz,warm=True,shadow=i==j==0)
    check(p)


def views(p):
    x,fall,z=p["spawn"]
    w,d=p["width"]/2,p["slope"]["full"]
    h=p["floors"][1]["y"]
    b=h+1.637
    a=next(o["reader"] for o in p["openings"] if o["id"]=="entry")
    l,end,r,start=p["stairs"][0]["rect"]
    s=(l+r)*.5
    side=p["slope"]["side"]
    home=p["slope"]["house"]
    v=dict(front=[-.516,2.182,12.197,0,4.136,.06,58],
           street=[w+4.438,.476,6.859,w*.226,3.345,-1.014,72],
           rear=[-3.317,h+1.296,-d-11.416,.004,h+.571,-d,74],
           east=[w+9.163,b+1.591,-d*.506,w,h-.619,-d*.59,83],
           west=[-w-10.072,b+1.072,-d*.757,-w,h-.613,-d*.598,85],
           roof=[5.768,h+18.733,-d*.351,0,h+4.011,-d*.54,78],
           approach=[x-.629,fall+1.543,z+1.811,x,1.743,-.227,65],
           reader=[x+(a[0]-x)*.558,1.598,1.146,*a,58],
           hall=[s,1.586,-.778,s,3.223,-5.411,71],
           landing=[s,b,end-1.793,s,h+.744,end+1.591,71],
           nosing=[s,1.484,start+.593,s,.459,start-.307,58])
    if home:
        v.update(foyer=[-.083,1.613,-1.465,-1.376,1.351,-5.151,74],
            directory=[-.549,1.424,-3.679,-1.782,1.142,-3.476,54],
            kitchen=[.891,1.547,-8.592,-.863,1.047,-11.142,71],
            pantry=[-1.535,1.397,-9.573,-1.699,.678,-11.063,57],
            studio=[-.283,b,-8.426,-1.626,h+1.173,-5.826,71],
            cloth=[-.747,h+1.484,-8.95,-1.855,h+1.493,-8.301,53],
            front_room=[-.713,b,-3.265,-1.417,h+.819,-1.315,81],
            linen=[.798,h+1.451,-1.117,2.044,h+1.161,-1.752,63],
            rear_room=[-1.15,b,-11.41,-1.24,h+1.131,-17.38,72],
            bath=[1.439,b,-11.472,1.076,h+1.167,-16.16,72],
            iron=[.831,h+1.623,-14.141,1.959,h+.796,-13.508,61],
            wash=[1.196,b,-16.535,.425,h+.927,-15.599,74])
    else:
        u=-side*(w-2.028)
        v.update(foyer=[x,1.534,-1.195,u,1.225,-2.799,71],
            directory=[u-.317,1.594,-1.711,u+.189,1.135,-3.176,53],
            archive=[-.48*side,1.601,-4.688,u,1.236,-6.571,73],
            ledger=[u+.773,1.394,-5.593,u+.533,.729,-6.73,54],
            cartons=[side*(w-3.526)+.812,1.593,-5.552,side*(w-3.526)+.499,1.154,-7.119,58],
            office=[s-side*1.523,b,-9.594,-side*1.638,h+1.017,-6.819,72],
            front_room=[side*1.369,b,-3.03,u,h+1.023,-1.286,81],
            council=[-.411*side,h+1.516,-4.852,-side*1.183,h+.797,-6.472,63],
            index=[-side*(w-2.147),b,-7.83,-side*(w-.668),h+1.086,-7.383,57])
        if not p["slope"]["relief"]:
            v["directory"]=[2.793,h+1.565,-1.516,2.942,h+1.055,-3.014,53]
        if p["slope"]["relief"]:
            v.update(assembly=[.143,b,-12.48,-.219,h+1.072,-19.211,73],
                bell=[.698,h+1.483,-18.967,.226,h+1.123,-19.948,46],
                aisle=[-1.31,b,-19.246,.159,h+1.167,-14.62,74])
        else:
            v.update(library=[-.421,b,-12.817,-.643,h+1.124,-19.917,76],
                loans=[-.716,b,-18.979,.882,h+1.17,-18.556,55],
                reading=[1.672,b,-22.789,-1.558,h+1.286,-17.583,78])
    return v

