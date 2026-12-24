"""Assembly roof, iron apron rails, service fittings and district-specific dais."""
from math import atan2, ceil, cos, hypot, pi, radians, sin, tau
from city_build import (SIDES,X,Y,Z,beam,bend,box,group,lathe,lettering,local,
                        ring,rod,rx,ry,rz,section,solid,stock)
from neighborhood_hall_build import floor, clapboards
from neighborhood_hall_furnish_build import seat, register, council, rail, archive, pull, sheet
from counter_sites_build import slab
from lunch_build import elevation
from trade_interiors import flight


def approach(p,o):
    detail=p["hall"]
    slab(dict(p,counter=detail),o)
    ink=detail["paint"]
    a=p["aprons"][0]
    group("Portico")
    x,w=o["u"],o["width"]
    with local((x,0,0)):
        for s in SIDES:
            if a["drop"]>.37:
                u=s*(a["span"]*.5-.078)
                d,h=a["length"],a["drop"]
                count=ceil(d/.144)
                for i in range(count):
                    t=(i+.5)/count
                    if i%6:
                        rod("cast",(u,.099-h*t,d*t),(u,.943-h*t,d*t),.012,10)
                        ring("cast",(u,.735-h*t,d*t),X,.069,.009,16)
                    else:
                        lathe("cast",(u,-h*t,d*t),Y,[(-.061,.059),(.086,.057),(.143,.042),
                              (.174,.029),(.886,.028),(.934,.052),(.988,.024),(1.027,.049),(1.083,.017)],16)
                    solid("metal",(u,.461-h*t,d*t),(.057,.937,d/count))
                for v in (.113,.931):
                    rod("cast",(u,v,.045),(u,v-h,d-.047),.026,14)
                rod("gilt",(u,.954,.045),(u,.954-h,d-.047),.018,14)
            u=s*(w/2+.104)
            box(ink,(u,1.374,.088),(.151,2.738,.106),.004)
            for y in (.112,2.335,2.689):
                box("cream",(u,y,.131),(.207,.144,.158),.005)
            beam("walnut",(u,2.35,.118),(u,2.738,.796),.064,.087,.004)
            box(ink,(u,2.739,.469),(.11,.126,.87),.005)
            for i in (-1,0,1):
                rod("cream",(u+i*.043,.205,.145),(u+i*.043,2.227,.145),.014,10)
        box(ink,(0,2.533,.083),(w+.046,.171,.147),.007)
        lettering("cream",detail["label"],(0,2.535,.161),w*.782,.097,"Serif",.005)
        box("cream",(0,2.831,.411),(w+.531,.125,1.107),.008)
        box("cast",(0,2.743,.548),(.33,.073,.289),.005)
        lathe("opal",(0,2.521,.548),Y,[(0,.033),(.023,.061),(.071,.084),(.173,.096),
              (.196,.078),(.213,.054)],20)
        for i in range(6):
            x0,z0=.101*cos(i*tau/6),.101*sin(i*tau/6)+.548
            rod("cast",(x0,2.541,z0),(x0,2.728,z0),.006,8)
        ring("cast",(0,2.546,.548),Y,.102,.008,24)
        u=w/2+.227
        section(ink,[(-u,0),(u,0),(0,.439)],(0,2.887,.419),1.036)
        for side in SIDES:
            box("steel",(.5*side*u,3.131,.457),(hypot(u,.439)+.097,.056,1.128),
                .003,rz(-side*atan2(.439,u)))
            # The header is on paired brackets to keep the steep apron
            # clear. Turn the dentils back under each projected corner.
            for j in range(7):
                box("cream",(side*(u-.069),2.746,.159+j*.132),(.089,.067,.081),.003)
        for j in range(15):
            box("cream",((j-7)*u/7.68,2.747,.925),(.064,.071,.101),.003)
        ring("gilt",(0,3.073,.953),Z,.104,.011,36)
        lettering("cream","A" if detail["association"]=="relief" else "R",(0,3.073,.947),
                  .105,.115,"Serif",.005)
    if "reader" in o:
        with local(o["reader"]):
            box("walnut",(0,0,-.055),(.263,.477,.137),.008)
            box("gilt",(0,.193,.016),(.258,.024,.026),.002)
            box("cast",(0,-.019,.018),(.214,.355,.047),.006)
            lettering("cream","MEMBER",(0,.093,.043),.178,.042,"Sans",.004)
            for i in range(3):
                for j in range(3):
                    box("steel",(.051*(i-1),.013-.053*j,.046),(.036,.035,.021),.004)
            rod("cast",(0,.207,-.053),(0,1.318,-.053),.014,14)


def gable(p,y):
    w,d=p["width"]/2,p["depth"]
    ink=p["hall"]["paint"]
    h=min(w*.387,2.81)
    group("Roof")
    section("cream",[(-w,0),(w,0),(0,h)],(0,y,.006),.206)
    section("brick",[(-w,0),(w,0),(0,h)],(0,y,.119-d),.236)
    a=atan2(h,w)
    for s in SIDES:
        stock("roof",(w*s*.5,y+h*.5+.034,-d*.5+.09),(hypot(w,h)+.083,.122,d+.31),
              .005,rz(-s*a),"metal")
        for j in range(ceil(d/.529)):
            z=-(j+.5)*d/ceil(d/.529)
            box("steel",(w*s*.5,y+h*.5+.111,z),(hypot(w,h),.035,.031),.003,rz(-s*a))
        for yy,m in ((.079,"pine"),(-.011,"cream"),(-.114,"cast")):
            box(m,(w*s*.5,y+h*.5+yy,.204),(hypot(w,h)+.096,.104,.198),.003,rz(-s*a))
        for v in (.137,.191):
            box("brick",(s*(w-.072),y-v,-d/2),(.159,.068,d),.005)
    rod("pine",(0,y+h+.108,-d-.075),(0,y+h+.108,.332),.101,20)
    for i in range(1,16):
        box("cream",(0,y+h*i/16,.115),(2*w*(1-i/16),.024,.036),.003)
    for y0,v,t,mat in ((-.241,.352,.146,"cream"),(-.068,.418,.094,ink),(.031,.517,.121,"cream")):
        box(mat,(0,y+y0,.106),(2*w+.061,t,v),.005)
    for i in range(ceil(w*2/.153)):
        box("cream",((i+.5)*w*2/ceil(w*2/.153)-w,y-.171,.206),(.091,.117,.214),.004)
    # Double-lipped circular louver with angled blades and four anchoring tabs.
    v=y+.551*h
    rod("cast",(0,v,.097),(0,v,.159),.456,48)
    for r in (.459,.523):
        ring("cast" if r>.5 else "cream",(0,v,.164),Z,r,.034,48)
    for i in range(-4,5):
        t=i*.092
        box(ink,(0,v+t,.166),(2*(.444**2-t*t)**.5,.092,.053),.004,rx(.367))
    for side in SIDES:
        for u,z in ((side*.552,0),(0,side*.552)):
            rod("gilt",(u,v+z,.119),(u,v+z,.207),.026,8)
    box(ink,(0,y+.478,.16),(w*.956,.374,.109),.008)
    lettering("cream",p["title"].upper(),(0,y+.477,.22),min(len(p["title"])*.257,w*.891),
              .217,"Serif",.013)


def rostrum(h):
    ink=h["paint"]
    box("cast",(0,.055,0),(.834,.11,.561),.009)
    box("walnut",(0,.557,-.088),(.69,.917,.289),.012)
    box(ink,(0,.644,.177),(.591,.689,.071),.005)
    for s in SIDES:
        lathe("walnut",(s*.332,.095,.168),Y,[(0,.066),(.075,.066),(.117,.042),
            (.144,.057),(.791,.044),(.823,.061),(.926,.059)],16)
        box("gilt",(0,.648+.293*s,.215),(.532,.013,.014),.002)
    ring("gilt",(0,.64,.216),Z,.144,.009,32)
    lettering("cream",h["label"],(0,.639,.218),.227,.058,"Serif",.008)
    box("walnut",(0,1.038,0),(.874,.082,.589),.011)
    box("wood",(0,1.091,0),(.871,.028,.583),.006)
    sheet(-.164,1.105,.069,pi+.139,False)
    sheet(-.001,1.111,.047,pi-.088,True)
    # Brass hand bell and knurled turned grip under a black collar.
    lathe("gilt",(.269,1.105,.083),Y,[(0,.083),(.012,.087),(.018,.079),(.034,.063),
          (.096,.049),(.117,.028),(.12,.019)],32)
    lathe("walnut",(.269,1.216,.083),Y,[(0,.021),(.026,.028),(.039,.023),
          (.104,.018),(.143,.03),(.158,.021),(.164,.008)],16)
    for j in range(4):
        ring("cast",(.269,1.243+j*.007,.083),Y,.024,.002,18)


def catalogue(args):
    """Indexed card drawers under cloth bindings. Keep the measured upper pull."""
    reading=args[1]=="shelf"
    for s in SIDES:
        box("walnut",(s*1.051,1.036,0),(.067,2.072,.563),.006)
        box("umber",(0,.038 if s<0 else 2.082,0),(2.184,.071 if s<0 else .087,.581),.008)
    box("umber",(0,1.053,-.234),(2.056,2.044,.043),.004)
    box("cast",(0,.569,-.019),(2.035,1.018,.453),.005)
    classes=("PLAYS","VERSE","TRAVEL","NOVELS") if reading else ("LOANS","DUES","OVERDUE","MEMBERS")
    bays={
        "gazette":("CITY","COUNTY","WEEKLY","DAILY"),
        "almanac":("RIVER","SURVEYS","PLANTS","CLIMATE"),
        "serials":("INDEX","SERIALS","ISSUES","ANNUAL"),
        "minutes":("MINUTES","MOTIONS","RULES","REPORTS"),
        "donors":("GIFTS","BILLS","DUES","GRANTS"),
        "survey":("PLATS","STREETS","BRIDGES","DOCKS"),
    }
    classes=bays.get(args[1],classes)
    variation=list(bays).index(args[1])+2 if args[1] in bays else int(reading)
    for i,title in enumerate(classes):
        y=.188+.247*i
        count=4 if i!=3 else 2
        for j in range(count):
            u=(j+.5-count*.5)*2.012/count
            box("walnut",(u,y,.229),(2.012/count-.014,.229,.046),.006)
            box("gilt",(u,y-.039,.26),(.264,.059,.023),.004)
            box("linen",(u,y-.039,.273),(.233,.043,.007),.001)
            lettering("cast",title,(u,y-.039,.277),.163,.022,"Sans",.001)
            pull(u if i!=3 else (.407 if j else -.407),y+.035,.252)
    for level in range(3):
        h=1.118+level*.321
        box("walnut",(0,h-.024,0),(2.068,.047,.508),.005)
        for j in range(21):
            if (5*j-3*level+variation)%19 in (1,2,3,4):
                continue
            u=(j-10)*.094
            ht=.231+.041*cos(j*1.27+level+variation-int(reading))
            w=.072+.016*sin(j*2.136+level)
            z=.032+.017*sin(j+level)
            color=("wine","pine","umber","mat","walnut")[(j+3*level+variation)%5]
            box("linen",(u,h+ht*.5,z),(w-.008,ht-.007,.253),.002)
            for s in SIDES:
                box(color,(u+s*(w-.006)*.5,h+ht*.5,z),(.006,ht,.268),.001)
            box(color,(u,h+ht*.5,z+.13),(w,ht,.027),.006)
            for offset in (.046,ht-.043):
                box("gilt",(u,h+offset,z+.143),(w-.008,.007,.004),.001)
            if (j+2*level)%4:
                box("plaster",(u,h+.068,z+.145),(w*.723,.029,.003),.0007)


def service(args):
    """A rolling tambour and a recessed pull lock the hatch after hours."""
    library=args[0]=="BOOK FUND"
    box("cast",(0,1.578,-.086),(1.681,1.132,.043),.006)
    for j in range(13):
        box("pine" if library else "walnut",(0,1.061+j*.086,-.051),(1.621,.082,.046),.005)
    for side in SIDES:
        box("steel",(side*.781,1.577,-.019),(.064,1.124,.046),.004)
        for j in range(4):
            rod("cast",(side*.781,1.135+j*.283,-.013),(side*.781,1.135+j*.283,.015),.012,6)
    box("cast",(0,1.657,-.006),(.968,.272,.062),.008)
    lettering("cream","BOOK RETURNS" if library else "CLAIM FORMS",(0,1.681,.027),.732,.073,"Sans",.005)
    lettering("gilt","CLOSED",(0,1.591,.027),.299,.041,"Sans",.005)
    pull(0,1.199,-.038)
    for side in SIDES:
        rod("gilt",(side*.128,1.192,-.035),(side*.128,1.192,-.006),.017,14)


def shutters(p):
    """Painted louver leaves only where the apron, reader and adjacent windows clear."""
    door=next(o for o in p["openings"] if o["id"]=="porch")
    group("Shutters")
    for o in p["openings"]:
        if o["wall"]!="front" or o["kind"]!="window" or o["a"]!="exterior":
            continue
        x,y,z=o["at"]
        spread=o["width"]+.127
        if abs(x)+spread>p["width"]*.5-.095:
            continue
        if y<3.5 and abs(x-door["u"])<spread+door["width"]*.5+.633:
            continue
        if any(q is not o and q["a"]=="exterior" and q["floor"]==o["floor"]
                and q["wall"]=="front" and abs(q["u"]-x)<q["width"]+.121+spread
                for q in p["openings"]):
            continue
        h=o["height"]
        w=.5*o["width"]-.033
        for s in SIDES:
            with local((x+s*(spread-w/2),y,.157)):
                for side in SIDES:
                    box("pine",(side*(w/2-.037),h*.5,.006),(.074,h,.071),.003)
                for j in range(3):
                    box("pine",(0,.046+(h-.092)*j/2,.004),(w-.122,.091,.079),.003)
                for j in range(2):
                    for i in range(13):
                        box("cast",(0,j*h*.5+.127+i*(h*.5-.197)/12,0),(w-.131,.079,.023),.002,rx(.473))
                    a=.246+j*(h-.491)
                    rod("cast",(-s*(w/2-.064),a,-.176),(-s*(w/2-.064),a,.071),.013,10)
                    box("steel",(-s*(w/2-.037),a,.051),(.072,.091,.026),.002)


def build(p):
    h=p["hall"]
    w,d=p["width"]/2,p["depth"]
    a=p["floors"][1]["y"]
    y=a+p["floors"][1]["height"]
    live=bool(p["condition"])
    for run in p["walls"]:
        elevation(p,run)
        if run["face"]=="front" and run["thickness"]>.2:
            clapboards(p,run)
    low=max(h["grade"]["floor_clearance_m"])+.324
    group("Shell")
    stock("brick",(0,-low*.5-.007,-d/2),(2*w,low,d),collision="concrete")
    group("Interiors")
    stock("wood",(0,-.004,-d/2),(2*w-.207,.008,d-.207))
    floor(p,y,-w+.06,w-.06,-d+.056,-.054)
    if live:
        l,end,r,_=p["stairs"][0]["rect"]
        side=r if h["hand"]>0 else l
        if h["hand"]>0:
            floor(p,a,side,w-.06,-d+.06,-.061)
            floor(p,a,-w+.06,side,-d+.06,end)
        else:
            floor(p,a,-w+.06,side,-d+.06,-.061)
            floor(p,a,side,w-.06,-d+.06,end)
        flight(p)
    else:
        floor(p,a,-w+.06,w-.06,-d+.06,-.061)
        for o in p["openings"]:
            if o["floor"]=="upper" and o["kind"]=="window":
                x,v,z=o["at"]
                box("linen",(x,v+.924,z+(.466 if o["wall"]=="rear" else -.466)),
                    (o["width"]+.128,o["height"]+.201,.057),.005)
    group("Trim")
    for sign in SIDES:
        box("cream",(sign*(w-.071),y/2,.061),(.162,y,.137),.004)
        for j in range(ceil(d/2.5)):
            z=-(j+.5)*d/ceil(d/2.5)
            with local((sign*w,0,z),ry(sign*pi/2)):
                for lev in (a-.22,y-.42):
                    box("cast",(0,lev,.012),(.251,.339,.029),.007)
                    for k in (-1,0,1):
                        rod("steel",(0,lev+.107*k,.02),(0,lev+.107*k,.054),.029 if k else .044,6)
    box("cream",(0,a,.059),(w*2,.174,.176),.004)
    shutters(p)
    gable(p,y)
    approach(p,next(o for o in p["openings"] if o["id"]=="porch"))
    records=catalogue if h["association"]=="library" else archive
    recipes=dict(ward_register=register,ward_seat=seat,coat_rail=rail,ward_archive=records,hatch=service,
                 ward_table=council,lectern=rostrum)
    for item in p["fixtures"]:
        if item["asset"].startswith("joinery/"):
            group("HallJoinery")
            with local(item["at"],ry(radians(item["yaw"]))):
                recipe=recipes[item["asset"].split("/")[-1]]
                recipe(h if recipe is rostrum else (h["duty"],item["id"]))
