"""Bake exterior relief into the original Last Haul attachment atlases.
Run from root with Python, Pillow, NumPy and SciPy. Supply a clean source
directory (git archive of assets/weapons before this pass) and atlas stems.
"""
import json
import struct
import sys
from pathlib import Path
from collections import defaultdict
import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter

ROOT = Path("assets/weapons")
ITEMS = json.loads(Path("data/attachments.json").read_text())["items"]


def glb(path):
    data = path.read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20+size])
    def read(index):
        a = doc["accessors"][index]
        view = doc["bufferViews"][a["bufferView"]]
        dtype = {5126:"<f4",5123:"<u2",5125:"<u4",5121:"u1"}[a["componentType"]]
        dim = {"VEC3":3,"VEC2":2,"SCALAR":1,"VEC4":4}[a["type"]]
        assert not view.get("byteStride")
        return np.frombuffer(data, dtype, a["count"]*dim,
            28+size+view.get("byteOffset",0)+a.get("byteOffset",0)).reshape(-1,dim)
    return doc, read


def pixels(uv, triangles, size):
    # Evaluate UV texel centres in small batches, including mirrored islands.
    for start in range(0,len(triangles),256):
        tri = triangles[start:start+256]
        v = uv[tri]*size-.5
        lo = np.ceil(v.min(1)).astype(int).clip(0,size)
        hi = (np.floor(v.max(1)).astype(int)+1).clip(0,size)
        w,h = (hi-lo).T
        count = w*h
        idx = np.repeat(np.arange(len(tri)),count)
        if not len(idx):
            continue
        offset = np.arange(len(idx))-(count.cumsum()-count)[idx]
        x,y = lo[idx].T
        x += offset%w[idx]
        y += offset//w[idx]
        a,b,c = v.transpose(1,0,2)
        u,r = (b-a).T
        s,t = (c-a).T
        dx,dy = x-a[idx,0],y-a[idx,1]
        det = (u*t-s*r)[idx]
        with np.errstate(invalid="ignore",divide="ignore"):
            q = (dx*t[idx]-dy*s[idx])/det
            z = (dy*u[idx]-dx*r[idx])/det
        keep = (q>=0)&(z>=0)&(q+z<=1)
        yield y[keep],x[keep],tri[idx[keep]],np.stack((1-q-z,q,z),1)[keep]


def design(key, slot, name, p, n, span):
    x,y,z = p.T
    side = np.abs(n[:,0])
    height = np.zeros_like(x)
    silver = np.zeros_like(x)
    def cut(d, depth=1):
        nonlocal height
        height -= depth*np.clip(.5-d*1.4,0,1)
    def band(a, mid, width, depth=1):
        cut(abs(a-mid)-width/2,depth)
    def field(u,v,w,h,r=1):
        return np.hypot(np.maximum(abs(u)-w+r,0),np.maximum(abs(v)-h+r,0))-r
    def stud(u,v,r=2.4):
        nonlocal silver
        d = np.hypot(u,v)
        cut(abs(d-r)-.48)
        cut(np.maximum(abs(u+.36*v)-.45,d-r*.64))
        silver += np.clip((r-d)*2,0,1)*.6
    a,b,c = span
    u,v = z*c,y*b
    # Grip checkering follows the rake of the moulding. Keep a smooth border.
    if key == "carry_handle":
        if "carry" in name:
            band(u,c*.14,1.1,.65)
            band(u,c*.89,1.1,.65)
        return height,silver
    if key == "ak_side_mount":
        if "plate" in name:
            for mid in (.19,.81):
                stud(u-mid*c,v-.5*b,3.8)
        return height,silver
    if "foot" in name or "rail crown" in name or "status" in name:
        return height,silver
    if slot in ("grip","under","cover") and key != "bipod" and b>9:
        pitch = 4.4 if "rubber" in key or "stubby" in key else 5.8
        if key == "ak_grip_ergo":
            if "palm" in name:
                cut(abs((v+u*.46)%9-4.5)-1.2,.63)
        elif "skeleton" in key or "folding" in key:
            band(y,.23,.038)
            band(y,.77,.038)
        else:
            mask = field(u-.5*c,v-.5*b,.39*c,.39*b,min(3,.15*c))
            cross = np.minimum(abs((u+v)%pitch-pitch*.5),abs((u-v)%pitch-pitch*.5))
            cut(np.maximum(cross-.42,mask),.65)
            cut(abs(mask)-.35,.65)
            if c>25 and b>24:
                stud(u-c*.5,v-b*.82,2)
    elif slot in ("optic","sensor","side","module","rear") or key=="bipod":
        if any(word in name for word in ("tube","optical housing","lamp shell","weaponlight","eyecup","barrel")):
            for mid in (.09,.23,.77,.92):
                band(u,c*mid,.95)
            # Circumferential grip fluting on the two end bands.
            phi = np.arctan2((y-.5)*b,(x-.5)*a)
            zone = np.minimum(abs(z-.16),abs(z-.845))
            cut(np.maximum((zone-.047)*c,np.cos(phi*(28 if a>30 else 20))*.85),.83)
            band(u,.72*c,.6,.55)
        elif "turret" in name or "control" in name or "switch" in name:
            cut(abs((u+v*.2)%3-1.5)-.5,.78)
        elif b>8 and c>15:
            frame = field(u-c*.5,v-b*.51,c*.41,b*.37,min(2,b*.12))
            cut(np.maximum(abs(frame)-.46,(.68-side)*8))
            if "holo" not in key and "ear" not in name and "deck" not in name:
                for mid in (.18,.82):
                    stud(u-mid*c,v-b*.5,min(2.25,b*.19))
                if c>32 and not any(tag in name for tag in ("enclosure","shoe","prism","clamp","thermal","housing","mount","skin")):
                    cut(np.maximum(abs((u+.24*v)%4-2)-.56,field(u-c*.5,v-b*.5,.19*c,.24*b)))
        elif c>10:
            for mid in (.18,.82):
                band(u,c*mid,.8)
    elif slot in ("handguard","mount") and c>26:
        if "wood" in key or "classic" in key:
            band(u,.08*c,1,.6)
            band(u,.92*c,1,.6)
        elif "rail" not in name:
            count = max(3,round(c/(21 if "vektor" in key else 17)))
            step = c*.76/count
            lean = -.37 if "smg" in key else .24 if "vektor" in key else 0
            rows = [.32,.73] if b>40 else [.56]
            if key.startswith("ak_"):
                rows = [.75] if "polymer" in key else [.26]
                if "lower shell" in name or "raised upper" in name:
                    rows = []
            if key.startswith("vektor"):
                rows = [.83] if "shoe" in name else []
            if key.startswith("smg"):
                rows = [.32]
            for row in rows:
                t = v-b*row
                d = field((u+lean*t-.12*c)%step-step*.5,t,step*.34,min(3,b*.09),1.6)
                cut(np.maximum.reduce([d,abs(u-c*.5)-c*.38,(.54-side)*9]),1.45)
            for mid in (.075,.925):
                band(u,c*mid,1.25)
                if b>20:
                    stud(u-c*mid,v-b*.48,2.6)
    elif slot in ("stock","cheek") and c>10:
        if "heel brace" in name:
            band(u,c*.79,1.5,.65)
        elif "pad" in name or "heel" in name or "saddle" in name:
            cut(abs((v+u*.14)%5-2.5)-.68,.92)
        elif "wood" not in key and "stock_m16" != key:
            if c>50:
                d = field(u-.49*c,v-b*.55,.35*c,b*.26,min(4,b*.16))
                cut(abs(d)-.52)
                cut(d,.23)
                for mid in (.1,.89):
                    stud(u-mid*c,v-b*.55,min(b*.21,3.6))
                if b>17 and not key.startswith(("ak_","vektor","px_")) and "cheek" not in name:
                    cut(np.maximum(field(u-c*.66,v-b*.55,c*.13,b*.16),abs((u-.38*v)%6-3)-1),.85)
            else:
                band(u,c*.21,1)
                band(u,c*.81,1)
                stud(u-.5*c,v-.5*b,min(3,c*.2,b*.23))
    elif slot in ("barrel","muzzle") and c>10:
        if "oilcan" in key:
            for mid in (.14,.18,.72,.76):
                band(u,c*mid,1.8,.75)
        else:
            for mid in (.055,.19,.215,.86,.94):
                band(u,c*mid,.94)
            theta = np.arctan2((y-.5)*b,(x-.5)*a)
            cut(np.maximum((abs(z-.12)-.052)*c,np.cos(24*theta)),.9)
            if slot=="muzzle":
                flutes = 8 if "military" in key else 12
                cut(np.maximum((abs(z-.535)-.245)*c,2*np.cos(flutes*theta)+.4),.76)
    return height,silver


def bake(stem, entries, source):
    def path(kind):
        return stem.with_name(stem.name+"_"+kind+".png")
    color,orm,normal = [np.array(Image.open(source/path(k))) for k in ("albedo","orm","normal")]
    h,w = color.shape[:2]
    assert h==w
    relief = np.zeros((h,w),np.float32)
    mask = np.zeros_like(relief,bool)
    for key,slot,doc,read in entries:
        for node in doc["nodes"]:
            if "mesh" not in node:
                continue
            name = node["name"].lower()
            for prim in doc["meshes"][node["mesh"]]["primitives"]:
                mat = doc["materials"][prim["material"]]["name"].lower()
                if any(word in mat for word in ("glass","optical","indicator","wood","canvas")):
                    continue
                attr = prim["attributes"]
                pos,norm,uv = [read(attr[k]) for k in ("POSITION","NORMAL","TEXCOORD_0")]
                span = np.maximum(np.ptp(pos,axis=0),.00001)
                local = (pos-pos.min(0))/span
                for iy,ix,tri,bary in pixels(uv,read(prim["indices"]).reshape(-1,3),w):
                    if not len(ix):
                        continue
                    p,n = np.einsum('ij,ijkl->kil',bary,np.stack((local[tri],norm[tri]),axis=2))
                    depth,bright = design(key,slot,name,p,n,span*1000)
                    col = color[iy,ix,:3].astype(float)
                    # Preserve faction paint and the original cavity and abrasion pattern.
                    shade = .89 if "rubber" not in mat else .82
                    if "parallax" in str(stem) or "tan" in mat:
                        shade = .94
                    tint = col*shade*(1+.43*np.maximum(depth,-1.5)[:,None])
                    tint += bright[:,None]*48
                    color[iy,ix,:3] = np.clip(tint,0,255)
                    orm[iy,ix,1] = np.clip(orm[iy,ix,1]-depth*29-bright*65,0,255)
                    relief[iy,ix] = depth
                    mask[iy,ix] = True
    dist,near = distance_transform_edt(~mask,return_indices=True)
    gutter = (dist>0)&(dist<=3)
    closest = tuple(idx[gutter] for idx in near)
    for arr in (color,orm,relief):
        arr[gutter] = arr[closest]
    dy,dx = np.gradient(gaussian_filter(relief,.65))
    use = (abs(dx)+abs(dy)>.001)&(dist<=2)
    vec = normal[use,:3].astype(float)/127.5-1
    vec[:,0] -= dx[use]*1.45
    vec[:,1] += dy[use]*1.45
    vec /= np.maximum(.001,np.linalg.norm(vec,axis=1,keepdims=True))
    normal[use,:3] = (vec+1)*127.5
    rim = np.maximum(0,relief-gaussian_filter(relief,1.4))
    color[use,:3] = np.clip(color[use,:3]+rim[use,None]*68,0,255)
    for kind,arr in zip(("albedo","orm","normal"),(color,orm,normal)):
        Image.fromarray(arr).save(path(kind))
    print(stem,len(entries),mask.sum(),flush=True)


if __name__ == "__main__":
    source = Path(sys.argv[1])
    if source.resolve() == Path.cwd():
        raise ValueError("Use a separate copy of the source assets to avoid repeated baking")
    groups = defaultdict(list)
    seen = set()
    for key,item in ITEMS.items():
        part = item["part"]
        f = ROOT/part.get("set",part["platform"])/(part["model"]+".glb")
        if f in seen or "zenit" in key or key in ("part_handguard_m4","part_stock_m4"):
            continue
        seen.add(f)
        doc,read = glb(source/f)
        tex = doc["images"][0]["uri"]
        if "/" in tex or tex in ("imi_albedo.png","ace_albedo.png"):
            continue
        stem = f.parent/tex.removesuffix("_albedo.png")
        if len(sys.argv)>2 and stem.name not in sys.argv[2:]:
            continue
        groups[stem].append((key[5:],part["slot"],doc,read))
        if key == "part_galil_grip_vertical":
            groups[stem].append(("galil_scope_1_4x","optic",*glb(source/f.with_name("scope_1_4x.glb"))))
    for stem,entries in groups.items():
        bake(stem,entries,source)
