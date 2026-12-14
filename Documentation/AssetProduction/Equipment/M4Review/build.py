"""Build an external-only art shell. The game supplies all transforms via rig.json."""
import bpy, sys, math, json
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi
out=Path(__file__).resolve().parent
for skill in ('expert','hard-surface'):
    sys.path.insert(0,str(Path.home()/'.agents/skills'/('scenario-blender-'+skill)/'scripts'))
import bx_hardsurface as hs
print(bpy.app.version)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
def empty(name, parent=None):
    o=bpy.data.objects.new(name,None)
    scene.collection.objects.link(o)
    o.parent=parent
    return o
root=empty('Weapon_ar15')
groups={}
for name,xyz in json.loads((out/'rig.json').read_text()).items():
    groups[name]=empty(name,root)
    groups[name].location=xyz
bpy.context.view_layer.update()
materials=[]
for name,metal,rough in [('Phosphate',.19,.61),('Moulded',.03,.69),('Burnished',.58,.46),('Transfer',.08,.67)]:
    mat=bpy.data.materials.new(name)
    materials.append(mat)
    tree=mat.node_tree
    bs=tree.nodes.get('Principled BSDF')
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Roughness'].default_value=rough
    def tex(file,x,y):
        node=tree.nodes.new('ShaderNodeTexImage')
        node.location=(x,y)
        node.image=bpy.data.images.load(str(out/(file+'.png')),check_existing=True)
        if file in ('satin','grain'):node.image.colorspace_settings.name='Non-Color'
        return node.outputs[0]
    def link(a,b):tree.links.new(a,b)
    if name=='Transfer':
        link(tex('depot',-420,260),bs.inputs[0])
        continue
    link(tex('coating',-760,230),bs.inputs[0])
    mat.use_backface_culling=True
    n=tree.nodes.new('ShaderNodeNormalMap')
    n.location=(-340,-350)
    link(tex('grain',-750,-330),n.inputs[1])
    link(n.outputs[0],bs.inputs['Normal'])
# Image-plane artwork. Project each face onto its dominant plane for tiled grain.
A=(0,'515858'); B=(0,'414649'); C=(1,'303434'); D=(1,'1b1f22')
E=(2,'727777'); F=(1,'53564d'); G=(2,'baa16a'); H=(0,'656c6e')
group='Body'
def shape(v,f,paint,r=0,segments=2):
    mesh=bpy.data.meshes.new('Relief')
    mesh.from_pydata([(z*.001,(x-295)*.001,y*.001) for x,y,z in v],[],f)
    o=bpy.data.objects.new('Relief',mesh)
    scene.collection.objects.link(o)
    o.parent=groups[group]
    o.location=-o.parent.location
    mesh.materials.append(materials[paint[0]])
    bpy.context.view_layer.objects.active=o
    if r:
        mod=o.modifiers.new('Edge roll','BEVEL')
        mod.width=r*.001
        mod.segments=segments
        mod.limit_method='ANGLE'
        mod.angle_limit=.36
        bpy.ops.object.modifier_apply(modifier=mod.name)
    mesh=o.data
    uv=mesh.uv_layers.new()

    slot=['515858','414649','303434','1b1f22','727777','53564d','baa16a','656c6e','ffffff'].index(paint[1])
    center=Vector([(max(a)+min(a))/2 for a in zip(*(q.co for q in mesh.vertices))])
    for p in mesh.polygons:
        ax=max(range(3),key=lambda i:abs(p.normal[i]))
        for k in p.loop_indices:
            z,x,y=mesh.vertices[mesh.loops[k].vertex_index].co
            u,w=[(x,y),(z,y),(x,z)][ax]
            if paint[0]==3 and ax==0:
                u=(x-.054)/.044
                if z<0:u=1-u
                uv.data[k].uv=(u,(y+.046)/.011)
            elif paint[0]==3:uv.data[k].uv=(.02+u*.1,.02+w*.1)
            else:
                cu,cw=[(center.y,center.z),(center.x,center.z),(center.y,center.x)][ax]
                uv.data[k].uv=((slot%4+.5+(u-cu)*4)/4,1-(slot//4+.5-(w-cw)*2)/2)

    return o
def sweep(rings,paint,r=0,s=2):
    n=len(rings[0])
    m=n*(len(rings)-1)
    faces=[list(reversed(range(n))),list(range(m,m+n))]
    for j in range(0,m,n):
        for i in range(n):
            a=j+i;b=j+(i+1)%n
            faces.append((a,b,b+n,a+n))
    return shape(sum(rings,[]),faces,paint,r,s)
def plate(points,w,paint,r=0,z=0,s=2):
    if sum(a*d-b*c for (a,b),(c,d) in zip(points,points[1:]+points[:1]))<0: points=points[::-1]
    return sweep([[(x,y,k) for x,y in points] for k in (z-w/2,z+w/2)],paint,r,s)
def rect(x,y,l,h,w,paint,r=0,z=0,s=2):
    return plate([(x,y),(x+l,y),(x+l,y+h),(x,y+h)],w,paint,r,z,s)
def roll(a,b,y,r,paint,n=20,k=1):
    return sweep([[(x,y+r*cos(i*2*pi/n),r*k*sin(i*2*pi/n)) for i in range(n)] for x in (a,b)],paint)
def stud(x,y,z,r,paint,n=12):
    plate([(x+r*cos(i*2*pi/n),y+r*sin(i*2*pi/n)) for i in range(n)],1.4,paint,0,z)
# Rear silhouette with hollow negative space, moulded seams and dark soft trim.
roll(118,242,0,14,B,32)
roll(214,229,0,17,D)
roll(218,222,0,17.4,A)
plate([(7,17),(21,20),(59,16),(161,16),(167,11),(167,-21),(124,-22),(117,-32),(66,-34),(26,-82),(6,-82)],36,C,3)
plate([(0,21),(10,22),(13,16),(13,-83),(2,-86)],39,D,2)
roll(14,163,1,18,F,24,1.14)
for side in [-1,1]:
    z=side*18
    plate([(15,-74),(15,-13),(91,-13),(77,-25),(57,-26)],3,F,1,z)
    plate([(22,-55),(22,-20),(58,-20)],1.6,D,.6,z*1.09)
    rect(69,-27,44,6,2,D,.8,z*1.04)
    for i in range(6):rect(25+i*23,-12,3,9,3,B,.6,z)
    stud(32,-10,z*1.1,4,B)
    stud(32,-10,z*1.14,2,D)
plate([(61,-35),(120,-34),(118,-40),(83,-46)],22,B,1)
# Stepped centre casting and overlay panels
plate([(226,12),(239,21),(415,21),(435,15),(438,-8),(428,-16),(226,-16)],32,A,2)
roll(232,430,6,17,A,32)
plate([(221,-13),(427,-13),(426,-55),(409,-63),(341,-55),(333,-35),(263,-35),(254,-27),(221,-24)],31,B,1.5)
plate([(334,-18),(427,-18),(425,-61),(339,-57)],36,A,1.5)
plate([(336,-56),(427,-60),(425,-66),(335,-62)],39,B,1)
rect(235,-14,191,2,34,D,.35)
rect(241,20,174,5,23,B,.8)
for i in range(17):rect(243+i*10,25,7,4,25,A,.7,0,2)
for side in [-1,1]:
    for x,y,r in [(246,-19,5),(322,-24,4),(412,-23,5),(281,-20,3)]:
        stud(x,y,side*(19 if x>330 else 16),r,E)
        stud(x,y,side*(19.7 if x>330 else 16.7),r*.68,B)
    rect(346,-49,52,17,2,B,.8,side*18.5)
    rect(349,-46,44,11,.3,(3,'ffffff'),0,side*19.65)
    rect(340,-51,4,32,3,A,.8,side*18)
    rect(405,-53,4,23,3,H,.7,side*18)
    rect(256,-31,20,5,2,H,.65,side*16)
    stud(273,-28,side*17,5,B)
    rect(286,-29,7,1.7,1,G,0,side*16)
rect(316,-5,92,20,4,D,1.8,16)
rect(319,-3,85,15,3,B,1,17.4)
rect(318,-7,90,3,4,E,.8,18)
plate([(294,0),(309,15),(316,15),(316,-6),(299,-6)],11,A,1,17)
rect(270,-6,130,13,5,B,2,-15)
rect(316,-4,13,18,6,H,1,-17)
plate([(221,-136),(265,-39),(261,-31),(301,-31),(289,-62),(259,-148)],31,C,3)
plate([(217,-137),(220,-132),(261,-144),(259,-151)],33,D,1)
for side in [-1,1]:
    plate([(231,-128),(265,-55),(283,-59),(254,-136)],2,F,.9,side*15.5)
    for i in range(12):
        x=236+i*2.5;y=-125+i*5.6
        plate([(x,y),(x+15,y-5),(x+16,y-3),(x+1,y+2)],2,C,0,side*16.3)
plate([(287,-60),(329,-60),(343,-44),(341,-39),(327,-55),(289,-55)],13,B,1)
# Forward mass with a repeating shadow rhythm and satin ridges.
roll(427,801,0,9.8,B,32)
for a,b,r,p in [(428,447,24,C),(431,437,25,A),(447,621,23,C),(620,630,24,B),(631,649,14,A),(693,704,11,A),(768,780,11,D),(780,788,12,E),(788,839,12,B),(797,802,12.5,A),(832,840,12.5,A)]:
    roll(a,b,0,r,p,32)
for side in [-1,1]:
    rect(447,-11,174,22,6,F,2,side*21)
    rect(449,-7,170,14,3,D,1,side*23)
    for i in range(16):
        rect(451+i*10.5,-9,6.6,18,4,F,.65,side*23,1)
    for i in range(9):
        x=450+i*19
        for k in [-1,1]:
            y=k*15
            plate([(x,y),(x+3,y-3),(x+12,y-3),(x+15,y),(x+12,y+3),(x+3,y+3)],5,D,0,side*16)
    rect(805,-3,22,6,2,D,.9,side*11.6)
for k in [-1,1]:
    rect(447,k*22-2,173,5,17,B,.8)
    for i in range(17):rect(450+10*i,k*26-2,6,4,23,A,.5,0,1)
plate([(624,8),(648,8),(648,61),(640,61),(640,19),(628,19)],13,B,1)
plate([(599,19),(609,19),(643,56),(643,65),(635,65)],9,B,1)
for k in [-1,1]:
    rect(634,54,13,13,3,A,.8,k*6)
rect(236,28,45,7,28,B,1.6)
plate([(241,32),(267,32),(263,44),(259,51),(256,54),(250,54),(247,52),(244,47)],17,B,1.6)
rect(244,35,19,4,19,C,.6)
for k in [-1,1]:
    rect(240,29,35,3,2,E,.45,k*14)
    for i in range(10):
        a=i*pi/5
        stud(254+8*cos(a),43+8*sin(a),k*11,.85,D,8)
for k in [-1,1]:
    stud(254,43,k*10,10,A,20)
    stud(254,43,k*11,7,C,20)
    stud(254,43,k*12,3,E)
group='Mag'
plate([(347,-56),(417,-59),(420,-101),(427,-132),(442,-171),(375,-192),(360,-154),(350,-111)],25,H,2)
plate([(372,-186),(440,-166),(444,-173),(375,-193)],28,B,1)
for k in [-1,1]:
    for i in range(3):
        x=353+i*20
        y=-183+i*6
        plate([(x,-66),(x+12,-67),(x+15,-110),(x+23,-146),(x+36,y+4),(x+24,y),(x+11,-144),(x+3,-109)],2,A,.85,k*12.3)
group='Trigger'
plate([(299,-31),(310,-31),(307,-44),(314,-52),(308,-51),(301,-45)],7,B,.8)
group='Action'
rect(218,14,24,8,47,B,1.4)
for i in range(6):rect(218+i*3,21.5,1.1,1,24,A,.25)
for k in [-1,1]:rect(218,12,8,12,15,C,1.5,k*17)

bpy.ops.object.select_all(action='DESELECT')
for parent in groups.values():
    if not parent.children:continue
    for child in parent.children:child.select_set(True)
    bpy.context.view_layer.objects.active=parent.children[0]
    if len(parent.children)>1:bpy.ops.object.join()
    active=bpy.context.object
    tri=active.modifiers.new('Planar faces','TRIANGULATE')
    bpy.ops.object.modifier_apply(modifier=tri.name)
    for face in active.data.polygons:face.use_smooth=True
    active.data.set_sharp_from_angle(angle=math.radians(18 if parent.name!="Body" else 27))
    normal=active.modifiers.new('Face weighting','WEIGHTED_NORMAL')
    normal.keep_sharp=True
    normal.weight=100
    bpy.ops.object.modifier_apply(modifier=normal.name)
    ob=bpy.context.object
    ob.name=parent.name+' art'
    print('AUDIT',ob.name,hs.tri_count(ob),hs.verdict(hs.shading_audit(ob)))
    bpy.ops.object.select_all(action='DESELECT')
bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'depot.blend'))
bpy.ops.export_scene.gltf(filepath=str(out/'depot.glb'),export_tangents=True,export_materials='EXPORT',export_vertex_color='NONE')
print(json.dumps({'done':True}))



