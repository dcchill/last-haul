"""Last Haul nonfunctional display meshes. Run with Blender from project root.
Coordinates are in art space. The glTF writer keeps the game's named mesh
groups, coating keys and packed texture paths without exporting a studio.
"""
from collections import defaultdict
from math import cos, sin, pi, tau, radians
from pathlib import Path
import json
import os
import struct
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Vector

ROOT = Path("assets/weapons")
TILES = ROOT/"attachments/shared_materials"
CATALOG = json.loads(Path("data/attachments.json").read_text())["items"]
PALETTE = {
    "Anodized": ("485058", .72, .59),
    "Polymer": ("3c4140", .07, .83),
    "Rubber": ("28292a", .02, .99),
    "Steel": ("737679", .83, .52),
    "Olive": ("75775a", .22, .76),
    "Composite": ("4a605f", .21, .74),
    "Tan": ("ad906a", .16, .79),
    "Optical coating": ("195257", .4, .18),
    "Eidolon indicator": ("43cabe", .18, .33),
    "Mark": ("c3b99e", .12, .73),
    "Wood": ("a65c36", .04, .68),
}
M, P, R, S, G = "Anodized", "Polymer", "Rubber", "Steel", "Optical coating"
geometry = defaultdict(list)
group = ""

def make(verts, faces):
    bm = bmesh.new()
    points = [bm.verts.new(p) for p in verts]
    for f in faces:
        bm.faces.new([points[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    return bm

def loft(rows, loop=False):
    count = len(rows[0])
    faces = []
    for j in range(len(rows) if loop else len(rows)-1):
        for i in range(count):
            a = j*count
            b = ((j+1)%len(rows))*count
            n = (i+1)%count
            faces.append((a+i,a+n,b+n,b+i))
    if not loop:
        faces += [list(range(count)),list(range(count*(len(rows)-1),count*len(rows)))]
    return make([p for row in rows for p in row],faces)

def rounded(w,h,r,steps=3):
    r = min(r,w*.499,h*.499)
    return [(sx*(w*.5-r)+cos(a)*r,sy*(h*.5-r)+sin(a)*r)
            for i,(sx,sy) in enumerate(((1,1),(-1,1),(-1,-1),(1,-1)))
            for a in [(i+j/steps)*pi*.5 for j in range(steps+1)]]

def prism(center,size,r=1,axis=2):
    order = [(1,2,0),(2,0,1),(0,1,2)][axis]
    u,v,w = (size[i] for i in order)
    def point(x,y,z):
        out = list(center)
        for i,d in zip(order,(x,y,z)):
            out[i] += d
        return out
    return loft([[point(x,y,z) for x,y in rounded(u,v,r)] for z in [-w/2,w/2]])

def subtract(shell, cutters):
    def object_for(bm):
        me = bpy.data.meshes.new("Temporary")
        bm.to_mesh(me)
        bm.free()
        obj = bpy.data.objects.new("Temporary",me)
        bpy.context.scene.collection.objects.link(obj)
        return obj
    body = object_for(shell)
    for bm in cutters:
        cut = object_for(bm)
        mod = body.modifiers.new("Surface recess","BOOLEAN")
        mod.operation = "DIFFERENCE"
        mod.solver = "EXACT"
        mod.object = cut
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(cut,do_unlink=True)
    result = bmesh.new()
    result.from_mesh(body.data)
    bpy.data.objects.remove(body,do_unlink=True)
    assert len(result.faces)
    return result

def emit(mat,bm,edge=0,shade=1):
    if edge:
        bm.normal_update()
        edges = [e for e in bm.edges if e.is_manifold and e.calc_face_angle()>.6]
        if edges:
            bmesh.ops.bevel(bm,geom=edges,offset=edge,segments=2,profile=.5,
                            affect="EDGES",clamp_overlap=True)
    bm.normal_update()
    # Blend shallow changes along curves, leave panel breaks sharp.
    for e in bm.edges:
        e.smooth = e.calc_face_angle(0)<.7
    for f in bm.faces:
        f.smooth = True
    me = bpy.data.meshes.new("Display")
    bm.to_mesh(me)
    bm.free()
    me.update()
    me.calc_loop_triangles()
    normals = [n.vector.copy() for n in me.corner_normals]
    pts = [v.co.copy() for v in me.vertices]
    wear = [0.0]*len(pts)
    for e in me.edges:
        for i in e.vertices:
            if e.use_edge_sharp:
                wear[i] = .18
    target = geometry[(group,mat)]
    for tri in me.loop_triangles:
        n = tri.normal
        if tri.area < 1e-7:
            continue
        axis = max(range(3),key=lambda i:abs(n[i]))
        for vi,li in zip(tri.vertices,tri.loops):
            p = pts[vi]
            uv = (p[(axis+1)%3]/164,p[(axis+2)%3]/164)
            if mat=="Wood":
                uv=(p.z/210,(p.x+p.y)/54)
            intensity = min(1,shade*(.73+wear[vi]*1.6*(.62+.38*sin(p.z*.19+p.y*.62))+
                                       .10*sin(p.y*.21+p.x*.34)*cos(p.z*.13)))
            target.append((*[v*.001 for v in p],*normals[li],*uv,wear[vi],.06,
                           intensity,intensity,intensity,1))
    bpy.data.meshes.remove(me)

def box(mat,center,size,r=1,bevel=.35,axis=2,shade=1):
    emit(mat,prism(center,size,r,axis),bevel,shade)

def turn(mat,center,profile,axis=2,count=32,loop=False,flute=0,shade=1):
    def point(h,r,i):
        a=tau*i/count
        radius=r+(flute if i%2 else 0)
        xyz = (radius*cos(a),radius*sin(a),h)
        return [center[k]+xyz[(k-axis-1)%3] for k in range(3)]
    emit(mat,loft([[point(h,r,i) for i in range(count)] for h,r in profile],loop),shade=shade)

def disc(mat,center,r,depth,axis=0,knurl=False,shade=1):
    d=depth*.5
    b=min(.65,r*.12,d*.48)
    turn(mat,center,[(-d,r-b),(-d+b,r),(d-b,r),(d,r-b)],axis,
         40 if knurl else 16,flute=.44 if knurl else 0,shade=shade)

def rivet(x,y,z,r=2):
    sign = 1 if x>0 else -1
    disc(R,(x,y,z),r*1.24,.72,shade=.58)
    disc(S,(x+sign*.36,y,z),r,.76)
    turn(R,(x+sign*.76,y,z),[(-.07,r*.56),(.07,r*.56)],0,6,shade=.5)

def write(path):
    data=bytearray()
    doc={"asset":{"version":"2.0","generator":"Last Haul exterior art"},
         "scene":0,"scenes":[{"nodes":[]}],"nodes":[],"meshes":[],"materials":[],
         "accessors":[],"bufferViews":[],"textures":[],"images":[]}
    def texture(p):
        index=len(doc["images"])
        doc["images"].append({"uri":Path(os.path.relpath(p,path.parent)).as_posix()})
        doc["textures"].append({"source":index})
        return {"index":index}
    color,normal,orm=[texture(TILES/("casting_"+k+".png")) for k in ("color","normal","orm")]
    materials={}
    groups={}
    def put(values,kind):
        values=np.ascontiguousarray(values)
        index=len(doc["accessors"])
        data.extend(bytes(-len(data)%4))
        doc["bufferViews"].append({"buffer":0,"byteOffset":len(data),"byteLength":values.nbytes})
        data.extend(values.tobytes())
        acc={"bufferView":index,"componentType":5123 if kind=="SCALAR" else 5126,
             "count":len(values),"type":kind}
        if kind=="VEC3":
            acc.update(min=values.min(0).tolist(),max=values.max(0).tolist())
        doc["accessors"].append(acc)
        return index
    for (name,mat),verts in geometry.items():
        if name not in groups:
            i=len(groups)
            groups[name]=i
            doc["nodes"].append({"name":name,"mesh":i})
            doc["scenes"][0]["nodes"].append(i)
            doc["meshes"].append({"name":name,"primitives":[]})
        if mat not in materials:
            materials[mat]=len(materials)
            rgb,metal,rough=PALETTE[mat]
            pbr={"baseColorFactor":[(c/255)**2.2 for c in bytes.fromhex(rgb)]+[1],
                 "metallicFactor":metal,"roughnessFactor":rough,"baseColorTexture":color,
                 "metallicRoughnessTexture":orm}
            material={"name":"Attachment | "+mat,"pbrMetallicRoughness":pbr,
                      "normalTexture":dict(normal,scale=.48 if mat==R else .26),
                      "occlusionTexture":orm}
            if mat in (G,"Eidolon indicator"):
                del material["normalTexture"]
            if mat=="Wood":
                pbr["baseColorTexture"]=texture(TILES/"walnut.png")
                pbr["baseColorFactor"]=[.65,.58,.54,1]
            if mat=="Eidolon indicator":
                material["emissiveFactor"]=[.01,.26,.24]
            doc["materials"].append(material)
        v,idx=np.unique(np.array(verts,dtype="<f4"),axis=0,return_inverse=True)
        assert 0<len(v)<65536 and np.isfinite(v).all()
        attrs={k:put(v[:,a:b],"VEC"+str(b-a)) for k,a,b in (
            ("POSITION",0,3),("NORMAL",3,6),("TEXCOORD_0",6,8),("TEXCOORD_1",8,10),("COLOR_0",10,14))}
        doc["meshes"][groups[name]]["primitives"].append({"attributes":attrs,
            "indices":put(idx.flatten().astype("<u2"),"SCALAR"),"material":materials[mat]})
    doc["buffers"]=[{"byteLength":len(data)}]
    data.extend(bytes(-len(data)%4))
    header=json.dumps(doc,separators=(",",":")).encode()
    header+=b" "*(-len(header)%4)
    path.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(header)+len(data),len(header),b"JSON")+
                     header+struct.pack("<I4s",len(data),b"BIN\0")+data)
    print(path,sum(len(v)//3 for v in geometry.values()),flush=True)
    geometry.clear()


def guard(style):
    global group
    group="LowerHandguard"
    if style=="wood":
        for upper in (False,True):
            if upper:
                group="UpperHandguard"
            rows=[]
            for t,w,h in [(0,.94,.93),(.03,1,1),(.18,1,1),(.36,.84,.89),
                          (.63,.79,.9),(.82,.99,1),(.97,1,1),(1,.94,.95)]:
                z=-58-101*t if upper else -158*t
                y=26 if upper else -11
                outline=rounded(32*w,(31 if upper else 42)*h,13 if upper else 10,8)
                rows.append([(x,y+dy,z) for x,dy in outline])
            emit("Wood",loft(rows),.75)
        box(M,(0,25,-54),(33,32,9),13,.7)
        box(M,(0,-8,-164),(35,40,12),10,.7)
        for side in (-1,1):
            rivet(side*17.5,-2,-164,2.6)
        return
    poly=style=="polymer"
    short=style=="short"
    length=156 if poly else 157 if short else 201
    mat=P if poly else M
    # Continuous folded outline with an open top and bevelled lower corners.
    half=[(0,-27),(12,-27),(18,-24),(22,-16),(22,6),(20,13),(17,15),
          (15,14),(15,-12),(12,-18),(8,-20),(0,-20)] if poly else [
          (0,-32),(12,-32),(22,-20),(22,9),(19,13),(16,13),(16,-17),(10,-25),(0,-25)]
    outline=half+[(-x,y) for x,y in reversed(half[1:-1])]
    def row(z,s):
        return [(x*s,y*s,z) for x,y in outline]
    body=loft([row(0,.91),row(-5,1),row(-length+4,1),row(-length,.94)])
    holes=[]
    def opening(y,z,w,h,angle=0):
        cutter=prism((0,y,z),(62,h,w),min(h*.33,2.6),0)
        for v in cutter.verts:
            v.co.z+=(v.co.y-y)*angle
        holes.append(cutter)
    if poly:
        for z in [-30,-76,-122]:
            opening(1,z,36,8)
    elif short:
        for z in [-42,-80,-118]:
            opening(-4,z,30,8)
        for i in range(8):
            opening(-17,-26-i*15,8,9,.73)
        opening(-4,-14,9,10)
        opening(-4,-143,10,10)
    else:
        for i in range(5):
            opening(-2,-42-i*33,27,8)
        for i in range(6):
            opening(-22,-20-i*31,24,5)
    emit(mat,subtract(body,holes),.54 if poly else .38)
    group="Crown"
    # Match the front trim on the supplied split host. The longer shell
    # already spans the cut in the host artwork.
    if poly or short:
        box(M,(0,-6,-165),(35,36,21),9,.7)
        for side in (-1,1):
            rivet(side*17.5,-3,-165,2.4)
    if poly:
        hood=prism((0,25,-99),(32,32,120),15.6)
        slots=[prism((0,39,z),(9,19,12),1.6,1) for z in (-55,-79,-103,-127)]
        emit(P,subtract(hood,slots),.6)
        for z in (-41,-156):
            disc(P,(0,25,z),16.8,5,2)
            disc(R,(0,25,z+(-2.6 if z<-100 else 2.6)),13.2,.65,2,shade=.5)
        for i in range(6):
            z=-18-23*i
            # The ribs die into the bottom edge of the smooth side panel.
            rib=[(x*1.042,min(y,-9)*1.042,z) for x,y in outline[:4]]
            rib += [(22.6,-8,z),(20,-8,z),(17,-16,z),(11,-25,z),(0,-25,z)]
            rib += [(-x,y,t) for x,y,t in reversed(rib[1:-1])]
            emit(P,loft([[(x,y,z+t) for x,y,z in rib] for t in (-1.2,1.2)]),.45)
        for sign in (-1,1):
            rivet(sign*21.7,0,-8,1.8)
        return
    center=-103
    width=114
    arch=prism((0,18,center),(37,22,width),3.6)
    cuts=[prism((0,15,center),(28,21,width+4),3)]
    if short:
        for i in range(6):
            z=center-34+13*i
            cut=prism((0,19,z),(58,7,8),1.8,0)
            for v in cut.verts:
                v.co.z+=(v.co.y-19)*.64
            cuts.append(cut)
    else:
        for z in (center-17,center+17):
            cuts.append(prism((0,19,z),(55,7,27),2,0))
    emit(M,subtract(arch,cuts),.42)
    box(M,(0,29,center),(21,3,width),.8,.4)
    for i in range(-6,7):
        box(M,(0,31.5,center+i*8),(22,3.5,4.6),.8,.38)
    for sign in (-1,1):
        for z in (center-width*.42,center+width*.42):
            rivet(22*sign,7,z,2.1)
        if not short:
            disc(S,(sign*22,-6,-14),5.4,2,0,True)
            disc(R,(sign*23,-6,-14),3.5,1,0,shade=.5)
    for end,span in [(-17,27),(-length+23,38)]:
        if not short:
            for side in (-1,1):
                box(M,(side*17.6,14,end),(5.5,8,span),2.4,.48,0)
    for z in (-length+9,-7):
        box(M,(0,-32,z),(23,5,12),1.4,.5)

def grip(key):
    global group
    group={"grip_vertical":"VerticalGrip","galil_grip_vertical":"VerticalGrip",
           "grip_angled":"AngledGrip","hand_stop":"HandStop"}.get(key,"Grip")
    def shell(mat,sections,bevel=.6):
        rows=[]
        for y,z,w,d in sections:
            rows.append([(x,y,z+t) for x,t in rounded(w,d,min(w,d)*.38,6)])
        emit(mat,loft(rows),bevel)
    if key.endswith("vertical"):
        galil=key.startswith("galil")
        box(P,(0,-2,0),(30,13,43),4,1,1)
        shell(P,[(-6,0,28,35),(-12,0,31,33),(-18,0,27,29),
                 (-31,1,25,28),(-50,2,28,31),(-67,2,27,30),
                 (-76,2,31,34),(-80,2,30,33)])
        disc(R,(0,-81,2),14,5,1)
        for j in range(9 if galil else 6):
            y=-21-j*(5.8 if galil else 9)
            w=29.8+1.4*cos((y+54)*.09)
            shell(R,[(y,1,w,w+4),(y-1.7,1,w+1,w+5),(y-3,1,w,w+4)],.32)
        for sign in (-1,1):
            rivet(sign*15,-2,6 if galil else -7)
    elif key in ("grip_angled","hand_stop"):
        small=key=="hand_stop"
        shape=[(-36,3),(32,3),(31,-9),(-5,-11),(-13,-15),(-20,-28),(-28,-29),(-35,-19)] if small else [
            (-57,4),(57,4),(57,-8),(49,-33),(37,-46),(26,-46),(-35,-15),(-56,-11)]
        def flank(x):
            return [(x,y,z) for z,y in shape]
        w=10 if small else 14
        body=loft([flank(-w),flank(w)])
        if not small:
            window=make([(x,y,z) for x in (-17,17) for z,y in [(-9,-10),(42,-10),(33,-31)]],
                        [(0,1,2),(3,4,5),(0,1,4,3),(2,1,4,5),(0,2,5,3)])
            emit(P,subtract(body,[window]),1.4)
            for i in range(8):
                box(R,(0,-18.4-i*3.55,-30+i*7),(27,4,3),1.4,.48,1)
        else:
            emit(P,body,2)
        for sign in (-1,1):
            for z in ((-24,19) if small else (-42,43)):
                rivet(sign*w,-3,z)
    elif key in ("grip_skeleton","grip_folding","grip_stubby"):
        box(M,(0,-5,0),(30,11,46),3,1,1)
        if key=="grip_folding":
            box(P,(0,-20,29),(23,21,82),8,1.2)
            disc(M,(0,-17,-12),10,28)
            for i in range(8):
                box(R,(0,-30,2+8*i),(21,4,4),1.7,.5,1)
            for sign in (-1,1):
                disc(S,(14*sign,-17,-12),6,2)
                rivet(sign*15,-17,-12,3.2)
        elif key=="grip_skeleton":
            shell(M,[(-9,-13,22,16),(-20,-10,20,13),(-62,7,19,12),(-76,12,22,15)])
            shell(M,[(-9,15,20,11),(-23,18,16,9),(-59,29,17,10),(-74,27,20,13)])
            shell("Tan",[(-65,17,23,30),(-74,18,25,34),(-82,19,20,25)])
            for sign in (-1,1):
                rivet(sign*12,-72,17,2.8)
        else:
            shell(P,[(-7,0,28,45),(-14,0,29,48),(-26,1,25,38),(-45,4,26,38),
                     (-62,5,29,42),(-69,4,25,37)])
            for side in (-1,1):
                box(R,(side*12,-41,4),(5,40,28),7,.9,0)
                for j in range(6):
                    box(R,(side*14.6,-26-j*6,4),(2,2,19),.9,.4,0)
        for side in (-1,1):
            rivet(side*15,-5,5)
    else:
        mat={"ak_grip_ergo":"Tan","galil_grip_ergo":"Olive","ar_grip_rubber":R}.get(key,P)
        rake={"ak_grip_ergo":30,"galil_grip_ergo":26,"ar_grip_rubber":16}.get(key,23)
        height=100 if key=="ar_grip_rubber" else 95
        shell(mat,[(7,0,26,50),(-3,-1,28,53),(-12,1,26,48),(-20,4,22,38),
                   (-33,rake*.30,25,39),(-50,rake*.55,28,42),(-65,rake*.73,29,44),
                   (-81,rake*.9,27,40),(-height+6,rake,30,44),(-height,rake,28,42)],1)
        shell(R,[(-height+5,rake,30.6,44.6),(-height+1,rake,30,44),(-height-1,rake,26,39)])
        for side in (-1,1):
            pad=prism((side*12,-55,0),(6,58,29),7,0)
            for v in pad.verts:
                v.co.z+=(-v.co.y-13)*rake/80
            emit(P if mat==R else R,pad,.9)
            for j in range(7 if key=='galil_grip_ergo' else 9):
                y=-33-j*(7 if key=='galil_grip_ergo' else 5.5)
                z=(-y-13)*rake/80
                strip=prism((side*15,y,z),(2,2.2,21 if j in range(1,8) else 15),.98,0)
                for v in strip.verts:
                    v.co.y+=(v.co.z-z)*(.17 if key!="galil_grip_ergo" else -.18)
                emit(R if mat!=R else P,strip,.32)
            rivet(side*13,-8,4,2.5)
        if key in ("ar_grip_ergo","ak_grip_ergo"):
            for j in range(3):
                y=-38-j*19
                box(mat,(0,y,(-y-13)*rake/80-18),(18,11,10),4.9,1.1,0)


def collar(mat,y,z,r,depth,inside,knurl=False,shade=1):
    d=depth*.5
    b=min(.75,d*.48,(r-inside)*.32)
    profile=[(-d,inside),(-d,r-b),(-d+b,r),(d-b,r),(d,r-b),(d,inside)]
    turn(mat,(0,y,z),profile,2,56 if knurl else 32,True, .58 if knurl else 0,shade)

def optic(key,meta):
    global group
    y=meta["markers"]["Sight"][1]*1000
    holo=key in ("holo_sight","reflex_open")
    dot=key in ("red_dot","red_dot_micro")
    digital=key in ("scope_nv","scope_thermal_exp")
    classic=key in ("scope_1_4x","scope_6x","galil_scope")
    long=key in ("scope_1_8x","scope_8_16x")
    group="ScopeMount" if classic else "HoloBase" if holo else "DotMount" if dot else "Base"
    length={"holo_sight":78,"reflex_open":50,"red_dot":56,"red_dot_micro":47,
            "scope_6x":99,"scope_1_8x":100,"scope_8_16x":132,"combat_4x":62}.get(key,74)
    wide=37 if key=="holo_sight" else 27
    box(M,(0,4,0),(wide,11,length),2,.7)
    for sign in (-1,1):
        box(M,(sign*(wide*.5-1),3,0),(5,9,length*.87),1,.5,0,.76)
        for mid in (-.29,.29):
            disc(S,(sign*(wide*.5+2),4,mid*length),3.35,2.5)
            rivet(sign*(wide*.5+3.2),4,mid*length,2.14)
    if holo:
        full=key=="holo_sight"
        w,h,d,z=(60,57,36,21) if full else (33,33,15,-12)
        group="HoloBattery" if full else "Emitter"
        box(P,(0,14,-22 if full else 4),(w*.88,16,36 if full else 34),5,1.4)
        if full:
            for sign in (-1,1):
                disc(R,(sign*13,16,-39),8,5,2,True)
        group="HoloFrame" if full else "Hood"
        skin=4.2 if full else 2.9
        outer=prism((0,y,z),(w,h,d),w*.24)
        hole=prism((0,y+1,z),(w-2*skin,h-3*skin,d+4),w*.18)
        emit(M,subtract(outer,[hole]),.65)
        box(M,(0,13,z),(w,12,d),3,.8)
        if not full:
            box(G,(0,y,z),(26,25,1),4,.1)
        else:
            shroud=prism((0,y+1,z),(w+7,h+6,d*.7),w*.28)
            emit(P,subtract(shroud,[prism((0,y+1,z),(w-1,h-1,d),w*.23)]),.68)
        for side in (-1,1):
            x=side*(w/2+(3.5 if full else 0))
            rivet(x,y-h*.24,z,2.8 if full else 1.7)
            if full:
                for j in range(4):
                    box(R,(x,y+2+j*3,z),(1.6,1.4,16),.62,.2,0)
        return
    if digital:
        thermal=key.endswith("exp")
        paint="Composite" if thermal else "Olive"
        front,back=(-99,128) if thermal else (-136,144)
        group="Sensor"
        start,end=front+26,back-35
        center=(start+end)*.5
        span=end-start
        box(M,(0,16,3),(29,16,81),3,1.2)
        sections=[(start,39,42),(start+7,48,48),(start+19,48,48),
                  (start+28,51,52),(end-50,52,52),(end-18,47,48),(end,36,38)]
        emit(paint,loft([[(x,y-3+t,z) for x,t in rounded(w,h,8 if thermal else 14)]
                         for z,w,h in sections]),1.1)
        for sign in (-1,1):
            box(P,(sign*25,y-4,center),(4,33,span*.57),6,.7,0)
            for z in (center-span*.245,center+span*.245):
                rivet(sign*27,y+4,z,2.4)
            for j in range(7 if thermal else 4):
                box(R,(sign*27,y-7,center-18+j*6),(2,15,3),1.4,.36,0)
        if thermal:
            box("Eidolon indicator",(-27.4,y+5,-4),(1,2,26),.9,.2,0)
            box(M,(0,y,front+18),(52,43,39),8,1.4)
        else:
            disc(M,(0,y,front+18),22,39,2)
        collar(M,y,front+4,22,11,16,not thermal)
        disc(G,(0,y,front+2),16.2,1,2)
        for i in range(3):
            box(R,(0,y+24,end-70+i*15),(18,7,11),3.5,1,1)
        disc(M,(0,y,end+3),18,12,2)
        for i in range(4):
            collar(R,y,end+9+i*6,18+i*.55,5,13)
        collar(R,y,back-3,21,8,15)
        disc(G,(0,y,back-7),15,1.4,2)
        return
    if dot:
        micro=key=="red_dot_micro"
        radius=16 if micro else 20
        half=30 if micro else 34
        inside=13.45 if micro else 15
        if micro:
            y=29
        box(P,(0,11,0),(20,13,39),3,.6)
        box(M,(0,y-radius-3,0),(24,10 if micro else 13,35),3,.7)
        group="DotTube" if not micro else "Housing"
        collar(M,y,0,radius,half*2,inside)
        for sign in (-1,1):
            collar(P,y,sign*(half-4),radius+1.3,7,radius-.4,sign<0)
            collar(S,y,sign*(half-9),radius+.38,1.2,radius-.4,shade=.8)
        if micro:
            disc(G,(0,y,-half+2),inside+.2,1,2)
        if micro:
            box(P,(-radius,y,3),(5,12,20),4,.6,0)
            for step in (-2,7):
                disc(R,(-radius-3,y,step),3.5,1.8)
        else:
            disc(P,(-radius,y,0),10,7,0,True)
            disc(M,(-radius-3.8,y,0),8,1.2)
            box(S,(-radius-4.6,y,0),(1,1.2,9),.55,.2,0)
            collar(S,y,-20,radius+.45,1.5,radius-.45)
        disc(M,(radius,y,5),8,8,0,True)
        disc(S,(radius+4,y,5),5.8,1,0)
        box(R,(radius+4.5,y,5),(1,1,8),.45,.14,0)
        disc(P,(0,y+radius+2,1),6.4,7,1,True)
        return
    group="ScopeTube" if classic else "Housing"
    half={"prism_3x":43,"combat_4x":61,"scope_6x":75,"scope_1_4x":56,
          "galil_scope":56,"scope_1_8x":117,"scope_8_16x":156}[key]
    front={"scope_6x":21,"scope_8_16x":29,"scope_1_8x":21,
           "combat_4x":22,"prism_3x":17}.get(key,16)
    back=21 if long else 17 if classic else 16
    core=13 if classic else 14.5
    if key=="prism_3x":
        box(M,(0,14,0),(25,15,54),2,1)
        rows=[]
        for z,w,h in [(-34,31,32),(-25,39,40),(15,40,42),(31,32,34)]:
            rows.append([(x*(1-t*.006),y+t-4,z) for x,t in rounded(w,h,8)])
        emit("Tan",loft(rows),1.2)
        for side in (-1,1):
            box(P,(side*19,y-5,-3),(4,18,35),4,.62,0)
            for mid in (-14,8):
                rivet(21*side,y-4,mid,1.8)
    else:
        paint="Olive" if key=="combat_4x" else M
        silhouette=[(-1,front-.7),(-.98,front),(-.78,front),(-.72,front-.8),
                    (-.48,core),(-.41,core),(.43,core),(.51,core+.7),
                    (.62,back-1),(.68,back),(.98,back),(1,back-.7)]
        if key in ("scope_1_4x","galil_scope"):
            silhouette=[(-1,15),(-.94,16),(-.62,16),(-.58,13),(.47,13),
                        (.55,15),(.64,16.5),(.96,17),(1,16)]
        if key=="scope_1_8x":
            silhouette=[(-1,20),(-.95,21),(-.9,21),(-.81,18),(-.68,14.5),
                        (.42,14.5),(.49,16),(.65,20),(.97,21),(1,20)]
        if key=="combat_4x":
            silhouette=[(-1,21),(-.92,22),(-.53,21),(-.32,18),(.32,15),(.93,16),(1,15)]
            box(M,(0,16,0),(22,19,46),4,1)
            box(paint,(0,y+17,-21),(10,9,58),3,1)
        # Keep a clear visual corridor for the game's own lens overlay.
        turn(paint,(0,y,0),[(half*z,r) for z,r in silhouette]+[(half,back-3),
             (.49*half,core-2),(-.45*half,core-2),(-half,front-3)],2,44,True)
    if not classic:
        for sign,r in [(-1,front),(1,back)]:
            disc(G,(0,y,sign*(half-3)),r-2.4,1.2,2)
    for sign,r in [(-1,front),(1,back)]:
        collar(R if sign>0 else M,y,sign*(half-4),r+1.2,8,r-2,sign>0)
        collar(S,y,sign*(half-10),r+.42,1.3,r-1.5,shade=.78)
    if key=="combat_4x":
        for side in (-1,1):
            box(M,(side*16,y-2,-11),(6,16,36),6,.5,0)
            rivet(side*19,y-1,-5,2.5)
        for z in (-42,-37,-32):
            collar(P,y,z,22,2.5,19)
    if long or classic:
        group="ScopeRings" if classic else "Bands"
        for sign in (-1,1):
            z=sign*length*.31
            box(M,(0,(y-core+8)/2,z),(19,y-core-5,14),2,.65)
            collar(P,y,z,core+3.6,13,core-.4)
            for side in (-1,1):
                box(M,(side*(core+2),y,z),(8,8,12),1.4,.48)
                disc(S,(side*(core+3),y+4,z),2.35,1.4,1)
        if long:
            collar(R,y,half*.72,back+1.4,17,back-.8,True)
            box(M,(9,y+19,half*.72),(9,11,10),2,.7)
    group="ScopeTurrets" if classic else "Dials"
    for axis,side in [(1,1),(0,-1 if classic else 1)]:
        for offset,r,depth,fluted in [(2,9,9,False),(8,9.6,6,True),(11.3,7.7,1.5,False)]:
            c=[0,y,0]
            c[axis]+=side*(core+offset)
            disc(M if fluted else P,c,r,depth,axis,fluted)
        if axis==1:
            for j in range(10):
                a=tau*j/10
                box("Mark",(6*cos(a),y+core+12.2,6*sin(a)),(1.1,.4,1.1),.45,.08,1)

def main():
    only=set(sys.argv[sys.argv.index("--")+1:]) if "--" in sys.argv else set()
    for ident,item in CATALOG.items():
        key=ident[5:]
        p=item["part"]
        if "zenit" in key or (only and key not in only):
            continue
        path=ROOT/p.get("set",p["platform"])/(p["model"]+".glb")
        if p["slot"]=="optic":
            optic(key,json.loads(path.with_suffix(".json").read_text()))
        elif key.startswith("ak_handguard_"):
            guard(key.split("_")[-1])
        elif p["slot"] in ("grip","under") and key!="bipod":
            grip(key)
        else:
            continue
        write(path)
        if key=="scope_1_4x":
            path=ROOT/"galil/scope_1_4x.glb"
            optic("galil_scope",json.loads(path.with_suffix(".json").read_text()))
            write(path)

if __name__=="__main__":
    main()

