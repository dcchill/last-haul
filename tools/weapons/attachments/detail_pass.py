"""Rebuild selected game exteriors with Blender 4.3 in an external staging tree.

Run from repository root with bpy Python: detail_pass.py JOB [part_id ...].
Read JOB/original/assets/weapons and write JOB/stage/assets/weapons.
The source GLB supplies the existing scene hierarchy. Keep the node, slot,
origin and sidecar contracts. The editable profiles use Blender art space.
"""
import json
import struct
import sys
from math import cos, sin, tau
from pathlib import Path

import exterior_art as art

turn, box, disc = art.turn, art.box, art.disc
M, S, R, P = art.M, art.S, art.R, art.P
items = art.CATALOG | json.loads(Path("data/armory.json").read_text())["items"]


def shell(mat, x, y, profile, n=64, shade=1, **options):
    turn(mat, (x, y, 0), profile, count=n, shade=shade, **options)


def field(para):
    art.group = "Accessory"
    # Shallow cap relief, rolled end, long uninterrupted paint and a short
    # band of milled texture. Keep the two supplied outlines distinct.
    x, y = (.6, -.5) if para else (2.45, -.85)
    profile=[(-146.8,3.7),(-146.9,4.05),(-148.85,4.35),(-149.25,4.78),
                 (-149.25,9.9),(-149.12,10.18),(-148.63,10.35),(-148.63,10.75),
                 (-149.03,10.95),(-149.03,11.94),(-148.75,12.42),(-147.8,13),
                 (-146.8,13.15),(-138.7,13.15),(-138.4,13),(-138.2,12.78),
                 (-137.45,12.78),(-137.2,13.1),(-136.95,13.3),(-135.4,13.3),
                 (-135.05,13.12),(-134.78,12.86),(-21,12.86),(-20.8,12.6),
                 (-19.9,12.6),(-19.5,13.08),(-19,13.22),(-3.9,13.22),
                 (-3.6,12.95),(-3.6,12.05),(-2.8,11.7),(-.6,11.7),(.1,11.05)]
    if para:
        # Shallow staggered dimples interrupt highlights on the PARA cover.
        rings=[]
        def ring(z,r,amplitude=0,phase=0):
            points=[]
            for i in range(64):
                a=tau*i/64
                rr=r-amplitude*max(0,cos(8*a+phase))**2
                points.append((x+rr*cos(a),y+rr*sin(a),z))
            rings.append(points)
        for z,r in profile:
            if z == -21:
                for j in range(10):
                    for dz,h in [(-4,0),(-2.3,.4),(0,.85),(2.3,.4),(4,0)]:
                        ring(-122+j*10+dz,12.86,h,j*tau/2)
            ring(z,r)
        art.emit(M,art.loft(rings))
    else:
        shell(M,x,y,profile)
    # Mark the edge of the replaceable cover with a limited wear mask.
    for z in ([-134,-130,-26,-24] if para else [-132,-128,-25]):
        shell(M,x,y,[(z-.65,12.74),(z-.35,13.03),(z+.35,13.03),(z+.65,12.74)],
              loop=True,shade=.78)
    for j in range(12 if para else 20):
        a=tau*j/(12 if para else 20)
        turn(M,(x+13.08*cos(a),y+13.08*sin(a),-11.6),
             [(-5,.16),(-4.7,.43),(4.7,.43),(5,.16)],count=8,shade=.83)
    # Reproduce the slight inclination of the source art independently
    # of the host marker. Keep the end recess a closed painted surface.
    rows = art.geometry[art.group,M]
    for i, row in enumerate(rows):
        px,py,pz,nx,ny,nz,*rest = row
        t=-pz/.15
        if pz < -.146 and ((px*1000-x)**2+(py*1000-y)**2)<19:
            rest[3]=.36
            rest[4:7]=[.07]*3
        dx,dy=(-.22,.68) if para else (.4,2.57)
        rows[i]=(px+t*dx*.001,py+t*dy*.001,pz,nx,ny,nz,*rest)


def painted_band(x,y,z,radius,half):
    mat="Mark"
    art.PALETTE[mat]=("bd8842",.22,.75)
    shell(mat,x,y,[(z-half-.36,radius-.15),(z-half,radius+.32),
                   (z+half,radius+.32),(z+half+.36,radius-.15)],48,loop=True)



def light():
    art.group="WeaponLight"
    x=-19
    # Rolled reflector lip, recessed blue-grey lens, narrow grip and tail switch.
    shell(M,x,0,[(-49.1,11.7),(-51,12.1),(-51,14.2),(-50.65,14.8),
                 (-50.1,15.1),(-47.3,15.1),(-46.9,14.6),(-45.8,14.6),
                 (-45.4,14.95),(-34,14.95),(-33.5,14.5),(-33.1,13.8),
                 (-30.3,13.8),(-29.9,13.4),(-26.7,11.4),(-26,11.25),
                 (28,11.25),(28.5,10.75),(29.1,10.75),(29.6,11.3),
                 (38.6,11.3),(39.4,10.9),(40,10.2),(40,8.7),(39.5,8.4)],48)
    shell(S,x,0,[(-49.8,9.9),(-49.7,10.45),(-49.6,11.82),(-49.25,12)],48,.66)
    shell(S,x,0,[(39.4,8.3),(41,8.3),(41.6,7.8),(41.9,6.55),
                 (44.2,6.55),(44.8,5.95),(45,5.2)],40,.43)
    disc(art.G,(x,0,-49.97),9.81,.58,2)
    for z,r,h,n in [(-39.8,14.9,5,28),(34,11.22,3.4,22)]:
        turn(M,(x,0,z),[(-h,r-.3),(-h+.6,r),(h-.6,r),(h,r-.3)],count=n*2,flute=.88)
    painted_band(x,0,-20,11.25,1.65)
    box(M,(-2,0,0),(13,21.8,35.8),3,.48,0)
    box(M,(3.6,0,0),(1.75,14,30),2,.32,0,.63)
    for z in [-11,11]:
        disc(S,(4,0,z),3.3,1.1)
        disc(M,(4.55,0,z),1.85,.32,shade=.5)


def laser():
    art.group="LaserBody"
    box(M,(0,0,2),(23.92,15.96,55.96),2.3,.68)
    box(P,(0,9.15,14),(17.82,2.65,16),2.4,.37,1,.8)
    for z in range(8,21,3):
        box(P,(0,10.89,z),(14,1.32,1.54),.65,.22,1)
    for s in [-1,1]:
        box(M,(s*11.94,0,3),(.65,12.45,43),2,.19,0,.68)
        for z in [-15,21]:
            disc(S,(s*12.26,0,z),2.8,.62,shade=.7)
            turn(P,(s*12.9,0,z),[(-.42,1.44),(.16,1.44)],0,6,shade=.41)
        for z in range(-7,14,4):
            box(P,(s*12.35,0,z),(.5,7.65,1.6),.8,.14,0,.62)
    art.PALETTE["Mark"]=("bd8842",.22,.75)
    box("Mark",(0,0,-20),(25.0,16.9,2.6),2.3,.09)
    shell(S,0,0,[(-33,2.6),(-33,5.85),(-32.5,6.65),(-31.9,7.22),
                 (-30,7.22),(-29.6,6.85),(-28,6.85),(-27.7,7.32),(-25.7,7.32)],48,.77)
    disc(P,(0,0,-33.16),2.55,.42,2,shade=.44)


def rear():
    art.group="FlipBase"
    box(M,(0,132,-19),(24.9,12.95,33.9),2.1,.55)
    box(M,(0,138,-22),(24,4,14),1.1,.35)
    disc(S,(13.96,133,-12),4.9,5.05,0,True)
    disc(M,(16.47,133,-12),2.5,.32,shade=.55)
    art.group="FlipLeaf"
    for s in (-1,1):
        box(M,(12.27*s,158.5,-22),(3.4,44.4,11.8),1.55,.44,1)
        disc(M,(11*s,172,-22),1.87,4.7)
    box(M,(0,148.4,-22),(21.9,22.8,8.95),1.6,.49)
    box(M,(0,161,-22),(4.3,5.7,3.4),.96,.31)
    shell(M,0,172,[(-23.5,8.8),(-23.32,9.38),(-22.83,9.74),(-22.35,9.9),
                   (-21.56,9.9),(-20.8,9.51),(-20.5,8.82),(-20.5,7.9),
                   (-21,7.3),(-21.64,7.04),(-22.45,7.04),(-23.1,7.32),(-23.5,7.9)],64,loop=True)
    for side in (-1,1):
        for z in [-25.7,-18.3]:
            for i in range(3):
                box(M,(6*side,145+i*3,z),(7,1.05,2.4),.46,.15,2,.62)


def legs():
    art.group="BipodMount"
    box(M,(0,.92,0),(27.9,9.94,55.9),3.4,.62,1)
    for s in (-1,1):
        box(M,(13.65*s,0,0),(.95,6.2,46),1.2,.26,0,.73)
        for z in (-19,19):
            disc(M,(s*14,0,z),2.4,.72,shade=1.15)
    art.group="BipodLegs"
    disc(S,(0,-4,4),4.6,36,0)
    for s in (-1,1):
        # The art has a shallow rake. Align all bands with the leg surface.
        import mathutils
        a=mathutils.Vector((s*9,-4,4))
        b=mathutils.Vector((s*20,-119,-80))
        direction=b-a
        q=mathutils.Vector((0,0,1)).rotation_difference(direction.normalized())
        def shaft(mat,profile,n=28,shade=1):
            rings=[[a+q@mathutils.Vector((r*cos(tau*i/n),r*sin(tau*i/n),z))
                    for i in range(n)] for z,r in profile]
            art.emit(mat,art.loft(rings),shade=shade)
        shaft(M,[(0,4.4),(1,5),(17,5),(18,4.6),(58,4.6),(59,5),(63,5),
                 (64,4.1),(122,4.1),(123,3.8),(137,3.8)])
        for z in (18,25,32,39,46,53):
            shaft(M,[(z,4.5),(z+.6,4.99),(z+2,4.99),(z+2.55,4.5)],24,.75)
        shaft(S,[(126,3.9),(127,5.3),(138,5.3),(141,4.2),(143,3)],32,.75)
        disc(S,(s*16.3,-4,4),4.35,3.4)
        box(P,(20*s,-120.5,-81.5),(17.5,6.86,20.7),4,.82,1)
        for z in (-88,-84,-80,-76):
            box(P,(20*s,-123.95,z),(15.4,1.35,2.4),.95,.28,1,.74)


def field_legs(para):
    # Follow the angle of each original pressed leg. Sleeves are formed
    # around a rounded rectangular section, with a raised lip at each end.
    art.group="Accessory"
    for s in [-1,1]:
        def pos(t,u,v):
            x=s*(.569*t-2.03+(.71 if para else 0))-(1.69 if para else .12)
            z=(-4.6+.008*t-s*.71) if para else (-7.67-.007*t-.45*s)
            return x+.869*u,-t+.494*s*u,z+v
        for center,half in [(53,10),(151,7)]:
            rings=[]
            for offset,w in [(-half,12.5),(-half+.4,13.6),(-half+1,14),
                             (-half+2.2,14),(-half+2.7,13.4),(half-2.7,13.4),
                             (half-2.2,14),(half-1,14),(half-.4,13.6),(half,12.5)]:
                rings.append([pos(center+offset,u,v) for u,v in art.rounded(w,w+.7,1.75,4)])
            art.emit(M,art.loft(rings),shade=.87)
            for side in (-1,1):
                disc(M,pos(center,0,side*7.06),2.86,1.25,2,shade=1.2)
                turn(M,pos(center,0,side*7.73),[(-.22,1.48),(.22,1.48)],2,6,shade=.48)


def drum(para):
    # Retain the original stamped artwork and the animated top. Stiffen the
    # broad side panels with rolled borders, shallow ribs and domed studs.
    art.group="Magazine"
    for side in (-1,1):
        first=len(art.geometry[art.group,M])
        def plate(x,y,w,h,r):
            box(M,(x,y,side*26.92),(w,h,2.2),r,.47,2,.73)
        plate(-6,-118,134,4,1.96)
        for x in (-71,59):
            plate(x,-88,4,56,1.92)
        for x in ([-55,-44,36,47] if para else [-53,41]):
            plate(x,-84,5.8,41,2.75)
        for x in [-70,58]:
            for y in [-114,-56]:
                disc(M,(x,y,side*27.52),3.5,2.3,2,shade=1.18)
                disc(M,(x,y,side*28.65),1.66,.74,2,shade=.62)
        rows=art.geometry[art.group,M]
        for i in range(first,len(rows)):
            x,y,z,*rest=rows[i]
            z+=(-.00066-.004*x+.002*(y+.085)) if para else (.00036-.003*x+.015*(y+.085))
            rows[i]=(x,y,z,*rest)


def combine(source, original, detail, extra):
    # Retain every vertex, original texture and split normal in the supplied
    # panel. Append a second primitive to the same animated mesh.
    assert len(source["meshes"])==len(detail["meshes"])==1
    assert len(source["materials"])==1, "Use the pre-pass original"
    data=original[8:]+extra[8:]
    for view in detail["bufferViews"]:
        view["byteOffset"]+=len(original)-8
    for acc in detail["accessors"]:
        acc["bufferView"]+=len(source["bufferViews"])
    for prim in detail["meshes"][0]["primitives"]:
        prim["indices"]+=len(source["accessors"])
        prim["material"]+=len(source["materials"])
        for key in prim["attributes"]:
            prim["attributes"][key]+=len(source["accessors"])
        source["meshes"][0]["primitives"].append(prim)
    for tex in detail["textures"]:
        tex["source"]+=len(source["images"])
    for mat in detail["materials"]:
        pbr=mat["pbrMetallicRoughness"]
        for tex in [mat["normalTexture"],mat["occlusionTexture"],pbr["metallicRoughnessTexture"],pbr["baseColorTexture"]]:
            tex["index"]+=len(source["textures"])
    for name in ["bufferViews","accessors","materials","textures","images"]:
        source[name].extend(detail[name])
    source["buffers"][0]["byteLength"]=len(data)
    return source,struct.pack("<I4s",len(data),b"BIN\0")+data


def header(path):
    b = path.read_bytes()
    end = 20 + struct.unpack_from("<I", b, 12)[0]
    return json.loads(b[20:end]), b[end:]


def export(root, key, create, names):
    part = items[key]["part"]
    path = art.ROOT / part.get("set",part["platform"]) / (part["model"]+".glb")
    target = root / path
    target.parent.mkdir(parents=True, exist_ok=True)
    source, original = header(Path(sys.argv[1])/ "original" / path)
    create()
    # Polishing falls away between handling zones. Preserve UV2 cavity masks.
    for rows in art.geometry.values():
        for i, row in enumerate(rows):
            if row[8] > 0:
                x,y,z=row[:3]
                strength=.30+.07*cos(180*x+72*z)*sin(220*y+120*z)
                rows[i]=(*row[:8],strength,*row[9:])
    art.write(target)
    doc, blob = header(target)
    by_name = {m["name"]:m for m in doc["meshes"]}
    doc["meshes"] = [by_name[m["name"]] for m in source["meshes"]]
    assert len(doc["meshes"]) == len(by_name)
    doc["nodes"],doc["scenes"] = source["nodes"],source["scenes"]
    for mat in doc["materials"]:
        label=mat["name"].split(" | ")[-1]
        if names and label in names:
            mat["name"]=names[label]
    if names is None:
        doc,blob=combine(source,original,doc,blob)
    assert {m["name"] for m in doc["materials"]}.issuperset(m["name"] for m in source["materials"])
    data=json.dumps(doc,separators=(",",":")).encode()
    data+=b" "*(-len(data)%4)
    target.write_bytes(struct.pack("<4sIII4s",b"glTF",2,20+len(data)+len(blob),len(data),b"JSON")+data+blob)


def builds():
    metal = {M:"Metal",S:"MetalWorn"}
    yield "part_weapon_light",light,metal
    yield "part_laser_sight",laser,{**metal,P:"Polymer"}
    yield "part_flip_sights",rear,metal
    yield "part_bipod",legs,{**metal,P:"Polymer"}
    for prefix in ("m249","m249_para"):
        yield "part_"+prefix+"_legs",lambda: field_legs(prefix.endswith("para")),None
        yield "part_mag_"+prefix,lambda: drum(prefix.endswith("para")),None
        yield "part_"+prefix+"_can", lambda: field(prefix.endswith("para")), {M:"m249_diy_2_1"}


if __name__ == "__main__":
    root = Path(sys.argv[1]).resolve() / "stage"
    if root.is_relative_to(Path.cwd()):
        raise SystemExit("Use a staging directory outside the project")
    art.TILES = root / art.TILES
    selected = set(sys.argv[2:])
    for key,create,names in builds():
        if not selected or key in selected:
            export(root,key,create,names)
            selected.discard(key)
            if sys.argv[2:] and not selected:
                break
    if selected:
        raise SystemExit(f"Unknown selection: {selected}")
