"""Draw the Woodlands survey from the deployed DEM, stream and road data.
Run from any directory with Python 3, NumPy and Pillow. No GIS downloads.
"""
import ast
import csv
import gzip
import json
import re
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT / "Documentation/Environment/Woodlands"
DEM = ROOT / "data/terrain"
SRC = ROOT / "scripts/world/terrain"
WEST, NORTH, EAST, SOUTH = -4436, -3172, 5448, 2808
EXTENT = (WEST, NORTH, EAST, SOUTH)
CALLS = {
    "CROSSING": "Creek Footbridge", "FORD": "Meadow Ford",
    "LOOKOUT": "Ridge Lookout", "STEPS": "Headwater Steps",
}
BLUE, GOLD, WHITE, ORANGE = "#7acbf4", "#ffca53", "#f4f1d9", "#fd7d45"


def data():
    grid = json.loads((DEM / "woodlands.json").read_text())
    z0, x0, cell = grid["z0"], grid["x0"], grid["spacing"]
    h = np.frombuffer(gzip.decompress((DEM / "woodlands_height.gz").read_bytes()), "<u2")
    height = h.reshape(grid["nz"], grid["nx"]) * grid["step"]
    region = np.s_[(NORTH-z0)//cell:(SOUTH-z0)//cell, (WEST-x0)//cell:(EAST-x0)//cell]
    # Same two-cell baseline and smoothsteps as DemTerrain._forest.
    dz = (np.roll(height, -2, 0) - np.roll(height, 2, 0))[region] / (4 * cell)
    dx = (np.roll(height, -2, 1) - np.roll(height, 2, 1))[region] / (4 * cell)
    height = height[region]
    slope = np.hypot(dx, dz)
    t = np.clip(np.maximum((slope-.07)/.06, (height-300)/50), 0, 1)
    forest = t*t*(3-2*t)
    masks = np.asarray(Image.open(ROOT / "assets/terrain/woodlands_features.png"))[region]
    relief = (1+dx*.73+dz*.69) / np.sqrt(2*(1+slope*slope))
    color = np.array([166,148,99]) + forest[..., None]*[-90,-45,-19]
    color += np.clip((height[..., None]-240)*.09, 0, 54)
    color *= (.61+relief*.47)[..., None]
    raster = Image.fromarray(np.clip(color, 0, 255).astype(np.uint8))
    waters = json.loads((DEM / "woodlands_features.json").read_text())["rivers"]
    roads = json.loads((DEM / "woodlands_roads.json").read_text())["roads"]
    survey = json.loads((OUT.parent / "before/woodlands.json").read_text())["buildings"]
    buildings = {}
    for key, record in survey.items():
        at = ast.literal_eval(record["at"])
        buildings[key] = (at[0], at[-1])
    code = (SRC / "cove_backcountry.gd").read_text()
    paths = ast.literal_eval(re.search(r"const PATHS := (.*?)\nconst", code, re.S)[1].replace("Vector2", ""))
    sites = {k: ast.literal_eval(re.search(r"const "+k+r" := Vector2(.*)", code)[1]) for k in CALLS}
    network = [(r["w"], [(x,z) for x,_,z in r["p"]]) for r in roads]
    def lanes(script):
        plan = (SRC / script).read_text()
        packed = re.search(r"const LANES := (.*?)\n\nfunc", plan, re.S)[1]
        return ast.literal_eval(packed.replace("Vector2", ""))
    for w, *line in lanes("cove_plan.gd"):
        network.append((w,line))
    streets = [(1.52, line) for line in lanes("cove_settlements.gd")]
    starts = [(-2908,-2068), (1708,-2700), (2328,2184), (-3112,1424)]
    return (raster, waters, network, buildings, paths, sites, starts, streets), (height,slope,forest,masks)


def ledger(survey, samples):
    _, _, _, buildings, paths, sites, starts, _ = survey
    height, slope, forest, masks = samples
    with (OUT / "sectors.csv").open("w",newline="",encoding="utf8") as f:
        writer = csv.writer(f)
        writer.writerow(["sector","west","north","east","south","low_y","high_y","mean_grade_pct",
                         "mean_forest_mask","stream_cells","road_cells","original_records","starts",
                         "changes","classification","scope"])
        for row,z in enumerate(range(NORTH,SOUTH,1000)):
            for col,x in enumerate(range(WEST,EAST,1000)):
                i,j = (z-NORTH)//4, (x-WEST)//4
                box = np.s_[i:i+250,j:j+250]
                def inside(p):
                    return x<=p[0]<x+1000 and z<=p[1]<z+1000
                homes = [k for k,p in buildings.items() if inside(p)]
                links = [CALLS[k] for k,p in sites.items() if inside(p)]
                if any(inside(p) for line in paths for p in line):
                    links.append("footpath")
                road,stream = np.sum(masks[box][:,:,:2]>127,axis=(0,1))
                canopy = forest[box].mean()
                if homes:
                    use = "working plots and more remote holdings"
                elif road:
                    use = "road corridor"
                elif canopy > .75:
                    use = "intact forest"
                elif stream:
                    use = "drainage and mixed open land"
                else:
                    use = "open valley"
                writer.writerow([f"{chr(65+row)}{col+1}",x,z,min(EAST,x+1000),min(SOUTH,z+1000),
                    round(height[box].min(),2),round(height[box].max(),2),round(100*slope[box].mean(),1),
                    round(canopy,3),stream,road,len(homes),sum(map(inside,starts)),", ".join(links),use,
                    "see site review" if links else "preserve routes and spacing / DEM review only"])


def font(size):
    for family in ["segoeuib.ttf","DejaVuSans-Bold.ttf"]:
        try:
            return ImageFont.truetype(family,size)
        except OSError:
            pass
    return ImageFont.load_default()


def draw(survey, revised):
    raster, waters, network, buildings, paths, sites, starts, streets = survey
    canvas = Image.new("RGB",(1840,1010),"#142123")
    def label(p,text,size=17,ink=WHITE,anchor="lm"):
        ImageDraw.Draw(canvas).text(p,text,font=font(size),fill=ink,anchor=anchor,
                                    stroke_width=2,stroke_fill="#16251e")
    label((34,40),"WOODLANDS     /     "+("AFTER    •    Backcountry routes" if revised else "BEFORE    •    Working valley"),26)
    label((1804,40),"USGS 3DEP    •    4 m cells    •    North up    •    9.884 × 5.980 km",17,WHITE,"rm")
    def panel(origin,width,extent):
        x,z,x2,z2 = extent
        scale = width / (x2-x)
        height = round((z2-z)*scale)
        fragment = raster.crop(((x-WEST)/4,(z-NORTH)/4,(x2-WEST)/4,(z2-NORTH)/4))
        im = fragment.resize((width,height),Image.Resampling.BILINEAR)
        g = ImageDraw.Draw(im)
        def point(p):
            return round((p[0]-x)*scale),round((p[1]-z)*scale)
        for r in waters:
            g.line([point(p) for p in r["p"]],fill=BLUE,width=max(1,round(2*r["w"]*scale)))
        for w,road in network + (streets if revised else []):
            g.line([point(p) for p in road],fill="#d0c39a",width=max(2,round(w*2*scale)))
        for p in buildings.values():
            g.ellipse((*np.subtract(point(p),4),*np.add(point(p),4)),fill=WHITE,outline="#30291b")
        for p in starts:
            g.rectangle((*np.subtract(point(p),6),*np.add(point(p),6)),fill="#15351a",outline="#9afad0",width=3)
        if revised:
            for line in paths:
                g.line([point(p) for p in line],fill=GOLD,width=4)
            for p in sites.values():
                g.ellipse((*np.subtract(point(p),8),*np.add(point(p),8)),fill=ORANGE,outline="#50271d",width=2)
        canvas.paste(im,origin)
        def at(p):
            return tuple(np.add(point(p),origin))
        return at
    main = panel((34,90),1390,EXTENT)
    for x,z,text in [(-4120,-2470,"Western ridges"),(-2680,-2020,"Ridge Cabin"),
                     (-1060,-2420,"Station 07"),(3320,-2230,"Intact uplands"),
                     (-2290,118,"Main Street"),(-865,-399,"Cove Farm"),(377,578,"Mill"),
                     (1730,-151,"Intake"),(3270,-810,"School"),(-2050,2444,"Relay"),
                     (390,2020,"Southern headwaters")]:
        label(main((x,z)),text,16)
    for x,z,text in [(-2990,1125,"A"),(1310,-2640,"B"),(2450,2290,"C")]:
        label(main((x,z)),text,23,GOLD)
    for row,(extent,heading,annotations) in enumerate([
        ((-3080,547,-2290,1260),"A    Creek Cabin to road",[("Road",(-2768,613)),("Ford",(-2654,838)),("Bridge",(-2679,1093))]),
        ((1576,-2789,1822,-2584),"B    Ridge above the shack",[("Crest",(1645,-2610)),("Shack",(1699,-2755))]),
        ((2275,2168,2394,2263),"C    Southeast tributary",[("Start",(2304,2181)),("Steps",(2319,2222))])]):
        y = 95+row*307
        label((1460,y),heading,18,GOLD)
        at = panel((1460,y+22),282,extent)
        for s,p in annotations:
            label(at(p),s,14)
    label((34,962),"Forest potential in green    /    Meadow in ochre    /    Water in blue    /    Roads in tan    /    Register in white    /    Starts in mint",16)
    label((1430,962),"Gold paths    /    Orange sites" if revised else "Insets show study areas",16,GOLD)
    canvas.save(OUT / ("routes.jpg" if revised else "survey.jpg"),quality=95,subsampling=0)


if __name__ == "__main__":
    survey, samples = data()
    ledger(survey,samples)
    draw(survey,False)
    draw(survey,True)

