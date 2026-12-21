"""Survey the shipped River Bend terrain and the optional wash layer in plan.

Run with python -B tools/maps/badlands/wash_survey.py. The chart is a GIS
diagnostic, never used as a captured Godot view or a player's map.
"""
import csv

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.spatial import cKDTree

from washes import DOC, PLAN, SITES, Survey, delivered


def stations(survey, plants, meta):
    road_trees = {name:cKDTree(path) for name,path in survey.roads.items()}
    routes = {k:cKDTree(np.array(v)[:,[0,2]]) for k,v in meta["paths"].items()}
    routes["feeder"] = cKDTree(np.array(meta["feeder"])[:,[0,2]])
    vegetation = cKDTree(plants[:,:2])
    b = [*PLAN["buildings"].values(), *PLAN["blocks"].values()]
    sites = [*SITES.items(),("bank",(-1319,-908)),("north_string",(-1710,334)),
             ("line_crew",(-1754,-282)),("flood_relay",(-1580,-844))]
    with (DOC/"waypoints.csv").open("w",newline="",encoding="utf8") as f:
        out = csv.writer(f)
        out.writerow(["site","x_m","y_m","z_m","grade_pct","flow_cells","nearest_road","centreline_m",
                      "closest_plot_anchor_m","closest_nav_triangle_m","new_groundcover_25m","role"])
        for key,p in sites:
            road_dist, road = min((tree.query(p)[0],name) for name,tree in road_trees.items())
            i,j = np.rint(np.array(p)/8+325).astype(int)
            from shapely import Point
            q = Point(p)
            nearest = survey.nav[survey.index.nearest(q)]
            role = ("feeder" if key in ("north_string","line_crew","flood_relay") else
                    "bank" if key=="bank" else "pedestrian" if key in routes else "seasonal pan")
            out.writerow([key,p[0],round(float(survey.sample(np.array([p]))[0]),3),p[1],
                          round(float(survey.slope[j,i])*100,1),survey.flow[j,i],road,round(road_dist,2),
                          round(survey.lots.query(p)[0],2),round(nearest.distance(q),2),
                          len(vegetation.query_ball_point(p,25)),role])
    with (DOC/"coverage.csv").open("w",newline="",encoding="utf8") as f:
        out = csv.writer(f)
        out.writerow(["west_m","north_m","edge_m","samples_in_cordon","low_m","high_m","mean_grade_pct",
                      "d8_channel_samples","bank_samples","dune_samples","plots","nearby_roads","survey_class",
                      "new_groundcover","new_routes","sites","inspection"])
        for j in range(0,650,32):
            for i in range(0,650,32):
                sector = np.s_[j:j+32,i:i+32]
                inside = survey.boundary[sector]
                if not inside.any():
                    continue
                a,b0 = survey.x[j,i],survey.z[j,i]
                c = [a+128,b0+128]
                def here(p):
                    return a<=p[0]<a+256 and b0<=p[1]<b0+256
                y = survey.y[sector][inside]
                slope = survey.slope[sector][inside].mean()*100
                count = sum(here(row["anchor"]) for row in b)
                flow = int((survey.flow[sector][inside]>100).sum())
                signed = survey.uv[sector][inside,1]
                bank = int((signed>.25).sum())
                dunes = int((signed<-1.01).sum())
                roads = [name for name,tree in road_trees.items() if tree.query(c,p=np.inf)[0]<128]
                role = ("developed" if count else "road corridor" if roads else
                        "bank" if bank>inside.sum()*.08 else "open dunes" if dunes>inside.sum()*.12 else
                        "flight reserve" if -1540<c[0]<-1030 and -660<c[1]<1550 else
                        "scarp" if slope>37 else "seasonal drainage" if flow>15 else "open desert")
                labels = [label for label,tree in routes.items() if tree.query(c,p=np.inf)[0]<128]
                out.writerow([a,b0,256,int(inside.sum()),round(float(y.min()),2),round(float(y.max()),2),
                              round(float(slope),1),flow,bank,dunes,count," | ".join(roads),role,
                              len(vegetation.query_ball_point(c,128,p=np.inf))," | ".join(labels),
                              " | ".join(k for k,p in sites if here(p)),"GIS only, see waypoint log for renders"])


def chart(s, plants, meta, changed):
    # X increases east, Z increases south. Four pixels per 8 m terrain sample.
    def xy(p):
        return tuple(np.round((np.array(p)+2600)/2 + [2,92]).astype(int))
    rgb = np.zeros((*s.y.shape,3),dtype=float)
    rgb[:] = [189,134,97]
    rgb[s.uv[:,:,1] < -1.01] = [224,185,127]
    rgb[s.flow>100] = [148,167,110]
    rgb[s.uv[:,:,1]>.25] = [95,141,112]
    rgb[(s.uv[:,:,1]>.92)&(s.y<8.45)] = [77,157,186]
    rgb[s.uv[:,:,0]>14] = [153,142,131]
    relief = np.clip(1.+.71*(s.normal[:,:,0]+s.normal[:,:,2]*.53),.41,1.34)
    rgb *= relief[:,:,None]
    rgb[~s.boundary] = np.array([41,48,51])+28*relief[~s.boundary,None]
    image = Image.new("RGB",(2604,2810),"#252e32")
    image.paste(Image.fromarray(np.clip(rgb,0,255).astype("u1")).resize((2604,2604)),(0,90))
    draw = ImageDraw.Draw(image)
    def font(size):
        try:
            return ImageFont.truetype("arial.ttf", size)
        except OSError:
            return ImageFont.truetype("DejaVuSans.ttf", size)
    label = font(22)
    draw.text((42,18),"RIVER BEND     /     "+("WASHES AND ACCESS" if changed else "DEPLOYED BASE TERRAIN"),font=font(42),fill="#fdf6e8")
    draw.text((1930,32),"N up      |      Crosses mark 400 m      |      X east, Z south",font=label,fill="white")
    for i in range(-2400,2500,400):
        for j in range(-2400,2500,400):
            x,z = xy((i,j))
            draw.line((x-5,z,x+5,z),fill="#d6cec4",width=2)
            draw.line((x,z-5,x,z+5),fill="#d6cec4",width=2)
            if i==-2400:
                draw.text((x-22,z),str(j),anchor="rm",font=label)
            if j==2400:
                draw.text((x,z+26),str(i),anchor="mt",font=label)
    if changed:
        for a,b,k in plants:
            draw.circle(xy((a,b)),1.45,"#506734" if k!=4 else "#925341")
        draw.line([xy(row[::2]) for row in meta["feeder"]],fill="#ffda84",width=5)
        for path in meta["paths"].values():
            draw.line([xy(row[::2]) for row in path],fill="#fdf7e3",width=4)
    draw.line([xy(p) for p in PLAN["edge"]],fill="#c39872",width=3)
    for path in s.roads.values():
        draw.line([xy(p) for p in path],fill="#473730",width=4)
    for row in [*PLAN["buildings"].values(),*PLAN["blocks"].values()]:
        draw.circle(xy(row["anchor"]),4,"#7f2923")
    for row in PLAN["stops"]:
        draw.circle(xy(row[1:4:2]),4,"#fff1a8")
    for name,a,_,b,*_ in PLAN["sites"]:
        draw.text(xy([a,b]),name,fill="white",font=label,stroke_width=3,stroke_fill="#36231a")
    if changed:
        for key,p in SITES.items():
            a,b = xy(p)
            draw.circle((a,b),8,"#bce9fa" if key not in meta["paths"] else "white",outline="#2d2021",width=2)
            draw.text((a+13,b-8),key,fill="#f6fcff",font=label,stroke_width=3,stroke_fill="#172632")
    draw.text((42,2713),"Burgundy   plots       /       Black   roads       /       Yellow   laybys       /       Sage   D8 channels       /       Blue-green   riparian belt       /       Sand   dunes",font=label)
    draw.text((42,2756),"White   footpaths and passages       /       Pale blue   seasonal basins       /       Gold   electrical feeder       /       Dark green   new plant groups" if changed else "Terrain from the shipped survey before runtime lot adjustments. The colours indicate habitat and runoff potential, not current depth.",font=label)
    image.save(DOC/("survey_after.jpg" if changed else "survey_before.jpg"),quality=94,subsampling=0)


if __name__ == "__main__":
    reference = Survey()
    registry, plants = delivered()
    stations(reference,plants,registry)
    for state in [False,True]:
        chart(reference,plants,registry,state)
