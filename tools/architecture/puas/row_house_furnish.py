"""Bellamy House. Supports and handles follow their own room's dimensions."""
from itertools import combinations
from .city_furnish import inside, parts, put, socket, stock_check
from .lunch_furnish import LevelRoom
from .city_plan import require, validate


PULLS={
    "linen":("valley_props/dresser","linen",0,.81363,.307,.618,.164),
    "thread":("joinery/treadle","personal",-.592,.65,.377,.32,.16),
    "soap":("joinery/washstand","utility",.306,.593,.342,.339,.38),
    "medicine":("joinery/medicine","health",.198,1.432,.104,.269,.35)
}


def pull(f):
    if f["id"]=="pantry":
        return socket(f)
    asset,role,x,y,z,w,h=PULLS[f["id"]]
    require(f["asset"]==asset,"wrong household storage")
    u,v=parts._point(f,x,z)
    return dict(id=f["id"],fixture=f["id"],room=f["room"],kind=f["kind"],yaw=f["yaw"],
                at=[u,round(y+f["at"][1],5),v],stand=parts._point(f,x,z+(1.429 if f["id"]=="medicine" else .916)),
                role=role,size=[w,h,.10])


def fit(p):
    rooms={r["id"]:LevelRoom(p,r) for r in p["rooms"]}
    r=rooms["hall"]
    l,b,e,f=r.rect
    x=(l+e)/2
    r.add("mat","main_street/entry_mat",x,-1.711)
    r.light(x,-1.637,warm=True,shadow=True)
    p["lamps"].extend([[l+.325,2.621,-3.864],[l+.325,3.947,-5.836],[l+.325,5.162,-7.815]])
    r=rooms["parlor"]
    l,b,e,f=r.rect
    r.add("sofa","valley_props/sofa",l+.56,-2.816,90,y=.002,solid=("wood",2.014,.931,.946,-.013))
    r.add("low","homestead/reading",l+1.881,-2.784,90,solid=("wood",1.1,.44,.6))
    r.add("pages","homestead/loose_pages",l+1.893,-2.911,74,y=.44)
    r.add("lamp","homestead/standard",l+.513,-1.245,34,solid=("metal",.368,1.494,.368))
    r.add("landscape","homestead/landscape",l+.012,-2.695,90,y=1.667)
    r.add("chair","parlor/mid_century_lounge_chair",l+.967,-4.525,27,solid=("wood",.828,.982,.828))
    r.add("rug","homestead/braid",l+1.401,-2.922,y=.001)["span"]=[2.324,3.065]
    r.add("ferns","homestead/sorrel",e-.01,-3.637,-90,y=1.646)
    r.light(l+1.977,-2.36,warm=True,shadow=True)
    r=rooms["dining"]
    l,b,e,f=r.rect
    x,z=l+1.296,(b+f)*.5
    r.add("table","homestead/dining",x,z,y=.001,solid=("wood",1.619,.991,1.666))
    r.add("place1","homestead/place",x-.434,z+.168,3,y=.767)
    r.add("place2","homestead/place",x+.423,z-.197,171,y=.767)
    r.add("cup","main_street/coffee",x+.273,z+.111,59,y=.765)
    r.add("plates","homestead/plate_shelf",l+.013,z,90,y=1.77)
    r.add("clock","lunch_room/wall_clock",x,f-.014,180,y=1.85)
    r.light(x,z,warm=True)
    r=rooms["kitchen"]
    l,b,e,f=r.rect
    sink=r.add("pantry","valley_props/kitchen_counter",l+.412,f-3.155,90,
               solid=("wood",2.43,.903,.696,.022))
    put(sink,"valley_props/coffee_maker",-.968,.903,-.055,6)
    put(sink,"valley_props/wash_bottle",.117,.903,-.094,18)
    put(sink,"lunch_room/dish_drain",-.361,.903,.105)
    r.add("icebox","valley_props/fridge",l+.468,f-1.313,90,solid=("metal",.752,1.8,.78,.034))
    stove=r.add("oven","valley_props/stove",l+.412,f-4.899,90,y=-.0185,solid=("metal",.761,.9445,.649))
    stove["center"][1]+=.0185
    stove["flue"]=r.ceiling+.0185
    put(stove,"lunch_room/cook_pot",-.162,.963,.112)
    r.add("prep","homestead/breakfast",e-1.142,b+1.738,y=.001,solid=("wood",1.619,.991,1.666))
    r.add("utensils","homestead/place",e-1.437,b+1.896,y=.767)
    r.add("envelope","homestead/loose_pages",e-.817,b+1.573,148,y=.765)
    r.post("delivery",e-.004,f-3.592,-90,y=1.421,cards=[["BELLAMY","COLLECT","APRIL 16"]])
    r.light(l+1.524,f-2.625,yaw=90,shadow=True)
    r.light(e-1.142,b+1.738,warm=True)
    r=rooms["laundry"]
    l,b,e,f=r.rect
    r.add("soap","joinery/washstand",(l+e)*.5,b+.371,kind="kitchen_counter",solid=("wood",1.398,.872,.709))
    r.add("pegs","homestead/pegboard",l+.006,b+1.479,90,y=1.772)
    r.add("basket","market/basket",e-.388,f-.427,-17)
    r.post("uniforms",l+.004,b+2.876,90,y=1.689,cards=[["RIVER LINE","SLEEVES","7 PAIRS"]])
    for at in (b+1.594,f-1.963):
        r.light((l+e)*.5,at,warm=True)
    r=rooms["landing"]
    l,b,e,f=r.rect
    r.light((l+e)*.5,(b+f)*.5,warm=True,shadow=True)
    r=rooms["bedroom"]
    l,b,e,f=r.rect
    r.add("double","valley_props/bed_double",l+1.177,-2.195,90,solid=("wood",1.644,.684,2.06))
    r.add("quilt","homestead/double",l+1.177,-2.195,90)
    r.add("stand","valley_props/nightstand",l+.453,-1.003,90,solid=("wood",.5,.564,.556,.018))
    r.add("tea","main_street/coffee",l+.474,-1.073,26,y=.564)
    r.add("headboard","homestead/fern",l+.035,-2.18,90,y=1.647)
    r.add("linen","valley_props/dresser",e-.329,-1.92,-90,solid=("wood",1.2,1.728,.578,.018))
    r.add("runner","homestead/braid",.113,-1.909,y=.001)["span"]=[1.215,2.03]
    r.light(.147,-2.15,warm=True,shadow=True)
    r=rooms["workroom"]
    l,b,e,f=r.rect
    r.add("thread","joinery/treadle",l+.548,f-2.38,90,kind="desk",solid=("wood",1.729,.833,.759))
    r.add("sewing_chair","valley_props/chair",l+1.619,f-2.677,-64,solid=("wood",.534,.982,.598,-.008))
    r.post("mending",l+.004,f-2.245,90,y=1.943,label="ALTERATIONS",cards=[
        ["FRANKLIN","BELLAMY","CLOSED"],["TICKET","RIVER LINE","NO 149"],["SLEEVES","SHORTEN","2 IN"],["RETURN","BY FIVE","APR 16"]])
    r.add("rolls","joinery/bolts",l+.361,b+1.447,90,solid=("wood",1.694,1.942,.642))
    r.add("pegboard","homestead/pegboard",e-.009,f-2.478,-90,y=1.881)
    r.light(l+1.132,f-2.214,warm=True,shadow=True)
    r.light(e-1.297,b+1.573,warm=True)
    r=rooms["guest"]
    l,b,e,f=r.rect
    r.add("single","valley_props/bed_single",l+.812,b+1.71,solid=("wood",1.044,.686,2.06))
    r.add("blanket","homestead/single",l+.812,b+1.71)
    r.add("nightstand","valley_props/nightstand",l+1.753,b+.779,solid=("wood",.5,.564,.556,.018))
    r.add("radio","valley_props/portable_radio",l+1.774,b+.779,-5,y=.564)
    r.add("print","homestead/sorrel",l+.014,b+1.84,90,y=1.66)
    r.light(l+1.769,b+2.235,warm=True)
    r=rooms["bath"]
    l,b,e,f=r.rect
    r.add("wc","joinery/wc",l+.842,b+.437,solid=("concrete",.461,.827,.795))
    r.add("basins","joinery/basin",l+.303,b+2.025,90,solid=("concrete",1.636,.901,.594))
    r.add("shower","joinery/shower",e-.658,b+.633,solid=("concrete",1.181,2.109,1.098))
    r.add("medicine","joinery/medicine",l+.823,b+.115,0,kind="bathroom_sink",solid=("wood",.746,.762,.216))["center"][1]=1.432
    r.light(l+1.475,b+1.734,shadow=True)
    p["searches"].extend(pull(f) for f in p["fixtures"] if f["id"] in PULLS)
    return checked(p)


def checked(p):
    sources=parts._sources()
    rooms={r["id"]:r for r in p["rooms"] if r["reachable"]}
    occupied={}
    heights={}
    expected=[pull(f) for f in p["fixtures"] if f["id"] in PULLS or f["id"]=="pantry"]
    require(p["searches"]==expected and len(expected)==5 and p["loot_table"]=="house_kitchen",
            "household pull, stance or budget changed")
    for f in p["fixtures"]:
        area=rooms[f["room"]]
        if f["id"]=="wc":
            # lunch_furnish_build.wc(0) includes left grab rail and paper roll.
            require(f["yaw"]==0 and abs(f["at"][0]-area["rect"][0]-.842)<.0001,
                    "WC rail needs a bearing wall")
        if not f["asset"].startswith("joinery/"):
            stock_check(f,sources)
        if "size" in f:
            b=parts._bounds(f)
            require(inside(b,area["rect"]),"overhang "+f["id"])
            occupied[f["id"]]=(area["floor"],b)
            center=f["at"][1]+f["center"][1]
            heights[f["id"]]=(center-f["size"][1]/2,center+f["size"][1]/2)
    for k,q in combinations(occupied,2):
        a,b=occupied[k]
        c,d=occupied[q]
        require(a!=c or heights[k][0]>=heights[q][1] or heights[q][0]>=heights[k][1]
                or not parts._intersects(b,d),k+" against "+q)
    for item in expected:
        x,z=item["stand"]
        area=rooms[item["room"]]
        pose=[x-.38,z-.38,x+.38,z+.38]
        require(inside(pose,area["rect"]) and not any(parts._intersects(pose,b)
               for level,b in occupied.values() if level==area["floor"]),"blocked "+item["id"])
    for o in p["openings"]:
        if o["kind"] in ("door","passage"):
            x,y,z=o["at"]
            reach=o["width"]+.051 if o["kind"]=="door" else .72
            a,b=o["width"]/2+.021,reach
            if o["wall"] in ("east","west"):
                a,b=b,a
            for key,(level,bounds) in occupied.items():
                require(level!=o["floor"] or not parts._intersects([x-a,z-b,x+a,z+b],bounds),
                        f'{key} blocks {o["id"]}')
    return validate(p)
