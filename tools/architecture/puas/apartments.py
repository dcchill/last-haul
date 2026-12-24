"""Closed walk-ups. Survey frames for East Main and East Grace, outside both pilots.
The approach drops are measured at the centre of each bottom tread. All
partitions and stair wells describe private leases. No simulated street access.
"""
from .city_plan import Storey, surveyed, validate, require

EAST = dict(key="east_veranda",way="way/225586244",edge=2,shift=.0059,y=16.412,
    digest="63546ea9eeaa94363a16aa7f6ea0ee8bbe0f1579d0b1cdc38d7fc1f8d7381e5f",
    width=11.5475,depth=31.91196,count=4,party={"west":"way/225586243"},foot=1.142,
    title="Sparrow House",seed=201947,
    story="The dressmakers kept their rooms above the wash house. The last superintendent "
          "took the brass name strips from the bells before he chained the front door.")
GRACE = dict(key="grace_court",way="way/371544518",edge=0,shift=.017465,y=25.185,
    digest="f47129947554dc78c6bb494c27d3e2eddb2d78bfb4021630b962bf5e24b19896",
    width=25.61929,depth=8.9664,count=3,party={"rear":"way/499567535"},foot=2.719,
    title="Aster Court",seed=205134,
    story="The hillside flats used separate stairs and shared a boiler. One caretaker kept "
          "a dry coal cellar behind the low end of the granite front.")


def frame(site, rise, keys):
    require(type(rise) in (float,int) and 3.224<=rise<=3.594 and len(keys)==site["count"],
            "outside closed walk-up section")
    p=surveyed(site["key"],site["way"],site["edge"],site["width"],site["depth"],
               site["y"],site["shift"],.25)
    require(p["survey_sha256"]==site["digest"],"repeat apartment survey")
    p.update(title=site["title"],seed=site["seed"],history=site["story"],access="inaccessible",
             archetype="walkup/1",roof="Coped masonry, flue pairs and standing seam",
             party=dict(site["party"]),stairs=[],aprons=[],lamps=[],loot_table="",
             lease=dict(levels=keys,foundation=site["foot"],entries=[]))
    return p


def stoop(p,x,number,drop,steps):
    require(.132<drop/steps<.189 and 1.031+.292*(steps-1)+.69<p["site"]["frontage"]["gap_m"],
            "exterior stair exceeds its approach")
    p["lease"]["entries"].append(dict(axis=x,number=number,drop=drop,steps=steps))
    p["lamps"].append([x,2.591,.42])


def veranda(*, rise=3.363, bays=3):
    """The front stair reaches an external gallery with a separate door per flat."""
    require(type(bays) is int and bays in (3,4),"unsupported gallery bay count")
    keys=["street","first","second","third"]
    p=frame(EAST,rise,keys)
    p.update(construction="Common brick and pressed iron, east gallery on braced steel bents")
    w,d=p["width"]/2-.3,p["depth"]-.3
    side=2.124
    mid=(side+w)/2
    end=-7.517
    p["lease"].update(pattern="veranda",bays=bays)
    p["stairs"].append(dict(id="main",floors=keys,state="sealed",rect=[side,end,w,-.3]))
    stoop(p,mid,2019,.748,5)
    for i,key in enumerate(keys):
        f=Storey(p,key,rise if i else 3.867)
        hall=key+"_well"
        front=key+"_front"
        f.room(hall,"stair_hall",[side,end,w,-.3],False)
        f.room(front,"flat",[-w,end,side-.16,-.3],False)
        f.wall("spine","east",side,(end-.3)/2,-.3-end,.16)
        f.cut(key+"_return","spine",front,-1.552,0,1.076,2.22,"door","sealed",hall)
        if not i:
            f.cut("entry","front",hall,mid,0,1.581,2.852,"door","sealed")
        else:
            f.cut(key+"_well","front",hall,mid,.614,1.632,2.185)
        for j in range(3):
            x=-w+(side-.16+w)*(j+.5)/3
            f.cut(key+"_view_"+str(j),"front",front,x,.753,1.326,1.95)
        f.cut(key+"_stair","east",hall,-3.561,1.175,.847,1.376)
        f.cut(key+"_gallery","east",hall,-6.042,0,1.075,2.228,"door","sealed")
        span=(d+end)/bays
        for j in range(bays):
            name=f"{key}_suite{j}"
            z=end-j*span
            f.wall("wall"+str(j),"front",0,z,w*2,.16)
            f.room(name,"flat" if i or j!=bays-1 else "wash_house",
                   [-w,-d if j==bays-1 else z-span,w,z-.16],False)
            f.cut(name+"_door","east",name,z-1.32,0,1.111,2.185,"door","sealed")
            for k in range(2):
                f.cut(name+"_sash"+str(k),"east",name,z-(.489+.234*k)*span,.892,1.008,1.694)
        for j in range(4):
            x=(j-1.5)*2.54
            if not i and j==1:
                f.cut("wash_exit","rear",name,x,0,1.318,2.313,"door","sealed")
            else:
                f.cut(key+"_back"+str(j),"rear",name,x,.985,1.171,1.641)
    p["lease"]["bents"]=bents(p)
    return validate(p)


def bents(p):
    """The first and last gallery posts carry the two end rails."""
    start,end=4.769,p["depth"]-2.114
    doors=sorted(-q["at"][2] for q in p["openings"] if q["floor"]=="street"
                 and q["wall"]=="east" and q["kind"]=="door" and q["a"]=="exterior")
    require(len(doors)==p["lease"]["bays"]+1 and start<doors[0]<doors[-1]<end,
            "gallery must cover every private entrance")
    posts=[start,*[(a+b)/2 for a,b in zip(doors,doors[1:])],end]
    posts+= [(a+b)/2 for a,b in zip(posts,posts[1:]) if b-a>4.5]
    return sorted(round(x,6) for x in posts)


def court(*, rise=3.409, spread=2.876):
    """Two transverse stairs separate the paired leases. A blind rear retains the hill."""
    require(type(spread) in (float,int) and 2.66<=spread<=3.144,"oriel opening outside spandrel")
    keys=["street","one","two"]
    p=frame(GRACE,rise,keys)
    p.update(construction="Lime over brick, paired bowed bays and granite cheeks on the hill")
    w,d=p["width"]/2-.3,p["depth"]-.3
    p["lease"].update(pattern="court",spread=spread)
    for side,label in [(-1,"lower"),(1,"upper")]:
        x=side*6.25
        p["stairs"].append(dict(id=label,floors=keys,state="sealed",rect=[x-1.599,-7.728,x+1.599,-.3]))
        stoop(p,x,2051 if side<0 else 2053,2.139 if side<0 else 1.293,12 if side<0 else 8)
    for i,key in enumerate(keys):
        f=Storey(p,key,rise if i else 3.832)
        f.wall("fire","east",.132,-p["depth"]/2,d-.3,.264)
        for s in [-1,1]:
            x=s*6.25
            unit=key+("_lower" if s<0 else "_upper")
            hall=unit+"_core"
            f.room(hall,"stair_hall",[x-1.644,-d,x+1.644,-.3],False)
            if i:
                f.cut(hall+"_light","front",hall,x,.538,1.584,2.24)
            else:
                f.cut(hall+"_entry","front",hall,x,0,1.554,2.873,"door","sealed")
            for sign in [-1,1]:
                outer=s==sign
                leaf=unit+("_end" if outer else "_court")
                edge=x+sign*1.644
                f.wall(leaf,"east" if sign<0 else "west",edge,-p["depth"]/2,d-.3,.16)
                a,b=sorted((edge+.16*sign,s*(w if outer else .132)))
                f.room(leaf,"flat",[a,-d,b,-.3],False)
                f.cut(leaf+"_lease",leaf,leaf,-1.667,0,1.104,2.173,"door","sealed",hall)
                if outer and i:
                    f.cut(leaf+"_oriel","front",leaf,(a+b)/2,.622,spread,2.133)
                else:
                    for j in [-1,1]:
                        f.cut(leaf+"_light"+("L" if j<0 else "R"),"front",leaf,
                              (a+b)/2+j*(b-a)*.237,.791,1.196,1.836)
                if outer:
                    for j in range(3):
                        f.cut(leaf+"_return"+str(j),"east" if s>0 else "west",leaf,
                              -2.049-j*2.451,.877,1.192,1.709)
    return validate(p)
