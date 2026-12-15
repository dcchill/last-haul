"""Woodlands native geometry. Blender background mode, Godot metres, +Z front.
Meshes stay separate at reuse, culling and assembly boundaries. UVs run along
a formed part, not a projection from the building or the camera.
"""
from collections import defaultdict
from functools import lru_cache
from math import atan2, cos, sin, pi, tau, sqrt
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector as V, Matrix

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / 'assets/terrain/cove'
X, Y, Z = V((1,0,0)), V((0,1,0)), V((0,0,1))
I = Matrix.Identity(3)
SIDES = (-1,1)
groups = defaultdict(list)
current = None
rx = lambda a: Matrix.Rotation(a,3,X)
ry = lambda a: Matrix.Rotation(a,3,Y)
rz = lambda a: Matrix.Rotation(a,3,Z)


def group(name):
    global current
    current = name


def part(mat, points, faces, uvs=None, local=None):
    points = [V(p) for p in points]
    if uvs is None:
        vertices = local if local is not None else points
        dims = [max(c)-min(c) for c in zip(*vertices)]
        offset = points[0]
        uvs = []
        for f in faces:
            a,b,c = [vertices[i] for i in f[:3]]
            n = (b-a).cross(c-a)
            axes = [0,1,2]
            axes.remove(max(axes,key=lambda i:abs(n[i])))
            u,v = sorted(axes,key=lambda i:-dims[i])
            uvs.append([(vertices[i][u]+offset.x,vertices[i][v]+offset.z) for i in f])
    groups[current].append((mat,points,faces,uvs))


@lru_cache(None)
def billet(size, edge, steps):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm,size=1)
    bmesh.ops.scale(bm,vec=size,verts=list(bm.verts))
    if edge:
        bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(edge,min(size)*.43),
                        segments=steps,profile=.5,affect="EDGES")
    bm.verts.index_update()
    pts = [v.co.copy() for v in bm.verts]
    faces = [[v.index for v in f.verts] for f in bm.faces]
    bm.free()
    return pts,faces


def box(m,p,size,e=.003,R=I,steps=None):
    pts,faces = billet(tuple(size),e,steps or (3 if e>.036 else (2 if e>.006 else 1)))
    part(m,[V(p)+R@v for v in pts],faces,local=pts)


def beam(m,a,b,w,d,e=.003):
    a,b = V(a),V(b)
    box(m,(a+b)/2,(w,(b-a).length,d),e,Y.rotation_difference(b-a).to_matrix())


def bridge(m,loops,caps=True,uv=None):
    """Corresponding CCW cross sections, increasing along their normal."""
    n = len(loops[0])
    faces,tex = [],[]
    for j in range(len(loops)-1):
        for i in range(n):
            k,l = j*n+i,j*n+(i+1)%n
            faces.append((k,l,l+n,k+n))
            if uv:
                tex.append([uv(i,j),uv(i+1,j),uv(i+1,j+1),uv(i,j+1)])
    if caps:
        faces += [list(reversed(range(n))),list(range(n*(len(loops)-1),n*len(loops)))]
    part(m,[p for loop in loops for p in loop],faces,tex or None)


def section(m,outline,p,depth,R=I):
    area = sum(x*y2-x2*y for (x,y),(x2,y2) in zip(outline,outline[1:]+outline[:1]))
    if area<0:
        outline = outline[::-1]
    bridge(m,[[V(p)+R@V((x,y,s*depth/2)) for x,y in outline] for s in SIDES])


def lathe(m,a,axis,profile,n=24,caps=True):
    """(axial distance, radius) stations. Reentrant profiles give hollow rims."""
    axis = V(axis).normalized()
    u = axis.orthogonal().normalized()
    v = axis.cross(u)
    dirs = [cos(i*tau/n)*u+sin(i*tau/n)*v for i in range(n)]
    rings = [[V(a)+axis*d+r*unit for unit in dirs] for d,r in profile]
    bridge(m,rings,caps)


def rod(m,a,b,r,n=16,tip=None):
    axis = V(b)-V(a)
    lathe(m,a,axis,[(0,r),(axis.length,tip if tip is not None else r)],n)


def sweep(m,pts,r,n=10,closed=False):
    pts = list(map(V,pts))
    loops = []
    for i,p in enumerate(pts):
        start = pts[i-1] if i or closed else p
        end = pts[(i+1)%len(pts)] if closed or i+1<len(pts) else p
        axis = (end-start).normalized()
        if not i:
            u = axis.orthogonal().normalized()
        else:
            u = last.rotation_difference(axis)@u
        v = axis.cross(u)
        loops.append([p+r*(u*cos(j*tau/n)+v*sin(j*tau/n)) for j in range(n)])
        last = axis
    bridge(m,loops+[loops[0]] if closed else loops,not closed)


def bend(m,points,r,radius=.04,n=10):
    curve = [V(points[0])]
    for a,b,c in zip(points,points[1:],points[2:]):
        l,h = V(a)-V(b),V(c)-V(b)
        t = min(radius,l.length*.47,h.length*.47)
        for i in range(6):
            f = i/5
            curve.append(V(b)+t*(l.normalized()*(1-f)**2+h.normalized()*f*f))
    sweep(m,curve+[V(points[-1])],r,n)


def ring(m,p,axis,r,wire,n=28):
    lathe(m,p,axis,[(sin(a*pi/4)*wire,r+cos(a*pi/4)*wire) for a in range(9)],n,False)


def badge(index,p,w,h,R=I):
    u,v = (index%4)/4,1-(index//4+1)/8
    part("transfer",[V(p)+R@V((x*w/2,y*h/2,0)) for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]],
         [(0,1,2,3)],[[(u+.003,v+.003),(u+.247,v+.003),(u+.247,v+.122),(u+.003,v+.122)]])


def save(filename):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name,items in groups.items():
        verts,faces,uvs,slots = [],[],[],[]
        for mat,points,polys,uv in items:
            faces.extend([[i+len(verts) for i in f] for f in polys])
            verts.extend((p.x,-p.z,p.y) for p in points)
            slots.extend([mat]*len(polys))
            uvs.extend(pair for row in uv for pair in row)
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(verts,[],faces)
        materials = list(dict.fromkeys(slots))
        for mat in materials:
            mesh.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
        for poly,key in zip(mesh.polygons,slots):
            poly.material_index = materials.index(key)
        layer = mesh.uv_layers.new()
        for loop,uv in zip(layer.data,uvs):
            loop.uv = uv
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.triangulate(bm,faces=list(bm.faces))
        bm.normal_update()
        for e in bm.edges:
            e.smooth = e.calc_face_angle(pi)<.71
        for f in bm.faces:
            f.smooth = True
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        if mesh.validate(verbose=True):
            raise ValueError(name)
        obj = bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(obj)
        mod = obj.modifiers.new('Rolled edges','WEIGHTED_NORMAL')
        mod.keep_sharp = True
        mod.weight = 36
        print("WOODLANDS",name,len(mesh.polygons),len(materials))
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=str(OUT/filename),export_format='GLB',
                              export_apply=True,export_tangents=True,export_cameras=False,export_lights=False)
