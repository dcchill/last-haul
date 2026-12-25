"""Bake the overhead crowns from the five current Woodlands source trees.

Run with Blender's Python from the repository root:
blender -b --factory-startup -P tools/maps/woodlands/aerial_canopy.py
The original tree meshes, horizontal-bearing impostors and scans are retained.
"""
from pathlib import Path
import sys
import json

import numpy as np
from PIL import Image

sys.path.insert(0,str(Path(__file__).resolve().parent))
from cove_canopy import Tree, ROUGH, PLATED, raster, DEST

trees = [
    Tree("ridge_hardwood",2833,ROUGH,"serrate"),
    Tree("hemlock",1278,PLATED,"needles"),
    Tree("forked_maple",6018,PLATED,"palmate"),
    Tree("pasture_hardwood",1861,ROUGH,"serrate"),
    Tree("pasture_maple",3312,PLATED,"palmate"),
]
trees[0].broadleaf(12.28,2.48,.46,.72)
trees[1].hemlock()
trees[2].broadleaf(10.05,2.31,.426,1.19)
trees[3].broadleaf(9.53,3.32,.379,.62)
trees[4].broadleaf(7.68,2.35,.326,1.12)
sizes={}
for tree in trees:
    vertices=np.array(tree.verts)
    radius=np.linalg.norm(vertices[:,:2],axis=1).max()+.15
    height=vertices[:,2].max()+.08
    maps=[np.asarray(Image.open(DEST/(key+ext)).convert("RGBA"))
          for key,ext in [(tree.bark,"_Diffuse.jpg"),(tree.leaf,"_Diffuse.png")]]
    color,_=raster(tree,0,radius,height,maps,top=True)
    color.save(DEST/(tree.name+"_top.png"))
    sizes[tree.name]=[round(float(radius)*2,4),round(float(height)*.78,4)]
    print(tree.name,sizes[tree.name],flush=True)
(DEST/"aerial_sizes.json").write_text(json.dumps(sizes,indent=2)+"\n")
