"""Discrete ordinate transport over the actual store mesh. Run inside Blender."""
import bpy, math, json, ast, os
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np

out=Path("../transport")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.abspath("market.glb"))
slots=json.loads(Path("slots.json").read_text())
scene=bpy.context.scene
for obj in list(scene.objects):
    if obj.type!="MESH" or all(any(k in slots[m.material.name].get("shader","") for k in ("glazing","city_ground","residue")) for m in obj.material_slots):
        bpy.data.objects.remove(obj,do_unlink=True)
bpy.ops.object.select_all(action="SELECT")
bpy.context.view_layer.objects.active=next(iter(scene.objects))
bpy.ops.object.join()
obj=bpy.context.object
bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
tree=BVHTree.FromObject(obj,bpy.context.evaluated_depsgraph_get())
materials=np.empty(len(obj.data.polygons),np.int32)
obj.data.polygons.foreach_get("material_index",materials)
albedos=[]
for slot in obj.material_slots:
    rec=slots[slot.material.name]
    tone=next((rec[k] for k in ["tone","enamel","base_color","tint"] if k in rec),None)
    color=np.array(ast.literal_eval(tone)[:3])**2.2 if tone else np.ones(3)*.52
    albedos.append(np.clip(color*.55,.045,.72))
albedos=np.array(albedos,np.float32)
# Local axes are store x, distance from front and height.
dims=np.array([36,25,9])
base=np.array([-7.2,0.,0.])
N=192
rng=np.random.default_rng(715)
i=np.arange(N)
z=1-(2*i+1)/N
angle=i*math.pi*(3-math.sqrt(5))
r=np.sqrt(1-z*z)
dirs=np.column_stack([r*np.cos(angle),r*np.sin(angle),z]).astype('f')
axes=np.vstack([np.eye(3),-np.eye(3)]).astype('f')
cos=np.maximum(0,dirs@axes.T)
weights=cos/cos.sum(0)
cones=cos**8
cones/=cones.sum(0)
rays=list(map(Vector,dirs))
count=int(dims.prod())
distance=np.full((count,N),25.,dtype='f')
normal=np.zeros((count,N,3),dtype='f')
mat=np.zeros((count,N),np.int32)
pos=(np.indices(tuple(dims[::-1])).reshape(3,-1).T[:,::-1]+.5)*.4+base
for k,p in enumerate(pos):
    origin=Vector(p)
    for j,ray in enumerate(rays):
        hit,n,face,d=tree.ray_cast(origin,ray,24.)
        if hit is None: continue
        distance[k,j]=d
        normal[k,j]=n if n.dot(ray)<0 else -n
        mat[k,j]=materials[face]
    if k%1500==0:print("RAYS",k,flush=True)
# The visible exterior is a boundary, including lower-hemisphere street return.
q=pos[:,None,:]+distance[:,:,None]*dirs
outside=(distance>24.)|(q[:,:,1]<-.14)|(q[:,:,0]>7.23)|(q[:,:,0]<-7.23)|(q[:,:,1]>15.6)
sky=np.where(outside,np.where(dirs[None,:,2]>0,1.,.22),0.).astype('f')
# Cache the incident direction at each first hit. Truncate paths outside the grid.
idx=np.floor((q+.21*normal-base)/.4).astype(np.int32)
valid=((idx>=0)&(idx<dims)).all(2)&~outside
idx=np.clip(idx,0,dims-1)
cell=(idx[:,:,2]*dims[1]+idx[:,:,1])*dims[0]+idx[:,:,0]
face=np.where(normal<0,3,0)+np.arange(3)
direction=normal**2
reflectance=albedos[mat]*valid[:,:,None]
direct=sky[:,:,None]*np.array([.65,.78,1.],dtype='f')
light=direct.copy()
def integrate(incoming, basis):
    return (incoming.transpose(0,2,1)@basis).transpose(0,2,1)
for bounce in range(3):
    irr=integrate(light,weights)
    back=np.zeros_like(light)
    for axis in range(3):
        back+=irr[cell,face[:,:,axis]]*direction[:,:,axis,None]
    light=direct+reflectance*back
    print("BOUNCE",bounce+1,light.mean(),flush=True)
diffuse=integrate(light,weights)
visible=integrate(direct,weights)
reflection=integrate(light,cones)
clearance=(1-np.exp(-distance/1.2))@cones
# Pack three six-lobe fields as adjacent 3D slabs, alpha carries cone clearance.
fields=np.stack([diffuse,visible,reflection],axis=1)
rgba=np.concatenate([fields,np.broadcast_to(clearance[:,None,:,None],(*fields.shape[:3],1))],axis=-1)
packed=rgba.reshape(9,25,36,18,4).transpose(0,1,3,2,4)
packed.astype("<f2").tofile(out/"field.bin")
print('FIELD',packed.shape,np.percentile(diffuse,[0,10,50,90,100]),np.mean(diffuse,(0,1)))
