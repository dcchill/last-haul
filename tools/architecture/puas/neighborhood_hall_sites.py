"""A raised assembly hall with an archive service hatch, fitted to an actual street."""
from copy import deepcopy
from math import ceil
import re

from . import city_credentials, site_program
from .city_plan import Storey, require
from .city_furnish import parts, put
from .lunch_furnish import LevelRoom
from .neighborhood_hall_furnish import PULLS, socket
from .row_house_sites import check


ASSOCIATIONS={
    "library": ("READERS", "BOOK FUND", "pine", "Neighbors pooled subscriptions to reopen a reading room."),
    "relief": ("RELIEF", "FLOOD FUND", "wine", "Volunteers recorded the street names of displaced households."),
}


def program(frame,brief):
    site_program.check_brief(brief)
    q=frame["proposal"]
    key=brief.get("association","relief")
    rise=frame["upper_extension"]["rise_m"]
    e=frame["entry"]
    access=q["proposed_access"]
    control=access=="conditional"
    w,d=frame["width"],frame["depth"]
    require(key in ASSOCIATIONS and not set(brief)-{"id","title","parcel","fit","seed","association","credential"}
            and re.fullmatch(r"[A-Za-z0-9][ A-Za-z0-9.&'-]{1,24}",brief["title"]),"incomplete hall brief")
    require(q["family"]=="neighborhood_hall" and q["proposed_storeys"]==2
            and frame["review_only"] and not frame["site"]["fixture"]
            and frame["parcel_id"]==frame["site"]["id"]==brief["parcel"]
            and not frame["radius"] and not frame["upper_extension"]["bridge_review"]
            and not set(frame["issues"])-{"extended approach"} and not frame["upper_extension"]["required"]
            and 12.65<=w<=17.79 and 10<=d<=19 and d==frame["level_depth_m"]==frame["total_depth_m"]
            and 4.08<=rise<=4.283 and (not control or d>=12.93),"unsupported hall grade or section")
    require(e and e["kind"]=="slab" and not e["landing_m"] and e["toe_m"][1]<=.02
            and e["road"]==frame["site"]["frontage"]["road"] and e["floor_y_m"]==frame["origin"][1]
            and e["gap_m"]>e["length_m"]+.39 and .975<=w/2-abs(e["offset_m"])
            and 0<=e["drop_m"]<=.32*e["length_m"],"unqualified hall approach")
    require(access in ("partial","conditional") and control==bool(q["need"])==("credential" in brief),
            "hall credential mismatch")
    name,fund,paint,history=ASSOCIATIONS[key]
    s=1 if e["offset_m"]>0 else -1
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    p.update(schema="puas/2",fixture=False,review_only=True,site=deepcopy(frame["site"]),
        id=brief["id"],seed=brief["seed"],title=brief["title"],usage="civic",access=access,
        history=history,archetype="neighborhood_hall/1",roof="Standing seams on paired rafters with a louvered gable",
        construction="Brick return walls, timber weatherboards, iron tie plates and a raised granite approach.",
        party={a["wall"]:a["owner"] for a in frame["party_walls"] if a["ground"]},
        rooms=[],walls=[],openings=[],floors=[],volumes=[],stairs=[],fixtures=[],joinery=[],searches=[],
        objectives=[],overrides={},condition="",loot_table="filing_drawer",
        spawn=[e["offset_m"],-e["drop_m"],e["length_m"]+.28],
        aprons=[dict(portal="porch",length=e["length_m"],drop=e["drop_m"],span=e["span_m"],landing=0)],
        lamps=[[e["offset_m"],2.689,.58]],
        hall=dict(grade=deepcopy(frame["grade"]),hand=s,axis=e["offset_m"],duty=fund,paint=paint,
                  returns=deepcopy(frame["returns"]),label=name,association=key))
    if control:
        p.update(credential=deepcopy(brief["credential"]),condition=p["id"]+"_member")
    layout(p,rise,control)
    city_credentials.route(p)
    fit(p)
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views(p))
    return p


def layout(p,rise,live):
    h=p["hall"]
    s=h["hand"]
    c=p["width"]/2-.3
    z=.30-p["depth"]
    # Local positive u points to the side containing the service archive.
    # The stair is on the opposite side even if the front door is offset.
    def interval(a,b):
        return sorted((s*a,s*b))
    def rect(a,b,back,front=-.30):
        l,r=interval(a,b)
        return [l,back,r,front]
    split=-min(4.62,3.67+(-z-9.7)*.18)
    left,right=-c+1.897,c-3.249
    mid=(left+right)/2
    gate=c-1.492
    start=-2.646
    end=round(start-max(6.541,rise/.653),5)
    stair=rect(-c,left-.16,end,start)
    h.update(split=split,aisle=s*mid,bay=right-left)
    f=Storey(p,"street",rise)
    f.room("foyer","reception",rect(left,c,split))
    f.room("hall","stair_hall",rect(-c,left-.16,z),live)
    f.room("assembly","meeting_room",rect(left,right,z,split-.16))
    f.room("archive","records_office",rect(right+.16,c,z,split-.16))
    f.wall("screen","front",s*(left+c)/2,split,c-left,.16)
    f.wall("string","east" if s>0 else "west",s*left,(z-.3)/2,-z-.3,.16)
    f.wall("hatch","west" if s>0 else "east",s*right,(z+split-.16)/2,split-.16-z,.16)
    width=min(1.54,2*(c-abs(h["axis"])-.116))
    f.cut("porch","front","foyer",h["axis"],0,width,2.412,
          "door" if live else "passage","conditional" if live else "open")
    if live:
        p["openings"][-1].update(condition=p["condition"],reader=[h["axis"]-s*(width/2+.383),1.472,.136])
    f.cut("to_hall","string","hall",-1.346,0,1.414,2.423,
          "passage" if live else "door","open" if live else "sealed","foyer")
    f.cut("aisle","screen","assembly",s*mid,0,1.847,2.525,"passage","open","foyer")
    f.cut("registry","screen","archive",s*gate,0,1.209,2.303,"door","operable","foyer")
    h["hatch_z"]=round(split-2.797,5)
    f.cut("pass","hatch","archive",h["hatch_z"],1.013,1.687,1.137,"window","glazed","assembly")
    # Only place a paired shutter where its return clears its neighbors.
    for i,u in enumerate((left+1.521,left+4.411,c-1.701)):
        if abs(u-abs(h["axis"]))>2.467:
            f.cut("light_"+str(i),"front","foyer",s*u,.946,1.124,2.105)
    if "rear" not in p["party"]:
        for i,side in enumerate((-1,1)):
            f.cut("light_back_"+str(i),"rear","assembly",s*(mid+side*(right-left)*.307),1.185,1.227,1.914)
    t=Storey(p,"upper",3.566)
    t.room("gallery","landing",rect(-c,left-.16,z,end if live else -.30),live)
    t.room("committee","committee_room",rect(left,right,z),live)
    t.room("reading","reading_room",rect(right+.16,c,z),live)
    t.wall("string","east" if s>0 else "west",s*left,(z-.3)/2,-z-.3,.16)
    t.wall("divide","west" if s>0 else "east",s*right,(z-.3)/2,-z-.3,.16)
    t.cut("gallery_entry","string","gallery",end-1.298 if live else z+1.521,0,1.475,2.361,
          "passage" if live else "door","open" if live else "sealed","committee")
    t.cut("library","divide","reading",-2.672,0,1.311,2.301,
          "passage" if live else "door","open" if live else "sealed","committee")
    count=max(2,int((right-left)/2.71))
    for i in range(count):
        u=left+(i+.5)*(right-left)/count
        t.cut("sash_"+str(i),"front","committee",s*u,.811,1.109,1.929)
    t.cut("reading_light","front","reading",s*gate,.811,1.085,1.929)
    if "rear" not in p["party"]:
        for i,side in enumerate((-1,1)):
            t.cut("back_"+str(i),"rear","committee",s*(mid+side*(right-left)*.271),.927,1.218,1.983)
        t.cut("library_light","rear","reading",s*gate,.94,1.073,1.991)
    flight=dict(id="stair",rect=stair,floors=["street","upper"],state="sealed")
    if live:
        flight.update(a="hall",b="gallery",travel="-z",steps=ceil(rise/.183),state="open")
        p["lamps"] += [[stair[0]+.333,2.53+i*rise*.36,start-.594-(start-end)*.3635*i] for i in range(3)]
    p["stairs"].append(flight)


def reading_collections(rooms):
    """Arcade's circulating back issues, study copies and acquisitions desk."""
    r=rooms["reading"]
    l,b,e,f=r.rect
    # Short runs leave space to turn with an open folio. The front opening
    # faces the existing reading table. Never put a case across that route.
    for name,axis,z,turn in (("gazette",e-.395,-5.317,-90),("almanac",e-.395,-8.641,-90),
                             ("serials",l+.395,-10.249,90)):
        r.add(name,"joinery/ward_archive",axis,z,turn,solid=("wood",2.19,2.13,.592))
    r.add("wildflowers","homestead/sorrel",l+.014,-6.592,90,y=1.809)
    r.add("river_view","homestead/landscape",e-.014,-11.839,-90,y=1.736)
    r.post("reading_copy",e-.008,-6.971,-90,y=1.606,cards=[["DAILY","ON FILE","4 PM"]])
    r.post("weekly",l+.008,-8.439,90,y=1.629,cards=[["WEEKLY","NO LOANS","JUNE"]])
    r=rooms["committee"]
    l,b,e,f=r.rect
    # The west stacks back onto the reading room. The opposite bay
    # accommodates the secretary, leaving the stair entrance clear.
    for name,z in (("minutes",-5.228),("donors",-7.626),("survey",-12.102)):
        r.add(name,"joinery/ward_archive",l+.395,z,90,solid=("wood",2.19,2.13,.592))
    r.add("river_plate","lunch_room/hills",l+.014,-9.853,90,y=1.805)
    r.add("ornamental","homestead/fern",e-.012,-3.319,-90,y=1.698)
    bureau=r.add("secretary","kit/office_desk",e-.634,-6.151,-90,solid=("metal",2,.7875,.9472))
    put(bureau,"homestead/loose_pages",-.206,.7875,.094,13)
    put(bureau,"valley_props/chipped_ceramic_mug",.695,.7875,-.036,-22)
    r.add("clerk","valley_props/chair",e-1.823,-6.319,71,solid=("wood",.534,.982,.598,-.008))
    r.post("endowment",e-.008,-6.155,-90,y=1.749,label="BOOK FUND",
           cards=[["BINDERY","QUOTE","8 MAY"],["PAPERS","RENEW","15 MAY"],
                  ["DONORS","TEA","3 PM"],["RETURNS","DUE","MONDAY"]])
    r.light(e-1.857,-6.061,warm=True)
    r.light(l+1.572,-6.376,warm=True)
    r.light(l+1.572,-11.563,warm=True)



def fit(p):
    rooms={r["id"]:LevelRoom(p,r) for r in p["rooms"] if r["reachable"]}
    h=p["hall"]
    s,mid=h["hand"],h["aisle"]
    x=p["width"]/2-.3
    r=rooms["foyer"]
    z=h["split"]
    u=mid+s*2.731
    desk=r.add("dispatch","joinery/ward_register",u,z+.487,kind="desk",solid=("wood",1.92,.934,.78))
    desk.update(terminal=[.246,1.257,.105],operator=parts._point(desk,.246,1.297))
    r.post("requests",u,z+.004,y=2.012,label=h["duty"],
           cards=[[h["label"],"APRIL","9 AM"],["REPORT","DUE","5 PM"],["RESERVE","PICK UP","12"],
                  ["CLAIMS","SIGN","FORM 3"]])
    r.add("coats","joinery/coat_rail",mid-2.389*s,z+.356,kind="dresser",solid=("wood",2.213,1.899,.642))
    for offset in (-2.36,1.983):
        r.light(mid+s*offset,-1.854,warm=True,shadow=offset<0)
    r.light((x-1.317)*s,-1.925)
    r=rooms["assembly"]
    l,b,e,f=r.rect
    n=min(6,max(2,int((f-b-2.317)/1.182)))
    h.update(rows=n)
    for j in range(n):
        for a in (-1,1):
            r.add(f"pew_{j}_{a}","joinery/ward_seat",mid+a*1.794,f-1.276-j*1.183,180,
                  solid=("wood",1.958,.963,.601))
    r.add("hatch","joinery/hatch",(x-3.249-.006)*s,h["hatch_z"],-s*90)
    r.add("time","lunch_room/wall_clock",(-x+1.897+.018)*s,f-2.338,s*90,y=2.127)
    r.add("rostrum","joinery/lectern",mid,b+1.111,solid=("wood",.877,1.27,.61))
    r.post("motions",mid,b+.004,y=2.217,label=h["label"]+" MEETING",
           cards=[["CHAIR","OPEN","1"],["NOTES","READ","2"],["DUES","AUDIT","3"],["RECESS","VOTE","4"]])
    for i in (-1,1):
        r.add("assistant_"+str(i),"valley_props/chair",mid+i*1.949,b+.664,-i*12,solid=("wood",.534,.982,.598,-.008))
    for i in range(ceil((f-b)/3.115)):
        for sign in (-1,1):
            r.light(mid+sign*1.872,b+(i+.5)*(f-b)/ceil((f-b)/3.115),warm=True,shadow=i==0)
    r=rooms["archive"]
    l,b,e,f=r.rect
    u=(l+e)/2
    r.add("ledgers","joinery/ward_archive",(x-.411)*s,f-1.906,-s*90,kind="dresser",
          solid=("wood",2.19,2.13,.592))
    bureau=r.add("bureau","kit/office_desk",u,b+.587,solid=("metal",2,.7875,.9472))
    put(bureau,"valley_props/portable_radio",.683,.7875,-.121,3)
    put(bureau,"homestead/loose_pages",-.088,.7875,.017,12)
    put(bureau,"valley_props/chipped_ceramic_mug",-.78,.7875,.231,-17)
    r.post("hold",u,b+.004,y=1.803,cards=[["CLAIM","BY MAIL","6 MAY"]])
    r.add("writer","valley_props/chair",u,b+1.702,171,solid=("wood",.534,.982,.598,-.008))
    if f-b>8.1:
        r.add("locked","valley_props/steel_locker",(x-.422)*s,b+3.164,-90*s,solid=("metal",.9,1.95,.582,.041))
        r.add("stored","valley_props/crate",(x-.754)*s,b+4.796,solid=("wood",1.213,1.195,1.042))
    for i in range(ceil((f-b)/3.41)):
        r.light(u,b+(i+.5)*(f-b)/ceil((f-b)/3.41),shadow=i==0)
    if "hall" in rooms:
        r=rooms["hall"]
        r.light(s*(-x+.868),-1.309,warm=True)
        r=rooms["gallery"]
        r.light(s*(-x+.868),p["stairs"][0]["rect"][1]-1.356,warm=True)
        r=rooms["committee"]
        l,b,e,f=r.rect
        center=.5*(b+f)
        r.add("table","joinery/ward_table",mid,center,solid=("wood",1.59,.782,4.124))
        for side in (-1,1):
            for i in range(4):
                r.add(f"member_{side}_{i}","valley_props/chair",mid+side*(1.229+i*.017),
                      center-1.472+.991*i,-90*side+.72*i,solid=("wood",.534,.982,.598,-.008))
        for i in (-1,1):
            r.add("console_"+str(i),"homestead/reading",mid+i*1.782,f-1.237,
                  solid=("wood",1.098,.44,.598))
            r.add("leader_"+str(i),"parlor/mid_century_lounge_chair",mid+i*1.797,b+1.377,-21*i,
                  solid=("wood",.862,1.045,.896))
        r.post("meeting",mid,b+.004,y=1.881,label="COMMITTEE",
               cards=[[h["label"],"SIGN","5 PM"],["REVIEW","VOTE","2 PM"],["CHAIR","DUES","12"],
                      ["RECORDS","CLOSED","SUNDAY"]])
        for i in range(5):
            r.light(mid,center+2.664*(i-2),warm=True,shadow=i==2)
        r=rooms["reading"]
        l,b,e,f=r.rect
        u=(l+e)/2
        for i in range(3):
            r.add("reader_"+str(i),"parlor/mid_century_lounge_chair",(x-.754)*s,f-1.719-i*2.765,
                  -93*s+9*i,solid=("wood",.862,1.045,.896))
        r.add("folio","homestead/reading",(x-.419)*s,-3.437,-90*s,solid=("wood",1.098,.44,.598))
        r.add("portrait","homestead/fern",(x-.018)*s,-3.44,-90*s,y=1.771)
        r.add("shelf","joinery/ward_archive",(x-.437)*s,b+2.166,-90*s,solid=("wood",2.19,2.13,.592))
        for i in range(4):
            r.light(u,b+(i+.5)*(f-b)/4,warm=True,shadow=i==1)
    if p["id"]=="franklin_arcade":
        reading_collections(rooms)
    fixtures={a["id"]:a for a in p["fixtures"]}
    p["searches"]=[socket(fixtures[key]) for key in PULLS]
    check(p)


def views(p):
    h=p["hall"]
    w,d=p["width"]*.5,p["depth"]
    c=sum(t["height"] for t in p["floors"])
    x,mid,s=h["axis"],h["aisle"],h["hand"]
    y=1.663-p["aprons"][0]["drop"]
    v=dict(street=[w+2.54,y,w*1.688,0,3.98,-.56,69],
           front=[-.644,y,w*2.156,0,4.761,-.43,63],
           east=[w+4.941,c+2.628,-d*.168,w,3.243,-d*.582,75],
           west=[-w-4.174,c+2.99,-d*.755,-w,3.573,-d*.421,76],
           rear=[w*.314,c+1.298,-d-w*1.73,0,4.12,-d+.03,63],
           roof=[w+5.606,c+max(w,d)*.972,-d*.744,0,c+.78,-d*.474,75],
           approach=[x-.633*s,1.633-p["aprons"][0]["drop"]*.49,2.996,x,1.936,.114,76],
           foyer=[mid,1.624,-1.046,mid+s*1.47,1.335,h["split"],77],
           assembly=[mid+.345,1.714,h["split"]-.974,mid,1.351,-d+.846,76],
           lectern=[mid+.203,1.501,-d+2.698,mid,1.017,-d+1.315,54])
    fixtures={f["id"]:f for f in p["fixtures"]}
    for tag,key in (("coats","coats"),("registry","dispatch"),("archive","ledgers"),("hatch","hatch")):
        f=fixtures[key]
        x0,z=parts._point(f,.108,2.133)
        if tag=="hatch":
            # Stand in the side aisle between the benches and service wall.
            x0,z=parts._point(f,-.145,.578)
        u,_,a=f["at"]
        v[tag]=[x0,1.447,z,u,1.577 if tag=="hatch" else 1.17,a,85 if tag=="hatch" else 69]
    if p["condition"]:
        o=next(o for o in p["openings"] if "reader" in o)
        q,a,b=o["reader"]
        v["reader"]=[q+.354*s,1.351,1.051,q,a,b,62]
        rise=p["floors"][1]["y"]
        a,end,b,start=p["stairs"][0]["rect"]
        u=(a+b)/2
        v.update(hall=[u,1.62,-.91,u,3.351,end+.981,76],
                 gallery=[u,rise+1.629,end-1.437,u,2.123,start+.331,73],
                 committee=[mid+1.369,rise+1.705,-d+3.291,mid,rise+.784,-d*.5,68],
                 reading=[-s*(-w+2.64),rise+1.547,-2.691,s*(w-1.435),rise+1.019,-7.046,73])
    return v
