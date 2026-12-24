"""Review-only variants of the counter shop, bounded by two N 18th Street lots.

Keep the stepped bookbindery recipe at its surveyed East Main dimensions.
These addresses test how the same trade counter changes when it acquires
a sheltered colonnade or a large, two-part studio frontage.
"""
from dataclasses import dataclass
from .city_plan import Storey, surveyed, validate
from .plan import require


@dataclass(frozen=True)
class Shop:
    lot: str
    survey: str
    edge: int
    sill: float
    widths: tuple
    depths: tuple
    title: str
    seed: int


SITES = {
    "arcade": Shop("way/207706410","22fbb46701d22b8f92521faed0e5b420006c0648bdde23591acd9a840aa52913",
                   0,8.82,(8.84,9.40),(12.08,13.24),"Harlan Optical",184316),
    "studio": Shop("way/207710034","a3934894f96baeb10ff3672a0835540f31e278340fa11e9244889469d1b4e11d",
                   5,8.93,(10.68,11.36),(8.62,8.88),"Poe Studio",185929)
}


def arcade(width=9.40,depth=13.24,recess=1.44,count=5):
    return program("arcade",width,depth,recess,count)


def studio(width=11.36,depth=8.88,split=.093):
    return program("studio",width,depth,split,3)


def program(pattern,width,depth,dimension,count):
    require(pattern in SITES,"unreviewed counter pattern")
    site = SITES[pattern]
    require(site.widths[0]<=width<=site.widths[1] and site.depths[0]<=depth<=site.depths[1],
            "storefront fit outside measured parcel")
    p = surveyed("n18_"+pattern,site.lot,site.edge,width,depth,site.sill,0,.20)
    require(p["survey_sha256"]==site.survey,"N 18th lot changed, inspect existing party line and low points")
    p.update(title=site.title,seed=site.seed,pattern=pattern,archetype="counter_shop/1",
             access="inaccessible",aprons=[],loot_table="")
    if pattern=="arcade":
        require(1.21<=dimension<=1.82 and count in (4,5,6),"arcade width, recess or pier count")
        colonnade(p,dimension,count)
    else:
        require(-.235<=dimension<=.245 and count==3,"impossible darkroom or studio span")
        camera(p,dimension)
    return validate(p)


def colonnade(p, setback, count):
    w,d = p["width"]/2,p["depth"]
    x,b = w-.30,-d+.30
    pitch = 2*x/count
    exam = -d*.576
    p.update(history="The optician kept a blind testing room behind the counter. "
                     "A second workroom above the arcade took the lens grinders.",
             construction="Cast iron colonnade with riveted spandrel and returned brick service flank",
             roof="Raised lead cornice, internal fall and screened extractor above the grinding bench",
             party={"west":"way/207706413"},recess=setback,bays=count,
             stairs=[dict(id="service",floors=["street","loft"],state="sealed",
                          rect=[-x,b,-x+1.31,exam-.18])],
             lamps=[[u,3.159,-setback+.56] for u in (-x*.671,0,x*.671)]
                 +[[s*x*.644,2.247,-setback-.347] for s in (-1,1)])
    store = Storey(p,"street",4.174)
    for wall in p["walls"]:
        if wall["face"]=="front":
            wall["z"]=-setback
        if wall["face"] in ("east","west"):
            wall.update(z=-(d+setback)/2,span=d-setback-.6)
    store.room("counter","optician",[-x,exam,x,-setback-.3],False)
    store.room("test","testing_room",[-x,b,-.242,exam-.18],False)
    store.room("bench","lens_bench",[-.062,b,x,exam-.18],False)
    store.wall("cross","front",0,exam,2*x,.18)
    store.wall("blind","east",-.062,(b+exam-.18)/2,exam-.18-b,.18)
    store.cut("door","front","counter",0,0,1.57,2.56,"door","sealed")
    for sign,room in ((-1,"test"),(1,"bench")):
        store.cut("to_"+room,"cross",room,sign*1.288,0,1.09,2.211,"door","sealed","counter")
        store.cut("cases_"+room,"front","counter",sign*x*.644,.718,x*.602,2.395,"shopfront")
    for i,z in enumerate((-setback-1.943,exam+1.649,b+2.108)):
        store.cut(f"east_{i}","east","counter" if i<2 else "bench",z,1.883,1.335,1.182)
    upper = Storey(p,"loft",3.963)
    upper.room("grinding","optical_workshop",[-x,-.631*d,x,-.30],False)
    upper.room("supply","parts_and_stair",[-x,b,x,-.631*d-.18],False)
    upper.wall("parts","front",0,-.631*d,2*x,.18)
    upper.cut("store","parts","supply",-.582,0,1.208,2.15,"passage","open","grinding")
    for i in range(count):
        upper.cut(f"grinding_arch_{i}","front","grinding",-x+(i+.5)*pitch,.543,pitch*.693,2.764)
    for i,z in enumerate((-.164*d,-.334*d,-.50*d,-.805*d)):
        upper.cut(f"return_{i}","east","supply" if i==3 else "grinding",z,.945,1.182,1.971)


def camera(p, split):
    w,d = p["width"]/2,p["depth"]
    x,b = w-.30,-d+.3
    l,r = (split-x)/2,(split+x)/2
    bay = x+split
    door = split+1.121
    back = -d*.572
    p.update(history="Two adjoining booths became a family portrait business. "
                     "Negatives dried under a north light. The last orders stayed behind the collection hatch.",
             construction="Lime render over brick, clear-span segmental arch and iron and cedar window framing",
             roof="Stepped cap with a ridge lantern over the former posing room",
             party={"rear":"way/207710031","west":"way/207710041","east":"way/207710039"},
             split=split,lantern=dict(x=l,z=-d*.511,w=bay*.638,d=d*.423),
             stairs=[dict(id="turn",floors=["street","loft"],state="sealed",
                          rect=[x-2.439,b,x,back-.19])],
             lamps=[[door,2.757,.429],[l+.322,2.298,-.258],[(door+1.123+x)/2,2.038,-.309]])
    lower = Storey(p,"street",4.692)
    lower.room("camera","portrait_sales",[-x,back,x,-.30],False)
    lower.room("lab","darkroom",[-x,b,split-.18,back-.19],False)
    lower.room("files","order_files",[split,b,x,back-.19],False)
    lower.wall("back","front",0,back,2*x,.19)
    lower.wall("lab","east",split,(b+back-.19)/2,back-.19-b,.18)
    lower.cut("left_arch_window","front","camera",l,.576,bay-.49,3.501,"shopfront")
    lower.cut("entry","front","camera",door,0,1.474,2.537,"door","sealed")
    lower.cut("collection","front","camera",(door+1.123+x)/2,.888,x-door-1.613,1.792,"shopfront")
    lower.cut("dry","back","lab",split-1.211,0,1.09,2.151,"door","sealed","camera")
    lower.cut("archive","back","files",door,0,1.17,2.242,"passage","open","camera")
    upper = Storey(p,"loft",3.411)
    upper.room("posing","posing_room",[-x,b,split-.18,-.30],False)
    upper.room("office","reception_and_stair",[split,b,x,-.30],False)
    upper.wall("gallery","east",split,-d/2,d-.6,.18)
    upper.cut("office_door","gallery","posing",-2.579,0,1.101,2.209,"door","sealed","office")
    for i in (-1,0,1):
        upper.cut(f"pose_arch_{i}","front","posing",l+i*bay*.321-.047,.584,bay*.207,2.206)
    for i in (-1,1):
        upper.cut(f"reception_{i}","front","office",r+i*(x-split)*.234,.851,1.274,1.725)
