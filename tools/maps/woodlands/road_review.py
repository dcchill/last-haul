"""Project the surveyed road graph onto an actual Godot regional capture."""
import argparse
import gzip
import json
import math
from pathlib import Path
import re

import numpy as np
from PIL import Image, ImageDraw, ImageFont


def render(capture, survey, output, label):
    roads = json.loads((survey / "data/terrain/woodlands_roads.json").read_text())["roads"]
    city = json.loads((survey / "data/puas/woodlands/district.json").read_text())
    with gzip.open(survey / "data/terrain/woodlands_height.gz") as stream:
        h = np.frombuffer(stream.read(), "<u2").reshape(4051, 2501) * .02
    entry = json.loads((capture / "manifest.json").read_text())["frames"]["regional_plan_survey"]

    def numbers(value):
        return np.array([float(x) for x in re.findall(r"[-+]?(?:\d*\.\d+|\d+)(?:[eE][-+]?\d+)?", value)])

    eye, basis = numbers(entry["eye"]), numbers(entry["basis"]).reshape(3, 3)
    im = Image.open(capture / "regional_plan_survey.jpg").convert("RGB")
    width, height = im.size
    scale = height / (2 * math.tan(math.radians(entry["fov"] / 2)))

    def ground(x, z):
        return h[np.clip(round((z+7000)/4), 0, 4050), np.clip(round((x+4500)/4), 0, 2500)]

    def project(points):
        view = (np.asarray(points) - eye) @ basis.T
        return [(width/2-x*scale/z, height/2+y*scale/z) for x, y, z in view]

    font = ImageFont.truetype("DejaVuSans.ttf", 23)
    small = ImageFont.truetype("DejaVuSans.ttf", 18)
    draw = ImageDraw.Draw(im)

    def dashed(points, fill, weight=3):
        for a, b in zip(points, points[1:]):
            x0, y0 = a
            dx, dy = b[0]-x0, b[1]-y0
            length = math.hypot(dx, dy)
            if length == 0:
                continue
            for t in np.arange(0, length, 12):
                s = min(t+6, length)
                draw.line([(x0+dx*t/length, y0+dy*t/length),
                           (x0+dx*s/length, y0+dy*s/length)], fill=fill, width=weight)

    for r in roads:
        pts = project(r["p"])
        color = "#ff6e58" if r["id"] in (41, 42, 43, 49) else "#e8ba7d" if r["cls"]=="main" else "#e6d3aa"
        if r.get("visual_only"):
            dashed(pts, "#ffbe78", 5)
        else:
            draw.line(pts, fill=color, width=4 if r["id"] in (41, 42, 43, 49) else 2)
    for _, line in city["roads"]:
        draw.line(project([(x, ground(x,z), z) for x,z in line]), fill="#ffd6ae", width=2)
    edge = []
    corners = [(-4436,-3172),(5448,-3172),(5448,2808),(-4436,2808),(-4436,-3172)]
    for a,b in zip(corners,corners[1:]):
        for t in np.linspace(0,1,90):
            x,z = a[0]+t*(b[0]-a[0]),a[1]+t*(b[1]-a[1])
            edge.append((x,ground(x,z),z))
    dashed(project(edge),"#c0e9ef")
    for name,x,z in [("Cove / Historic Main",-2143,290),("Station 07",-202,-2238),
                     ("Relay",-2124,2444),("Sawmill",544,424),("Intake",2016,0),("Market",3104,-576)]:
        u,v = project([(x,ground(x,z),z)])[0]
        draw.text((u+5,v+4),name,font=small,fill="white",stroke_width=2,stroke_fill="#26362a")
    for id,name,offset in [(44,"North county",(50,28)),(45,"South lowlands",(-10,-35)),(46,"East county",(65,10))]:
        if id >= len(roads):
            continue
        u,v = project([roads[id]["p"][-1]])[0]
        destination = (float(np.clip(u+offset[0],90,width-90)),float(np.clip(v+offset[1],24,height-24)))
        dashed([(u,v),destination],"#d7a7ff",4)
        draw.text(destination,name,font=small,fill="#f1d4ff",stroke_width=2,stroke_fill="#3a204c",anchor="mm")
    draw.rectangle([16,16,666,106],fill="#202a29")
    draw.text((30,26),label.upper()+" · Godot survey with route overlay",font=font,fill="#f7f7f7")
    draw.text((30,64),"Warm lines: roads · red: new links · cyan: play limit",font=small,fill="#ebd8ac")
    im.save(output,quality=92)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("capture", type=Path)
    parser.add_argument("survey", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--label", default="After")
    args = parser.parse_args()
    render(args.capture,args.survey,args.output,args.label)
