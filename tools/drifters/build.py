"""Build original Drifters with the in-house garment kit and the InfectedSkin rig.
Blender 5.3 -b --factory-startup --python-exit-code 1 -P tools/drifters/build.py
"""
from pathlib import Path
import math
import sys

import bpy
from mathutils import Matrix

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/scavs"))
sys.dont_write_bytecode = True
import build_scavs as bs

V, rgb = bs.V, bs.rgb
COATS = [("715446", "403e3a"), ("a16234", "424647"), ("a5a99d", "365052"), ("596044", "57543e")]
SKINS = ["928074", "85736b", "78675a", "aa9181", "99867b", "635448", "a0897c", "948577"]


def swelling(m, center, sizes, colour, bone="Head", sides=9):
    rings = []
    for n in range(-3, 4):
        r = max(.07, math.cos(n*math.pi/6))
        rings.append((center+V(0,0,sizes[2]*math.sin(n*math.pi/6)),
                      sizes[0]*r, sizes[1]*r, sizes[1]*r, bone))
    m.loft("Body", "Skin", rings, rgb(colour), sides=sides)
    m.extra[id(m.parts[-1])] = {"smooth": True}


def anatomy(m, index):
    job = index // 2
    female = index % 2
    coat, pants = COATS[job]
    skin = rgb(SKINS[index])
    s = dict(skin=skin, jacket=rgb(coat), shirt=rgb(["4a4842","594731","4c7671","404937"][job]),
             pants=rgb(pants), boots=rgb("393028"), belt=rgb("372d24"),
             cargo=job in (1,3), bulk=[.002,.006,.001,.005][job], knee_patch=job==1)
    if job==3:
        s.update(pants_mat="Tex_Camo", patches={-1:("unit",.036)}, collar=True)
    if job==1:
        s.update(armband=(1,rgb("b8ad80")), quilt=True)
    if index==4:
        s.update(beard=rgb("5c5049"))
    bs.looks.body(bs,m,s)
    bs.detail.collar(bs,m,s,hood=False)
    if job==1:
        bs.looks.beanie(bs,m,rgb("463d37"))
    if job==3:
        bs.detail.cap(bs,m,rgb("4e533a"))
        bs.detail.belt_kit(bs,m,s,rgb("605435"),[(-50,.038),(9,.045)])
    if job==2:
        # Clipped badge, folded lower pocket and two pen loops.
        y = bs.front_y(.735,s["bulk"],.003)
        m.box("Body","Tex_Cloth",V(.046,y,.726),(.046,.005,.047),"Chest",rgb("83877e"))
        for x in [.033,.041]:
            m.prism("Body","Gear",V(x,y-.002,.737),V(x,y-.002,.762),.0023,.0023,"Chest",rgb("384945"))
        m.box("Body","Gear",V(-.042,y-.004,.731),(.038,.004,.024),"Chest",rgb("c7bca3"),rot=(0,11,0))
        m.box("Body","Gear",V(-.042,y-.006,.745),(.006,.004,.012),"Chest",rgb("525658"))
    for sd in (-1,1):
        swelling(m,V(sd*.0182,-.046,.9435),(.0073,.003,.0033),"ccc6ae")
        swelling(m,V(sd*.0182,-.0486,.9436),(.0025,.0011,.0025),"898e82")
    # Parted lips, dark recess and worn teeth.
    swelling(m,V(0,-.046,.905),(.017,.0036,.0054),"412522")
    for t in range(-2,3):
        m.box("Body","Skin",V(t*.0038,-.049,.906),(.0034,.0013,.0026),"Head",rgb("91826b"))
    if female:
        swelling(m,V(0,.031,.951),(.047,.036,.061),"3a302b")
        swelling(m,V(0,.067,.916),(.029,.032,.032),"342822")
        for sd in (-1,1):
            m.sweep("Body","Skin",[V(sd*.035,-.018,.968),V(sd*.043,-.016,.945),
                                    V(sd*.042,-.005,.90),V(sd*.038,-.014,.864)],
                    .009,.004,"Head",rgb("41322c"))
    else:
        swelling(m,V(0,.011,.981),(.044,.046,.022),"453e36")
    # Infiltration along one side of the jaw. Swollen tissue follows the
    # submandibular chain. Small capillaries branch upward onto the cheek.
    sign = 1 if index in (0,3,5,6) else -1
    for n in range(5+index%3):
        z = .89+n*.005
        x = (.033+math.sin(n*.7)*.004)*sign
        y = -.032-n*.0018
        k = .0065+.0025*math.cos(n*1.4)
        swelling(m,V(x,y,z),(k,k*.82,k*1.2),["613731","814e42","683731"][n%3],sides=7)
    for n in range(3):
        x = (.026+n*.004)*sign
        m.sweep("Body","Skin",[V(x,-.039,.917),V(x-.004*sign,-.041,.923),
                                V(x-.001*sign,-.042,.927),V(x-.006*sign,-.043,.937)],
                .0011,.0013,"Head",rgb("582d2b"))
    # Round the skull in profile while keeping lids, nose and brow separate.
    for part in m.parts:
        if part[1]=="Skin" and len(part[2])==len(bs.HEAD)*12 and "Head" in part[4][0]:
            rings=[]
            for start in range(0,len(part[2]),12):
                row=part[2][start:start+12]
                ring=[]
                for k,a in enumerate(row):
                    b=row[(k+1)%12]
                    ring.extend([a*.82+(row[k-1]+b)*.09,a.lerp(b,.5)])
                rings.append(ring)
            m.parts.remove(part)
            m.loops("Body","Skin",rings,"Head",part[5])
            break
    for part in m.parts:
        group, mat, verts, faces, weights, _ = part
        if mat=="Skin" and len(verts)>28:
            m.extra.setdefault(id(part),{})["smooth"] = True
        for v,w in zip(verts,weights):
            if "Head" in w:
                v.x *= (.93 if female else 1.01)+.017*(job-1)
                v.y *= 1+.022*(job-2)
                if v.z<.93 and female:
                    v.x *= 1-.08*min(1,(.93-v.z)/.04)
            elif female:
                v.x *= 1-.092*math.exp(-((v.z-.751)/.151)**2)+.046*math.exp(-((v.z-.52)/.061)**2)
                if v.y<0 and abs(v.x)<.11:
                    v.y -= .012*math.exp(-((v.z-.728)/.053)**2)
            # Uneven lower jacket hems and torn cuffs.
            if mat=="Tex_Cloth" and (.519<v.z<.548 or (.59<v.z<.66 and abs(v.x)>.13)):
                v.z += .004*math.sin(294*v.x+86*v.y+index)
        if group=="Headgear":
            continue
    if job==3:
        bs.looks.as_camo(bs,m)


def rig_names(rig):
    # InfectedSkin divides spine rotation across three vertebral groups.
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    middle = bones.new("Spine1")
    middle.head = bones["Spine"].tail
    middle.tail = middle.head.lerp(bones["Chest"].tail,.38)
    middle.parent = bones["Spine"]
    bones["Chest"].head = middle.tail
    bones["Chest"].parent = middle
    bpy.ops.object.mode_set(mode="OBJECT")
    for b in rig.data.bones:
        if b.name=="Chest":
            b.name="Spine2"
        elif b.name.endswith((".L",".R")):
            stem,side=b.name.split(".")
            b.name=("Left" if side=="L" else "Right")+dict(UpperArm="Arm",LowerArm="ForeArm",
                    UpperLeg="UpLeg",LowerLeg="Leg").get(stem,stem)


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    root=bpy.data.objects.new("Drifters",None)
    bpy.context.collection.objects.link(root)
    mats=bs.make_materials()
    for j in range(8):
        m=bs.Model("Drifter",1.80,900+j)
        anatomy(m,j)
        if j==0:
            rig=bs.build_rig(m,root)
        me,weights=bs.assemble(m,f"D{j}",m.parts,mats,
             lambda co,w:bs.warp(co,any(b.startswith(bs.ARM_BONES) for b in w))*m.h)
        ob=bpy.data.objects.new(f"D{j}",me)
        bpy.context.collection.objects.link(ob)
        ob.parent=rig
        for vi,w in enumerate(weights):
            for bone,value in w.items():
                vg=ob.vertex_groups.get(bone) or ob.vertex_groups.new(name=bone)
                vg.add([vi],value/sum(w.values()),"REPLACE")
        ob.modifiers.new("Armature","ARMATURE").object=rig
        print("DRIFTER",j,sum(len(poly.vertices)-2 for poly in me.polygons),flush=True)
    rig_names(rig)
    out=ROOT/"assets/infected/drifter"
    out.mkdir(parents=True,exist_ok=True)
    bs.export("drifter",str(out/"cohort.glb"))
    # Rigid distant surface with weighted arm fold baked into the mesh.
    # One vertex-colour pass per variant. Preserve the silhouette at distance.
    bpy.ops.object.select_all(action="DESELECT")
    far=bpy.data.materials.new("Distant")
    for ob in list(rig.children):
        if ob.type!="MESH":
            continue
        for v in ob.data.vertices:
            delta=V(0,0,0)
            for link in v.groups:
                name=ob.vertex_groups[link.group].name
                if not name.endswith(("Arm","Hand")):
                    continue
                sign=1 if v.co.x>0 else -1
                anchor=V(sign*.11,0,.81)*1.8
                delta+=link.weight*((Matrix.Rotation(math.radians(37*sign),3,"Y")@(v.co-anchor))+anchor-v.co)
            v.co+=delta
        ob.parent=None
        ob.modifiers.clear()
        ob.vertex_groups.clear()
        ob.data.materials.clear()
        ob.data.materials.append(far)
        for face in ob.data.polygons:
            face.material_index=0
        dec=ob.modifiers.new("Distant","DECIMATE")
        dec.ratio=.32
        ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(out/"distant.glb"),use_selection=True,export_format="GLB",
        export_vertex_color="ACTIVE",export_animations=False,export_skins=False,export_apply=True,export_yup=True)


if __name__=="__main__":
    build()
