"""Run only inside Blender 5.3. GLB input, no loading or executing external blend files."""
import json
from pathlib import Path
import sys
import traceback

import bpy
import bmesh
import numpy as np

folder = Path(sys.argv[sys.argv.index('--')+1])
cfg = json.loads((folder/'job.json').read_text())['asset']
report = {'blender':bpy.app.version_string,'meshes':[],'ucupaint':'not loaded'}
assert bpy.app.version[:2] == (5,3)
bpy.ops.wm.read_homefile(use_empty=True)
if 'bl_ext.user_default.ucupaint' in bpy.context.preferences.addons:
    report['ucupaint'] = 'registered'
bpy.ops.import_scene.gltf(filepath=str(folder/'input/model.glb'))
objects = [ob for ob in bpy.context.scene.objects if ob.type=='MESH']
targets = []
for ob in objects:
    me = ob.data
    me.calc_loop_triangles()
    names = [m.name if m else '' for m in me.materials]
    item = dict(name=ob.name, slots=names, triangles=len(me.loop_triangles),
                bounds=[list(v) for v in ob.bound_box],uv=[u.name for u in me.uv_layers],
                groups=len(ob.vertex_groups),transform=[list(v) for v in ob.matrix_world])
    report['meshes'].append(item)
    if not set(names).intersection(cfg['slots']):
        continue
    targets.append(ob)
    if me.uv_layers:
        uv = np.array([v.uv[:] for v in me.uv_layers[0].data])
        tri = uv[np.array([t.loops[:] for t in me.loop_triangles])]
        a,b = tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]
        twice = a[:,0]*b[:,1]-a[:,1]*b[:,0]
        item.update(uv_range=[uv.min(0).tolist(),uv.max(0).tolist()],
                    negative=int((twice<0).sum()),degenerate=int((abs(twice)<1e-10).sum()),
                    area=float(abs(twice).sum()/2))
    bm = bmesh.new()
    bm.from_mesh(me)
    signed = [e.calc_face_angle_signed(0) for e in bm.edges if e.is_manifold]
    item.update(convex=sum(a>.12 for a in signed),concave=sum(a<-.12 for a in signed))
    bm.free()

assert targets, 'missing mapped surface'
ob = max(targets,key=lambda x: len(x.data.polygons))
bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
slot = next(i for i,m in enumerate(ob.data.materials) if m and m.name in cfg['slots'])
ob.active_material_index = slot
original = ob.active_material

def native():
    mat = bpy.data.materials.new('LH canonical '+cfg['recipe'])
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    shader = nodes.get('Principled BSDF')
    for i,(name,channel) in enumerate(zip(['basecolor','normal','roughness','metallic'],
                                          ['Base Color','Normal','Roughness','Metallic'])):
        tex = nodes.new('ShaderNodeTexImage')
        tex.location = (-800,400-i*350)
        tex.image = bpy.data.images.load(str(folder/'maps'/(name+'.png')))
        tex.image.colorspace_settings.name = 'sRGB' if i==0 else 'Non-Color'
        output = tex.outputs[0]
        if name=='normal':
            normal = nodes.new('ShaderNodeNormalMap')
            normal.location = (-450,40)
            mat.node_tree.links.new(output,normal.inputs[1])
            output = normal.outputs[0]
        mat.node_tree.links.new(output,shader.inputs[channel])
    return mat

mat = native()
mat.use_fake_user = True
ob.active_material = mat
report['binding'] = 'native Principled'
try:
    layer = bpy.data.materials.new('LH editable')
    layer.use_nodes = True
    ob.active_material = layer
    assert 'FINISHED' in bpy.ops.wm.y_quick_ypaint_node_setup()
    files = [{'name':k+'.png'} for k in ['basecolor','metallic','roughness','normal']]
    assert 'FINISHED' in bpy.ops.wm.y_open_images_as_single_layer(
        directory=str(folder/'maps')+'/', files=files)
    group = next(n.node_tree for n in layer.node_tree.nodes if n.type=='GROUP' and
                 hasattr(n.node_tree,'yp') and len(n.node_tree.yp.layers))
    report['ucupaint'] = dict(layers=[l.name for l in group.yp.layers],
                              channels=[c.name for c in group.yp.channels])
    report['binding'] = 'Ucupaint editable import'
except Exception as exc:
    traceback.print_exc()
    ob.active_material = mat
    report['ucupaint_error'] = type(exc).__name__+' '+str(exc)[:180]

# Authoring-only UV atlas and CPU AO. Never export this object to the game.
if cfg['category']=='hero' or cfg['condition']:
    work = ob.copy()
    work.data = ob.data.copy()
    work.name = 'BAKE_ONLY'
    bpy.context.collection.objects.link(work)
    bpy.ops.object.select_all(action='DESELECT')
    bpy.context.view_layer.objects.active = work
    work.select_set(True)
    uv = work.data.uv_layers.new(name='LH_bake')
    work.data.uv_layers.active = uv
    uv.active_render = True
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.uv.smart_project(island_margin=.016,margin_method='FRACTION')
    bpy.ops.object.mode_set(mode='OBJECT')
    uv = work.data.uv_layers['LH_bake']
    work.data.materials.clear()
    target = bpy.data.materials.new('Bake only')
    target.use_nodes = True
    work.data.materials.append(target)
    image = bpy.data.images.new('AO',width=256,height=256,alpha=False)
    image.colorspace_settings.name = 'Non-Color'
    tex = target.node_tree.nodes.new('ShaderNodeTexImage')
    tex.image = image
    target.node_tree.nodes.active = tex
    scene = bpy.context.scene
    scene.render.engine = 'CYCLES'
    scene.cycles.device = 'CPU'
    scene.cycles.samples = 4
    ob.hide_render = True
    assert 'FINISHED' in bpy.ops.object.bake(type='AO',margin=2,uv_layer=uv.name)
    image.file_format='PNG'
    image.filepath_raw=str(folder/'atlas_ao.png')
    image.save()
    ob.hide_render = False
    work.hide_render = True
    work.hide_set(True)
    report['ao'] = 'Cycles CPU, BAKE_ONLY/'+uv.name+' only, not runtime UV'
bpy.ops.file.pack_all()
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(folder/'editable.blend'))
(folder/'assembly.json').write_text(json.dumps(report,indent=2))
