"""Reproduce road/parcel deltas and two-scale maps from the deployed sources.

Usage: python tools/maps/woodlands/redevelopment_review.py BASE_REV OUTPUT
"""
import argparse
import ast
import csv
import gzip
import io
import json
import math
from pathlib import Path
import subprocess

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.collections import LineCollection, PolyCollection
from matplotlib.lines import Line2D
from matplotlib.patches import Rectangle
import numpy as np

ROOT = Path(__file__).resolve().parents[3]
DISTRICT = "data/puas/woodlands/district.json"
ROAD_DATA = "data/terrain/woodlands_roads.json"
HEIGHT = "data/terrain/woodlands_height.gz"
MANIFEST = "Documentation/Architecture/Richmond/woodlands/manifest.csv"
PLAY = (-4436,-3172,9884,5980)
PRIMARY = {4,14,16,17,20,22,24,25,26,27,31,33,36,40,41,42,44,45,47,49}
COUNTY = {23,29,34,35,39,43,46}
REPAVED = {4,17,20,36,42,45,49}
NEW_NAMES = ["Ridge Lane","County Road","County Close","Works Road","Works Yard","Field Lane"]
RETIRED = {"West","Grove","Bottom","Creek"}


def read(path, base=None):
    if base is not None:
        return subprocess.check_output(["git","show",f"{base}:{path}"],cwd=ROOT)
    return (ROOT/path).read_bytes()


def load(base=None):
    return (
        json.loads(read(DISTRICT,base)),
        json.loads(read(ROAD_DATA,base))["roads"],
        {r["id"]:r for r in csv.DictReader(io.StringIO(read(MANIFEST,base).decode()))},
        np.frombuffer(gzip.decompress(read(HEIGHT,base)),"<u2").reshape(4051,2501)*.02,
    )


def old_names(base):
    tree=ast.parse(read("tools/architecture/puas/woodlands.py",base).decode())
    return list(next(ast.literal_eval(n.value) for n in tree.body
                     if isinstance(n,ast.Assign) and any(isinstance(t,ast.Name) and t.id=="STREETS" for t in n.targets)))


def length(points):
    return sum(math.dist(a,b) for a,b in zip(points,points[1:]))


def polygon(pin):
    x,z,width,depth,yaw=pin[:5]
    a=math.radians(yaw)
    return [(x+math.cos(a)*u+math.sin(a)*v,z-math.sin(a)*u+math.cos(a)*v)
            for u,v in [(-width/2,-depth/2),(width/2,-depth/2),(width/2,depth/2),(-width/2,depth/2)]]


def setting(street):
    if street=="North highway":
        return "Roadside commercial"
    if street in ("Works Road","Works Yard"):
        return "Warehouse/works"
    if street in ("County Road","County Close","Ridge Lane","Heights"):
        return "Residential"
    if street=="Field Lane":
        return "Rural field edge"
    return "Established town"


def maps(base, after, folder):
    features=json.loads(read("data/terrain/woodlands_features.json"))
    streams=[r["p"] for r in features["rivers"]]
    fig, axes=plt.subplots(1,2,figsize=(14,7.5),layout="constrained")
    for ax,entry,title in zip(axes,(base,after),("Before • actual previous deployment","After • regional redevelopment")):
        city,roads,rows,ground=entry
        ys,xs=np.mgrid[-7000:9201:16,-4500:5501:16]
        ax.contourf(xs,ys,ground[::4,::4],levels=28,cmap="terrain",alpha=.65)
        ax.add_collection(LineCollection(streams,colors="#4a8293",linewidths=.42,alpha=.62))
        for road in roads:
            points=np.asarray(road["p"])[:,::2]
            primary=road["id"] in PRIMARY
            color="#ad4e25" if primary else "#3e7380" if road["id"] in COUNTY else "#836943"
            ax.plot(*points.T,color=color,lw=1.6 if primary else .9,ls="--" if road.get("visual_only") else "-")
            if entry is after and road["id"] in REPAVED:
                ax.plot(*points.T,color="#f2b05f",lw=.8,ls="--" if road.get("visual_only") else "-")
        for width,line in city["roads"]:
            ax.plot(*np.array(line).T,color="#3b3b38",lw=.75)
        ax.add_patch(Rectangle(PLAY[:2],PLAY[2],PLAY[3],fill=False,ls="--",lw=1.5,color="#303030"))
        edge=np.asarray(city["edge"]);ax.plot(*np.vstack((edge,edge[0])).T,color="#912b65",lw=1.8)
        for x,z,label in [(-2432,-252,"Bunker"),(-2124,2444,"Relay"),(544,424,"Sawmill"),
                          (3104,-576,"Covered Market"),(-2143,290,"Historic Main"),(-182,-2253,"Station 07")]:
            ax.scatter(x,z,c="#f6efe6",s=11,edgecolors="#303030",zorder=5)
            ax.text(x+75,z-85,label,fontsize=7)
        for start,end,label in [((-30,-3330),(-30,-3510),"Northern county"),
                                ((-2555,3060),(-2540,3260),"Southern lowlands"),
                                ((5486,-437),(5720,-385),"East county")]:
            ax.annotate("",xy=end,xytext=start,arrowprops={"arrowstyle":"->","color":"#743c82","ls":"--","lw":1.8})
            tx,ty=end
            ax.text(tx-120,ty+125 if ty<0 else ty-80,label,ha="right" if tx>5000 else "left",fontsize=8,color="#743c82")
        ax.set(xlim=(-4500,5850),ylim=(3370,-3600),aspect="equal",title=title,xlabel="World X (m)",ylabel="World Z (m)")
    fig.legend(handles=[Line2D([0],[0],color="#ad4e25",label="Primary regional route"),
                        Line2D([0],[0],color="#3e7380",label="County / historic alternative"),
                        Line2D([0],[0],color="#f2b05f",label="New paved south section"),
                        Line2D([0],[0],color="#303030",ls="--",label="Playable limit"),
                        Line2D([0],[0],color="#ad4e25",ls="--",label="Modeled visual continuation"),
                        Line2D([0],[0],color="#743c82",ls="--",label="Conceptual onward direction")],
               loc="outside lower center",ncol=3)
    fig.savefig(folder/"regional_comparison.jpg",dpi=165);plt.close(fig)

    fig,axes=plt.subplots(1,2,figsize=(13,9),layout="constrained")
    for ax,entry,title in zip(axes,(base,after),("Before","After")):
        city,roads,rows,ground=entry
        x0,x1,z0,z1=-2690,-1690,-435,650
        i0,i1=(x0+4500)//4,(x1+4500)//4
        j0,j1=(z0+7000)//4,(z1+7000)//4
        X,Z=np.meshgrid(np.arange(i0,i1)*4-4500,np.arange(j0,j1)*4-7000)
        y=ground[j0:j1,i0:i1]
        ax.contourf(X,Z,y,levels=20,cmap="terrain",alpha=.42)
        ax.contour(X,Z,y,levels=np.arange(215,285,5),colors="#536953",linewidths=.3,alpha=.5)
        ax.add_collection(LineCollection(streams,colors="#4a8293",linewidths=1.2))
        for road in roads:
            points=np.asarray(road["p"])[:,::2]
            if points[:,0].max()<x0 or points[:,0].min()>x1 or points[:,1].max()<z0 or points[:,1].min()>z1:continue
            ax.plot(*points.T,color="#aa5931",lw=2.1 if road["id"] in PRIMARY else 1.3)
        for width,line in city["roads"]:
            ax.plot(*np.array(line).T,color="#555956",lw=max(1,width*.27))
        home=[polygon(p) for p in city["grey"].values() if p[6]]
        block=[polygon(p) for p in city["grey"].values() if not p[6]]
        ax.add_collection(PolyCollection(home,facecolors="#c7bca5",edgecolors="#796c57",linewidths=.3))
        ax.add_collection(PolyCollection(block,facecolors="#8f8a80",edgecolors="#4d4942",linewidths=.35))
        color={"Residential":"#326545","Roadside commercial":"#b68b2c","Warehouse/works":"#784b73","Established town":"#2a5b69"}
        for key,row in rows.items():
            ax.add_collection(PolyCollection([json.loads(row["footprint"])],facecolors=color[setting(row["route"])],edgecolors="#262c2c",linewidths=.5))
        ax.add_patch(Rectangle((-2172,248),57,85,fill=False,color="#9e3c2c",lw=1.4))
        if entry is after:
            for x,z,label in [(-2490,-206,"Ridge homes"),(-2145,-180,"Roadside commerce"),
                              (-1890,-237,"County homes"),(-2010,167,"Works yards"),(-2220,615,"Field edge")]:
                ax.text(x,z,label,ha="center",fontsize=9,color="#192c26",
                        bbox={"facecolor":"#f5f2e5","alpha":.82,"edgecolor":"none","pad":2})
        ax.set(xlim=(x0,x1),ylim=(z1,z0),aspect="equal",title=title,xlabel="World X (m)",ylabel="World Z (m)")
    fig.legend(handles=[Line2D([0],[0],color="#2a5b69",lw=6,label="Central transfer properties"),
                        Line2D([0],[0],color="#326545",lw=6,label="Relocated housing"),
                        Line2D([0],[0],color="#b68b2c",lw=6,label="Roadside commerce"),
                        Line2D([0],[0],color="#784b73",lw=6,label="Service/work"),
                        Line2D([0],[0],color="#c7bca5",lw=6,label="Sealed houses"),
                        Line2D([0],[0],color="#8f8a80",lw=6,label="Sealed blocks")],
               loc="outside lower center",ncol=3)
    fig.savefig(folder/"footprint_comparison.jpg",dpi=170);plt.close(fig)


def ledgers(base,after,names,folder):
    a,ar,ap,_=base;b,br,bp,_=after
    with (folder/"parcel-changes.csv").open("w",newline="") as out:
        writer=csv.writer(out,lineterminator="\n")
        writer.writerow(["id","kind","use","access","old_pose","new_pose","move_m","old_street","new_street","district","assembly","source","status","validation"])
        for kind,old,new in (("Property",a["placements"],b["placements"]),("Study",a["grey"],b["grey"])):
            assert old.keys()==new.keys()
            for key,pose in old.items():
                dst=new[key]
                sites=b["sites"][key]
                delta=math.dist(pose[:2],dst[:2]) if kind=="Study" else math.dist(pose[:3:2],dst[:3:2])
                writer.writerow([key,kind,sites["use"],sites["access"],json.dumps(pose),json.dumps(dst),round(delta,2),
                                 a["sites"][key]["street"],sites["street"],setting(sites["street"]),
                                 bp[key]["model"] if kind=="Property" else "Existing Cove study kit",
                                 "Moorefield regional; Staunton true overhead; Iron Gate",
                                 "Moved" if pose!=dst else "Retained",
                                 "Godot approach, drive and terrain receipt; sealed study open" if kind=="Study"
                                 else "Godot site, chart, navigation and access receipt; owner review open"])
    with (folder/"road-changes.csv").open("w",newline="") as out:
        writer=csv.writer(out,lineterminator="\n")
        writer.writerow(["id","status","old_class","new_class","old_width_m","new_width_m","old_length_m","new_length_m","old_endpoints","new_endpoints","use","reference","dependencies","validation"])
        for old,new in zip(ar,br):
            assert old["id"]==new["id"]
            writer.writerow([new["id"],"Retained" if old==new else "Revised",old["cls"],new["cls"],
                             2*old["w"],2*new["w"],round(length(old["p"]),1),round(length(new["p"]),1),
                             json.dumps([old["p"][0],old["p"][-1]]),json.dumps([new["p"][0],new["p"][-1]]),
                             "Primary corridor" if new["id"] in PRIMARY else "County/other",
                             "Moorefield regional; Clifton Forge regional; VA Route 231",
                             "Regional spline, terrain/surface masks, road collision, FIELD OS",
                             "Source profile; physical limit checked" if new.get("visual_only") else
                             "Source profile and continuous route drive" if new["id"] in PRIMARY | COUNTY else "Retained alignment; source check"])
        old=dict(zip(names,a["roads"]));new=dict(zip([n for n in names if n not in RETIRED]+NEW_NAMES,b["roads"]))
        assert len(new)==len(b["roads"])
        for name in dict.fromkeys([*old,*new]):
            a_row,b_row=old.get(name),new.get(name)
            writer.writerow([name,"Retired" if not b_row else "Added" if not a_row else "Retained" if a_row==b_row else "Realigned",
                             "local" if a_row else "", "rural" if name=="Field Lane" else "collector" if name in ("County Road","Works Road","Cary","Market") else "local" if b_row else "",
                             a_row[0] if a_row else "",b_row[0] if b_row else "",
                             round(length(a_row[1]),1) if a_row else "",round(length(b_row[1]),1) if b_row else "",
                             json.dumps([a_row[1][0],a_row[1][-1]]) if a_row else "",
                             json.dumps([b_row[1][0],b_row[1][-1]]) if b_row else "",
                             "Regional spine" if name=="East Main" else setting(name),
                             "Abingdon; Staunton; Shinnston; Iron Gate",
                             "Local deck, grade, frontage, drives, navigation, FIELD OS",
                             "Retired; surviving addresses checked" if not b_row else
                             "SUV both directions; new frontages checked" if name in NEW_NAMES else "Source and site checks"])
    def stats(city):
        p=np.array([[v[0],v[2]] for v in city["placements"].values()]+[v[:2] for v in city["grey"].values()])
        box=np.ptp(p,axis=0)
        return {"extent_xz_m":box.round(2).tolist(),"actual_properties":len(city["placements"]),
                "accessible":sum(city["sites"][k]["access"]!="inaccessible" for k in city["placements"]),
                "sealed_studies":len(city["grey"]),"local_roads":len(city["roads"]),
                "local_road_length_m":round(sum(length(p) for _,p in city["roads"]),2)}
    delta={"before":stats(a),"after":stats(b),"playable_area_km2":PLAY[2]*PLAY[3]/1000000,
           "moved_properties":sum(a["placements"][k]!=v for k,v in b["placements"].items()),
           "moved_studies":sum(a["grey"][k][:5]!=v[:5] for k,v in b["grey"].items())}
    (folder/"layout-delta.json").write_text(json.dumps(delta,indent=2)+"\n")


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("base")
    parser.add_argument("out",type=Path)
    args=parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=True)
    before,after=load(args.base),load()
    maps(before,after,args.out)
    ledgers(before,after,old_names(args.base),args.out)
