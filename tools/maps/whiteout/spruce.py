"""Rebuild the wind-exposed conifer kit and all eight bearings per stem.

blender -b --factory-startup --python-exit-code 1 -P tools/maps/whiteout/spruce.py
Uses the existing Woodlands CC0 scans and canopy rasterizer. No network requests.
"""
from math import sin, cos, pi, tau
from pathlib import Path
import sys

import bpy
import numpy as np
from PIL import Image
from mathutils import Vector

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "woodlands"))
from cove_canopy import Tree, UP, along, heading, raster

PROJECT = Path(__file__).resolve().parents[3]
COVE = PROJECT / "assets/terrain/cove"
OUT = PROJECT / "assets/terrain/whiteout/treeline"
CACHE = PROJECT / ".godot/borealis-ground"


class Spruce(Tree):
    """Co-dominant spruce, sheltered fir, young loaded leader and snapped snag."""

    def __init__(self, name, seed):
        super().__init__(name, seed, "pine", "needles")

    def pillow(self, twig, span, angle):
        # A snow mantle follows the limb between its last two forks. A lower
        # crease returns into the needles and the end sags clear of the leader.
        rand = self.range
        axis = heading(angle)
        side = axis.cross(UP).normalized()
        width = self.range(.20, .38) * min(1., span)
        start, stop = rand(.14, .48), rand(.81, 1.14)
        height = width * rand(.34, .65)
        for i, t in enumerate([0., .18, .43, .7, .86, 1.]):
            s = min(1., start + (stop-start)*t)
            center = along(twig, s) + UP*(height*.48 + rand(-.042, .034))
            center += side * rand(-.044,.047)
            section = (.05 if i in (0,5) else rand(.67, 1.27)) * sin(.12 + t*2.9)**.31
            stem = len(self.verts)
            for k in range(7):
                a = k * tau/7
                edge = side * (sin(a)*width)
                offset = edge + UP * height * cos(a)
                self.verts.append(center + section * offset * rand(.83,1.15))
                self.normals.append((side * sin(a) + UP * cos(a)*1.37 + axis*(t-.5)).normalized())
                if i:
                    m, n = stem+k, stem+(k+1)%7
                    u = k/7
                    self.face((m-7,n-7,n,m), ((u, t-.2),(u+.14, t-.2),(u+.14,t),(u,t)), 2)

    def grow(self, height, base, span, count, density, bend, loading):
        rand = self.range
        trunk = self.trunk(height, .194, bend)
        windward = heading(rand(0.,tau))
        for j in range(count):
            t = (j + rand(.03,.97))/count
            level = base + (1.-base)*t
            start = along(trunk, level)
            angle = j*2.39996 + rand(-.6,.6)
            exposed = max(0., windward.dot(heading(angle)))
            bearing = angle + rand(-.12,.12)
            length = (span * (1.-t**1.41) + .21)*rand(.54,1.18)*(1.-.34*exposed)
            fall = rand(-.44,.05) + t*.45
            twig = [start]
            for i in range(1,6):
                f = i*.2
                arc = fall*f - .19*sin(pi*f)
                twig.append(start + length*(heading(bearing+rand(-.07,.07))*f + UP*arc))
            self.wood(twig, [.051,.038,.027,.018,.012,.006],5)
            if density==0:
                stub = along(twig,.61)
                self.wood([stub, stub + heading(angle+1.08)*.23 + UP*.14], [.016,.006],4)
                continue
            for i in range(density):
                s = .17+.79*(i+rand(.06,.97))/density
                side = (-1)**i
                target = heading(angle+side*rand(.41,1.12))
                axis = target + UP*rand(-.72,.27)
                root = along(twig,s)
                size = rand(.78,1.32)*(1.-.44*t*t)*(1.-.19*exposed)
                self.spray(root,axis,size,True)
                self.spray(root,axis+heading(angle)*.86+UP*rand(.18,.81),size*.84,True)
            self.spray(twig[-1],heading(angle)+UP*.39,rand(.45,.96),True)
            if rand(0.,1.)<loading*(1.-.54*exposed):
                self.pillow(twig,length,angle)
        if density:
            for i in range(10):
                self.spray(trunk[-1],heading(i*2.4)+UP*rand(.37,2.),rand(.42,.78))

    def export(self):
        # The parent builds all the transported bark frames and tuft normals.
        super().export()
        mesh = bpy.data.objects[self.name].data
        mesh.materials.append(bpy.data.materials.get("load") or bpy.data.materials.new("load"))
        for face, slot in zip(mesh.polygons,self.slots):
            face.material_index = slot

    def atlas(self):
        verts = np.array(self.verts)
        radius = np.linalg.norm(verts[:, :2],axis=1).max()+.09
        height = verts[:,2].max()+.08
        # The white cap mask and the bearing normals follow the exact branch
        # envelope. Dynamic snow on exposed needles stays in the shader.
        maps = [np.asarray(Image.open(f).convert("RGBA")) for f in
                [COVE/"pine.jpg", COVE/"canopy/needles_Diffuse.png"]]
        maps.append(np.full((2,2,4),255,dtype=np.uint8))
        name = self.name + "_far"
        sheet = Image.new("RGBA",(1536,768))
        normal = Image.new("RGB",(768,384))
        # The rasterizer expects a populated surface for each slot.
        for i in range(8):
            colour, field = raster(self,tau*i/8,radius,height,maps[:max(self.slots)+1])
            sheet.paste(colour,(i%4*384,i//4*384))
            normal.paste(field,(i%4*192,i//4*192))
        sheet.save(OUT/(name+".png"))
        normal.save(OUT/(name+"_field.jpg"),quality=94,subsampling=0)
        plane = Tree(name,0,name,"needles")
        plane.verts = [(-radius,0,0),(radius,0,0),(radius,0,height),(-radius,0,height)]
        plane.normals = [(0,-1,0)]*4
        plane.face((0,1,2,3),((0,0),(1,0),(1,1),(0,1)))
        plane.export()


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    OUT.mkdir(parents=True,exist_ok=True)
    CACHE.mkdir(parents=True,exist_ok=True)
    for name, seed, spec in [
        ("spruce",4177,(11.5,.272,2.72,68,10,.53,.74)),
        ("subalpine",8412,(15.2,.411,2.67,57,9,.45,.47)),
        ("fir",2917,(8.2,.207,2.05,51,9,.32,.81)),
        ("snag",583,(9.6,.38,1.76,29,0,.52,0.)),
        ("krummholz",1922,(6.5,.165,2.72,25,5,.93,.53)),
    ]:
        tree = Spruce(name,seed)
        tree.grow(*spec)
        tree.export()
        if name!="krummholz":
            tree.atlas()
    bpy.ops.wm.save_as_mainfile(filepath=str(CACHE/"treeline.blend"))
    bpy.ops.export_scene.gltf(filepath=str(OUT/"treeline.glb"),export_format="GLB",
                              export_normals=True,export_animations=False)


if __name__=="__main__":
    main()
