"""Round selected faceted profiles without disturbing the painted atlas or seams.

Use a pristine pre-pass assets/weapons tree under SOURCE and an external OUTPUT.
The angular tests are specific to these reviewed shapes. Work in model space.
"""
import json
from pathlib import Path
import struct
import sys

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from fidelity_audit import accessor

# Mesh, XY center in art units, lower and upper profile radii, optional material.
# Exclude squared panels, clamp arms, rail teeth and deliberately flat insets.
CANS = [("Dark end finish", 0,0,3,7)]
PROFILES = {
    "supp_compact": CANS + [("Compact can",0,0,9,20.5), ("Rear grip band",0,0,11,20)],
    "supp_precision": CANS + [("Recessed front rim",0,0,9,16), ("Tapered precision shell",0,0,10,21)],
    "supp_oilcan": CANS + [("Rolled seam band",0,0,10,27), ("Stamped salvaged body",0,0,7,27.5)],
    "suppressor": [("Suppressor",0,0,6,17.25)],
    "compensator": CANS + [("Tapered dark shell",0,0,7,13.2)],
    "flash_hider": [("FlashHider",0,92,5,12)],
    "light_high": [("Front trim",13,3,10,20),("Handlamp shell",13,3,9,19.5),
                   ("Reflector cover",13,3,6,12.5)],
    "light_improvised": [("Handlamp shell",13,3,9,20.5),("Reflector cover",13,3,6,12.5),
                          ("Wrap band",13,3,8,15)],
    "laser_light": [("Lamp collar",19,0,7,12.5),("Lamp glass",19,0,5,8.5),
                    ("Small front window",1,3,2.5,4.5)],
    "ir_module": [("Dark sensor face.001",19,0,3.5,6.4),("Dark sensor face",4,0,2,4.2)],
    "barrel_145": [("Barrel",0,92,5,9.9,"Metal"),("FlashHider",0,92,5,12)],
    "barrel_20": [("Barrel",0,92,5,9.9,"Metal"),("FlashHider",0,92,5,12)],
    "handguard_m16": [("DeltaRing",0,92,16,30),("HandguardCap",0,92,16,25.5)],
    "handguard_ris": [("DeltaRing",0,92,16,26)],
    "carry_handle": [("RearAperture",0,172,6.8,10)],
    "grip_folding": [("Grip",0,-20,9,12,"Attachment | Polymer")],
}


def refine(attrs, faces, profile, blocked=None):
    xy=np.array(profile[1:3],dtype=float)
    v=attrs["POSITION"].astype(float)*1000
    radial=v[:,:2]-xy
    radius=np.linalg.norm(radial,axis=1)
    directions=radial/np.maximum(radius[:,None],1.e-8)
    edges=np.stack((faces,np.roll(faces,-1,axis=1)),axis=2).reshape(-1,2)
    edges,inv=np.unique(np.sort(edges,axis=1),axis=0,return_inverse=True)
    a,b=edges.T
    cos_theta=(directions[a]*directions[b]).sum(axis=1)
    # Interpolate curves across both sides of a UV or normal split. No welding.
    valid=((np.minimum(radius[a],radius[b])>=profile[3]) &
           (np.maximum(radius[a],radius[b])<=profile[4]) &
           (abs(radius[a]-radius[b])<.38) & (cos_theta<.975) & (cos_theta>.72))
    # Treat every copy across hard normals and UV seams as one edge.
    _,position_id=np.unique(v.round(4),axis=0,return_inverse=True)
    geom=np.sort(position_id[edges],axis=1)
    edge_id=geom[:,0]*len(v)+geom[:,1]
    if blocked is not None:
        valid &= ~np.isin(edge_id,blocked)
    if not valid.any():
        return attrs,faces
    slots=np.full(len(edges),-1,dtype=int)
    slots[valid]=np.arange(valid.sum())+len(v)
    mid=slots[inv].reshape(-1,3)
    a,b=edges[valid].T
    d=directions[a]+directions[b]
    correction=d/np.linalg.norm(d,axis=1)[:,None]*((radius[a]+radius[b])*.5)[:,None]
    pos=(v[a]+v[b])*.5
    pos[:,:2]=xy+correction
    result={}
    for label,x in attrs.items():
        y=(x[a]+x[b])*.5
        if label=="POSITION":
            y=pos*.001
        if label=="NORMAL":
            y/=np.maximum(np.linalg.norm(y,axis=1)[:,None],1.e-8)
        result[label]=np.concatenate((x,y.astype(x.dtype)))
    # Split the incident triangles conformingly, including the other side of
    # a hard edge. For a two-edge split choose the shorter interior diagonal.
    out=[]
    xyz=result["POSITION"]
    for face,indices in zip(faces,mid):
        indices=list(indices)
        count=sum(i>=0 for i in indices)
        if count==0:
            out.append(face)
            continue
        s=next((j for j in range(3) if indices[j]>=0 and indices[j-1]<0),0)
        x,y,z=[int(face[(s+j)%3]) for j in range(3)]
        p,q,r=[indices[(s+j)%3] for j in range(3)]
        if count==1:
            out.extend([(x,p,z),(p,y,z)])
        elif count==2:
            out.append((p,y,q))
            if np.linalg.norm(xyz[x]-xyz[q])<np.linalg.norm(xyz[p]-xyz[z]):
                out.extend([(x,p,q),(x,q,z)])
            else:
                out.extend([(x,p,z),(p,q,z)])
        else:
            out.extend([(x,p,r),(p,y,q),(r,q,z),(p,q,r)])
    out=np.asarray(out,dtype=faces.dtype)
    # Reject an entire edge neighbourhood when a sliver turns inside-out,
    # normals oppose the new face, or a UV swatch would be subdivided.
    parent=np.repeat(np.arange(len(faces)),1+(mid>=0).sum(1))
    x,y,z=v[faces].transpose(1,0,2)
    before=np.cross(y-x,z-x)
    x,y,z=(xyz[out].astype(float)*1000).transpose(1,0,2)
    after=np.cross(y-x,z-x)
    normals=result["NORMAL"][out].mean(1)
    u,w,t=attrs["TEXCOORD_0"][faces].transpose(1,0,2)
    area=np.abs(np.linalg.det(np.stack([w-u,t-u],axis=-1)))
    fail=(((after*before[parent]).sum(1)<=0) | ((after*normals).sum(1)<=0)
          | (area[parent]<1e-11) | (np.linalg.norm(after,axis=1)<1e-6))
    reject=np.unique(edge_id[inv].reshape(-1,3)[np.unique(parent[fail])])
    reject=np.intersect1d(reject,edge_id[valid])
    if len(reject):
        return refine(attrs,faces,profile,reject if blocked is None else np.union1d(blocked,reject))
    return result,out


def rebuild(src,dst,key):
    raw=src.read_bytes()
    size=struct.unpack_from("<I",raw,12)[0]
    doc=json.loads(raw[20:20+size])
    if doc["asset"].get("extras",{}).get("rounded"):
        raise ValueError(f"Use the original backup for {src}")
    buf=raw[28+size:]
    updated={}
    count=0
    for m in doc["meshes"]:
        for h in m["primitives"]:
            label=doc["materials"][h["material"]]["name"]
            profile=next((p for p in PROFILES[key] if m["name"].startswith(p[0])
                          and (len(p)==5 or label==p[5])),None)
            if profile is None:
                continue
            attrs={k:accessor(doc,buf,i) for k,i in h["attributes"].items()}
            faces=accessor(doc,buf,h["indices"]).reshape(-1,3)
            after,idx=refine(attrs,faces,profile)
            if len(idx)==len(faces):
                continue
            assert len(after["POSITION"]) < 65536
            count+=len(idx)-len(faces)
            updated[h["indices"]]=idx.reshape(-1,1)
            for k,i in h["attributes"].items():
                updated[i]=after[k]
    if not count:
        return
    body=bytearray()
    assert len(doc["accessors"])==len(doc["bufferViews"])
    for i,acc in enumerate(doc["accessors"]):
        view=doc["bufferViews"][acc["bufferView"]]
        assert "byteStride" not in view and not acc.get("byteOffset")
        arr=updated.get(i,accessor(doc,buf,i))
        acc["count"]=len(arr)
        for k,fn in [("min",np.min),("max",np.max)]:
            if k in acc:
                acc[k]=fn(arr,axis=0).tolist()
        body.extend(bytes(-len(body)%4))
        view.update(byteOffset=len(body),byteLength=arr.nbytes)
        body.extend(arr.tobytes())
    doc["buffers"][0]["byteLength"]=len(body)
    doc["asset"].setdefault("extras",{})["rounded"]=True
    body.extend(bytes(-len(body)%4))
    header=json.dumps(doc,separators=(",",":")).encode()
    header+=b" "*(-len(header)%4)
    dst.parent.mkdir(parents=True,exist_ok=True)
    dst.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(header)+len(body),len(header),b"JSON")
                    +header+struct.pack("<I4s",len(body),b"BIN\0")+body)
    print(key,count)


if __name__=="__main__":
    source,stage=map(Path,sys.argv[1:3])
    if stage.resolve().is_relative_to(Path.cwd()) or stage.resolve().is_relative_to(source.resolve()):
        raise SystemExit("Use a separate external output path")
    items=json.loads(Path("data/attachments.json").read_text())["items"]
    for key in PROFILES:
        part=items["part_"+key]["part"]
        path=Path("assets/weapons")/part.get("set",part["platform"])/(part["model"]+".glb")
        rebuild(source/path,stage/path,key)
