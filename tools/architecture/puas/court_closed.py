"""Enclosed apartment courts with measured stair and corridor connections.

Unreachable floors retain their physical shell and optical rooms. The
internal program records the dwelling, stair and service volumes privately.
"""
from itertools import combinations
from math import ceil
import re
from .city_plan import Storey, surveyed, validate
from .plan import require
from .lunch_sites import number


def basis(frame,b):
    q=frame["proposal"]
    site=frame["site"]
    ring=frame["parcel_id"].startswith("relation/")
    require(q["family"]=="court_flats" and q["group"] not in ("Main at 18th","Cary at 13th")
            and q["proposed_storeys"]==5 and q["proposed_access"]=="inaccessible"
            and frame["review_only"] is True and not site["fixture"] and not frame["entry"]
            and not site["reversed"] and frame["depth"]==frame["total_depth_m"]==frame["level_depth_m"]
            and not frame["upper_extension"]["required"] and not frame["upper_extension"]["bridge_review"]
            and frame["issues"]==(["undercroft review","inner returns"] if ring else ["undercroft review"]),
            "expected a private court with a clear street front")
    fields={"id","parcel","title","seed","trade","history"}
    require(fields<=b.keys()<=fields|{"fit","rise","unit_pitch"} and b["parcel"]==frame["parcel_id"] and
            re.fullmatch("[a-z][a-z0-9_]{2,42}",b["id"]) and type(b["seed"]) is int and
            0<=b["seed"]<=2147483647 and re.fullmatch("[A-Za-z][A-Za-z '&.-]{2,21}",b["title"])
            and type(b["history"]) is str and 12<=len(b["history"].strip())<=450 and
            b["trade"] in (("exchange",) if ring else ("mill","garden")),"expected a private lease")
    w,d=frame["width"],frame["depth"]
    y=frame["origin"][1]
    lo,hi=frame["grade"]["floor_clearance_m"]
    require(.07999<=lo<1. and 1.8<hi<=5.76 and all(abs(y-z-delta)<.00003 for z,delta in
            zip(frame["grade"]["terrain_m"],(hi,lo))),"unsupported downhill grade")
    party={}
    if ring:
        from .court_ring import base
        p=base(frame,b)
        c=site["outline"]
        entry=sum(v[0] for v in c["outer"][:2])*.5
        drop=frame["private_drop"]
    else:
        require(38<=w<=42 and 47<=d<=68,"long U requires two flanking galleries")
        p=surveyed(b["id"],b["parcel"],site["edge"],w,d,y,site["shift_m"],site["setback_m"])
        require(all(frame[k]==p[k] for k in ("origin","yaw","survey_sha256"))
            and all(site[k]==p["site"][k] for k in ("footprint","frontage","id","boundary_id")),
            "repeat survey")
        party={r["wall"]:r["owner"] for r in frame["party_walls"] if r["ground"] or r["full_depth"]}
        for wall,side in (("rear","rear"),("west","left"),("east","right")):
            line=frame["returns"][side]
            if isinstance(line,str) and line.startswith(("blocked by ","oblique ")):
                party.setdefault(wall,line.split()[-1])
        require("front" not in party,"blocked main entrance")
        entry=-w*.5+3.335
        a,u=frame["grade"]["corners_y_m"][:2]
        drop=y-a+(a-u)*3.335/w
        lip=-14.73 if b["trade"]=="mill" else -12.82
        h=w*.5
        l,r=-h+(11.813 if b["trade"]=="mill" else 9.536),h-11.393
        c=dict(outer=[[-h,0],[h,0],[h,-d],[r,-d],[r,lip],[l,lip],[l,-d],[-h,-d]],void=[],
               plates=[[-h,lip,h,0],[-h,-d,l,lip],[r,-d,h,lip]])
    pitch=b.get("unit_pitch",8.79)
    rise=b.get("rise",3.83 if ring else 3.684)
    require(number(pitch,7.93,10.85) and number(rise,3.55,3.89),"unfitted bay or floor rise")
    p.update(archetype="court_flats/1",seed=b["seed"],title=b["title"],access="inaccessible",
             usage="residential",loot_table="",aprons=[],stairs=[],history=b["history"],party=party,
             lamps=[[entry,2.674,.484]],roof="Parapets, metal trays and trapped outlets on each wing",
             construction="Bearing masonry over a retaining wall and enclosed return staircases",
             service=dict(footing=round(hi+.157,5),trade=b["trade"],rise=rise,pitch=pitch,
                          entry=entry,drop=round(drop,5),layout="ring" if ring else "flanks"),
             court=c,ops=dict(footing_depth=round(hi+.157,5),issues=frame["issues"],hold=True,
                               corners=[round(y-v,5) for v in frame["grade"]["corners_y_m"]]))
    return p


def cells(p):
    c=p["court"]
    pitch=p["service"]["pitch"]
    cells=[]
    def add(name,use,x,z,r,y):
        require(r-x>=2.35 and y-z>=2.35,"thin bay "+name)
        cells.append((name,use,(x,z,r,y)))
    def units(prefix,x,z,r,y,along_x,stair=None):
        n=max(1,round((r-x if along_x else y-z)/pitch))
        step=(r-x if along_x else y-z)/n
        for j in range(n):
            use="private_stair" if stair is not None and j==stair%n else "flat"
            if along_x:add(prefix+str(j+1),use,x+j*step,z,x+(j+1)*step,y)
            else:add(prefix+str(j+1),use,x,z+j*step,r,z+(j+1)*step)
    if c["void"]:
        (l,_),(r,q),(u,b),(w,t),(v,a)=map(c["outer"].__getitem__,(0,2,4,6,8))
        (m,k),_,(n,j),_=c["void"]
        # The stair spine opens onto a dry transfer gallery at the bend.
        x=p["service"]["entry"]
        add("arrival","gallery",x-1.743,k+3.027,x+1.743,0.)
        units("west_street",l,a,x-1.743,0.,False,-1)
        units("east_street",x+1.743,q,r,0.,False,0)
        # Private service leases behind the street wing use the floor risers.
        add("boiler","plant",l,k+3.027,x-1.743,a)
        add("records","private_store",x+1.743,k+3.027,r,q)
        units("north_end",v,k+3.027,l,a,True,0)
        units("south_end",r,k+3.027,u,q,True,-1)
        add("cross","gallery",v,k,u,k+3.027)
        add("west","gallery",m-3.084,j,m,k)
        add("east","gallery",n,j,n+3.084,k)
        units("west_middle",w,j,m-3.084,k,False)
        units("east_middle",n+3.084,j,u,k,False)
        add("rear","gallery",w,j-3.069,u,j)
        units("rear_bay",w,b,u,j-3.069,True,0)
    else:
        (w,_),(u,b),_,(r,k),(l,_),*_=c["outer"][1:]
        w=-w
        add("arrival","private_stair",w,k+3.079,w+6.67,0.)
        units("street",w+6.67,k+3.079,u,0.,True)
        add("cross","gallery",w,k,u,k+3.079)
        add("west","gallery",w,b,w+2.879,k)
        add("east","gallery",u-2.879,b,u,k)
        units("left",w+2.879,b,l,k,False,0)
        units("right",r,b,u-2.879,k,False,0)
    return cells


def partitions(f,spans):
    """Join each tenancy to its own hall, with no doors between apartments."""
    adj={k:set() for k,_,_ in spans}
    for key,use,(l,b,r,a) in spans:
        name=f.key+"_"+key
        rect=[l+.3,b+.3,r-.3,a-.3]
        f.room(name,use,rect,False)
        if use=="private_stair":
            core=next((s for s in f.p["stairs"] if s["id"]==key),None)
            if not core:
                core=dict(id=key,state="sealed",floors=[],rect=rect)
                f.p["stairs"].append(core)
            rise=f.p["floors"][-1]["height"]
            require(min(r-l,a-b)>=3.88 and max(r-l,a-b)-.6>=2.94+(ceil(rise/.368)-1)*.28
                    and core["rect"]==rect,"stair reserve")
            core["floors"].append(f.key)
    for x,y in combinations(spans,2):
        for (key,use,A),(other,kind,B) in ((x,y),(y,x)):
            for i,j,face in ((0,1,"east"),(1,0,"front")):
                if abs(A[i+2]-B[i])>.00001:continue
                s,t=max(A[j],B[j]),min(A[j+2],B[j+2])
                if t-s<.75:continue
                u=(s+t)*.5
                id=key+"_to_"+other
                xz=[0.,0.]
                xz[i]=B[i]+.30
                xz[j]=u
                f.wall(id,face,*xz,t-s-.60,.60)
                if t-s<2.12 or "gallery" not in (use,kind):continue
                f.cut(f.key+"_"+id,id,f.key+"_"+key,u,0.,1.182,2.238,"door","sealed",f.key+"_"+other)
                adj[key].add(other)
                adj[other].add(key)
    seen=set()
    todo=["arrival"]
    while todo:
        now=todo.pop()
        if now not in seen:
            seen.add(now)
            todo.extend(adj[now])
    require(set(adj)==seen,"disconnected court "+str(set(adj)-seen))


def exterior(f,spans):
    p=f.p
    c=p["court"]
    for k,ring in enumerate((c["outer"],c["void"])):
        for i,(A,B) in enumerate(zip(ring,ring[1:]+ring[:1])):
            X,Z=B[0]-A[0],B[1]-A[1]
            face=("front" if X>0 else "rear") if X else ("west" if Z>0 else "east")
            run="front" if not k and not i else ("court" if k else "wall")+str(i)
            f.wall(run,face,(A[0]+B[0])*.5,(A[1]+B[1])*.5,abs(X or Z))
            # The return and cross walls on the U open to the private yard,
            # even if the far ends of the wings share their rear lot line.
            if not k and face in p["party"] and (len(ring)!=8 or i not in (3,4,5)):continue
            j=0 if X else 1
            l,u=sorted([A[j],B[j]])
            for key,use,R in spans:
                side={"west":0,"rear":1,"east":2,"front":3}[face]
                if abs(A[1-j]-R[side])>.001:continue
                a,b=max(l,R[j]),min(u,R[j+2])
                if b-a<2.13:continue
                room=f.key+"_"+key
                if key=="arrival" and f.key=="street" and run=="front":
                    f.cut("entry",run,room,p["service"]["entry"],0.,1.263,2.338,"door","sealed")
                    continue
                n=max(1,int((b-a)/(4.303 if use!="flat" else 3.028)))
                step=(b-a)/n
                for ix in range(n):
                    width=min(1.586 if use=="flat" else 1.136,step-1.207)
                    f.cut(room+"_"+run+str(ix),run,room,a+step*(ix+.5),
                          .873 if use=="flat" else 1.176,width,1.723 if use=="flat" else 1.338)


def build(frame,brief):
    p=basis(frame,brief)
    spans=cells(p)
    for i in range(5):
        f=Storey(p,"lease"+str(i) if i else "street",3.281 if i else p["service"]["rise"])
        p["walls"]=p["walls"][:-4]
        p["volumes"][-1]["plates"]=p["court"]["plates"]
        partitions(f,spans)
        exterior(f,spans)
    for r in p["rooms"]:
        if r["use"]=="flat":
            require(any(o["kind"]=="window" and o["b"]==r["id"] for o in p["openings"]),
                    "no daylight on private lease "+r["id"])
    return validate(p)


def cameras(p):
    w,d,h=p["width"],p["depth"],sum(r["height"] for r in p["floors"])
    s=p["service"]
    x,y=s["entry"],1.538-s["drop"]
    c=p["court"]
    void=c["void"] or c["outer"][3:7]
    l,r=min(u for u,z in void),max(u for u,z in void)
    b,a=min(z for u,z in void),max(z for u,z in void)
    v=dict(street=[x+6.623,y,10.648,x,3.446,0,73],
           front=[0.,2.983,31.467,0,h*.443,0,44],
           roof=[w*.372,h+d*.843,-d*1.231,0.,h-.348,-d*.539,63],
           rear=[w*.201,3.261,-d-w*.557,0,h*.391,-d,61],
           east=[w*.5+d*.686,3.219,-d*.766,w*.391,h*.493,-d*.523,59],
           west=[-w*.5-d*.642,3.211,-d*.211,-w*.369,h*.45,-d*.479,64],
           court=[l+2.634,1.094,b+2.266,r-3.317,5.783,a,72],
           steps=[x-.63,y,5.06,x,1.354,.009,64],
           lock=[x+.392,1.489,1.319,x+.19,1.377,-.051,62],
           plaque=[x+.131,1.68,3.617,x,2.642,.334,57])
    if c["void"]:
        v["steps"]=[x-5.157,y,5.474,x-.881,.494,1.147,68]
        v["front"]=[x+.918,1.827,24.691,x,h*.44,-.112,55]
        # The opposite mill occupies the long normal to the back wall.
        v["rear"]=[w*.478,4.382,-d-26.747,w*.259,h*.421,-d,62]
    elif s["trade"]=="mill":
        v["east"]=[w*.5+18.387,4.139,-d*.498,w*.497,h*.443,-d*.496,92]
    return v
