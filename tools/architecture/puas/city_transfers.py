"""Build a separate Richmond transfer atlas with OFL lettering.

Retain Last Haul's existing captions, cell colours, borders, anchors and UVs
from tools/maps/woodlands/fidelity/decals.py. Read the literal captions only.
The shared generator also writes unrelated assets when imported.
"""
import argparse
import ast
from hashlib import sha256
from pathlib import Path
import os
import shlex
import shutil
import subprocess
import tempfile

from .city_plan import ROOT, OUT
from .plan import require

SOURCE = ROOT/"tools/maps/woodlands/fidelity/decals.py"
OUTPUT = OUT/"richmond_transfers.png"
SOURCE_HASH = "ff03ae6abd54e1dc77c666b20da93ad3a06f3e55e92b1af13ff96445cb602216"
FONT_HASH = "769673c4355020b1e28a14c366a152da410ab6b16239fe883ebc35b73624835b"


def captions(source=SOURCE):
    raw = source.read_bytes().replace(b"\r\n",b"\n")
    require(sha256(raw).hexdigest() == SOURCE_HASH, "review changed transfer layout")
    return ast.literal_eval(next(n.value for n in ast.parse(raw).body
                            if isinstance(n,ast.Assign) and getattr(n.targets[0],"id","")=="plates"))


def generate():
    from fontTools.ttLib import TTFont
    from PIL import Image, ImageDraw, ImageFont

    face = Path(subprocess.check_output(
        ["fc-match","-f","%{file}","Liberation Sans:style=Bold"],text=True))
    require(sha256(face.read_bytes()).hexdigest() == FONT_HASH,"review changed OFL face")
    labels = captions()
    with TTFont(face,lazy=True) as ttf:
        require("Open Font License" in ttf["name"].getDebugName(13),"missing licence metadata")
        require(all(ord(c) in ttf.getBestCmap() for pair in labels for line in pair for c in line),
                "missing transfer glyph")

    sheet = Image.new("RGB",(2048,2048))
    draw = ImageDraw.Draw(sheet)
    base = ImageFont.truetype(str(face),110)
    ink,ivory,red,yellow,teal = "#24302f","#e0dac1","#a93724","#e4ac45","#345755"
    colors = {**dict.fromkeys([0,4,6,10,11,12,17,24,28,30],(ink,ivory)),
              **dict.fromkeys([1,7,13,16,27],(red,ivory)),
              **dict.fromkeys([3,9,14,15,20,22],(teal,ivory)),
              **dict.fromkeys([5,26,29],(yellow,ink))}
    for i,pair in enumerate(labels):
        x,y = 512*(i%4),256*(i//4)
        bg,fg = colors.get(i,(ivory,ink))
        draw.rectangle((x,y,x+511,y+255),fill=bg)
        draw.rounded_rectangle((x+18,y+17,x+493,y+238),8,outline=fg,width=4)
        prev = y+21
        for j,line in enumerate(pair):
            if not line:
                continue
            px = int(min(146 if not pair[1] else 91-j*32,110*427/base.getlength(line)))
            style = base.font_variant(size=px)
            pt = (x+256,y+(87+92*j if pair[1] else 128))
            left,top,right,bottom = draw.textbbox(pt,line,font=style,anchor="mm")
            require(min(left-x-22,top-prev,x+489-right,y+234-bottom)>=19, "clipped "+line)
            draw.text(pt,line,font=style,anchor="mm",fill=fg)
            prev = bottom
    return sheet


def import_print():
    cache=ROOT/".godot"
    cache.mkdir(exist_ok=True)
    with tempfile.TemporaryDirectory(dir=cache) as tmp:
        stage=Path(tmp)
        (stage/"project.godot").write_text('config_version=5\n[application]\nconfig/name="Richmond Press"\n')
        png=stage/OUTPUT.relative_to(ROOT)
        png.parent.mkdir(parents=True)
        shutil.copyfile(OUTPUT,png)
        meta=png.with_suffix(".png.import")
        disk=OUTPUT.with_suffix(".png.import")
        if disk.exists():
            shutil.copyfile(disk,meta)
        else:
            meta.write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n'
                            '[params]\ncompress/mode=0\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')
        cmd=shlex.split(os.getenv("GODOT","flatpak run org.godotengine.Godot"))
        subprocess.run(cmd+["--headless","--path",str(stage),"--import"],check=True,timeout=60)
        ctex,=(stage/".godot/imported").glob(OUTPUT.name+"-*.ctex")
        require("mipmaps/generate=true" in meta.read_text() and ctex.stat().st_size>0,
                "missing Richmond import")
        (cache/"imported").mkdir(exist_ok=True)
        for file in (ctex,ctex.with_suffix(".md5")):
            shutil.copyfile(file,cache/"imported"/file.name)
        shutil.copyfile(meta,disk)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write",action="store_true",help="install and import the downtown PNG in isolation")
    args=parser.parse_args()
    sheet=generate()
    digest=sha256(sheet.tobytes()).hexdigest()
    print("OFL atlas · 32 cells · RGB8",digest)
    if args.write:
        OUTPUT.parent.mkdir(parents=True,exist_ok=True)
        sheet.save(OUTPUT)
        import_print()
    from PIL import Image
    with Image.open(OUTPUT) as installed:
        require(installed.mode==sheet.mode and installed.size==sheet.size
                and installed.tobytes()==sheet.tobytes(),"rebuild with --write")


if __name__=="__main__":
    main()
