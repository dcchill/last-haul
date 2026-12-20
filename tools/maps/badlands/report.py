"""Generate the review ledger and raw-versus-graded profiles after a map bake."""
from argparse import ArgumentParser
import ast
import csv
import json
from pathlib import Path
import re

import numpy as np
from PIL import Image, ImageDraw

from survey import CACHE, GRID, HALF, REPORT, ROOT, STEP
from layout import SITES

DATA = ROOT/"data/terrain"
plan = json.loads((DATA/"badlands_plan.json").read_text())
raw = np.load(GRID)["elevation"]
graded = np.load(CACHE/"graded.npz")["elevation"]
assert raw.shape == graded.shape
delta = graded-raw
board = Image.new("RGB",(1480,888),"#19262c")
draw = ImageDraw.Draw(board)
draw.text((30,18),"BADLANDS    /    SURVEY AND EARTHWORKS",font_size=24,fill="#f8dfb8")
draw.text((742,20),"Surveyed elevation",font_size=19,fill="#74cabe")
draw.text((953,20),"After grading",font_size=19,fill="#ffa061")
draw.text((1174,20),"Metres above NAVD88",font_size=19,fill="white")
for j,(label,axis,coord) in enumerate([("West ridge to isolation","z",256),
        ("Flight line, north to south","x",504),("Quarry and haul ramp","z",1600)]):
    top = 68+266*j
    at = (coord+HALF)//STEP
    a,b = [arr[at,500:1001] if axis=="z" else arr[500:1001,at] for arr in [raw,graded]]
    lo = int(min(a.min(),b.min()))-2
    hi = int(max(a.max(),b.max()))+3
    draw.text((28,top),f"{label}    /    {axis.upper()} = {coord} m",font_size=20,fill="white")
    for k in range(5):
        x = 82+k*335
        draw.line((x,top+37,x,top+219),fill="#465456")
        draw.text((x-24,top+220),str((k-2)*1000),font_size=15,fill="white")
    for k in range(4):
        y = top+38+60*k
        draw.line((82,y,1422,y),fill="#33474b")
        draw.text((18,y-10),str(round(hi-(hi-lo)*k/3)),font_size=16,fill="white")
    for line,colour,width in [(a,"#74cabe",5),(b,"#ffa061",2)]:
        points=[(82+i*2.68,top+38+(hi-float(v))*180/(hi-lo)) for i,v in enumerate(line)]
        draw.line(points,fill=colour,width=width)
    print(label, "max grade before and after", *(round(float(np.max(abs(np.diff(v))))/STEP,4) for v in [a,b]))
board.save(REPORT/"profiles.png")
print("Cut/fill range m",float(delta.min()),float(delta.max()))
print("Cells changed > 1 cm",int(np.sum(np.abs(delta)>.01)),raw.size)
# Pixel-centred change map with common 8 m registration. Saturate only the preview.
patch = delta[475:1026,475:1026]
tint = np.where(patch[...,None]>0,np.array([238,165,92]),np.array([101,208,208]))
strength = np.clip(np.abs(patch[...,None])/5,0,1)**.55
Image.fromarray((np.array([25,38,44])*(1-strength)+tint*strength).astype("u1")).save(REPORT/"cuts.png")

def record_table(name):
    # Only the four literal arrays/dictionaries used for stock and evidence.
    # Read them from the raid source so the ledger cannot drift independently.
    source = (ROOT/"scripts/world/badlands/records.gd").read_text(encoding="utf8")
    value = re.search(r"^const "+name+r" := (.*?^[]}]$)",source,re.M|re.S)
    return ast.literal_eval(value.group(1))


tables,services,cargo,desks = map(record_table,("TABLES","SERVICES","CARGO","DESKS"))
desk_by_district = {index:name for name,index in desks.items()}
with (REPORT/"buildings.csv").open("w",newline="",encoding="utf8") as output:
    ledger = csv.writer(output)
    ledger.writerow(["Review ID","District","Use","X m","Y m","Z m","Width","Depth","Height",
        "Front yaw in plan","Rear yaw","Occupation","Recipe","Partitions","Fittings",
        "Search anchor in room","Courier anchor in room","Front approach","Stock table",
        "Locked stock","Evidence desk","Recovery","Walk sheet","Reference board","Review status"])
    seen=set()
    for i,(u,r) in enumerate(zip(plan["units"],plan["rooms"],strict=True)):
        district,role,x,y,z,w,d,h,a,open_ = u
        assert open_ and r["id"] == f"B{i:03}"
        table = services.get(role,tables[district])
        primary = district not in seen
        ledger.writerow([r["id"],SITES[district][0],role,x,y,z,w,d,h,a,(a+180)%360,
            r["purpose"],r["style"],len(r["walls"]),len(r["fittings"]),np.round(r["stores"],3).tolist(),
            np.round(r["courier"],3).tolist() if primary else "",f"E{i:03}",table,
            table=="bl_isolation" or role=="Prototypes",desk_by_district.get(district,"") if primary else "",
            cargo.get(district,"") if primary else "",f"walk-{i//12+1:02}.jpg","references.md","Owner review pending"])
        seen.add(district)


def gallery(path,keys,name):
    for group in range(0,len(keys),24):
        rows=keys[group:group+24]
        sheet=Image.new("RGB",(1600,((len(rows)+3)//4)*251),"#19262c")
        ink=ImageDraw.Draw(sheet)
        for j,key in enumerate(rows):
            with Image.open(path/(key+".jpg")) as frame:
                assert frame.size==(1280,720)
                frame.thumbnail((400,225),Image.Resampling.LANCZOS)
                x,z=(j%4)*400,(j//4)*251
                sheet.paste(frame,(x,z))
                title=plan["stops"][int(key[1:])][0] if key[0]=="R" else plan["units"][int(key[1:])][1]
                ink.text((x+6,z+226),key+"    "+title,font_size=16,fill="#ffdeaa")
        sheet.save(REPORT/f"{name}-{group//24+1:02}.jpg",quality=90)


if __name__ == "__main__":
    parser=ArgumentParser()
    parser.add_argument("--walk",type=Path,help="Godot review.tscn walk output directory")
    args=parser.parse_args()
    if args.walk:
        gallery(args.walk,[f"{k}{i:03}" for i in range(len(plan["units"])) for k in "EB"],"walk")
        gallery(args.walk,[f"R{i:02}" for i in range(len(plan["stops"]))],"stops")
