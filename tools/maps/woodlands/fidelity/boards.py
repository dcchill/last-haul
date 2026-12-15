"""Lay out actual Godot readbacks. No postprocessing beyond thumbnail resampling."""
import json
import math
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[4]
D = ROOT/"Documentation/Woodlands/fidelity"
OUT = D/"boards"
PAPER, MUTED, INK, ACCENT = "#eeeae0", "#a9b9b3", "#121c1d", "#edb467"
MILL = "mill bay line bearings infeed endgrain drive console bench collector logs stock studio_feed studio_panel studio_rolls".split()


def font(px):
    for path in ("arial.ttf","DejaVuSans.ttf","/System/Library/Fonts/Supplemental/Arial.ttf"):
        try:
            return ImageFont.truetype(path,px)
        except OSError:
            continue
    return ImageFont.load_default()


def put(out,draw,path,x,y,w,h):
    with Image.open(D/path) as im:
        thumb = ImageOps.contain(im,(w,h),Image.Resampling.LANCZOS)
        out.paste(thumb,(x+(w-thumb.width)//2,y+(h-thumb.height)//2))


def pages(name,title,rows,heads,width,height,count):
    links = []
    for i in range(0,len(rows),count):
        page = rows[i:i+count]
        out = Image.new("RGB",(40+(width+6)*len(heads),108+(height+40)*len(page)),INK)
        draw = ImageDraw.Draw(out)
        draw.text((21,14),"WOODLANDS     /     "+title,font=font(24),fill=PAPER)
        draw.text((out.width-23,17),f"{i//count+1:02}    /    {math.ceil(len(rows)/count):02}",font=font(18),anchor="ra",fill=MUTED)
        for j,h in enumerate(heads):
            draw.text((21+j*(width+6),56),h,font=font(17),fill=ACCENT if "AFTER" in h else MUTED)
        for row,(label,*files) in enumerate(page):
            y = 86+row*(height+40)
            draw.text((21,y),label,font=font(18),fill=PAPER)
            for col,file in enumerate(files):
                put(out,draw,file,21+col*(width+6),y+27,width,height)
        path = OUT/f"{name}-{1+i//count:02}.jpg"
        out.save(path,quality=93,subsampling=0,optimize=True)
        links.append(f"[{1+i//count:02}](boards/{path.name})")
    return f"- {title.title()}  " + "  ·  ".join(links)


def compare(keys,name,title,w=608,count=4):
    rows = [(key.replace("_"," ").title(),f"before/{key}.jpg",f"after/{key}.jpg") for key in keys]
    return pages(name,title,rows,["BEFORE","AFTER"],w,w*3//4 if name=="neutral" else w*9//16,count)


def gallery(views):
    """Embed a small local index so the reference viewer works offline over file://."""
    doc = json.loads((D/"manifest.json").read_text(encoding="utf-8"))
    entries = []

    def add(group,name,left,right,info,description=""):
        for file in (left or [])+right:
            assert (D/file).is_file(),file
        entries.append(dict(group=group,name=name.replace("_"," ").title(),left=left,right=right,
                            info=info,description=description))

    for key in ["line"]+[k for k in MILL if k!="line"]+[k for k in views if k not in MILL]:
        add("Sawmill" if key in MILL else "Locations",key,[f"before/{key}.jpg"],[f"after/{key}.jpg"],
            "Neutral light" if key.startswith("studio") else "Daylight · 1280 × 720")
    for item in sorted(doc["asset_variants"],key=lambda v:v["id"]):
        if item["id"]=="station_shade":
            continue
        name = item["id"]
        left,right = [[f for f in item["evidence"][k] if "/object_" in f] for k in ("before","after")]
        stats = item["family"].capitalize()+f" · {item['after']['triangles']:,} triangles"
        notes = item["treatment"]
        for action in dict.fromkeys(v[7:] for v in item["criteria"].values() if v.startswith("fail | ")):
            stats = stats if "Open review" in stats else stats+" · Open review"
            notes = notes.rstrip(".")+". "+action
        add("Neutral pairs" if left else "Assemblies",name,left or None,right,stats,notes)
    for sub,group in [("near","In place"),("dusk","Dusk"),("live","Walkthrough"),("iteration","Work in progress")]:
        for p in sorted((D/sub).glob("*.jpg")):
            if p.stem!="deployment":
                add(group,p.stem,None,[p.relative_to(D).as_posix()],"Godot · "+sub)
    for p in sorted((D/"after").glob("*.jpg")):
        if not p.stem.startswith("object_") and not (D/"before"/p.name).exists():
            add("Detail checks",p.stem,None,["after/"+p.name],"Daylight")
    template = Path(__file__).with_name("gallery.html").read_text(encoding="utf-8")
    (D/"index.html").write_text(template.replace("/*DATA*/[]",json.dumps(entries,ensure_ascii=False)),encoding="utf-8")
    print(len(entries),"views in the local viewer")


def main():
    OUT.mkdir(exist_ok=True)
    raw = [json.loads((D/side/"census.json").read_text())["assets"] for side in ("before","after")]
    views = sorted(p.stem for p in (D/"before").glob("*.jpg") if not p.stem.startswith("object_") and p.stem!="deployment")
    gallery(views)
    index = ["# Woodlands comparison sheets","",
             "The left column shows the original raid. The right column shows the same camera after construction. Open the originals under [before](before) and [after](after) for a full size check. The contact sheets preserve the render aspect ratio.","",
             pages("vehicles","ORIGINAL VEHICLES  /  MATERIALS",[
                 (name.replace("_"," ").title(),"before/"+key+".jpg","after/"+key+".jpg")
                 for name,key in [("green sedan","object_car_green_0"),("weathered sedan","object_car_rust_1"),
                                  ("pickup","object_pickup_truck_0"),("delivery van","object_delivery_van_0"),
                                  ("box truck","object_truck_box_1"),("tractor","tractor")]],
                   ["ORIGINAL","AFTER   /   SAME GEOMETRY"],565,348,6),
             compare(MILL[:12],"mill","TIMBER COMPANY",736,3),
             compare(MILL[12:],"neutral","MILL  /  NEUTRAL",736,3),
             compare([k for k in views if k not in MILL],"site","SITES AND APPROACHES"),"",
             "## Neutral inspection","",
             "Pairs use the same two directions, a grey surround and a white key light. Framing follows the mesh bounds. Individual new subassemblies have no separate earlier mesh. See the site pairs for their original construction.",""]
    for group,prefix,title in [("copies","res://","SCENERY"),("cover","ground","FOREST FLOOR"),
                               ("trees","tree_","TREE VARIANTS"),("office","station_","DISPATCH")]:
        rows = []
        for key in sorted(raw[0]):
            if not key.startswith(prefix) or key=="station_shade":
                continue
            stem = Path(key).stem
            label = f"{stem}      /      {raw[0][key]['triangles']:,}   to   {raw[1][key]['triangles']:,}  triangles"
            rows.append([label]+[f"{s}/object_{stem}_{n}.jpg" for s in ("before","after") for n in range(2)])
        index.append(pages(group,title,rows,["BEFORE   A","BEFORE   B","AFTER   A","AFTER   B"],332,249,6))
    rows = [[k]+[f"after/object_{Path(k).stem}_{n}.jpg" for n in [0,1]] for k in sorted(set(raw[1])-set(raw[0]))]
    index.append(pages("fittings","SEPARATE ASSEMBLIES",rows,["AFTER   A","AFTER   B"],448,336,4))
    index += ["","## In place",""]
    details = sorted(p for p in (D/"after").glob("*.jpg") if not p.stem.startswith("object_") and not (D/"before"/p.name).exists())
    if details:
        rows = [[p.stem.replace("_"," ").title(),p.relative_to(D)] for p in details]
        index.append(pages("detail","SITE DETAILS",rows,["AFTER"],800,450,3))
    for sub,title in [("near","CLOSE VIEWS"),("dusk","EVENING"),("live","WALKS")]:
        files = sorted(p for p in (D/sub).glob("*.jpg") if p.stem!="deployment")
        if not files:
            continue
        rows = []
        for j in range(0,len(files),2):
            pair = files[j:j+2]
            rows.append(["     /     ".join(p.stem for p in pair)]+[p.relative_to(D) for p in pair])
        index.append(pages(sub,title,rows,["LEFT","RIGHT"],528,297,4))
    (D/"SHEETS.md").write_text("\n".join(index)+"\n",encoding="utf-8")
    print(len(views),"paired scene and mill views,",len(raw[0])-1,"two-angle comparisons,",len(raw[1])-len(raw[0]),"new parts")


if __name__=="__main__":
    main()
