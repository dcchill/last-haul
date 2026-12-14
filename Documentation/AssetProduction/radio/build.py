"""Build in millimetres, save editable metres and evaluate a static export copy."""
import json
import math
from pathlib import Path
import sys
import bpy
from mathutils import Vector

root = Path(__file__).resolve().parent
skills = Path.home()/'.agents/skills'
for skill in ['expert','hard-surface']:
    sys.path.insert(0,str(skills/f'scenario-blender-{skill}/scripts'))
import bx_audit, bx_review
import bx_hardsurface as hs

bpy.ops.wm.read_factory_settings(use_empty=True)
parts = []
def material(name, color, rough, metal=0, image=None):
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    tree=m.node_tree
    inputs=tree.nodes.get('Principled BSDF').inputs
    inputs['Base Color'].default_value=(*color,1)
    inputs['Metallic'].default_value=metal
    inputs['Roughness'].default_value=rough
    if image:
        tex=tree.nodes.new('ShaderNodeTexImage')
        tex.location=(-550,250)
        tex.image=bpy.data.images.load(str(root/(image+'.png')),check_existing=True)
        tree.links.new(tex.outputs[0],inputs['Base Color'])
        if name=='amber':
            tree.links.new(tex.outputs[0],inputs['Emission Color'])
            inputs['Emission Strength'].default_value=.7
    return m

paint=material('enamel',(.2,.2,.15),.48,.18,'enamel')
panel=material('screen_print',(.1,)*3,.52,.1,'fascia')
lcd=material('amber',(.1,)*3,.21,0,'fascia')
rubber=material('rubber',(.016,.019,.021),.74)
metal=material('anodized',(.064,.074,.078),.35,.64)
steel=material('brushed',(.44,.42,.36),.32,.85)
orange=material('safety',(.86,.22,.035),.4)
black=material('mesh',(.004,.006,.007),.85)

def part(name,xyz,size,mat,b=.6,n=2,axis=None,sides=32,tilt=0):
    loc=Vector(xyz)*.001
    if axis:
        bpy.ops.mesh.primitive_cylinder_add(vertices=sides,radius=size[0]*.001,depth=size[1]*.001,location=loc)
    else:
        bpy.ops.mesh.primitive_cube_add(size=1,location=loc)
    ob=bpy.context.object
    ob.name=name
    if axis:
        ob.rotation_euler={'y':(math.pi/2,0,0),'x':(0,math.pi/2,0),'z':(0,0,0)}[axis]
    else:
        for v in ob.data.vertices:
            v.co=Vector([a*d*.001 for a,d in zip(v.co,size)])
        ob.rotation_euler.y=tilt
        ob.data.update()
        if mat in (panel,lcd,paint):
            uv=ob.data.uv_layers.active
            for face in ob.data.polygons:
                k=max(range(3),key=lambda i:abs(face.normal[i]))
                for j in face.loop_indices:
                    v=ob.data.vertices[ob.data.loops[j].vertex_index].co
                    u,w=[i for i in range(3) if i!=k]
                    uv.data[j].uv=((loc.x+v.x)/.36+.5,(loc.z+v.z-.096)/.166+.5) if k==1 and face.normal.y<0 and mat!=paint else (v[u]*1000/size[u]+.5,v[w]*1000/size[w]+.5) if mat==paint else (.7+v[u]*.08,.83+v[w]*.08)
    ob.data.materials.append(mat)
    hs.hard_surface_stack(ob,micro_width=b*.001,micro_segments=n)
    parts.append(ob)
    return ob

body=part('chassis',(0,3,96),(367,210,174),paint,9,6)
part('seal',(0,-102,96),(364,6,170),rubber,2)
front=part('fascia',(0,-108,96),(360,8,166),panel,3,4)
part('rear_plate',(0,108,96),(345,6,155),metal,2)
for s in (-1,1):
    for y in (-78,78):
        part('foot',(144*s,y,6),(39,32,12),rubber,4)
    x=165*s
    for z in (32,160):
        part('boss',(x,-119,z),(16,17,19),metal,3)
        part('socket',(x,-129,z),(4,4),steel,.45,2,'y',16)
        part('hex',(x,-131,z),(2,1),black,.1,1,'y',6)
    part('guard',(x,-134,96),(12,14,130),rubber,5,4)
    part('shoulder',(s*121,0,185),(34,46,9),metal,3)
    part('strap',(s*121,0,203),(11,28,44),metal,3)
    part('rivet',(s*121,-15,198),(4,4),steel,.6,2,'y',16)
    for i in range(10):
        part('vent',(183.5*s,-60+i*13,117),(2,6,66),rubber,.8)
    for z in (35,156):
        part('back_screw',(s*157,112,z),(4,4),steel,.5,2,'y',16)
part('bridge',(0,0,220),(250,28,11),metal,4)
part('grip',(0,0,220),(173,34,19),rubber,7,5)
for x in (-84,84):
    part('band',(x,0,220),(4,35,20),orange,1.7)
for i in range(21):
    part('heatsink',(-100+i*10,115,96),(4,12,104),metal,1)
part('bezel',(-44,-115,127),(216,9,50),rubber,4,4)
part('display',(-44,-120,127),(207,3,41),lcd,1.2)
part('baffle',(117,-114,103),(70,6,111),black,2)
for i in range(14):
    part('louver',(117,-119,54+i*7.5),(68,8,4),metal,1.3,2,tilt=0)
for x,angle in zip([-128,-77,-26,35],[-.7,.65,0,1.1]):
    r=21 if x==35 else 13
    part('collar',(x,-115,63),(r+2,8),metal,1,2,'y',48)
    part('dial',(x,-126,63),(r,17),rubber,1.8,3,'y',48)
    part('cap',(x,-135,63),(r-3,3),metal,1,2,'y',40)
    part('index',(x+(r-5)*math.sin(angle),-137,63+(r-5)*math.cos(angle)),(2,2,8),orange,.4,tilt=angle)
    for i in range(24 if r==21 else 16):
        a=i*2*math.pi/(24 if r==21 else 16)
        part('flute',(x+r*math.sin(a),-126,63+r*math.cos(a)),(1.9,12,1.7),rubber,.45,1,tilt=a)

bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        area.spaces.active.region_3d.view_distance=.7
        area.spaces.active.region_3d.view_location=(0,0,.11)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(root/'receiver.blend'))
report=bx_audit.deliverable(parts,profile='game',ground=0)
report['shading']={o.name:hs.verdict(hs.shading_audit(o)) for o in (body,front, bpy.data.objects['dial'],bpy.data.objects['guard'])}
report['triangles']={o.name:hs.tri_count(o) for o in parts}
(root/'audit.json').write_text(json.dumps(report,indent=2,default=str))
print('RESULT',sum(report['triangles'].values()),report['shading'],flush=True)
for o in parts:
    o.select_set(True)
bpy.context.view_layer.objects.active=body
bpy.ops.object.convert(target='MESH')
bpy.ops.object.join()
bpy.context.scene.cursor.location=(0,0,0)
bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
game=bpy.context.object
game.name='receiver'
game.modifiers.new('Export triangles','TRIANGULATE').keep_custom_normals=True
bpy.ops.object.convert(target='MESH')
bpy.ops.export_scene.gltf(filepath=str(root/'receiver.glb'),export_format='GLB',use_selection=True,export_tangents=True)
bx_review.review([game],str(root/'checks'),views=('front','threequarter','back','low'),modes=('silhouette','matcap','normals','wire'),res=360)
hs.closeup(game,(.035,-.13,.061),.051,str(root/'tuner.png'))
