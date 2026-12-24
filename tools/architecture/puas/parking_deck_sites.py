"""South 10th, paired open-air ramps behind the locked night gates.

The 39 m slab has opposed inclines between two turning aprons. Heights on the
rear half-landings are explicit. The top rear deck has a level return lane.
"""
from copy import deepcopy
from math import atan2, cos, hypot, pi, sin

from . import site_program
from .city_plan import Storey
from .plan import require

RISE = 3.21
RUN = 15.
CENTER = 6.32
TRACKS = (4.62,8.02)
EDGES = (2.52,10.12)
VEHICLE = dict(width=1.96,reach=3.643,tail=1.157,height=1.936)
GATE = (CENTER,7.65)


def turn(street=False):
    """Station poses of both rear axles in the entrance and in the 180° returns."""
    for lane in TRACKS:
        radius=lane+4.19 if street else lane
        for j in range(81):
            t=(.779 if street else pi)*j/80
            yield (lane, lane+radius*(cos(t)-1), (3.15 if street else 0)+radius*sin(t), t)


def section(veh=VEHICLE):
    """Reject an unserviceable cross-section before any geometry is created."""
    a,b=TRACKS
    inner,outer=EDGES
    h=veh["width"]/2
    reach=max(veh["reach"],veh["tail"])
    swept=hypot(a+h,reach)
    final=hypot(b+h,reach)
    side=min(a-inner-h,outer-b-h)
    turn_room=min(b-h-swept,12.-.31-final)
    pitch=RISE*.5/RUN
    overhead=RISE-.388-pitch*reach
    require(side>.35 and turn_room>.24 and overhead>veh["height"]+.2 and pitch<.12
            and (b+h-CENTER)<GATE[1]*.5,"no two-way vehicle turn or headroom")
    return dict(vehicle=dict(veh),axes=list(TRACKS),swept=[round(swept,4),round(final,4)],
                side_space=round(side,4),passing=round(turn_room,4),pitch=pitch,
                headroom=round(overhead,4),ramp_edges=list(EDGES),
                stops=[dict(y=round(i*RISE/2,4),apron="rear" if i%2 else "front") for i in range(8)])


def program(frame,brief):
    site_program.check_brief(brief)
    prop=frame["proposal"]
    require(brief["parcel"]==frame["parcel_id"]=="way/225274664" and
            set(brief)=={"id","parcel","title","seed","fit"} and
            frame["width"]==39.8465 and frame["depth"]==39 and frame["upper_extension"]["rise_m"]==RISE
            and not frame["upper_extension"]["required"] and not frame["party_walls"]
            and frame["grade"]["floor_clearance_m"][1]<2.74 and frame["site"]["edge"]==14
            and prop["family"]=="parking_deck" and prop["proposed_storeys"]==4 and
            prop["proposed_access"]=="inaccessible","unsupported parking ramp")
    p={k:deepcopy(frame[k]) for k in site_program.FIELDS}
    p.update(id=brief["id"],title=brief["title"],seed=brief["seed"],schema="puas/2",fixture=False,
        review_only=True,usage="commercial",site=deepcopy(frame["site"]),parking=section(),
        archetype="parking_deck/1",access="inaccessible",condition="",loot_table="",party={},
        history="The last cashier locked out the payment island. The day cards stayed in the hopper.",
        roof="Two exposed parking levels, stair tower cap, grated troughs and return drains.",
        construction="Concrete parking bands. Opposing half-rises between level turning ends.",
        rooms=[],walls=[],openings=[],floors=[],volumes=[],fixtures=[],searches=[],objectives=[],
        overrides={},aprons=[],lamps=[[-17.385,2.568,.362],[4.62,2.727,.402],[8.02,2.727,.402]])
    keys=["street","second","third","fourth"]
    p["stairs"]=[dict(id="exit",state="sealed",floors=keys,rect=[-19.474,-8.092,-14.761,-.369])]
    w=p["width"]*.5-.3
    for i,key in enumerate(keys):
        f=Storey(p,key,RISE)
        f.room(key,"parking",[-w,-38.7,w,-.3],False)
        if not i:
            f.cut("shutter","front",key,CENTER,0,GATE[1],2.624,"door","sealed")
            f.cut("pedestrian","front",key,-17.385,0,1.248,2.327,"door","sealed")
        else:
            f.cut(key+"_stair","front",key,-17.385,1.146,1.273,1.176)
        f.cut(key+"_return","west",key,-4.139,.976,1.168,1.314)
        if i<3:
            for j,(u,width) in enumerate(((-10.185,6.99),(-2.319,7.306),(6.32,7.654),(14.922,8.769))):
                if i or j!=2:
                    f.cut(key+"_drive_"+str(j),"front",key,u,1.191,width,1.53,"window","sealed")
            for face in ("east","west"):
                for j in range(4):
                    if face=="west" and j<2:
                        continue
                    f.cut(key+"_"+face+str(j),face,key,-3.451-6.476*j,1.266,5.945,1.415,"window","sealed")
        if i:
            for j in range(5):
                f.cut(key+"_riser_"+str(j),"rear",key,(j-2)*7.827,.024,7.359,1.135,"window","sealed")
            for face in ("east","west"):
                for j in range(2):
                    f.cut(key+"_"+face+"_slot_"+str(j),face,key,-30.007-j*5.639,.024,5.109,1.135,"window","sealed")
    site_program.validate_fit(p,frame,brief)
    p["views"]=site_program.check_views(p,views())
    return p


def views():
    return dict(
        front=[.335,1.229,31.166,.117,4.973,-2.113,56],
        street=[-31.262,1.228,22.414,-9.816,4.339,-.472,63],
        approach=[13.66,1.63,7.538,7.445,1.735,-.133,71],
        east=[43.341,2.422,-17.761,18.34,5.859,-18.794,63],
        west=[-33.267,2.198,-8.413,-18.524,4.672,-14.184,74],
        guard=[14.863,19.473,-9.136,2.123,9.456,-19.264,58],
        rear=[8.024,1.411,-64.493,-5.945,4.847,-36.718,67],
        roof=[-9.377,41.947,-31.938,-.173,9.915,-19.678,73],
        lock=[-17.723,1.23,1.334,-16.914,1.107,-.159,59],
        threshold=[-15.344,1.441,3.433,-17.551,1.444,-.165,62],
        shutter=[8.839,1.519,2.282,7.978,1.404,-.15,56],
        reader=[6.979,1.438,2.495,6.332,1.18,.856,51],
        tower=[-25.057,1.264,6.098,-18.827,5.935,-4.253,71],
        screen=[-3.097,1.631,.856,-4.526,1.915,-1.612,61],
        drain=[-19.213,-.585,-41.484,-18.631,.324,-39.098,66],
        turn=[14.671,24.153,-38.433,-.972,10.623,-28.654,69])

