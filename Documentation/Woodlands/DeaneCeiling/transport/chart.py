"""Cycles comparison for chart.gd, same axes in both renderers."""
import bpy as b
from mathutils import Vector
from pathlib import Path
import math, sys
close = "--detail" in sys.argv

b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=48
s.cycles.use_denoising=True
s.cycles.max_bounces=5
s.render.resolution_x,s.render.resolution_y=576,288
s.render.resolution_percentage=100
s.view_settings.view_transform='AgX'
s.world=b.data.worlds.new('constant')
s.world.use_nodes=True
bg=s.world.node_tree.nodes['Background']
bg.inputs[0].default_value=(.65,.78,1,1)
b.ops.object.camera_add(location=(0,0,6))
cam=s.camera=b.context.object
cam.data.type='ORTHO'
cam.data.ortho_scale=6
b.ops.object.light_add(type='SUN')
sun=b.context.object
sun.rotation_euler=Vector((.466082,.609293,.641506)).to_track_quat("Z","Y").to_euler()
sun.data.angle=0

def card(x,y,z,w=.9,h=.9,d=.03,kind='grey'):
    b.ops.mesh.primitive_cube_add(size=1,location=(x,y,z-d/2))
    obj=b.context.object
    obj.scale=(w,h,d)
    mat=b.data.materials.new(str(kind))
    mat.use_nodes=True
    obj.data.materials.append(mat)
    n=mat.node_tree.nodes
    link=mat.node_tree.links.new
    a=n.new("ShaderNodeBsdfDiffuse")
    a.inputs[0].default_value=(.18,.18,.18,1)
    if kind=='mirror':
        a=n.new('ShaderNodeBsdfAnisotropic')
        a.inputs[0].default_value=(.85,.85,.85,1)
        a.inputs['Roughness'].default_value=.22
    elif kind=='glass':
        a=n.new('ShaderNodeBsdfTransparent')
        a.inputs[0].default_value=(.85,.85,.85,1)
        obj.data.polygons.foreach_set('use_smooth',[False]*6)
        import bmesh
        bm=bmesh.new()
        bm.from_mesh(obj.data)
        bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.normal.z<.9],context='FACES')
        bm.to_mesh(obj.data)
        bm.free()
    elif kind!='grey':
        obj.visible_diffuse=obj.visible_glossy=obj.visible_shadow=False
        a=n.new("ShaderNodeEmission")
        if isinstance(kind,float):
            a.inputs[0].default_value=(kind,kind,kind,1)
        else:
            t=n.new("ShaderNodeTexImage")
            t.image=b.data.images.load(str(Path('../../assets/terrain/cove/market/brick_wall_001_'+kind+'.jpg').resolve()))
            if kind!='diffuse': t.image.colorspace_settings.name='Non-Color'
            coord=n.new('ShaderNodeTexCoord').outputs['Generated']
            if close:
                scale=n.new('ShaderNodeVectorMath')
                scale.operation='MULTIPLY_ADD'
                scale.inputs[1].default_value=(.05,.05,1.)
                scale.inputs[2].default_value=(.37,.46,0)
                link(coord,scale.inputs[0])
                coord=scale.outputs[0]
            link(coord,t.inputs[0])
            out=t.outputs[0]
            if kind=='arm':
                split=n.new('ShaderNodeSeparateColor')
                link(out,split.inputs[0])
                out=split.outputs[1]
            link(out,a.inputs[0])
    link(a.outputs[0],n.get("Material Output").inputs[0])
    return obj

for i,val in enumerate([.02,.18,.5,1.,2.]):card(i-2.5,1,0,kind=val)
for i,val in enumerate(['grey','mirror',.5,'diffuse','arm','nor_gl']):card(i-2.5,0,0,kind=val)
glass=card(-.5,0,.04,d=.001,kind='glass')
for i,depth in enumerate([.03,.55,1.25]):
    x=i*2-2
    card(x,-1,0,1.8,.9)
    for sign in [-1,1]:
        card(x+sign*.88,-1,depth,.04,.9,depth)
        card(x,-1+sign*.43,depth,1.8,.04,depth)
for key,sky,power,exposure in [('sky',.782,0,1),('sun',0,3.03,1),('both',.782,3.03,1),('exposure',.782,3.03,1.27),('bright',3.03,3.03,1.27),('open',.782,3.03,1.27),('film',.782,3.03,1.27)]:
    if close and key!='sky': continue
    if key=='film':
        mat=glass.data.materials[0]
        n=mat.node_tree.nodes
        link=mat.node_tree.links.new
        mix=n.new("ShaderNodeMixShader")
        f=n.new('ShaderNodeFresnel')
        f.inputs['IOR'].default_value=1.5
        link(f.outputs[0],mix.inputs[0])
        link(n.new('ShaderNodeBsdfTransparent').outputs[0],mix.inputs[1])
        g=n.new('ShaderNodeBsdfAnisotropic')
        g.inputs['Roughness'].default_value=.16
        link(g.outputs[0],mix.inputs[2])
        link(mix.outputs[0],n.get('Material Output').inputs[0])
    glass.hide_render=key=='open'
    bg.inputs[1].default_value=sky
    sun.data.energy=power
    s.view_settings.exposure=math.log2(exposure)
    b.ops.render.render()
    for fmt,ext in [('OPEN_EXR','exr'),('PNG','png')]:
        s.render.image_settings.file_format=fmt
        s.render.image_settings.color_depth="16" if ext=='exr' else "8"
        b.data.images['Render Result'].save_render(str(Path('c_'+('detail' if close else key)+'.'+ext).resolve()),scene=s)
