from pathlib import Path
import bpy, sys, bmesh
from mathutils import Vector
here = Path(__file__).resolve().parent
for skill in ('expert','hard-surface'):
    sys.path.insert(0,str(Path.home()/'.agents/skills'/('scenario-blender-'+skill)/'scripts'))
import bx_review, bx_hardsurface as hs
source=here.parents[4]/'last-haul-staging/atelier-02/current/export/rifle_m4_carbine.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source))
objects=bpy.data.objects
body=objects['Body']
for ob in body.children:
    print(ob.name, list(round(i,3) for i in ob.dimensions),[m.name for m in ob.data.materials],flush=True)
# Keep all animation groups. Replace the ribbed study surface with original sculpted panels.
pivot = objects['_MeshInstance3D_15'].location.copy()
bpy.data.objects.remove(objects['_MeshInstance3D_15'],do_unlink=True)
def finish(name,rgb,rough):
    mat=bpy.data.materials.new(name)
    tree=mat.node_tree
    p=tree.nodes['Principled BSDF'].inputs
    p['Base Color'].default_value=(*rgb,1)
    p['Roughness'].default_value=rough
    return mat

olive=finish('field_polymer',(.14,.14,.09),.6)
trim=finish('graphite',(.027,.032,.033),.53)
ink=finish('recess',(.009,.011,.013),.78)
band=finish('ochre',(.54,.246,.048),.49)
tree=olive.node_tree
p=tree.nodes['Principled BSDF'].inputs
for i,file in enumerate(['field','grain','grain_n']):
    node=tree.nodes.new('ShaderNodeTexImage')
    node.location=(-850,450-i*380)
    node.image=bpy.data.images.load(str(here/(file+'.png')))
    out=node.outputs[0]
    if i:
        node.image.colorspace_settings.name='Non-Color'
        step=tree.nodes.new('ShaderNodeNormalMap' if i==2 else 'ShaderNodeSeparateColor')
        step.location=(-440,100-i*210)
        tree.links.new(out,step.inputs['Color'])
        out=step.outputs[0 if i==2 else 1]
    tree.links.new(out,p[['Base Color','Roughness','Normal'][i]])

new=[]
def form(name,verts,faces,mat,width):
    if name in ('cheek','heel','emboss','station_stripe'):
        verts=[(x,y-104,z) for x,y,z in verts]
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata([Vector(v)*.001 for v in verts],[],faces)
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    ob.parent=body
    mesh.materials.append(mat)
    uv=mesh.uv_layers.new()
    mask=mesh.uv_layers.new(name='wear')
    mesh.uv_layers.active_index=0
    for f in mesh.polygons:
        axis=max(range(3),key=lambda k:abs(f.normal[k]))
        for j in f.loop_indices:
            x,y,z=mesh.vertices[mesh.loops[j].vertex_index].co*1000
            u,v=[(y,z),(x,z),(y,x)][axis]
            coord=(u/180,v/180)
            if mat==olive:
                if axis==0 and x<0 and name=='mantle':
                    coord=((339-y)/160,.495+z/160)
                elif axis==0 and x>0 and name=='cheek':
                    coord=((y+309)/180,.25+z/180)
                else:
                    coord=(u/400,.83+v/640)
            uv.data[j].uv=coord
            mask.data[j].uv=(.11,.96)
    hs.hard_surface_stack(ob,micro_width=width*.001,micro_segments=4, pin=False, angle=23)
    new.append(ob)
    return ob

def skin(name,x,w,outline,mat,b):
    n=len(outline)
    verts=[(a,y,z) for a in (x-w/2,x+w/2) for y,z in outline]
    return form(name,verts,[list(range(n)),list(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],mat,b)

def sweep(name,rings,mat,b):
    profile=[(-.48,1),(.48,1),(.86,.68),(1,.35),(1,-.41),(.72,-.85),(.44,-1),(-.44,-1),(-.72,-.85),(-1,-.41),(-1,.35),(-.86,.68)]
    verts=[(a*w,y,c*w*1.26-1) for y,w in rings for a,c in profile]
    n=len(profile)
    faces=[list(range(n)),list(range(len(verts)-n,len(verts)))]
    for j in range(len(rings)-1):
        for i in range(n):
            a=j*n+i
            k=j*n+(i+1)%n
            faces.append((a,k,k+n,a+n))
    return form(name,verts,faces,mat,b)

sweep('mantle',[(179,20),(190,25),(311,25),(329,21),(336,20)],olive,2)
sweep('binding',[(183,23),(188,26),(193,26)],trim,1)
sweep('lip',[(323,24),(330,22),(336,21)],trim,1)
for s in (-1,1):
    for i in range(8):
        y=203+14*i
        skin('fluting',s*21,5,[(y,12),(y+8,12),(y+11,20),(y+3,20)],ink,1.1)
        skin('moulding',s*21,6,[(y,-13),(y+6,-13),(y+13,-25),(y+7,-25)],trim,1.1)
    skin('cheek',s*10,10,[(-190,7),(-176,13),(-47,13),(-37,6),(-44,-14),(-163,-18),(-189,-11)],olive,3)
    skin('heel',s*9,8,[(-191,10),(-184,9),(-175,-100),(-183,-115),(-190,-113)],trim,2)
    for i in range(5):
        y=-92-i*12
        skin('emboss',s*15,3,[(y,-9),(y+5,-9),(y+9,6),(y+4,6)],trim,1)
skin('station_stripe',-15,2,[(-165,11),(-157,11),(-161,-16),(-169,-16)],band,.7)
bpy.context.view_layer.update()
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type=='VIEW_3D':
        view=area.spaces.active.region_3d
        view.view_distance=1.1
        view.view_location=(0,.12,-.04)
        view.view_rotation=Vector((1,.25,-.2)).to_track_quat('-Z','Y')
bpy.context.preferences.filepaths.save_version=0
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(here/'field07.blend'))
checks={o.name:hs.verdict(hs.shading_audit(o)) for o in new}
print('AUDIT', {k:v for k,v in checks.items() if v},flush=True)
for o in new:
    o.select_set(True)
    mod=o.modifiers.new('Export faces','TRIANGULATE')
    mod.keep_custom_normals=True
bpy.context.view_layer.objects.active=new[0]
bpy.ops.object.convert(target='MESH')
bpy.ops.object.join()
obj=bpy.context.object
assert all(len(f.vertices)==3 for f in obj.data.polygons)
obj.name='_MeshInstance3D_15'
obj.location = pivot
for vertex in obj.data.vertices:
    vertex.co -= pivot
obj.data.update()
parts=[o for o in bpy.context.scene.objects if o.type=='MESH']
bpy.ops.export_scene.gltf(filepath=str(here/'field07.glb'),export_format='GLB',export_tangents=True)
print('TRIS',sum(hs.tri_count(o) for o in parts),flush=True)
bx_review.review(parts,str(here/'checks'),views=('left','right','threequarter','top'),modes=('silhouette','matcap','wire'),res=450)
hs.closeup(obj,(-.025,.235,.0),.054,str(here/'detail.png'),direction=(-1,-.35,.4))


