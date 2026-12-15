"""Blender 5.3 exterior trim pass. Run from root with -b -P this_file -- source_root.
Keep source node transforms, surface boundaries, metadata and texture references.
"""
import sys
import json
import math
import struct
from pathlib import Path
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import barycentric_transform

SOURCE = Path(sys.argv[sys.argv.index("--")+1])
if SOURCE.resolve() == Path.cwd():
    raise ValueError("Use a separate copy of the source assets to avoid stacking trim")
ITEMS = json.loads(Path("data/attachments.json").read_text())["items"]

# Per-sculpt profiles, expressed in fractions of the local mesh bounds.
# Wrapped trim, followed by pressed side panels (centre, extent, rake).
WRAPS = {
    "red_dot": ("DotTube",[(.13,.092),(.87,.075)]),
    "scope_6x": ("ScopeTube",[(.082,.052),(.86,.038)]),
    "scope_1_4x": ("ScopeTube",[(.105,.039),(.79,.074),(.91,.027)]),
    "red_dot_micro": ("Faceted optical",[(.079,.065),(.912,.076)]),
    "scope_1_8x": ("Faceted optical",[(.076,.036),(.93,.042)]),
    "scope_8_16x": ("Faceted optical",[(.04,.023),(.105,.037),(.94,.033)]),
    "combat_4x": ("Faceted optical",[(.064,.048),(.904,.058)]),
    "light_high": ("Handlamp",[(.083,.052),(.24,.030),(.90,.04)]),
    "light_improvised": ("Handlamp",[(.08,.056),(.945,.043)]),
    "supp_compact": ("Compact can",[(.083,.055),(.76,.035)]),
    "supp_precision": ("Tapered precision",[(.046,.026),(.81,.026),(.88,.053)]),
    "compensator": ("Tapered dark",[(.72,.067)]),
    "supp_oilcan": ("Stamped salvaged",[(.22,.026),(.78,.026)]),
}
PANELS = {
    "HoloFrame": [(.5,.48,.64,.63,.11)],
    "HoloBattery": [(.5,.50,.81,.68,0)],
    "Trapezoid prism": [(.5,.47,.76,.61,.09)],
    "Gasketed electronics": [(.49,.48,.76,.58,.08)],
    "Squarish replacement": [(.5,.51,.88,.49,0)],
    "Molded side shoe": [(.49,.53,.84,.62,-.08)],
    "Faceted handguard shell": [(.50,.48,.84,.50,.055)],
    "Octagonal fore-end": [(.49,.52,.82,.48,0)],
    "Sliding cheek housing": [(.5,.53,.77,.48,.13)],
    "Full polymer shell": [(.62,.62,.48,.27,.12)],
    "Short stock shell": [(.61,.61,.54,.32,.18)],
    "Heel brace": [(.62,.50,.42,.58,.12)],
    "Rubber face": [(.5,.5,.88,.88,0)],
    "Inset palm panel": [(.5,.5,.75,.82,.17)],
    "Contoured side patch": [(.5,.5,.68,.77,.12)],
    "Recessed electronics skin": [(.51,.50,.79,.55,0)],
    "Side adjustment cheek": [(.50,.52,.71,.48,.16)],
    "Flattened composite": [(.5,.50,.78,.55,.09)],
    "Squared brake": [(.51,.5,.76,.65,.12)],
    "Left receiver plate": [(.51,.49,.78,.53,0)],
    "AngledGrip": [(.49,.79,.75,.25,0)],
    "HandStop": [(.50,.80,.77,.25,0)],
}


def profiles(key,name,pos,tree):
    lo,hi = pos.min(0),pos.max(0)
    span = hi-lo
    def cast(origin,direction):
        hit,normal,face,_ = tree.ray_cast(origin,-direction)
        if hit is None or normal.dot(direction)<.45:
            raise ValueError
        return hit,direction,face
    if key in WRAPS and name.startswith(WRAPS[key][0]):
        middle = Vector((lo+hi)*.5)
        if key=="red_dot":
            middle.y = lo[1]+span[0]*.5
        for mid,width in WRAPS[key][1]:
            def ring(t):
                points = []
                for i in range(40):
                    angle = math.tau*i/40
                    d = Vector((math.cos(angle),math.sin(angle),0))
                    origin = middle+d
                    origin.z = lo[2]+span[2]*(mid+width*t)
                    points.append(cast(origin,d))
                return points
            yield ring,.00125
    for prefix,panels in PANELS.items():
        if not name.startswith(prefix):
            continue
        for sign in (-1,1):
            for u,v,w,h,lean in panels:
                def panel(t):
                    points = []
                    r = min(.005,span[2]*w*.18,span[1]*h*.19)
                    for i in range(16):
                        k = i//4
                        a = math.pi*.5*(k+(i%4)/3)
                        radius = r+t*min(.003,r*.9)
                        z = (1 if k in (0,3) else -1)*(span[2]*w*.5-r)+radius*math.cos(a)
                        y = (1 if k<2 else -1)*(span[1]*h*.5-r)+radius*math.sin(a)
                        origin = Vector((sign,lo[1]+span[1]*v+y,lo[2]+span[2]*u+z-lean*y))
                        points.append(cast(origin,Vector((sign,0,0))))
                    return points
                yield panel,.00088


def trim(key,name,arrays,indices):
    pos = arrays["POSITION"]
    faces = indices.reshape(-1,3)
    tree = BVHTree.FromPolygons(pos.tolist(),faces.tolist(),all_triangles=True)
    extra = {k:[] for k in arrays}
    tris = []
    for profile,scale in profiles(key,name,pos,tree):
        try:
            rows = [profile(t) for t in (-.5,-.36,-.22,.25,.42,.5)]
        except ValueError:
            continue
        # Reject steps between separate islands and deeply curved panel faces.
        if any((a[0]-b[0]).length>.009 for row in zip(*rows) for a,b in zip(row,row[1:])):
            continue
        if any(abs((a[0]-b[0]).dot(a[1]))>.0035 for row in rows for a,b in zip(row,row[1:]+row[:1])):
            continue
        heights = (-.55,.65,1,1,.62,-.55)
        for j in range(len(rows[0])):
            prev = j-1
            hit,d,face = rows[2][j]
            ids = faces[face]
            uv = barycentric_transform(hit,*[Vector(p) for p in pos[ids]],
                *[Vector((*p,0)) for p in arrays["TEXCOORD_0"][ids]])
            for i in range(5):
                corners = [(i,prev),(i,j),(i+1,j),(i+1,prev)]
                pts = [rows[r][s][0]+rows[r][s][1]*heights[r]*scale for r,s in corners]
                norm = (pts[1]-pts[0]).cross(pts[3]-pts[0]).normalized()
                if norm.length<.9:
                    continue
                if norm.dot(d)<0:
                    pts.reverse()
                    norm.negate()
                offset = len(pos)+len(extra["POSITION"])
                tris.extend([offset,offset+1,offset+2,offset,offset+2,offset+3])
                extra["POSITION"].extend(pts)
                extra["NORMAL"].extend([norm]*4)
                extra["TEXCOORD_0"].extend([(uv.x+x*.001,uv.y+y*.00045) for x,y in ((0,0),(1,0),(1,1),(0,1))])
                extra["TEXCOORD_1"].extend([[.55,.06]]*4)
    if not tris:
        return
    return {k:np.concatenate((v,np.array(extra[k],dtype=v.dtype))) for k,v in arrays.items()},np.append(indices.reshape(-1),tris).astype(indices.dtype)


def sculpt(key,path):
    raw = (SOURCE/path).read_bytes()
    size = struct.unpack_from("<I",raw,12)[0]
    doc = json.loads(raw[20:20+size])
    buf = bytearray(raw[28+size:28+size+doc["buffers"][0]["byteLength"]])
    def read(index):
        a = doc["accessors"][index]
        view = doc["bufferViews"][a["bufferView"]]
        dtype = {5126:"<f4",5123:"<u2",5125:"<u4",5121:"u1"}[a["componentType"]]
        dim = {"VEC3":3,"VEC2":2,"SCALAR":1}[a["type"]]
        assert not view.get("byteStride") and not a.get("byteOffset")
        return np.frombuffer(buf,dtype,a["count"]*dim,view.get("byteOffset",0)).copy().reshape(-1,dim)
    changed = {}
    for node in doc["nodes"]:
        name = node["name"]
        if "mesh" not in node or not name.startswith(tuple(PANELS)+(WRAPS.get(key,("!",))[0],)):
            continue
        for pr in doc["meshes"][node["mesh"]]["primitives"]:
            attrs = pr["attributes"]
            if set(attrs)!={"POSITION","NORMAL","TEXCOORD_0","TEXCOORD_1"}:
                continue
            result = trim(key,name,{k:read(i) for k,i in attrs.items()},read(pr["indices"]))
            if result:
                arrays,indices = result
                changed.update({i:arrays[k] for k,i in attrs.items()})
                changed[pr["indices"]] = indices
                a = doc["accessors"][attrs["POSITION"]]
                a.update(min=arrays["POSITION"].min(0).tolist(),max=arrays["POSITION"].max(0).tolist())
    if not changed:
        return
    views = {}
    for i,arr in changed.items():
        a = doc["accessors"][i]
        a["count"] = len(arr)
        views[a["bufferView"]] = arr.tobytes()
    new = bytearray()
    for i,v in enumerate(doc["bufferViews"]):
        start = v.get("byteOffset",0)
        piece = views.get(i,buf[start:start+v["byteLength"]])
        new.extend(bytes(-len(new)%4))
        v.update(byteOffset=len(new),byteLength=len(piece))
        new.extend(piece)
    doc["buffers"][0]["byteLength"] = len(new)
    new.extend(bytes(-len(new)%4))
    header = json.dumps(doc,separators=(",",":")).encode()
    header += b" "*(-len(header)%4)
    path.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(header)+len(new),len(header),b"JSON")+header+
                     struct.pack("<I4s",len(new),b"BIN\0")+new)
    print(key,len(new)-len(buf))


for item,data in ITEMS.items():
    p = data["part"]
    if "zenit" not in item and ("set" in p or p["platform"]=="ar15"):
        sculpt(item[5:],Path("assets/weapons")/p.get("set",p["platform"])/(p["model"]+".glb"))
