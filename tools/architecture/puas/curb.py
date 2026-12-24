"""Site-specific fittings for the two surveyed frontages. Run with the GeoWorld environment."""
from math import cos, sin, radians
import json

from .city_plan import surveyed, world, SURVEY
from .streets import Ground

FURNITURE = (
    ("forked_maple", -5.81,4.701,31,.576), ("pasture_maple", -14.12,4.56,143,.643),
    ("forked_maple", 11.83,-6.921,213,.507), ("pasture_maple", 12.06,-19.862,24,.629),
    # Follow the fall of the Main row and the opposite verges of 18th.
    # Keep entrance sweeps, street crossings and the cycle lane unobstructed.
    ("forked_maple",-24.63,4.276,71,.536), ("pasture_maple",-41.38,4.287,192,.623),
    ("forked_maple",-59.61,4.174,102,.609), ("lamp",-33.401,4.113,0,1),
    ("bin",-50.801,4.196,113,1), ("lamp",-62.202,4.044,0,1),
    ("hoop",-31.621,4.093,13,1), ("hoop",-30.944,4.105,13,1),
    ("forked_maple",27.931,5.162,157,.613), ("lamp",36.141,5.309,11,1),
    ("pasture_maple",46.813,5.148,34,.545), ("lamp",58.821,5.458,0,1),
    ("forked_maple",12.131,-38.187,232,.571), ("lamp",12.172,-62.221,-90,1),
    ("pasture_maple",12.182,-72.223,125,.562), ("bin",12.174,-54.226,14,1),
    ("pasture_maple",22.231,-32.671,23,.562), ("lamp",22.131,-44.602,90,1),
    ("forked_maple",22.705,-52.226,97,.588), ("lamp",22.616,-66.105,90,1),
    ("lamp", 6.31,5.281,0,1), ("lamp", 12.371,-13.51,-90,1),
    ("hydrant", 11.975,2.847,31,1),
    ("hoop", -2.89,4.822,0,1), ("hoop", -2.09,4.819,0,1),
    ("bin", 11.952,-1.082,25,1),
    ("car_rust", -5.743,7.392,-89,1), ("delivery_van", -12.529,7.484,179.5,1),
    ("weeds", -7.157,.129,12,.736), ("weeds", -6.787,.166,188,.369),
    ("grass", -6.542,.103,32,.677), ("grass", -.394,.054,28,.391),
    ("weeds", 4.83,.194,218,.428), ("grass", 5.263,.14,12,.532),
    ("weeds", 7.332,-9.424,132,.633), ("weeds", 7.368,-14.681,217,.812),
    ("grass", 7.281,-14.374,69,.55), ("weeds", 7.35,-15.41,162,.941),
    ("weeds", 7.16,-16.654,37,.44),("grass",7.225,-16.911,52,.76),
    ("grass",11.55,2.779,62,.64),("weeds",11.928,2.651,18,.392),
)


def fit(plan, ground):
    out = []
    for kind,x,z,yaw,scale in FURNITURE:
        a = radians(yaw)
        def sample(i,j):
            u,v = world(plan,x+i*cos(a)+j*sin(a),z-i*sin(a)+j*cos(a))
            return ground.height(u,v)-plan["origin"][1]
        w,l = .35,.35
        if kind=="delivery_van":
            w,l = 1.6835,.864
        if kind=="car_rust":
            w,l = .782,1.338
        heights = [sample(s*w,t*l) for s,t in ((-1,-1),(-1,1),(1,-1),(1,1))]
        lo,hi = heights[:2],heights[2:]
        longitudinal = (sum(hi)-sum(lo))/(4*w)
        across = (hi[1]-hi[0]+lo[1]-lo[0])/(4*l)
        offset = min(y-longitudinal*s*w-across*t*l for y,(s,t) in
                     zip(heights,((-1,-1),(-1,1),(1,-1),(1,1))))
        y = offset if kind in ("car_rust","delivery_van") else sample(0,0)
        if kind.endswith("maple"):
            for dx,dz in ((-.59,-.59),(-.59,.59),(.59,-.59),(.59,.59)):
                if abs(sample(dx,dz)-(y+dx*longitudinal+dz*across))>.14:
                    raise ValueError("tree grate exceeds grade tolerance")
        out.append(dict(kind=kind, at=[x,round(y,5),z], yaw=yaw, scale=scale,
                        slopes=[round(v,6) for v in (longitudinal,across)]))
        if kind=="lamp" and abs(x-6.31)<.01 and abs(z-5.281)<.01:
            out[-1]["junction"]=["E MAIN ST","N 18TH ST"]
    if sum("junction" in r for r in out)!=1:
        raise ValueError("expected one surveyed 18th Street junction")
    return dict(site=plan["parcel_id"], boundary=plan["site"]["boundary_id"], items=out)


if __name__=="__main__":
    data = fit(surveyed("main_1801","way/207706411",3,14.4,15.48,8.86,.018,.05,2.1),Ground())
    (SURVEY/"market_ground.json").write_text(json.dumps(data,indent=2)+"\n")
    for r in data["items"][:12]:
        print(r)
