"""Former leaf store and map press tenancies. Isolated surveyed loft studies.

The public office, service core and street openings move with their bay
boundaries. The other tenants' leases stay behind real fire doors. Surveyed
entries and party faces may only change after a new SiteFrames review.
"""
from .city_plan import Storey, surveyed, validate, require


SITES={
    "franklin_cask":dict(way="way/207771785",width=24.03694,depth=35.09486,y=15.261,shift=.07144,
        sha="4d281a31f87842247b3516e2519ea576f57cf7d94ea3ed1d4721ae582c0fce0d",
        entry=-10.99847,span=1.64,drop=.146,length=3.,pad=1.684,seed=192413,
        party={"rear":"way/207771810"},exposed="east",cover="brick",
        title="Cask House Lofts",usage="residential",
        history="The barrel store became flats. A joiner still kept the west stair in service "
                "to reach his rooms above the parcel office. The tenant lift is chained off.",
        roof="Coped brick cornice with a lift tower and a wired roof light over the stair",
        construction="Recessed masonry bays on three-quarter piers and timber beams seated on iron posts"),
    "cary_colter":dict(way="way/225274634",width=38.80815,depth=28.52862,y=18.459,shift=.071375,
        sha="7f6b0b769056080e4a1af2d50293f579d7e04789a0d08c70691cdd43c678ae4b",
        entry=17.41649,span=1.78,drop=.127,length=2.,pad=3.411,seed=110947,
        party={"east":"way/225274633"},exposed="west",cover="wash",
        title="Colter Map Company",usage="commercial",
        history="The forwarding house let its east floor to a cartographer. A broken plate stopped "
                "the last run of flood maps. The millworkers' flats use a separate stair.",
        roof="Twin stepped gables, zinc ridges and a freight hoist above the old loading bay",
        construction="Limewashed paired stores, granite basement, timber imposts and strapped beams")
}


def base(key, levels, rise):
    require(type(levels) is int and levels in (3,4,5) and
            type(rise) in (int,float) and 3.43<=rise<=3.93,"outside loft section")
    v=SITES[key]
    p=surveyed(key,v["way"],2,v["width"],v["depth"],v["y"],v["shift"],.25)
    require(p["survey_sha256"]==v["sha"],"repeat loft entrance and party wall survey")
    p.update({k:v[k] for k in ("title","seed","history","usage","roof","construction")})
    p.update(access="partial",archetype="loft_conversion/1",party=dict(v["party"]),stairs=[],casework=[],
        aprons=[dict(portal="entry",length=v["length"],drop=v["drop"],span=v["span"])],
        spawn=[v["entry"],-v["drop"],v["length"]+.37],lamps=[[v["entry"],2.841,.62]],
        former=dict(side=v["exposed"],face=v["cover"],foot=v["pad"],entry=v["entry"],
                    levels=["street","loft","lease","attic","upper"][:levels],rise=rise))
    return p


def cut(f,key,room,x,*,window=1.518):
    if f.key=="street" and key=="entry":
        f.cut(key,"front",room,x,0,1.22 if x<0 else 1.469,2.573,"passage","open")
    elif f.key=="street" and key=="freight":
        f.cut(key,"front",room,x,0,2.972,3.127,"door","sealed")
    else:
        low=.829 if f.key!="street" else 1.014
        f.cut(f.key+"_"+key,"front",room,x,low,window,1.904 if f.key!="street" else 2.299)


def flank(f,rooms):
    """Always reserve the full return bay before setting a light."""
    p=f.p
    side=p["former"]["side"]
    width=1.488 if side=="east" else 1.612
    cuts=p["former"]["returns"]
    for j,(a,b) in enumerate(zip(cuts,cuts[1:])):
        z=-(a+b)/2
        name,=[room for top,base,room in rooms if base<z<top]
        f.cut(f"{f.key}_side{j}",side,name,z,1.142 if f.key!="street" else 1.326,width,1.713)


def rear(f,z):
    """Sealed flats on the return with one private core shared up the stack."""
    p=f.p
    w=p["width"]/2-.30
    d=p["depth"]-.30
    f.wall("break","front",0,z,2*w,.21)
    name=f.key+"_tenants"
    f.room(name,"private_flat",[-w,-d,w,z-.21],False)
    return name


def private_front(f,w,z,stop,west):
    p=f.p
    name=f.key+"_flat"
    hall=f.key+"_stair"
    f.wall("lift","east",stop,-(.30-z)/2,-z-.30,.16)
    a,b=(hall,name) if west else (name,hall)
    f.room(a,"private_hall" if west else "private_flat",[-w,z,stop-.16,-.30],False)
    f.room(b,"private_flat" if west else "private_hall",[stop,z,w,-.30],False)
    f.cut(f.key+"_latch","lift",a,-4.811,0,1.138,2.207,"door","sealed",b)
    return name,hall


def cask(*,levels=4,rise=3.654,divider=-1.142,service=7.25,bays=6):
    """A short stair within the residents' hall opens onto a second-floor flat."""
    require(type(divider) in (float,int) and -1.47<=divider<=-.893 and
            type(service) in (float,int) and 7.13<=service<=7.67 and
            type(bays) is int and bays in (5,6,7),"outside barrel store frame")
    p=base("franklin_cask",levels,rise)
    w,d=p["width"]/2-.30,p["depth"]
    rear_z=-12.9
    wall=6.46
    q=p["former"]
    q.update(pattern="barrels",piers=[-11.901,-9.50,-5.635,divider,2.706,wall-.08,11.794],
             core=wall,rear=rear_z,service=-service,
             returns=[.217,3.398,6.579,9.76,12.941]+
                     [round(12.941+(d-13.158)*j/bays,6) for j in range(1,bays+1)])
    keys=q["levels"]
    p.update(loot_table="office_desk",stairs=[
        dict(id="tenant",floors=keys,state="sealed",rect=[6.46,-10.837,10.048,-4.847]),
        dict(id="joiner",floors=keys[:2],state="open",a="hall",b="landing",
             rect=[-w,-10.426,-9.58,-3.274],steps=24,travel="-z")])
    p["lamps"]+=[[-11.472,2.423,-3.876],[-11.472,4.042,-6.381],[-11.472,5.658,-8.976]]
    for i,key in enumerate(keys):
        f=Storey(p,key,rise if i else 4.344)
        tenancy=rear(f,rear_z)
        if i>=2:
            name,hall=private_front(f,w,rear_z,wall,False)
            front=[name]*5+[hall]
        else:
            hall=key+"_stair"
            f.room(hall,"private_hall",[wall,rear_z,w,-.3],False)
            f.wall("lift","east",wall,-6.6,12.6,.16)
            f.wall("string","east",-9.42,-6.6,12.6,.16)
            if not i:
                f.room("hall","stair_hall",[-w,rear_z,-9.58,-.3])
                f.room("dispatch","management",[-9.42,-service,divider-.08,-.3])
                f.room("repair","maintenance",[-9.42,rear_z,divider-.08,-service-.16])
                f.room("common","living_room",[divider+.08,rear_z,wall-.16,-.3])
                f.wall("demise","east",divider+.08,-6.6,12.6,.16)
                f.wall("keys","front",(-9.42+divider-.08)/2,-service,divider-.08+9.42,.16)
                f.cut("foyer","string","hall",-1.721,0,1.57,2.525,"passage","open","dispatch")
                f.cut("work","keys","repair",-7.501,0,1.21,2.294,"door","operable","dispatch")
                f.cut("residents","demise","dispatch",-2.678,0,1.757,2.523,"passage","open","common")
                f.cut("street_lift","lift","common",-8.288,0,1.249,2.34,"door","sealed",hall)
                front=["hall","dispatch","dispatch","common","common",hall]
            else:
                f.room("landing","landing",[-w,rear_z,-9.58,-10.426])
                f.room("kitchen","kitchen",[-9.42,rear_z,-2.047,-7.491])
                f.room("bedroom","bedroom",[-9.42,-7.331,-2.047,-.3])
                f.room("parlor","parlor",[-1.887,-8.461,wall-.16,-.3])
                f.room("bath","washroom",[2.569,rear_z,wall-.16,-8.621])
                f.room("passage","passage",[-1.887,rear_z,2.409,-8.621])
                f.wall("wet","east",2.569,-10.7605,4.279,.16)
                f.wall("living","front",2.2065,-8.461,8.187,.16)
                f.wall("demise","east",-1.887,-6.6,12.6,.16)
                f.wall("bed","front",-5.7335,-7.331,7.373,.16)
                f.cut("loft_entry","string","landing",-11.627,0,1.332,2.26,"passage","open","kitchen")
                f.cut("dining","demise","kitchen",-11.143,0,1.673,2.362,"passage","open","passage")
                f.cut("wash","wet","passage",-10.52,0,1.16,2.273,"door","operable","bath")
                f.cut("residence","living","passage",-.149,0,1.66,2.352,"passage","open","parlor")
                f.cut("suite","demise","bedroom",-5.599,0,1.208,2.23,"door","operable","parlor")
                f.cut("private_lift","lift","parlor",-6.332,0,1.175,2.257,"door","sealed",hall)
                front=[None,"bedroom","bedroom","parlor","parlor",hall]
        f.cut(key+"_tenant","break",tenancy,8.961,0,1.148,2.233,"door","sealed",hall)
        for j,room in enumerate(front):
            a,b=q["piers"][j:j+2]
            if room is None:
                continue
            cut(f,"entry" if not j else ("freight" if j==5 else "sash"+str(j)),
                room,q["entry"] if not j and not i else (a+b)/2,window=1.128 if not j else 1.671)
        flank(f,[(0,rear_z,hall),(rear_z,-d,tenancy)])
        # The loading street is open to the east. A long painted trade name
        # occupies the blind stair return on the west side.
        for j in range(5):
            f.cut(f"{key}_court{j}","west",tenancy,-15.793-j*4.122,
                  1.155 if i else 1.719,1.401,1.625 if i else 1.51)
    return complete(p)


def colter(*,levels=4,rise=3.792,archive=7.419,bays=8):
    """A paired gable on a steep side street. The crest divides the two tenants."""
    require(type(archive) in (float,int) and 7.175<=archive<=7.616 and type(bays) is int and
            bays in (7,8,9),"outside map press frame")
    p=base("cary_colter",levels,rise)
    w,d=p["width"]/2-.3,p["depth"]
    rear_z=-15.06
    wall=-5.059
    q=p["former"]
    q.update(pattern="atlas",core=wall,rear=rear_z,service=-archive,
             posts=[[.517,-4.851],[11.659,-4.851],[-2.695,-10.409],[11.492,-10.409]],
             piers=[-19.25,-14.544,-9.772,-4.979,-.137,3.115,6.269,10.718,15.417,19.25],
             returns=[.299+14.73*j/4 for j in range(4)]+
                     [15.029+(d-15.328)*j/(bays-4) for j in range(bays-3)])
    keys=q["levels"]
    p.update(loot_table="tool_cabinet",stairs=[
        dict(id="private",floors=keys,state="sealed",rect=[-8.907,-9.232,-5.351,-2.519])])
    for i,key in enumerate(keys):
        f=Storey(p,key,rise if i else 4.687)
        tenancy=rear(f,rear_z)
        if i:
            suite,hall=private_front(f,w,rear_z,wall+.16,True)
            front=[hall]*3+[suite]*6
        else:
            hall=key+"_stair"
            f.wall("lift","east",wall+.16,-7.68,14.76,.16)
            f.room(hall,"private_hall",[-w,rear_z,wall,-.3],False)
            f.wall("mill","east",6.349,-7.68,14.76,.16)
            f.wall("wall","front",(w+6.349)/2,-archive,w-6.349,.16)
            f.room("showroom","reception",[6.349,-archive,w,-.3])
            f.room("archive","stockroom",[6.349,rear_z,w,-archive-.16])
            f.room("studio","studio",[wall+.16,rear_z,6.189,-.3])
            f.cut("map_works","mill","studio",-3.724,0,2.051,2.761,"passage","open","showroom")
            f.cut("records","wall","archive",9.066,0,1.177,2.213,"door","operable","showroom")
            f.cut("gates","lift",hall,-11.882,0,1.226,2.331,"door","sealed","studio")
            front=[hall]*3+["studio"]*3+["showroom"]*3
        f.cut(key+"_tenant","break",tenancy,-6.868,0,1.318,2.195,"door","sealed",hall)
        for j,room in enumerate(front):
            a,b=q["piers"][j:j+2]
            if not i and j==2:
                f.cut("flats","front",hall,(a+b)/2,0,1.49,2.617,"door","sealed")
                continue
            cut(f,"entry" if j==8 else ("freight" if j==0 else "light"+str(j)),room,
                q["entry"] if j==8 and not i else (a+b)/2,window=1.628 if i else 2.217)
        flank(f,[(0,rear_z,hall),(rear_z,-d,tenancy)])
        for j in range(8):
            axis=(j-3.5)*4.616
            f.cut(f"{key}_back{j}","rear",tenancy,axis,1.118 if i else 1.628,
                  1.687 if i else 1.395,1.633 if i else 1.711)
    return complete(p)


def complete(p):
    from .loft_variants_furnish import fit
    validate(p)
    fit(p)
    return validate(p)
