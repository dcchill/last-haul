"""Front orthographic A-pose calibration. Only motion in the image plane is observable."""
import json
import math
import sys
from pathlib import Path

out = Path(sys.argv[1])
left = sys.argv[2]=="Left"
index = 11 if left else 12
angles = []
sources = []
streams = zip((out/"pose.jsonl").open(),(out/"hand.jsonl").open(),strict=True)
for i,(line,hand_line) in enumerate(streams):
    r = json.loads(line)
    hands = json.loads(hand_line)
    if hands["pts"] != r["pts"]:
        raise ValueError("Unsynchronized tracks")
    if abs(r["t"]-i/24) > .002 or len(r["image"])!=1:
        raise ValueError(f"Frame {i}: expected one subject at 24 fps")
    a,b,c = r["image"][0][index:index+5:2]
    confidence = min(min(p[3] or 0,p[4] or 0) for p in (a,b,c))
    if confidence < .6:
        raise ValueError(f"Missing arm at {i}")
    w,h = r["size"]
    def bearing(p,q):
        dx = (q[0]-p[0])*w*(1 if left else -1)
        dy = (q[1]-p[1])*h
        if dx <= 0 or math.hypot(dx,dy)<h*.06:
            raise ValueError(f"Ambiguous arm direction at {i}")
        return math.atan2(dx,dy)
    matches = [g[0] for g,label in zip(hands["image"],hands["classification"])
               if label[0][0]==sys.argv[2] and label[0][1]>.6
               and math.dist(g[0][:2],c[:2])<.045]
    wrist = matches[0] if len(matches)==1 else c
    sources.append("hand" if wrist is not c else "pose")
    if i and math.dist(previous[:2],wrist[:2])>.10:
        raise ValueError(f"Wrist discontinuity at {i}")
    previous = wrist
    # Two nearly equal projected links. Preserve wrist direction while bounding
    # the apparent elbow bend for this near-straight lateral movement.
    bend = max(-.21,min(.21,bearing(b,wrist)-bearing(a,b)))
    angles.append((bearing(a,wrist)-bend/2,bend,confidence))
if len(angles)<3:
    raise ValueError("Clip too short")
# Rest offsets cancel when taking deltas from the first calibrated frame.
solved = []
for i in range(len(angles)):
    window = angles[max(0,i-1):i+2]
    values = [sum(row[k]*row[2] for row in window)/sum(row[2] for row in window)-angles[0][k] for k in (0,1)]
    if abs(values[0])>1.6 or abs(values[1])>.55 or (i and max(abs(x-y) for x,y in zip(values,solved[-1][1:]))>.25):
        raise ValueError(f"Outside lateral raise limits at {i}")
    solved.append([i/24,*values])
(out/"solved.json").write_text(json.dumps(solved))
(out/"wrist-source.json").write_text(json.dumps(sources))
