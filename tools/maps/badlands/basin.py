"""River Bend district reservations. Metric proposals only. Never overwrite the raid."""
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import shapely as shp
from scipy import ndimage as ndi
from scipy.interpolate import PchipInterpolator, CubicSpline
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import shortest_path

from bend import SOURCE, DATUM, STEP, channel, canyon_road, rills, triangle_height
from redrock import REPORT
from layout import SITES, STOPS

# Preserve the index used by Records and encounters. Each rectangle reserves
# an area for streets and yards, without grading or placing a building.
LOTS = [
    (-776,530,382,386), (785,1460,272,220), (410,1220,176,138),
    (-1416,-1152,184,124), (-975,1330,240,200), (-1680,484,170,286),
    (-1780,-1100,120,144), (-865,-342,162,118), (1256,1680,140,90),
    (1440,-1890,90,70), (1744,-2144,66,56), (660,-1920,48,85),
    (1580,2020,148,87), (-140,1530,225,165),
]
AIR = {"runway":(-1416,520,46,1980),"clear":(-1416,520,134,2090),
       "apron":(-1216,630,143,930),"hangars":(-1080,630,90,916),
       "kestrel":(-620,613,52,52)}
LIMIT = [(-2104,-1010),(-2016,-1352),(-1512,-1432),(-1040,-1696),(-592,-1824),
         (-64,-2088),(448,-2232),(920,-2392),(1496,-2432),(1896,-2392),
         (2104,-1968),(2056,-1512),(1944,-904),(1912,-288),(1736,400),
         (1952,1024),(2032,1776),(1880,2224),(1232,2256),(688,2192),
         (128,2240),(-592,2080),(-1000,1936),(-1504,1752),(-1792,1432),
         (-1928,776),(-2040,144),(-1992,-408)]
SPAWNS = {"ellis_apron":(-704,664),"ellis_fan":(-1792,-996),
          "ellis_ridge":(1336,-1993),"ellis_basin":(750,1541)}
RETURNS = {"wash_gate":(1048,1976),"north_freight":(-1458,-1250),
           "relay_spur":(1818,-2214),"haul_gate":(-443,1850)}
WAYSIDE = [(-1587,-855),(-508,808),(-1021,49),(-1576,1140),(1622,-2102),
           (204,1425),(1529,-2009),(-1764,-296),(-1662,-1091),(1078,1540),
           (-794,1464),(-789,-881),(580,1358),(-1013,1164),(1710,2084),
           (-1612,723),(1167,1664),(-367,1756),(1727,-2232),(-400,1388)]
SITES_XZ = [p[:2] for p in LOTS]


def rectangle(record):
    x,z,w,d = record
    return shp.box(x-w/2,z-d/2,x+w/2,z+d/2)


def routes(trial):
    roads = {}
    def link(name,width,*points,round_bends=False):
        values = np.array([SITES_XZ[p] if isinstance(p,int) else p for p in points],float)
        distance = np.r_[0,np.linalg.norm(np.diff(values,axis=0),axis=1).cumsum()]
        sample = np.unique(np.r_[np.arange(0,distance[-1],4),distance])
        curve = CubicSpline(distance,values,bc_type="natural") if round_bends else PchipInterpolator(distance,values)
        roads[name]=(width,curve(sample))
    a = tuple(trial[300])
    b = tuple(trial[460])
    c = tuple(trial[-1])
    roads["Canyon highway"]=(7.6,trial[300:])
    link("Old fuel road",7.6,a,7,(-691,-190),(-523,-36),(-337,68),(-262,167),
         (-154,378),(-30,658),(68,843),(236,1048),2,(569,1340),1)
    link("Civic loop",7.2,1,(724,1624),(511,1696),(186,1688),(24,1602),13)
    link("Ambulance cut",5.2,2,(317,1350),(108,1480),13)
    link("Command road",9.,7,(-849,-159),(-770,37),(-585,225),(-548,362),(-542,530),round_bends=True)
    link("Parade avenue",9.,(-542,530),(-655,530),0)
    link("Haven road",7.2,(-542,530),(-521,798),(-394,1111),(-396,1360),13)
    link("South salvage",6.,(-396,1360),(-596,1440),(-820,1410),4)
    link("Flight service",7.2,0,(-895,530),(-952,551),(-979,615),(-982,733),
         (-988,842),(-987,1132),4,round_bends=True)
    link("Medical row",6.4,(-895,530),(-895,423),(-884,366),(-839,345),
         (-704,345),(-662,370),(-655,423),(-655,530),round_bends=True)
    link("Billet street",6.4,0,(-776,724),(-787,804),(-829,839),(-988,842),round_bends=True)
    link("Flight shops",6.4,(-988,842),(-1049,842))
    link("Flight north",6.4,(-1049,842),(-1048,647),
         (-1048,461),(-1048,280),(-1090,258),(-1110,258),round_bends=True)
    link("Hangar south",6.2,(-1049,842),(-1048,973),(-1064,1024),(-1110,1047),round_bends=True)
    link("South window",6.6,(945,1504),(966,1437),(954,1371),(902,1345),(785,1345),
         (709,1341),(643,1320),(569,1340),round_bends=True)
    link("Mercy commons",6.6,(945,1504),(925,1579),(873,1620),(724,1624),round_bends=True)
    link("Orchard lane",6.4,(236,1048),(304,994),(368,997),(467,1060),
         (513,1127),(504,1187),(471,1218),2,round_bends=True)
    link("Grove road",6.2,(317,1350),(378,1391),(488,1400),(540,1385),(569,1340),round_bends=True)
    link("Haven row",6.,(-342,1712),(-295,1726),(-224,1709),(-145,1670),
         (-69,1625),(24,1602),round_bends=True)
    link("Basin terrace",6.2,(-396,1360),(-266,1328),(-154,1330),(-83,1360),
         (-10,1439),(108,1480),round_bends=True)
    link("Mill street",6.6,(-1660,-1099),(-1664,-1177),(-1645,-1214),
         (-1609,-1229),(-1458,-1250),round_bends=True)
    link("Civil gate",7.2,(-154,378),(-333,432),(-447,511),(-542,530),round_bends=True)
    link("South haul",6.6,13,(-342,1712),RETURNS["haul_gate"])
    link("Quarry grade",7.2,1,(945,1504),(1091,1558),(1193,1614),8)
    link("Range cut",5.,8,(1324,1740),(1393,1876),(1509,1975),12)
    link("Wash return",4.4,12,(1390,2087),(1213,2044),RETURNS["wash_gate"],(952,1794),(724,1624))
    link("Transfer road",7.8,b,(-1093,-740),(-1296,-711),(-1544,-759))
    link("Freight bridge",8.4,(-1544,-759),(-1544,-1118))
    link("Filter road",6.8,3,(-1544,-1118),(-1660,-1099),6)
    link("Tank spur",4.6,3,RETURNS["north_freight"])
    link("Array track",5.,(-1544,-759),(-1685,-545),(-1737,-169),(-1703,167),5,(-1631,719),(-1612,1128))
    link("Inspection turn",5.2,tuple(trial[1751]),11,(667,-1957),tuple(trial[1820]),round_bends=True)
    link("Restricted gate",7.,c,(892,-2054),(929,-2059))
    link("Custody bridge",7.,(929,-2059),(1073,-2190))
    link("Intake road",6.6,(1073,-2190),(1171,-2110),(1268,-2058),(1347,-2003),(1410,-1973),(1435,-1940),9,round_bends=True)
    link("Relay climb",4.5,(1171,-2110),(1216,-2130),(1310,-2120),(1390,-2110),(1470,-2110),(1540,-2128),(1650,-2142),10,RETURNS["relay_spur"],round_bends=True)
    # Tie local streets to actual survey vertices. A shared sample pins
    # both grades and gives the intersection one paved turning surface.
    def junction(street,x,z):
        path=roads[street][1]
        return tuple(path[np.argmin(np.linalg.norm(path-[x,z],axis=1))])
    link("Juniper drive",5.8,(643,1320),(653,1265),(711,1233),(778,1231),
         (859,1242),(905,1270),(920,1307),junction("South window",922,1350),round_bends=True)
    link("Schoolhouse lane",5.4,(778,1231),(765,1287),junction("South window",755,1345),round_bends=True)
    link("Mesa circle",5.8,(954,1371),(1030,1341),(1090,1359),(1126,1421),
         (1123,1496),(1091,1558),round_bends=True)
    link("Cider street",5.6,(368,997),(361,1050),(345,1097),junction("Old fuel road",317,1134),round_bends=True)
    link("Packinghouse lane",5.6,(513,1127),(448,1127),(394,1117),(345,1097),round_bends=True)
    link("Cottonwood road",5.8,junction("Haven road",-315,1462),(-287,1418),(-246,1404),
         (-164,1408),(-86,1419),(-10,1439),round_bends=True)
    link("School court",5.4,(-154,1330),(-159,1366),(-164,1408),round_bends=True)
    link("South quarters",6.2,(-787,804),(-722,826),(-652,827),(-577,816),(-521,798),round_bends=True)
    link("Officers row",6.2,(-655,530),(-662,616),(-661,722),(-652,827),round_bends=True)
    return {name:(w,np.round(p,4)) for name,(w,p) in roads.items()}


def analyse(roads, y, surface, wet):
    bounds = shp.Polygon(LIMIT)
    assert bounds.is_valid
    runway = rectangle(AIR["clear"])
    result = {}
    junctions = {tuple(q) for _,p in roads.values() for q in (p[0],p[-1])}
    levels = {q:float(triangle_height(y,np.array([q]))[0])+.28 for q in junctions}
    for name,(_,p) in roads.items():
        if name.endswith("bridge"):
            for q in (p[0],p[-1]):
                levels[tuple(q)] = max(levels[tuple(q)],float(triangle_height(surface,q[None])[0])+5.4)
    for q in roads["Canyon highway"][1]:
        if tuple(q) in levels:
            levels[tuple(q)] = float(triangle_height(y,q[None])[0])
    for name,(width,p) in roads.items():
        line = shp.LineString(p)
        assert bounds.contains(line.buffer(width*.5)),name
        assert not line.buffer(width*.5).intersects(runway),name
        s = np.r_[0,np.linalg.norm(np.diff(p,axis=0),axis=1).cumsum()]
        h = triangle_height(y,p)
        water = (triangle_height(wet.astype(float),p)>0.) & (h<triangle_height(surface,p))
        bridge = name.endswith("bridge")
        assert bridge==water.any(),(name,p[water][:3])
        if bridge:
            ends = [levels[tuple(p[i])] for i in [0,-1]]
            profile = np.interp(s,[0,s[-1]],ends)
            assert np.min((profile-triangle_height(surface,p))[water])>=4.
        else:
            if name=="Canyon highway":
                profile = h
            else:
                smooth = ndi.gaussian_filter1d(h,7)
                # A continuous design grade bounded in both directions.
                # The centre of the two envelopes balances excavation and fill.
                rise = .092*s
                high = np.maximum(np.maximum.accumulate(smooth+rise)-rise,
                                  np.maximum.accumulate((smooth-rise)[::-1])[::-1]+rise)
                low = np.minimum(np.minimum.accumulate(smooth-rise)+rise,
                                 np.minimum.accumulate((smooth+rise)[::-1])[::-1]-rise)
                profile = (high+low)/2
                # Pin shared junction elevations. Blend the corrections
                # back along both approaches at the same grade bound.
                for i,q in enumerate(p):
                    if tuple(q) in levels:
                        target = levels[tuple(q)]
                        envelope = abs(rise-rise[i])
                        profile = np.clip(profile,target-envelope,target+envelope)
        for i,q in enumerate(p):
            if tuple(q) in levels:
                assert abs(profile[i]-levels[tuple(q)])<.001,(name,q)
        assert np.all(abs(np.diff(profile))<=.093*np.diff(s)+1e-6),name
        # Evaluate over 24 m chords, independent of samples at control points.
        samples = np.arange(0,s[-1]-24,2)
        grade = abs(np.interp(samples+24,s,profile)-np.interp(samples,s,profile))/24
        assert grade.max()<=.093
        result[name]=dict(width_m=width,length_m=round(line.length,1),
                          grade_pct=round(float(100*grade.max()),2),
                          cut_m=round(float((profile-h).min()),2),
                          fill_m=round(float((profile-h).max()),2),
                          centreline_xyz=np.round(np.c_[p[:,0],profile,p[:,1]],3).tolist())
    # Test the centreline network, including every junction at a control
    # point. Distances are plan lengths. They exclude stairs and interiors.
    union = shp.node(shp.MultiLineString([p for _,p in roads.values()]))
    edges = {}
    graph = {}
    for line in union.geoms:
        pts=np.round(np.array(line.coords),3)
        for a,b in zip(pts[:-1],pts[1:]):
            i,j = [graph.setdefault(tuple(q),len(graph)) for q in [a,b]]
            if i!=j:
                edges[i,j]=min(edges.get((i,j),np.inf),np.linalg.norm(a-b))
    weights=coo_matrix((list(edges.values()),tuple(np.array(list(edges)).T)),shape=(len(graph),)*2).tocsr()
    ids = [graph[p] for p in SITES_XZ]
    paths=shortest_path(weights,directed=False,indices=ids)
    assert np.isfinite(paths).all()
    return result, np.rint(paths[:,ids]).astype(int).tolist()


def trail(y,wet):
    # Former line patrol from the quarry over the high shoulder to the
    # quarantine road. Query only survey samples inside the cordon.
    cells=np.s_[450:1025,450:1050]
    h=y[cells]
    gz,gx=np.gradient(h,STEP)
    z,x=np.indices(h.shape)
    inside=shp.contains_xy(shp.Polygon(LIMIT).buffer(-30),x*STEP-2400,z*STEP-2400)
    # Keep the alternate route on the eastern divide. The western
    # valley gives a lower-effort path but duplicates the main highway.
    valid=(x>320) & inside & ~wet[cells] & (np.hypot(gx,gz)<.95)
    ids=np.arange(h.size).reshape(h.shape)
    starts,ends,costs=[],[],[]
    for dz,dx in [(0,1),(1,0),(1,1),(1,-1)]:
        other=np.roll(ids,(-dz,-dx),axis=(0,1))
        delta=np.roll(h,(-dz,-dx),axis=(0,1))-h
        run=np.hypot(dx,dz)*STEP
        cross=np.abs(gx*dz-gz*dx)*STEP/run
        ok=valid & valid.ravel()[other] & (np.abs(delta)<run*.57)
        if dz and dx:
            ok &= np.roll(valid,-dz,axis=0) | np.roll(valid,-dx,axis=1)
        ok[0,:]=ok[-1,:]=ok[:,0]=ok[:,-1]=False
        starts.extend(ids[ok])
        ends.extend(other[ok])
        costs.extend((run*(1+9*(delta/run)**2+1.8*cross))[ok])
    matrix=coo_matrix((costs,(starts,ends)),shape=(h.size,h.size)).tocsr()
    def index(x,z):
        return ids[300+round(z/8),300+round(x/8)]
    start,finish=index(*SITES_XZ[8]),index(*SITES_XZ[11])
    dist,previous=shortest_path(matrix,directed=False,indices=start,return_predecessors=True)
    assert np.isfinite(dist[finish])
    path=[finish]
    while path[-1]!=start:
        path.append(int(previous[path[-1]]))
    pts=np.c_[x.ravel()[path]*STEP-2400,z.ravel()[path]*STEP-2400]
    print("Patrol",round(shp.LineString(pts).length),h.ravel()[path].max())
    return pts.tolist()


def prepare():
    with np.load(SOURCE) as source:
        s,shore,y=channel(source["elevation"]-DATUM)
        wet=(shore<24)&(y<s)
        rills(y,s,shore,source["flow"])
    trial,_ = canyon_road(y,wet)
    roads=routes(trial.data)
    sections,distances=analyse(roads,y,s,wet)
    areas={}
    for name,lot in list(zip([r[0] for r in SITES],LOTS))+list(AIR.items()):
        x,z,w,d = lot
        ix,iz=np.meshgrid(np.linspace(x-w/2,x+w/2,1+int(w/4)),np.linspace(z-d/2,z+d/2,1+int(d/4)))
        p=np.c_[ix.ravel(),iz.ravel()]
        heights=triangle_height(y,p)
        assert not (triangle_height(wet.astype(float),p)>.01).any(),name
        areas[name]=dict(reservation=lot,min_y=round(float(heights.min()),2),max_y=round(float(heights.max()),2))
    stops={k[0]:p for k,p in zip(STOPS,WAYSIDE,strict=True)}
    radios={**{"return_"+k:(x-10,z) for k,(x,z) in SPAWNS.items()},**RETURNS}
    for name,p in {**SPAWNS,**radios,**stops}.items():
        assert shp.Polygon(LIMIT).contains(shp.Point(p)),name
        assert not rectangle(AIR["clear"]).contains(shp.Point(p)),name
        assert triangle_height(wet.astype(float),np.array([p]))[0]<.01,name
    info = dict(patrol=trail(y,wet),edge=LIMIT,area_km2=round(shp.Polygon(LIMIT).area/1e6,3),sites=areas,
                site_distances_m=distances,roads=sections,spawns=SPAWNS,radios=radios,stops=stops)
    for name,row in sections.items():
        print(name,row['length_m'],row['grade_pct'],row['cut_m'],row['fill_m'])
    print("Area",info["area_km2"])
    return y,wet,roads,info


def chart(y,wet,roads,info):
    # Equal-axis hillshade, surveyed metres. Draw reservations last so
    # that the clear strip remains easy to distinguish from apron paving.
    crop=np.s_[425:1036,450:1061]
    z,x = np.gradient(ndi.gaussian_filter(y,1.),8)
    light=(.73*x+.46*z+.53)/np.sqrt(1+x*x+z*z)
    h=y[crop]
    c=np.clip(h/235,0,1)
    palette=np.array([[167,133,93],[131,79,58],[204,129,88],[231,173,122]])
    rgb=np.stack([np.interp(c,[0,.12,.6,1],column) for column in palette.T],-1)
    rgb*=np.clip(.68+.56*light[crop],.35,1.4)[...,None]
    rgb[wet[crop]]=[64,116,125]
    size=1632
    art=Image.new("RGB",(2180,1816),"#1b201f")
    topo=Image.fromarray(np.uint8(np.clip(rgb,0,255))).resize((size,size),Image.Resampling.LANCZOS)
    art.paste(topo,(36,138))
    pen=ImageDraw.Draw(art,"RGBA")
    pale="#f8ead2"
    gold="#ffcd86"
    teal="#97eee4"
    dark="#181f20"
    def font(n):
        try:
            return ImageFont.truetype("segoeui.ttf",n)
        except OSError:
            return ImageFont.load_default(n)
    def xy(p):
        return (36+round((p[0]+2400)*size/4880),138+round((p[1]+2600)*size/4880))
    def words(p,t,pt,fill=pale,align="la",outline=0):
        pen.text(p,t,fill,font(pt),anchor=align,stroke_width=outline,stroke_fill=dark)
    def path(points,color,width):
        pen.line([xy(q) for q in points],color,width,joint="curve")
    def box(lot,fill,stroke):
        x,z,w,d=lot
        pen.rectangle([xy((x-w/2,z-d/2)),xy((x+w/2,z+d/2))],fill,stroke,2)
    for g in range(-2000,2100,500):
        path([(g,-2600),(g,2280)],(255,244,221,53),1)
        path([(-2400,g),(2480,g)],(255,244,221,53),1)
    path(LIMIT+[LIMIT[0]],teal,3)
    box(AIR['clear'],(32,33,31,110),gold)
    for key in ["apron","hangars","kestrel"]:
        box(AIR[key],(47,56,57,215),pale)
    box(AIR["runway"],dark,pale)
    for z0 in range(-410,1490,80):
        path([(-1416,z0),(-1416,z0+31)],pale,2)
    for lot in LOTS:
        box(lot,(46,37,31,126),gold)
    for name,(w,points) in roads.items():
        thick=round(w*.63)
        path(points,dark,thick+3)
        path(points,"#ff9871" if name.endswith("bridge") else pale if w>=6 else gold,thick)
    for x,z in info["stops"].values():
        i,j=xy((x,z))
        pen.ellipse((i-5,j-5,i+5,j+5),gold,dark,2)
    patrol=info["patrol"]
    for i in range(0,len(patrol),6):
        path(patrol[i:i+4],teal,3)
    for i,lot in enumerate(LOTS,1):
        a,b=xy(lot[:2])
        pen.ellipse([a-18,b-18,a+18,b+18],dark,gold,2)
        words((a,b-2),f"{i:02d}",19,pale,"mm")
    for x,z in info["radios"].values():
        i,j=xy((x,z))
        pen.polygon([(i,j-12),(i+12,j),(i,j+12),(i-12,j)],teal,dark,2)
    words((36,23),"BADLANDS    /    RIVER BEND",48)
    words((38,89),"District reservations   +   proposed roads      /      500 m grid      /      North up",23,gold)
    words((1704,145),"WEST JCC    /    ELLIS",25,gold)
    for i,(name,*_) in enumerate(SITES,1):
        top=214+76*(i-1)
        words((1704,top),f"{i:02d}",22,gold)
        words((1756,top),name,25)
        site=info["sites"][name]
        words((1756,top+35),f"{site['min_y']+1200:.1f} to {site['max_y']+1200:.1f} m",18,"#b4bcb3")
    for j,label in enumerate(["Cordon proposal","Radio","Search stop","Road","Service track","Bridge","Patrol study"]):
        b=1310+j*46
        if j in (0,3,4,5):
            pen.line([(1705,b),(1750,b)],[teal,None,None,pale,gold,"#ff9871"][j],4)
        elif j==6:
            pen.line([(1705,b),(1721,b)],teal,3)
            pen.line([(1734,b),(1750,b)],teal,3)
        elif j==1:
            pen.polygon([(1728,b-10),(1738,b),(1728,b+10),(1718,b)],teal)
        else:
            pen.ellipse((1723,b-5,1733,b+5),gold)
        words((1776,b-2),label,22,pale,"lm")
    pen.line([(1706,1660),(1873,1660)],pale,4)
    words((1706,1670),"500 m",19)
    words((1706,1732),f"{info['area_km2']:.2f} square km   /   NAVD88",21,teal)
    art.save(REPORT/"districts.jpg",quality=95,subsampling=0)


if __name__=="__main__":
    y,wet,roads,info=prepare()
    chart(y,wet,roads,info)
    (REPORT/"districts.json").write_text(json.dumps(info,separators=(",",":"))+"\n")
