"""Closed city lodgings. A rail hotel with a public stair and a rear staff
stair, or two independent rooming houses sharing a raised masonry terrace.
Both use the same dimensional room and opening compiler. The private leases
are optical returns and never receive a raid insertion or allocation.
"""
from copy import deepcopy
from math import ceil
from .city_plan import Storey, surveyed, validate
from .plan import require

RAIL = dict(id="rail_hotel", parcel="way/207703635", edge=0, shift=.079245, level=5.85,
            width=17.91649, depth=42.43341, clearance=[.08008,1.57188], party={}, street_drop=.206,
            survey="46a56aaf9de6485ce83ece2e90868b011d69af74d4776ac62062628301c07366",
            levels=4, suites=1, seed=177304, number=1706, title="Cypress Hotel",
            history="Rail crews once ate at the west windows before signing on. The station agent "
                    "removed the register when the last relief train failed to arrive.")
TERRACE = dict(id="n19_residence", parcel="way/371544508", edge=10, shift=.59931, level=18.226,
               width=18.48884, depth=22.05633, cornice_stop=8.119, clearance=[.0808,2.95071],
               party={"east":"way/371544509","west":"way/371544507"}, street_drop=3.374,
               survey="9db1d12e66f9ac8f7cf96b930d2a39e7a60df134a4a9ad06ad1de7115c9bfa3c",
               levels=3, suites=2, seed=191814, number=318, title="Lee Court",
               history="A sewing contractor rented the two sides of the hill house by the week. "
                       "After a month without water both stair doors were bolted and the rooms emptied.")


def wing(p,f,unit,left,right,count):
    key=f.key+"_"+str(unit)
    first=f.key=="street"
    unit_width=right-left
    mid=(right+left)*.5
    back=-p["depth"]+.3
    length=-.3-back
    hotel=p["lodging"]["suites"]==1
    side=.99 if hotel else .855
    corridor=key+"_passage"
    f.room(corridor,"reception" if first else "landing",[mid-side,back,mid+side,-.3],False)
    for face in ("front","rear"):
        if first and not (face=="rear" and p["lodging"].get("lightwell")):
            f.cut(key+"_"+face+"_door",face,corridor,mid,0,1.44 if hotel else 1.32,
                  2.866 if face=="front" else 2.29,"door","sealed")
        else:
            f.cut(key+"_"+face+"_light",face,corridor,mid,.862,1.156,1.812)
    if first:
        p["lodging"]["portals"].append(mid)
    for sign,orient in [(-1,"west"),(1,"east")]:
        line=key+"_"+orient
        face=mid+side*sign
        f.wall(line,"east" if sign<0 else "west",face,(-.3+back)/2,length,.16)
        a,b=(left,face-.16) if sign<0 else (face+.16,right)
        require(b-a>=2.82,"guestroom too tight")
        # Secondary stair is the last interior bay when there are two street doors.
        stair=1 if sign<0 else (count-2 if hotel else None)
        span=length/count
        require(span>4.3,"stair landing pinched")
        for i in range(count):
            name=line+"_"+str(i)
            front=-.3-i*span
            rear=back if i==count-1 else front-span+.16
            axis=(front+rear)*.5
            use="bedroom"
            if first:
                use=("dining" if hotel else "parlor") if i==0 else ("kitchen" if i==count-1 else "office")
            if i==stair:
                use="stair"
                if first:
                    p["stairs"].append(dict(id=line,floors=p["lodging"]["levels"],state="sealed",
                                            rect=[a+.12,rear+.08,min(a+3.51,b-.12),front-.08]))
            f.room(name,use,[a,rear,b,front],False)
            f.cut(name+"_entry",line,name,front-1.16,0,1.07,2.108,"door","sealed",corridor)
            if i:
                f.wall(name+"_divide","front",(a+b)*.5,front+.16,b-a,.16)
            if orient not in p["party"]:
                n=2 if hotel and i!=stair else 1
                for j in range(n):
                    x=axis+(j-(n-1)*.5)*2.12
                    f.cut(name+"_flank_"+str(j),orient,name,x,1.083 if i==stair else .833,
                          .934 if i==stair else 1.166,1.65)
            if i==0 or i==count-1:
                wall="front" if not i else "rear"
                n=max(1,round((b-a)/2.65))
                for j in range(n):
                    x=a+(b-a)*(j+.5)/n
                    tall=first and not i
                    suffix="left" if (j+unit+i+(sign==1))%2 else "right"
                    f.cut(f"{name}_{wall}_{j}_{suffix}",wall,name,x,.656 if tall else .847,
                          min(1.453 if tall else 1.189,(b-a)/n-.838),2.139 if tall else 1.77)


def compile_lodging(site, *, bays=None, rise=3.425):
    require(site["suites"] in (1,2) and 3<=site["levels"]<=5 and 3.24<=rise<=3.64,
            "unreviewed lodging height or stair organization")
    if "frame" in site:
        frame=site["frame"]
        p={k:deepcopy(frame[k]) for k in ("site","origin","yaw","parcel_id","survey_sha256","width","depth","radius")}
        p.update(id=site["id"],schema="puas/2",fixture=False,review_only=True,rooms=[],volumes=[],
                 floors=[],openings=[],walls=[],fixtures=[],searches=[],objectives=[],condition="",overrides={})
    else:
        p=surveyed(site["id"],site["parcel"],site["edge"],site["width"],site["depth"],
                   site["level"],site["shift"],.25)
    require(site["survey"]==p["survey_sha256"] and site["clearance"][0]>=.08,"repeat lodging survey")
    w=p["width"]*.5
    count=bays if bays is not None else round((p["depth"]-.6)/5.47)
    require(type(count) is int and 4<=count<=10,"invalid lodging bay count")
    levels=["street",*["rooms_"+str(i) for i in range(1,site["levels"])]]
    hotel=site["suites"]==1
    step_count=ceil(site["street_drop"]/.175)
    inset=site.get("landing",1.562 if hotel else 1.973)
    require(inset+(step_count-1)*.322+.6<p["site"]["frontage"]["gap_m"],"stoop intrudes into street")
    p.update(archetype="boarding_house/1",access="inaccessible",title=site["title"],seed=site["seed"],
             construction=("Brick railway hotel with paired stair towers and iron marquee" if hotel else
                           "Duplex on coursed granite plinth, two open timber porches on masonry cheeks"),
             history=site["history"],party=site["party"],roof="Coped masonry with stair lanterns and flue stacks",
             loot_table="",stairs=[],aprons=[],lamps=[],
             lodging=dict(suites=site["suites"],levels=levels,number=site["number"],count=count,
                          portals=[],cornice_stop=site.get('cornice_stop',w+.052),steps=step_count,drop=site["street_drop"],landing=inset,
                          foundation=site["clearance"][1]+.251))
    if "frame" in site:
        p["lodging"].update(site["fittings"])
    for i,level in enumerate(levels):
        f=Storey(p,level,3.997 if not i else rise)
        if hotel:
            wing(p,f,0,-w+.3,w-.3,count)
        else:
            f.wall("fire","east",.14,-p["depth"]/2,p["depth"]-.6,.28)
            wing(p,f,0,-w+.3,-.14,count)
            wing(p,f,1,.14,w-.3,count)
    if hotel:
        # The waiting list belongs on the opposite jamb to the tenant buzzer.
        leaves=[o for o in p["openings"] if o["run"]=="street_front"]
        door=next(o for o in leaves if o["kind"]=="door")
        occupied=[(o["u"]-o["width"]/2-.082,o["u"]+o["width"]/2+.082) for o in leaves]
        bell=door["u"]+door["width"]/2+.239
        occupied.append((bell-.121,bell+.121))
        candidates=[(a[1]+b[0])*.5 for a,b in zip(sorted(occupied),sorted(occupied)[1:])
                    if b[0]-a[1]>.679]
        require(candidates,"no safe jamb for crew board")
        p["lodging"]["board"]=round(min(candidates,key=lambda x:abs(x-door["u"])),5)
    for x in p["lodging"]["portals"]:
        p["lamps"].append([x,2.658,.852])
    return validate(p)


def rail(**kwargs):
    return compile_lodging(RAIL,**kwargs)


def terrace(**kwargs):
    return compile_lodging(TERRACE,**kwargs)
