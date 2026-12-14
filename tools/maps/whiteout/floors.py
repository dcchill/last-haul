"""Compile the Borealis floor schedule into independent Godot buildings and survey drawings.

A wall is [axis, offset, start, end, thickness, openings]. Axis 0 runs along x.
All coordinates are metres in the entrance frame, looking in from +Z. Never
assemble stairs and cutouts from separate recipes. Grade and walk tests rely
on the same recorded extents as construction and the plan viewer.
"""
import json
from pathlib import Path
from math import pi

from plan import SITES
from rooms import WINGS
from sublevels import add_workings

ROOT = Path(__file__).resolve().parents[3]
SCENE = ROOT / "scenes/maps/whiteout"
DOC = ROOT / "Documentation/Whiteout"
YAW = {"E":pi/2, "W":-pi/2, "N":pi, "S":0}
BAYS = {"D01": 20, "H01": 15, "G01": 18}
# Relative clear working widths, allocated after every room has a basic bay.
# The clinic needs bed transfer space. Commercial kitchens have a pass at
# the door. Archives need two opposing banks. WCs and changing cubicles are
# shallow. Domestic suites keep their own wet room and living-room link.
FRONTAGE = {
    .25: "wc|bath|wash|linen|pantry|charts|seals|clerk|copy|cage|shift lead|mail|files",
    .50: "spare|tool|record|shower|evidence|induction|interview|escort|screen|bathroom|quiet|store|logs|test rack|parcel|chart|lockers|intake",
    .75: "property|legal|sample|control|meter|incident|decon|watch|nurse|guest|foreman|assembly|ticket|staff|reports|scale|dispatch|filter|brake|repair|guides|pilot|book|storage|clean|administration",
    1.35: "brief|family|kitchen|review|conference|control console|telemetry|paper|hardware|exam|laundry|games|private|observ|operations|assigned|office|testing|research|outgoing|intelligence|generator",
    1.70: "waiting|service|living|leadership|lounge|treatment|ward|incoming|receiving|fabrication|training|work|transfer|design|compress|equipment|reception|bonded|response|distribution|exhaust",
    2.20: "dining|gym|backu|turbine|main|shield|cryogenic|comput|hall|bedroom|twin|single|emergency|prototype|archive|investigation|simulation|mechanical|platform"
}


def frontage(label):
    if len(label)>1:
        return float(label[1])
    for weight, keywords in FRONTAGE.items():
        if label[0].lower().startswith(tuple(keywords.split("|"))):
            return weight
    return 1.0


def save(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(data.rstrip()+"\n", encoding="utf-8", newline="\n")


def compact(obj):
    return json.dumps(obj, separators=(",", ":"), ensure_ascii=False)


def metric(obj):
    if isinstance(obj, (tuple, list)):
        return [metric(o) for o in obj]
    if isinstance(obj, dict):
        return {k:metric(v) for k,v in obj.items()}
    return round(obj, 4) if isinstance(obj, float) else obj


def wall(deck, axis, fixed, lo, hi, openings=(), t=.16):
    gaps = sorted(openings)
    edge = lo
    for x, length, *_ in gaps:
        assert x-length/2 >= edge-.0001, (edge, fixed, gaps)
        edge = x+length/2
    assert edge <= hi+.0001, (edge, hi, gaps)
    if hi-lo > .005:
        deck["walls"].append([axis, fixed, lo, hi, t, gaps])


def opening(x, width=1.6, kind="door"):
    return [x, width, kind]


def row(deck, text, left, right, back, front, direction, axis=0):
    # Subdivide the room frontage by the individual programme weights.
    names = [label.strip().split("*") for label in text.split(",")]
    weights = [frontage(n) for n in names]
    minimum = 2.55
    unit = (right-left-minimum*len(weights))/sum(weights)
    x = left
    entries = []
    for i, (label, weight) in enumerate(zip(names, weights)):
        end = x + minimum + weight*unit
        if i:
            pair = (names[i-1][0].split()[0],label[0].split()[0])
            connect = pair in [("Bedroom","Bath"),("Living","Galley"),("Kitchen","Dining"),
                               ("Family","Living"),("Ward","Bathroom"),("Kitchen","Wash"),
                               ("Lounge","Kitchen"),("Consult","Treatment"),("Observation","Treatment"),
                               ("Clean","Decon"),("Equipment","Assembly"),("Legal","Deposition")]
            door = [opening((back+front)*.5)] if connect else []
            wall(deck, 1-axis, x, back, front,door)
        mid = (end+x)/2
        assert end-x > 2.45 and front-back > 2.5, (label, x,end,back,front)
        entries.append(opening(mid))
        bounds = [x, back, end, front] if not axis else [back,x,front,end]
        deck["rooms"].append([label[0], *bounds, axis, direction])
        x = end
    wall(deck, axis, front if direction == 1 else back, left, right, entries)


def stair(deck, x, z, sign, height, below, above):
    # First flight goes out in the sign direction. Landing and return share the well.
    run = round(height*.75, 3)
    end = z + (run+1.72)*sign
    rect = [x-2,min(z,end),x+2,max(z,end)]
    if below:
        # Let the landing overlap the sloping collision ramp by 2 cm.
        deck["cuts"].append([rect[0],rect[1]+.02,rect[2],rect[3]-.02])
    if above:
        deck["stairs"].append([x,z,sign,height,run])
    wall(deck, 0, end, x-2, x+2)
    return rect


def floor(s, i, groups):
    w, d, code = s.width/2, s.depth/2, s.code
    a, b = w-.25, d-.25
    multi = len(s.programme) > 1
    more = i+1 < len(s.programme)
    h = s.pitch
    hall = BAYS.get(code, 1.75 if h >= 5 else 1.4)
    if code=="E02":
        hall=2.0
    half = 2.0 if code in BAYS else hall
    # Deeper public waiting areas and downstream production bays. Keep the
    # escape lane at full width and leave the stairs in the outermost bank.
    shift = {"A02":-1.25,"F03":-1.8,"F04":-.7,"F05":.85,"D03":1.1,"E01":1.5,
             "G01":-2.4,"G02":1.5,"G03":-.9,"G04":1.1,"H01":2,"H02":-1.75,
             "H05":.88 if i==0 else -.84}.get(code,0)
    deck = dict(y=i*h, h=h, walls=[], rooms=[], stairs=[], cuts=[], guard=[], perimeter=[])
    if len(groups) == 2:
        for side, wing in zip((-1, 1), groups):
            l, r = sorted((side*a,side*hall))
            row(deck, wing, -b, b, l, r, -side, 1)
    else:
        loop = len(groups) == 8
        if loop:
            # Two double-loaded galleries joined down the centre and along both ends.
            spans = [(-b,-d/2-half,1),(-d/2+half,0,-1),(0,d/2-half,1),(d/2+half,b,-1)]
            for side in (-1,1):
                wall(deck,0,0,*sorted([side*hall,side*(a-2.6)]))
        else:
            spans = [(-b,shift-half,1),(shift+half,b,-1)]
        for j, (low, high, direct) in enumerate(spans):
            for idx, side in enumerate((-1,1)):
                outside = a
                if loop and j in [1,2]:
                    outside -= 2.6
                    wall(deck,1,side*outside,low,high)
                first = side < 0 and j == 0
                last = side > 0 and j == len(spans)-1 and s.width >= 40
                if multi and (first or last):
                    start = high if direct == 1 else low
                    rect = stair(deck, side*(a-2.02), start, -direct, h, i>0, more)
                    assert rect[1] >= low-.02 and rect[3] <= high+.02, (code,rect,low,high)
                    outside -= 4.04
                    wall(deck,1,side*outside,low,high)
                    # Deep wings have a service cupboard reached from the neighbouring room.
                    if high-low-(rect[3]-rect[1]) > 2.6:
                        back, front = (low,rect[1]) if direct==1 else (rect[3],high)
                        deck["walls"].pop()
                        entry = opening((back+front)/2)
                        wall(deck,1,side*outside,low,high,[entry])
                        deck["rooms"].append(["Riser service",rect[0],back,rect[2],front,1,-side])
                l, r = sorted((side*outside,side*hall))
                if code in BAYS:
                    # The end rooms look lengthwise down the central nave.
                    wall(deck,0,high if direct==1 else low,l,r)
                    row(deck,groups[2*j+idx],low,high,l,r,-side,1)
                else:
                    row(deck,groups[2*j+idx],l,r,low,high,direct)
                    wall(deck,1,side*hall,low,high)
    if code in BAYS and i:
        void = [-hall+3.0, -b+3.4, hall-3.0, b-3.4]
        deck["cuts"].append(void)
        deck["guard"].append(void)
    for side in (-1,1):
        openings = [opening(0,2.6 if code in BAYS else 2.0,"portal")] if i == 0 else []
        for label,x0,z0,x1,z1,axis,direction in deck["rooms"]:
            if abs((z1 if side>0 else z0) - side*b) > .05 or label == "Riser service":
                continue
            if label.startswith(("WC","Bath","Shower","Dirty","Change","Wash","Store","Cistern")):
                continue
            if min(abs(x0),abs(x1)) < 1.25 or x0*x1 < 0:
                continue
            n = max(1,int((x1-x0)/4))
            span = (x1-x0)/n
            for k in range(n):
                openings.append(opening(x0+(k+.5)*span,min(3.6,span-1.2),"glass"))
        if code in BAYS:
            for x in range(-int(hall)+3,int(hall),5):
                if abs(x)>4 and abs(x)<hall-2:
                    openings.append(opening(x,3.2,"glass"))
        wall(deck,0,side*(d-.14),-w,w,openings,.28)
        link = []
        if i==1 and ((code=="C01" and side==-1) or (code=="C02" and side==1)):
            link = [opening(-1 if code=="C01" else 2,2,"bridge")]
        wall(deck,1,side*(w-.14),-d+.28,d-.28,link,.28)
    return deck


def area(rect):
    return (rect[2]-rect[0])*(rect[3]-rect[1])


def net(s, deck):
    # Inside faces of facade. Stair wells excluded from horizontal deck area.
    # Narrow junctions between intersecting partitions counted conservatively.
    walls = 0
    for axis,f,a,b,t,gaps in deck["walls"]:
        if t < .27:
            walls += t*(b-a-sum(w for x,w,kind in gaps if kind!="glass"))
    return round((s.width-.56)*(s.depth-.56) - walls - sum(map(area,deck["cuts"])),2)


def room_recipe(code, title):
    # MapRoom.recipe selects a shared indoor grade. Human-readable location
    # names stay on the node, the door, the directory and the plan register.
    name = title.lower()
    for recipe, words in (
        ("hall", "lobby|platform|descent|entry|stair|connecting|landing|gallery|passage|muster|transfer hall"),
        ("restroom", "washroom|bath|toilet|wc|shower"),
        ("laundry", "laundry|linen|drying"),
        ("ward", "ward |patient|recovery"),
        ("nurse", "nurse|triage|medical screening"),
        ("icu", "treatment bay|examination|operating"),
        ("pharmacy", "pharmacy|dispensary"),
        ("isolation", "quarantine|isolation|containment"),
        ("cold", "cryogenic|freezer|cold store"),
        ("lab", "laboratory|research lab|microscopy|cell imaging|decon|specimen|sample"),
        ("meeting", "boardroom|conference|meeting|briefing|strategy"),
        ("exec_cell", "continuity|executive|director"),
        ("dorm", "twin |single |bunk|bedroom"),
        ("den", "lounge|reading|recreation|living"),
        ("lockers", "kit|locker|changing|change|staff"),
        ("records", "register|archive|registry|file|records|evidence"),
        ("security", "guard|command|security|surveillance|patrol|holding"),
        ("core" if code.startswith("B3-") else "server", "compute |core |network|racks|patch field"),
        ("storage", "storage|warehouse|stock|stores|store|cabinet|inventory|packaging|receiving|freight|loading"),
        ("cooling", "cooling|ventilation|heat|filters|refrigeration"),
        ("garage", "garage|repair|workshop|service bay|bay |truck"),
        ("plant", "mechanical|generator|turbine|pressure|power|pump|machinery|riser|switch|motor"),
        ("supply", "supply|supplies|spares|maintenance|tools|dispatch|pantry|parts|logistics"),
        ("lobby", "visitors|reception|ticketing|waiting"),
    ):
        if any(word in name for word in words.split("|")):
            return recipe
    return "office_cell"


def tscn(s, decks, buried=False):
    w,d = s.width/2,s.depth/2
    name = "" if buried else s.code+"  "+s.name
    output = [f'''[gd_scene format=3]

[ext_resource type="Script" path="res://scripts/world/whiteout/block.gd" id="1_block"]
[ext_resource type="Script" path="res://scripts/world/map/map_room.gd" id="2_room"]

[node name="{s.code}" type="Node3D"]
script = ExtResource("1_block")
map_title = "{name}"
footprint = Rect2({-w}, {-d}, {s.width}, {s.depth})
code = "{s.code}"''']
    for i, deck in enumerate(decks):
        for j,(title,x0,z0,x1,z1,axis,direct) in enumerate(deck["rooms"]):
            slug = title.replace(" ","_").replace("'","")
            output.append(f'''[node name="L{i+1}_{j+1:02}_{slug}" type="Node3D" parent="."]
position = Vector3({(x0+x1)/2:.4f}, {deck['y']:.3f}, {(z0+z1)/2:.4f})
script = ExtResource("2_room")
size = Vector2({x1-x0-.16:.4f}, {z1-z0-.16:.4f})
recipe = "{room_recipe(s.code, title)}"
thermal_kind = "room"''')
    return "\n\n".join(output)


def generate():
    entries = {}
    plans = {}
    for s in SITES.values():
        if not s.programme or s.code=="A03":
            continue
        assert len(WINGS[s.code])==len(s.programme)
        plans[s.code] = [floor(s,i,text.split("/")) for i,text in enumerate(WINGS[s.code])]
        entries[s.code] = s
    add_workings(entries,plans,floor,row,wall,opening)
    return entries,plans


def export(entries, plans):
    refs = ['[gd_scene format=3]\n', '[ext_resource type="Script" path="res://scripts/world/zone_whiteout.gd" id="1_whiteout"]']
    instances = ['[node name="Whiteout" type="Node3D"]\nscript = ExtResource("1_whiteout")']
    areas = dict(surface=0,B1=0,B2=0,B3=0)
    total = rooms = levels = 0
    for code,s in entries.items():
        decks = plans[code]
        for deck in decks:
            deck["area"] = net(s,deck)
            areas[deck.get("level","surface")] += deck["area"]
            total += deck["area"]
            rooms += len(deck["rooms"])
            levels += 1
        path = SCENE/"buildings"/(code.lower()+".tscn")
        save(path, tscn(s,decks,"level" in decks[0]))
        refs.append(f'[ext_resource type="PackedScene" path="res://{path.relative_to(ROOT).as_posix()}" id="b_{code}"]')
        instances.append(f'''[node name="{code}" parent="." instance=ExtResource("b_{code}")]
position = Vector3({s.x}, {s.y+.12:.3f}, {s.z})
rotation = Vector3(0, {YAW[s.front]:.9f}, 0)''')
    save(SCENE/"whiteout.tscn","\n".join(refs)+"\n\n"+"\n\n".join(instances))
    save(ROOT/"data/terrain/whiteout_plans.json", "{\n"+",\n".join(
        f'"{code}":'+ compact(metric(decks)) for code,decks in plans.items())+"\n}")
    drawing = {code:dict(name=s.name,w=s.width,d=s.depth,y=s.y+.12,front=s.front,decks=plans[code])
               for code,s in entries.items()}
    html = Path(__file__).with_name("floors.html.in").read_text(encoding="utf8")
    save(DOC/"Floors.html",html.replace("__SURVEY__",compact(metric(drawing))))
    print({k:round(a,1) for k,a in areas.items()})
    print(f"{len(entries)} blocks, {levels} decks, {rooms} rooms, net deck {total:.1f} m2")


if __name__ == "__main__":
    export(*generate())
