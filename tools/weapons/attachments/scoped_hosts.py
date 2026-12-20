"""Export optional display scenes for hosts with iron sights baked into Body.
Masks are authored against the particular source meshes. Refuse different
topology so an updated asset cannot silently lose unrelated faces.
"""
import json
from pathlib import Path
import struct

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial.transform import Rotation

ROOT = Path("assets/weapons")
# Connected shells in the source artwork, ordered by first welded position.
MASKS = {
    "ak47/ak47_split": {"Body_Geometry": (36, [15, 17, 20])},
    "vektor_m45/vektor_m45_split": {"Body": (67, [24, 50, 57])},
    "attachments/ak47/zenit_ak47": {
        "Artwork_barrel": (26, [11, 18, 22]),
        "Artwork_receiver": (63, [17, 29, 35]),
    },
    "shotgun/shotgun": {"Body": (32, [31])},
    "rem700/rem700_split": {"Body": (7, [])},  # Stock fragments removed from the guard.
}


def export(stem, masks):
    src = ROOT/(stem+".glb")
    raw = src.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20+size])
    buf = bytearray(raw[28+size:])

    def array(index):
        acc = doc["accessors"][index]
        view = doc["bufferViews"][acc["bufferView"]]
        assert not view.get("byteStride")
        dtype = {5126:"<f4", 5123:"<u2", 5125:"<u4"}[acc["componentType"]]
        n = acc["count"] * (3 if acc["type"]=="VEC3" else 1)
        start = view.get("byteOffset",0)+acc.get("byteOffset",0)
        return np.frombuffer(buf, dtype, n, start).reshape(-1,3)

    def transform(index, points):
        node = doc["nodes"][index]
        rot = Rotation.from_quat(node.get("rotation",[0,0,0,1]))
        out = rot.apply(points*node.get("scale",1))+node.get("translation",0)
        for i,parent in enumerate(doc["nodes"]):
            if index in parent.get("children",[]):
                return transform(i,out)
        return out

    for name,(expected, remove) in masks.items():
        i = next(i for i,n in enumerate(doc["nodes"]) if n["name"]==name)
        prim, = doc["meshes"][doc["nodes"][i]["mesh"]]["primitives"]
        pos = array(prim["attributes"]["POSITION"])
        indices = array(prim["indices"])
        points = transform(i,pos)*1000
        _, welded = np.unique(np.round(points[indices].reshape(-1,3),3),axis=0,return_inverse=True)
        edges = welded.reshape(-1,3)
        graph = coo_matrix((np.ones(edges.size),(edges.flatten(),np.roll(edges,1,axis=1).flatten())))
        count, labels = connected_components(graph,directed=False)
        assert count==expected, (stem,name,count)
        # The lower band shares a shell with the front silhouette. Keep the
        # band across the gap between the two adjacent pieces of host art.
        if name in ("Body_Geometry","Artwork_barrel"):
            shell = 14 if name=="Body_Geometry" else 8
            ids = np.unique(indices[labels[edges[:,0]]==shell])
            world = points[ids].copy()
            world[:,1] = np.minimum(world[:,1],100.0)+np.maximum(world[:,1]-100,0)*.035
            axes = transform(i,np.eye(3))-transform(i,np.zeros(3))
            pos[ids] = (world*.001-transform(i,np.zeros(3))) @ np.linalg.inv(axes)
            attr = doc["accessors"][prim["attributes"]["POSITION"]]
            attr.update(min=pos.min(0).tolist(),max=pos.max(0).tolist())
        if remove:
            keep = ~np.isin(labels[edges[:,0]],remove)
        else:
            # The Lodge art joins the small top silhouette to a single island.
            keep = ~np.any((points[indices,0]>650)&(points[indices,1]>8.6),axis=1)
        kept = indices[keep]
        assert 0 < len(kept) < len(indices)
        indices[:len(kept)] = kept
        acc = doc["accessors"][prim["indices"]]
        acc["count"] = kept.size
        if "min" in acc:
            acc.update(min=[int(kept.min())],max=[int(kept.max())])
    header = json.dumps(doc,separators=(",",":")).encode()
    header += b" "*(-len(header)%4)
    target = src.with_name(src.stem+"_scoped.glb")
    target.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(header)+len(buf),len(header),b"JSON")+
                       header+struct.pack("<I4s",len(buf),b"BIN\0")+buf)


if __name__=="__main__":
    for stem,masks in MASKS.items():
        export(stem,masks)
