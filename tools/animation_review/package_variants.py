"""Package clean individual 60 Hz clips, a labelled reel and a visual index."""
from pathlib import Path
import argparse
import json
import math
import subprocess
from PIL import Image, ImageDraw, ImageFont

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("frames", type=Path)
parser.add_argument("output", type=Path)
args = parser.parse_args()
source = args.frames.resolve()
output = args.output.resolve()
output.mkdir(exist_ok=False)
tools = Path(__file__).resolve().parents[2]/".animation-local"
takes = json.loads((source/"takes.json").read_text())
data = json.loads((source/"poses.json").read_text())
fps = data["fps"]
assert fps == 60 and len(data["frames"]) == sum(t["count"] for t in takes)
assert data["takes"] == takes
fontdir = Path("C:/Windows/Fonts")
bold = ImageFont.truetype(str(fontdir/"segoeuib.ttf"),22)
small = ImageFont.truetype(str(fontdir/"segoeui.ttf"),17)
sheet = Image.new("RGB",(1600,1200),"#101a20")
draw = ImageDraw.Draw(sheet)
draw.text((26,15),"LAST HAUL    /    FIRST PERSON     +     M4",font=bold,fill="#f2f4ee")
draw.text((1570,19),"MOTION REVIEW     /     60 FPS",font=small,fill="#bcdbcf",anchor="ra")
stamps = [.06,.20,.34,.51,.68,.81,.96]
for j,stamp in enumerate(stamps):
    draw.text((280+j*185,65),f"{stamp:.0%}",font=small,fill="#b8c5cd")
filters = ["drawbox=x=0:y=0:w=iw:h=46:color=0x101a20@0.89:t=fill"]
encoder = ["-threads","4","-c:v","libx264","-crf","16","-preset","fast",
           "-pix_fmt","yuv420p","-movflags","+faststart"]

def encode(file, start, count, vf=None):
    cmd = [str(tools/"ffmpeg.exe"),"-nostdin","-v","error","-threads","2",
           "-framerate",str(fps),"-start_number",str(start),"-i",str(source/"%05d.png"),
           "-frames:v",str(count)]
    if vf:
        cmd += ["-vf",vf]
    subprocess.run(cmd+encoder+[str(file)],check=True)
    meta = subprocess.check_output([str(tools/"ffprobe.exe"),"-v","error","-of","json",
                                    "-show_entries","stream=nb_frames,avg_frame_rate",str(file)])
    stream = json.loads(meta)["streams"][0]
    if int(stream["nb_frames"]) != count or stream["avg_frame_rate"] != "60/1":
        raise ValueError(file)

def length(x,y):
    return math.dist(x[9:12],y[9:12])

for n,take in enumerate(takes,1):
    name = take["name"]
    y = 105+(n-1)*154
    start = take["start"]
    stop = start+take["count"]
    frames = data["frames"][start:stop]
    body = [a for a,b in frames]
    assert all(math.isfinite(x) for a,b in frames for v in [a,*b.values()] for x in v)
    take["max_root_step_m"] = max(map(length,body,body[1:]))
    take["max_rot_step_deg"] = math.degrees(max(math.acos(max(-1,min(1,
        (sum(i*j for i,j in zip(a[:9],b[:9]))-1)/2))) for a,b in zip(body,body[1:])))
    take["file"] = name+".mp4"
    print(name, take["max_root_step_m"], take["max_rot_step_deg"], flush=True)
    if take["return_m"]>.002 or take["max_drift_m"]>.0001 or take["max_root_step_m"]>.05:
        raise ValueError("Review discontinuity: "+name)
    heading = name.replace("check_","ammo check / ").replace("reload_","reload / ").upper()
    draw.line((28,y,1570,y),fill="#35464f")
    draw.text((28,y+26),f"{n:02d}    "+heading.split(" / ")[0],font=small,fill="#accac2")
    draw.text((28,y+53),heading.split(" / ")[1],font=bold,fill="#f2f4ee")
    draw.text((28,y+90),f"{take['duration']:.1f} s   +   recovery",font=small,fill="#a0b3c1")
    for j,stamp in enumerate(stamps):
        frame = start+round(stamp*fps*take["duration"])
        with Image.open(source/f"{frame:05d}.png") as im:
            sheet.paste(im.resize((180,101),Image.Resampling.LANCZOS),(280+j*185,y+23))
    filters.append("drawtext=fontfile='C\\:/Windows/Fonts/segoeuib.ttf':"
                   f"text='  {n:02d}    /    {heading}     {take['duration']:.1f} s':"
                   f"fontsize=20:fontcolor=white:x=12:y=10:enable='between(n,{start},{stop-1})'")
    encode(output/take["file"],start,take["count"])
sheet.save(output/"variants.jpg",quality=95)
encode(output/"reel.mp4",0,len(data["frames"]),",".join(filters))
(output/"review.json").write_text(json.dumps(takes,indent=2))
page = Path(__file__).with_name("index.html").read_text(encoding="utf-8")
(output/"index.html").write_text(page.replace("__TAKES__",json.dumps(takes)),encoding="utf-8")
