"""Cook the Woodlands trial from Poly Haven scans. See cove/CREDITS.md.

Usage: python cove_recovery.py EXTERNAL_CACHE
Use the same environment as woodlot.py. The inputs never enter the game.
"""
import json
import shutil
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.spatial.transform import Rotation

from store_verge import read, simplify, normalize
from woodlot import ROOT, fetch, write_glb

OUT = ROOT / "recovery"
GROUND = ["sparse_grass", "forest_leaves_04", "forest_ground_05", "gravel_ground_01",
          "stony_dirt_path", "worn_asphalt", "rock_face_03"]
GRASS = "grass_medium_01"
BLOOM = "dandelion_01"
ROCK = "rock_moss_set_02"


def acquire(cache, key):
    record = cache / (key + ".json")
    fetch(record, "https://api.polyhaven.com/files/" + key)
    files = json.loads(record.read_bytes())
    src = cache / key
    alpha = key in (GRASS, BLOOM)
    for slot in ["Diffuse", "nor_gl", "arm"] + (["Alpha"] if alpha else []):
        size = "2k"
        if slot == "arm" or key == BLOOM:
            size = "1k"
        elif key == ROCK or (key == GRASS and slot in ("Diffuse", "Alpha")):
            size = "4k"
        ext = "png" if slot == "Alpha" else "jpg"
        info = files[slot][size][ext]
        name = slot + "." + ext
        fetch(src / name, info["url"], info["md5"])
        if slot == "Alpha":
            image = Image.open(src / "Diffuse.jpg").convert("RGB")
            mask = Image.open(src / name)
            if mask.mode.startswith("I"):
                mask = Image.fromarray((np.asarray(mask) / 257).round().astype("uint8"))
            image.putalpha(mask.convert("L"))
            image.save(OUT / (key + "_diffuse.png"))
        elif not (alpha and slot == "Diffuse"):
            shutil.copyfile(src / name, OUT / (key + "_" + name.lower()))
    if key in GROUND:
        return
    entry = files["gltf"]["1k"]["gltf"]
    for name, info in [(key + ".gltf", entry), (key + ".bin", entry["include"][key + ".bin"])]:
        fetch(src / name, info["url"], info["md5"])
    doc = json.loads((src / (key + ".gltf")).read_bytes())
    data = (src / (key + ".bin")).read_bytes()
    layers = []
    for node in doc["nodes"]:
        part, = doc["meshes"][node["mesh"]]["primitives"]
        assert not set(node).intersection(("matrix", "rotation"))
        v, n, uv = [read(doc, data, part["attributes"][a]) for a in ("POSITION", "NORMAL", "TEXCOORD_0")]
        faces = read(doc, data, part["indices"]).reshape(-1, 3)
        layers.append((v*node.get("scale", 1.), n, uv, faces))
    return layers


def basal(blades, seed):
    """Individually rooted, arching leaves for a planted patch at foot level."""
    rng = np.random.default_rng(seed)
    pieces = []
    for i in range(13):
        index = rng.choice([0, 2, 6]) if i % 3 == 1 else rng.choice([3, 4, 5])
        if i >= 9:
            index = (7, 10, 7, 9)[i-9]
        v, n, uv, faces = simplify(*blades[index], 80)
        rot = Rotation.from_rotvec([0., rng.uniform(-np.pi, np.pi), 0.])
        offset = np.array([i % 3 - 1, 0., i // 3 - 1]) * .27 + rng.uniform(-.12, .12, 3)
        offset[1] = -.009
        scale = np.array([2.52, 2.28 if index in (0, 2, 6) else 1.43, 2.52]) * rng.uniform(.84, 1.19)
        if i >= 9:
            offset = np.array([(-1)**i, 0., 1. if i < 11 else -1.]) * .167 + rng.uniform(-.06, .06, 3)
            offset[1] = .008
            scale = np.array([2.33, 2.14, 2.33]) * rng.uniform(.85, 1.14)
        pieces.append((rot.apply(v*scale)+offset, normalize(rot.apply(n/scale)+[0, .63, 0]), uv, faces))
    return combine(pieces)


def combine(patches):
    offsets = np.cumsum([0] + [len(p[0]) for p in patches])
    return [(GRASS, *(np.vstack(col) for col in list(zip(*patches))[:3]),
             np.vstack([p[3]+offset for p, offset in zip(patches, offsets)]))]


def sward(blades, seed, distant=False):
    """Warp whole scanned tillers over two bends, keeping their roots spread.
    Add complete upright stems and flower heads through the shorter mat.
    Below the switchover use the same photographs at a lower spatial frequency.
    """
    rng = np.random.default_rng(seed)
    patches = []
    tufts = [(.191, .756, .485, .883), (.595, .751, .785, .855),
             (.032, .877, .191, .995), (.254, .891, .485, .995), (.588, .878, .789, .995)]
    for i in range(5 if distant else 9):
        root = rng.uniform(-.34, .34, 3)
        root[1] = -.027
        yaw = rng.random() * np.pi
        for a in [yaw, yaw + rng.uniform(1.12, 1.94)]:
            u, top, right, bottom = tufts[rng.integers(5)]
            width = rng.uniform(.33, .62) * (1.67 if distant else 1)
            h = width * (bottom-top) / (right-u) * rng.uniform(.92, 1.43)
            across = np.array([np.cos(a), 0., np.sin(a)])
            front = np.cross(across, [0, 1, 0])
            lean = rng.uniform(-.46, .46)
            v, n, uv, ids = [], [], [], []
            steps = 1 if distant else 3
            for j in range(steps+1):
                t = j/steps
                for sign in (-1, 1):
                    v.append(root + across*width*sign*.5 + front*h*t*t*lean + [0, h*t, 0])
                    n.append([0, 1, 0] + sign*.29*across + t*lean*front)
                    uv.append([u if sign == -1 else right, bottom+(top-bottom)*t])
                if j:
                    ids.extend((j-1)*2 + np.array([[0, 1, 2], [1, 3, 2]]))
            patches.append((np.array(v), normalize(n), np.array(uv), np.array(ids)))
    if not distant:
        for i in range(1 + seed % 3):
            v, n, uv, faces = simplify(*blades[3 + (seed+i) % 3], 82)
            rot = Rotation.from_rotvec([0, rng.uniform(-np.pi, np.pi), 0])
            point = [rng.uniform(-.28, .28), -.017, rng.uniform(-.28, .28)]
            patches.append((rot.apply(v)*[1.18, 1.99, 1.18]+point,
                            normalize(rot.apply(n)+[0, 1.7, 0]), uv, faces))
    return combine(patches)


def thicket():
    """Reassemble the canopy kit's serrate shoots on a low coppice stool."""
    rng = np.random.default_rng(507)
    verts, normals, uv, faces = [], [], [], []

    def panel(base, end, across, width, quadrant):
        first = len(verts)
        u, v = (quadrant % 2) * .5, (quadrant // 2) * .5
        for i, pos in enumerate([base, (base+end)*.5+[0,.045,0], end]):
            for side in (-1, 1):
                verts.append(pos + side*across*width)
                normals.append(normalize(pos+[0.,.37,0.] + across*.28*side))
                uv.append([u+.25+side*.247, v+.497-i*.247])
        for j in [0,2]:
            faces.extend(np.array([[0,1,2],[2,1,3]])+first+j)

    for i in range(13):
        a = i*2.4
        forward = np.array([np.sin(a), 0., np.cos(a)])
        side = np.cross(forward, [0.,1.,0.])
        stem = np.array([0.,-.07,0.]) + forward*rng.uniform(.02,.13)
        top = stem + forward*rng.uniform(.16,.55) + [0.,rng.uniform(.44,1.07),0.]
        for j in range(7):
            t = 1. if j == 6 else .08 + j*.14 + rng.uniform(-.06,.06)
            pos = stem + (top-stem)*t
            length = rng.uniform(.232, .417)
            angle = (-1)**j * rng.uniform(.12,1.85)
            direction = normalize(forward*np.cos(angle)+side*np.sin(angle)+[0.,rng.uniform(-.42,.72)+t*.83,0.])
            across = normalize(np.cross(direction, [0.,1.,0.])+[0,rng.uniform(-.81,.81),0])
            panel(pos,pos+length*direction,across,length*rng.uniform(.36,.49),rng.integers(4))
        # Tapered basal cane in the brown petiole region of the same atlas.
        for axis in [forward,side]:
            first = len(verts)
            for k, point in enumerate([stem,top]):
                for sign in (-1,1):
                    verts.append(point+axis*sign*(.008 if k==0 else .002))
                    normals.append(normalize(forward+[0.,.42,0.]))
                    uv.append([.25+.001*sign,.498-.003*k])
            faces.extend(np.array([[0,1,2],[1,3,2]])+first)
    return [("serrate", *(np.array(a) for a in [verts,normals,uv,faces]))]


def bake(cache):
    OUT.mkdir(parents=True, exist_ok=True)
    for key in GROUND:
        acquire(cache, key)
    blades, bloom, ledge = [acquire(cache, key) for key in (GRASS, BLOOM, ROCK)]
    groups = {"pasture"+str(i): sward(blades, 96+i) for i in range(3)}
    groups.update({"basal"+str(i): basal(blades, 96+i) for i in range(3)})
    groups["pasture_far"] = sward(blades, 99, True)
    groups["edge_brush"] = thicket()
    groups["bloom"] = [(BLOOM, *simplify(*bloom[0], 560))]
    for i, mesh in enumerate(ledge):
        groups["talus"+str(i)] = [(ROCK, *simplify(*mesh, 3700))]
    groups["scree"] = [(ROCK, *simplify(*ledge[1], 72))]
    write_glb(groups, OUT / "understory.glb")


if __name__ == "__main__":
    bake(Path(sys.argv[1]))
