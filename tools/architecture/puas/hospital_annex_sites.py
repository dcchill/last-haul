"""Opposite Governor Street clinics. Narrow recovery suite and recessed exam pavilion."""
from copy import deepcopy

from . import city_credentials, site_flight, site_program
from .city_furnish import parts, put
from .city_plan import Storey
from .freight_depot_sites import sign_in,table
from .lunch_furnish import LevelRoom
from .plan import require
from .row_house_sites import built,check


def program(frame,brief):
    site_program.check_brief(brief)
    wide=frame["parcel_id"]=="way/113029212"
    prop=frame["proposal"]
    e=frame["entry"]
    rise=frame["upper_extension"]["rise_m"]
    access="conditional" if wide else "partial"
    require(prop["family"]=="hospital_annex" and brief["parcel"]==frame["parcel_id"]
            and not frame["upper_extension"]["required"] and not frame["party_walls"]
            and not frame["radius"] and prop["proposed_access"]==access
            and (frame["width"],frame["depth"],rise,prop["proposed_storeys"])==
                ((36.54138,26,4.526,4) if wide else (9.81511,46.72805,4.268,5))
            and e["kind"]==("stair" if wide else "slab")
            and set(brief)=={"id","title","parcel","seed","fit"}|({"credential"} if wide else set()),
            "unresolved clinic or approach")
    x=e["offset_m"]
    a=site_flight.flight(e) if wide else dict(portal="entry",span=e["span_m"],length=e["length_m"],
        drop=e["drop_m"],landing=0)
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    p.update(schema="puas/2",fixture=False,review_only=True,site=deepcopy(frame["site"]),usage="civic",
        id=brief["id"],title=brief["title"],seed=brief["seed"],archetype="hospital_annex/1",
        access=access,condition="",party={},lamps=[[x,2.812,.721]],loot_table="pharmacy_shelf",
        history=("The last relief group closed the side ambulance entrance and left the visitor register at intake."
            if wide else "The recovery desk kept keys for the pavilion across Governor. The porters barred the lift."),
        construction=("Double-sided outpatient rooms on a transverse corridor." if wide else
                      "Inline recovery rooms against the spine of a reinforced concrete ward."),
        roof="Membrane, screened cooling plant and paired fan cowls above the staff core.",
        rooms=[],walls=[],openings=[],floors=[],volumes=[],stairs=[],fixtures=[],joinery=[],searches=[],
        objectives=[],overrides={},aprons=[a],spawn=[x,-e["drop_m"],e["length_m"]+.281],
        clinic=dict(broad=wide,grade=deepcopy(frame["grade"]),returns=deepcopy(frame["returns"])))
    f=Storey(p,"street",rise)
    w,d=p["width"]/2-.3,p["depth"]-.3
    if wide:
        broad(p,f,w,d)
    else:
        narrow(p,f,w,d)
    f.cut("entry","front","waiting",x,0,1.388,2.527,"door","conditional" if wide else "operable")
    if wide:
        p.update(condition=p["id"]+"_access",credential=deepcopy(brief["credential"]))
        p["openings"][-1].update(reader=[x-1.133,1.406,.147],condition=p["condition"])
    for j in range(1,prop["proposed_storeys"]):
        key="ward_"+str(j)
        u=Storey(p,key,3.763 if wide else 3.53)
        u.room(key,"ward",[-w,-d,w,-.3],False)
        for face,n,span in (("front",6 if wide else 2,2*w),("rear",6 if wide else 2,2*w),
                            ("east",4 if wide else 8,d-.3),("west",4 if wide else 8,d-.3)):
            pitch=span/n
            for i in range(n):
                if (face=="rear" and not wide) or (face=="east" and i==n-1) or (wide and face=="west" and i==1):
                    continue
                for t in (-1,1):
                    c=(i+.5+.179*t)*pitch
                    at=c-w if face in ("front","rear") else -c-.3
                    u.cut(key+"_"+face+"_"+str(i*2+(t+1)//2),face,key,at,
                          .857,pitch*.294,2.179 if wide else 1.969)
    p["stairs"].append(dict(id="staff",state="sealed",floors=[q["id"] for q in p["floors"]],
                            rect=p["clinic"]["tower"]))
    fit(p)
    site_program.validate_fit(p,frame,brief)
    city_credentials.route(p)
    p["views"]=site_program.check_views(p,views(p))
    return p


def narrow(p,f,w,d):
    f.room("waiting","waiting_room",[-w,-7.74,w,-.30])
    f.room("gallery","corridor",[-w,-37.68,-2.017,-7.9])
    f.room("lifts","lift_lobby",[-w,-41.58,w,-37.84])
    tower=[-w,-d,w,-41.74]
    p["clinic"]["tower"]=tower
    f.room("riser","stair_hall",tower,False)
    f.wall("line","west",-2.017,-22.79,29.78,.16)
    for name,z in (("turn",-7.74),("wards",-37.68),("core",-41.58)):
        f.wall(name,"front",0,z,w*2,.16)
    f.cut("triage","turn","gallery",-3.278,0,1.719,2.368,"passage","open","waiting")
    f.cut("wards","wards","lifts",-3.278,0,1.737,2.368,"passage","open","gallery")
    f.cut("lift_1","core","riser",1.711,0,1.682,2.417,"door","sealed","lifts")
    f.cut("staff_door","core","riser",-2.298,0,1.314,2.35,"door","sealed","lifts")
    f.cut("waiting_light","front","waiting",-1.823,.795,3.868,2.398)
    for j in range(5):
        f.cut("walk_"+str(j),"west","gallery",-10.693-5.896*j,1.611,2.956,1.393)
    for i,(room,use) in enumerate((("consult","office"),("exam","exam_room"),("care","recovery"),("linen","stockroom"))):
        z=-7.9-7.485*i
        f.room(room,use,[-1.857,z-7.325,w,z])
        if i<3:
            f.wall(room,"front",(w-1.857)/2,z-7.325,w+1.857,.16)
        f.cut("to_"+room,"line",room,z-2.161,0,1.421,2.39,"door" if i==1 else "passage",
              "operable" if i==1 else "open","gallery")
        if i!=3:
            f.cut(room+"_light","east",room,z-3.974,1.907,3.571,1.412)


def broad(p,f,w,d):
    # Public route across the front to the glazed transfer hall and examination bays.
    f.room("waiting","waiting_room",[-5.139,-10.573,8.173,-.3])
    f.room("consult","office",[-w,-10.573,-5.299,-.3])
    f.room("exam","exam_room",[8.333,-10.573,w,-.3])
    f.room("gallery","corridor",[-w,-14.486,w,-10.733])
    f.room("care","recovery",[-w,-d,-4.356,-14.646])
    f.room("lifts","lift_lobby",[-4.196,-19.531,5.297,-14.646])
    f.room("linen","stockroom",[5.457,-d,w,-14.646])
    tower=[-4.196,-d,5.297,-19.691]
    p["clinic"]["tower"]=tower
    f.room("riser","stair_hall",tower,False)
    for name,x in (("left",-5.139),("right",8.333)):
        f.wall(name,"east",x,-5.4365,10.273,.16)
    f.wall("core","front",.5505,-19.531,9.493,.16)
    for name,x in (("store",5.457),("bay",-4.196)):
        f.wall(name,"east",x,-(d+14.646)/2,d-14.646,.16)
    for name,z in (("upper",-10.573),("lower",-14.486)):
        f.wall(name,"front",0,z,w*2,.16)
    for name,u in (("consult",-8.396),("exam",12.075),("waiting",2.343)):
        f.cut("to_"+name,"upper","gallery",u,0,1.63,2.373,"door" if name=="exam" else "passage",
              "operable" if name=="exam" else "open",name)
    for name,u in (("care",-8.841),("lifts",1.731),("linen",9.655)):
        f.cut("to_"+name,"lower",name,u,0,1.705,2.432,"passage","open","gallery")
    f.cut("lift_1","core","riser",2.498,0,1.789,2.527,"door","sealed","lifts")
    f.cut("staff_door","core","riser",-2.432,0,1.372,2.384,"door","sealed","lifts")
    f.cut("transfer","east","linen",-18.649,0,2.327,2.683,"door","sealed")
    for j,(room,x) in enumerate((("consult",-14.071),("consult",-8.383),("waiting",-1.983),
                                ("exam",10.864),("exam",15.541))):
        f.cut("bay_"+str(j),"front",room,x,1.898 if room!="waiting" else .864,3.908,1.535 if room!="waiting" else 2.447)
    for j in range(2):
        f.cut("rest_"+str(j),"rear","care",-14.282+j*5.957,1.429,4.112,2.054)
    for face in ("east","west"):
        f.cut("end_"+face,face,"gallery",-12.591,.779,2.472,2.536)


def fit(p):
    rooms={q["id"]:LevelRoom(p,q) for q in p["rooms"] if q["reachable"]}
    wide=p["clinic"]["broad"]
    for name,r in rooms.items():
        a,b,c,d=r.rect
        x,z=(a+c)/2,(b+d)/2
        if name=="waiting":
            sign_in(r,c-.613,-4.821,-90)
            r.post("slips",c-.004,-4.836,-90,y=1.846,label="ADMISSIONS" if wide else "RECOVERY",cards=[
                ["WEST","DAY","BAY 1"],["KEYS","CLERK","ONLY"],["DESK","NOON","THU"],["HALL","EAST","WAIT"]]
                if wide else [["PASSES","RELIEF","DESK"],["LIFT","HELD","PORTER"],["QUIET","UNTIL","9 AM"],["BEDS","4 TO 6","PM"]])
            for k in range(2 if wide else 1):
                r.add("wait_"+str(k),"valley_props/bench",a+.383,-2.184-k*2.357,90,
                      solid=("wood",1.8,.87,.568,-.018))
            r.add("chair","valley_props/wheelchair",a+.563,-6.662 if wide else -4.994,87,
                  solid=("metal",.598,1.017,.816,-.013))
            r.add("clock","lunch_room/wall_clock",a+.017,-2.272,90,y=2.057)
            r.add("bulletin","homestead/landscape",x-2 if wide else x+1,b+.035,y=1.786)
            if wide:
                for j in range(2):
                    for side in (-1,1):
                        r.add("pair_"+str(j*2+(side+1)//2),"valley_props/bench",
                              -1.551+side*.302,-3.035-j*2.063,side*90,
                              solid=("wood",1.8,.87,.568,-.018))
                built(r,"journals",-1.532,-7.302,0,(1.612,.489,.856))
                r.add("queue","valley_props/bench",c-.391,-8.669,-90,solid=("wood",1.8,.87,.568,-.018))
            else:
                built(r,"journals",-1.822,-1.648,0,(1.612,.489,.856))
                r.add("companion","parlor/mid_century_lounge_chair",-.916,-6.536,27,solid=("wood",.862,1.045,.896))
        elif name=="gallery":
            if wide:
                for j in range(2):
                    r.add("line_"+str(j),"valley_props/bench",-2.184+j*2.086,b+.448,
                          solid=("wood",1.8,.87,.568,-.018))
            continue
        elif name=="consult":
            desk=table(r,c-.606,z,-90)
            r.add("patient","valley_props/chair",c-2.094,z+1.738,87,solid=("wood",.534,.982,.598,-.008))
            r.add("locker","valley_props/steel_locker",a+.569,b+.483,
                  solid=("metal",.9,1.95,.582,.041))
            r.post("record",x,b+.004,0,y=1.964,label="RECORDS",cards=[
                ["HOLD","A","DAY"],["SEND","4","PM"],["ENTRY","B","NIGHT"],["JUNE","FILE","1"]])
            if wide:
                r.add("clinic","valley_props/bench",a+.389,z,90,solid=("wood",1.8,.87,.568,-.018))
                r.add("files","valley_props/steel_locker",a+1.571,b+.483,solid=("metal",.9,1.95,.582,.041))
                built(r,"triage",-12.318,z,0,(2.022,.778,1.142))
                for j in range(3):
                    r.add("family_"+str(j),"valley_props/chair",-12.937+j*.691,z+.967,177+j*4,
                          solid=("wood",.534,.982,.598,-.008))
                r.add("nurse","valley_props/chair",-11.938,z-.941,-3,solid=("wood",.534,.982,.598,-.008))
                r.add("chair_out","valley_props/wheelchair",a+.554,-2.87,73,solid=("metal",.598,1.017,.816,-.013))
            else:
                r.add("relief","parlor/mid_century_lounge_chair",1.437,-13.852,36,solid=("wood",.862,1.045,.896))
        elif name in ("exam","care"):
            if name=="care":
                divider=-10.224 if wide else 1.922
                built(r,"drape",divider,z if wide else z-1.849,90 if wide else 0,(2.486,2.419,.148))
                r.add("family_chair","parlor/mid_century_lounge_chair",a+1.831,b+1.039,34,
                      solid=("wood",.862,1.045,.896))
                if wide:
                    r.add("family_escort","parlor/mid_century_lounge_chair",c-1.332,b+1.053,-47,
                          solid=("wood",.862,1.045,.896))
                    r.add("patient_chair","valley_props/wheelchair",-12.977,d-.921,171,solid=("metal",.598,1.017,.816,-.013))
                    r.post("staff_roll",a+.004,-18.344,90,y=1.71,label="OBSERVATION",cards=[
                        ["CALL","DESK","32"],["LAST","KEY","B"],["FAMILY","ONE","EACH"],["VISIT","AFTER","4"]])
            else:
                built(r,"screen",c-2.286,z-1.641,0,(2.486,2.419,.148))
                r.post("station",c-(3.267 if wide else 1.644),b+.004,y=1.766,label="EXAMINATION",cards=[
                    ["LIGHT","NEW","BULB"],["CART","TRAY","TOP"],["BAGS","LOW","SHELF"],["USED","RETURN","CART"]])
                if wide:
                    r.add("exam_escort","valley_props/chair",10.257,-3.094,93,solid=("wood",.534,.982,.598,-.008))
                    r.add("exam_spare","valley_props/medical_cart",9.033,-5.619,90,
                          solid=("metal",.912,1.071,.549,.014))
                    r.add("appliance","valley_props/medical_cabinet",c-1.113,b+.313,
                          solid=("metal",.9,1.95,.582,.041))
                    built(r,"wc_cart",c-4.025,b+.53,0,(1.821,1.013,.864),"metal")
            for i in range(2 if wide and name=="care" else 1):
                u=c-2.209-i*6.517
                built(r,name+"_"+str(i),u,z,0,(1.079,1.192,2.281),"metal")
                r.add(name+"_light_"+str(i),"valley_props/exam_lamp",u-.961,z-.471,81,
                      solid=("metal",.532,1.718,.555))
                r.add(name+"_cart_"+str(i),"valley_props/medical_cart",u-1.188,z+.55,180,
                      solid=("metal",.912,1.071,.549,.014))
            sink=r.add(name+"_sink","valley_props/kitchen_counter",a+.425,b+1.893,90,solid=("wood",2.43,.903,.696,.022))
            put(sink,"valley_props/wash_bottle",.433,.903,-.062,8)
            put(sink,"valley_props/discarded_disposable_glove",-.414,.906,.071,-12)
            r.add(name+"_cabinet","valley_props/medical_cabinet",c-.344,d-1.268,-90,
                  solid=("metal",.9,1.95,.582,.041))
        elif name=="linen":
            cabinet=r.add("supplies","valley_props/medical_cabinet",a+1.197 if wide else c-1.158,b+.307,
                          solid=("metal",.9,1.95,.582,.041))
            p["searches"].append(dict(parts._search(cabinet),role="health"))
            r.add("chiller","valley_props/fridge",a+2.283 if wide else c-2.427,b+.441,
                  solid=("metal",.752,1.8,.78,.034))
            rack=r.add("supply","valley_props/shelf_metal",c-.405,b+3.522,-90,solid=("metal",1.964,2,.628))
            put(rack,"merchants/supply_carton",-.46,1.9435,.041,5)
            put(rack,"market/case_pack",.434,1.9435,-.027)
            r.add("carry","valley_props/medical_cart",a+.729,b+2.783,
                  solid=("metal",.912,1.071,.549,.014))
            if wide:
                built(r,"cartons",a+6.491,b+4.355,0,(2.512,2.054,2.374))
                built(r,"cartons_back",a+6.491,b+1.857,0,(2.512,2.054,2.374))
                for j in range(3):
                    r.add("stack_"+str(j),"valley_props/pallet_stack",a+3.296+j*1.354,d-2.362,3-j*2,
                          solid=("wood",1.21,.7,1.012))
                r.post("custody",a+.004,-19.261,90,y=1.875,label="CLEAN STORE",cards=[
                    ["SEAL","CASE","43"],["COUNT","SIX","ALL"],["USED","WEST","BAY"],["LIFT","STAFF","ONLY"]])
        elif name=="lifts":
            r.add("porters","valley_props/bench",c-.445,z,-90,solid=("wood",1.8,.87,.568,-.018))
            r.add("lift_staff","merchants/staff_plate",a+.007,z,90,y=1.863)
            r.add("spare_chair","valley_props/wheelchair",a+.626,z,87,
                  solid=("metal",.598,1.017,.816,-.013))
    for r in rooms.values():
        a,b,c,d=r.rect
        n=max(1,round((c-a)/4.72))
        m=max(1,round((d-b)/4.922))
        for i in range(n):
            for j in range(m):
                r.light(a+(c-a)*(i+.5)/n,b+(d-b)*(j+.5)/m,shadow=i+j==0 and r.id in ("exam","waiting"))
    check(p)


def views(p):
    w,d=p["width"]/2,p["depth"]
    wide=p["clinic"]["broad"]
    x,_,_=p["spawn"]
    v=dict(front=[-.241,1.78 if not wide else 2.51,21.676 if wide else 19.611,0,7.984,-.131,67],
        street=[-w-7.41,2.918,16.558,-.515,5.654,-1.679,71],
        approach=[x-1.125,1.485-p["aprons"][0]["drop"],6.013,x,1.633,-.141,65],
        east=[w+20.155,5.113,-d/2,w-.109,6.336,-d/2-2,78],
        west=[-w-17.962,4.492,-d/2,-w+.413,6.526,-d/2,77],
        rear=[-3.671,4.215,-d-17.384,.284,6.126,-d+.13,72],
        roof=[8.113,38.863,-d/2+16.882,0,14.115,-d/2,71],
        threshold=[x+.58,1.531,1.171,x,1.473,-.113,68])
    for r in p["rooms"]:
        if not r["reachable"]:
            continue
        a,b,c,e=r["rect"]
        u,z=(a+c)/2,(b+e)/2
        v[r["id"]]=[a+1.213,1.584,b+.864,c-.944,1.162,e-1.337,76]
        if r["id"]=="waiting":
            v["waiting"]=[x,1.59,-1.268,u,1.247,-5.831,83]
            v["register"]=[c-2.176,1.592,-4.322,c-.614,1.17,-4.584,53]
        if r["id"]=="consult":
            v["consult"]=[a+1.049,1.613,e-1.67,c-1.04,1.117,z,75]
        if r["id"] in ("exam","care"):
            v[r["id"]]=([u,1.623,e-1.487,c-3.861,1.185,z-1.176,76] if wide else
                        [a+1.372,1.584,e-.946,c-2.173,1.226,z,71]) if r["id"]=="care" else (
                         [c-1.227,1.536,e-1.377,c-3.068,1.074,z,71] if wide else
                         [u+.251,1.599,e-1.036,u+.573,1.21,z-1.076,73])
            v["pads_"+r["id"]]=[c-1.106,1.427,z+.639,c-2.038,.965,z-.782,58]
            if r["id"]=="care":
                v["casters"]=[c-1.287,1.301,z+1.345,c-1.784,.186,z+.86,42]
                if wide:
                    v["curtain"]=[-14.916,1.56,-17.978,-11.128,1.367,-20.59,64]
            else:
                v["sink"]=[a+2.376,1.561,b+1.381,a+.393,1.067,b+1.985,65]
        if r["id"]=="gallery":
            v["gallery"]=[a+.856,1.62,z,c-1.037,1.543,z-.026,63] if wide else [u,1.599,e-.92,u,1.515,z,67]
        if r["id"]=="lifts":
            v["lifts"]=[u-.765,1.598,e-.638,1.598,1.359,b,74]
        if r["id"]=="linen":
            v["linen"]=[u,1.62,e-.995,u,1.118,b+.414,75]
    if wide:
        v["reader"]=[x-.757,1.479,.984,x-1.122,1.392,.151,57]
        v["transfer"]=[w+4.054,1.185,-17.817,w-.143,1.643,-18.892,68]
        v["family"]=[-10.245,1.56,-4.684,-12.257,.831,-5.592,64]
    else:
        v["notice"]=[-2.966,1.571,-15.842,-2.116,1.869,-17.673,64]
    return v

