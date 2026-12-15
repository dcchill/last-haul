"""Millimetre studio. Indexed grids, turned profiles, stitched sweeps and print UVs.
Only the offline interchange uses millimetres. Saved Godot resources use metres.
"""
from pathlib import Path
from contextlib import contextmanager
from itertools import product
from math import sin, cos, pi, tau
import json
import struct
import numpy as np

OUT = Path('assets/loot')
STAGE = Path('.tmp/loot_export')
for folder in [OUT, STAGE]:
    folder.mkdir(exist_ok=True, parents=True)

# sRGB stock, roughness, conductor fraction, surface (0 hard, 1 woven, 2 paper, 3 timber)
stocks = {}
def stock(key, color, rough=.55, metal=0., surface=0):
    stocks[key] = (list(bytes.fromhex(color)), rough, metal, surface)
    return key

for name, col in dict(ink='22272b', rubber='252627', charcoal='3c4242', graphite='505657',
        grey='78817e', putty='c5bda9', ivory='e6e3d3', red='af3d27', signal='eb7a25',
        rust='8b482d', pine='3c6253', moss='5c6549', blue='326380', navy='27394e',
        mint='74acac', gold='d6a447', yellow='daa92a', plum='7c3343', cyan='297e86').items():
    stock(name,col,.81 if name=='rubber' else .45)
for name, col in dict(web='373a32', nylon='565b47', sand='ad966f', olive='6d744e', rescue='ac3726',
        petrol='385566', denim='506d84', charcoal_f='49494a', linen='ddd3bb', wool='827660',
        skin='855334', safety='cd8725', fir='354638', thread='b7ac8a', black='29292a').items():
    stock(name,col,.84 if name!='skin' else .64,0,1)
for name,col in dict(steel='a7aba8',tin='cacece',foil='ddded7',iron='636464',cast='807c72',
        gunmetal='4e5353',brass='c49349',copper='c86438',gilt='e1b656').items():
    stock(name,col,.27 if name in ('tin','gilt','foil') else .44,.92)
stock('glass','29474d',.14,.24)
stock('lcd','abb795',.27,.12)
stock('kraft','ad8d62',.83,0,2)
stock('paper','e6dabd',.78,0,2)
stock('wood','a8784e',.79,0,3)
stock('print','ffffff',.54,0,2)
stock('film','ffffff',.32)
stock('patch','ffffff',.79,0,1)

def unit(a):
    return a/np.maximum(np.linalg.norm(a,axis=-1,keepdims=True),1e-12)

def rot(x=0,y=0,z=0):
    x,y,z=np.radians([x,y,z])
    return (np.array([[cos(z),-sin(z),0],[sin(z),cos(z),0],[0,0,1]]) @
            np.array([[cos(y),0,sin(y)],[0,1,0],[-sin(y),0,cos(y)]]) @
            np.array([[1,0,0],[0,cos(x),-sin(x)],[0,sin(x),cos(x)]]))

def start():
    global surfaces, frame, media
    surfaces, frame, media = [], (np.eye(3),np.zeros(3)), set()

@contextmanager
def at(pos=(0,0,0), angles=(0,0,0), scale=1):
    global frame
    old=frame
    m,t=old
    frame=(m @ rot(*angles)*scale, m @ pos+t)
    yield
    frame=old

def surface(mat, points, uv=None, wrap=False, back=False, wear=None):
    """Each row runs left to right, rows run bottom to top. Weld shading across the UV cut."""
    media.add(mat)
    rgb,r,m,family=stocks[mat]
    p=np.asarray(points,dtype=float)
    h,w,_=p.shape
    transform,offset=frame
    p=p @ transform.T+offset
    du=np.gradient(p,axis=1)
    if wrap:
        du[:,0]=du[:,-1]=p[:,1]-p[:,-2]
    dv=unit(np.diff(p,axis=0))
    dv=np.concatenate([dv[:1],dv[:-1]+dv[1:],dv[-1:]])
    n=unit(np.cross(unit(du),dv))
    if back:
        n=-n
    if uv is None:
        uv=np.zeros((h,w,2))
    else:
        family+=4
    # The vertex paint alpha encodes the substrate. UV2 is linear roughness and metal.
    rgba=np.zeros((h,w,4))
    rgba[:,:,:3]=np.array(rgb)/255.
    rgba[:,:,3]=family/8
    rm=np.broadcast_to([r,m],(h,w,2)).copy()
    if wear is not None:
        ab=np.asarray(wear).reshape(-1,1)
        rgba[:,:,:3]+=ab[:,:,None]*.065
        rm[:,:,0]-=ab*.1
    index=np.arange(h*w).reshape(h,w)[:-1,:-1].reshape(-1,1)
    tri=(index+[0,w,1,1,w,w+1]).reshape(-1,3)
    if back:
        tri=tri[:,::-1]
    surfaces.append((np.concatenate([p,n,rgba,uv,rm],axis=2).reshape(-1,14),tri))

def uv_grid(w,h,rect=(0,0,1,1)):
    a,b,c,d=rect
    return np.stack(np.meshgrid(np.linspace(a,c,w),np.linspace(d,b,h)),axis=-1)

def label(pos,w,h,rect=(0,0,1,1),angles=(0,0,0),mat='print'):
    with at(pos,angles):
        surface(mat,[[[-w/2,-h/2,0],[w/2,-h/2,0]],[[-w/2,h/2,0],[w/2,h/2,0]]],uv_grid(2,2,rect))

def radial(theta,r,y):
    return np.stack(np.broadcast_arrays(r*np.sin(theta),y,r*np.cos(theta)),axis=-1)

def cap(mat,row,top):
    # Planar fan, separate normals for the hard cut.
    center=row[:-1].mean(axis=0)
    p=np.stack([row,np.broadcast_to(center,row.shape)])
    surface(mat,p,wrap=True,back=not top)
    a,t=surfaces[-1]
    a[:,3:6]=unit(a[:len(row),3:6].mean(axis=0))
    surfaces[-1]=a,t[::2]

def turn(mat,profile,n=40,closed=True,shape=(1,1),print_uv=None):
    """(height, radius) sections in ascending path order, including rolled returns."""
    y,r=np.asarray(profile).T[:,:,None]
    p=radial(np.linspace(-pi,pi,n+1),r,y)*[shape[0],1,shape[1]]
    uv=uv_grid(n+1,len(p),print_uv) if print_uv else None
    surface(mat,p,uv,True)
    if closed:
        cap(mat,p[0],False)
        cap(mat,p[-1],True)

def cyl(mat,pos,r,h,n=28,angles=(0,0,0),edge=None):
    e=min(r*.10,h*.18,1.3) if edge is None else edge
    with at(pos,angles):
        a=h/2
        rows=[(-a,r-e),(-a+e,r),(a-e,r),(a,r-e)] if e else [(-a,r),(a,r)]
        turn(mat,rows,n)

def hard_box(mat,pos,size,bevel=None,angles=(0,0,0)):
    """Rigid stock in mm. Keep faces planar and the edge highlight narrow."""
    dims=np.asarray(size,dtype=float)
    if dims.shape!=(3,) or not np.isfinite(dims).all() or dims.min()<=0:
        raise ValueError('Expected three positive dimensions in mm')
    if bevel is None:
        bevel=min(1.25,.08*dims.min())
    if not 0<=bevel<=.10*dims.min():
        raise ValueError('Keep the edge break within 10% of the thinnest dimension or model the curved profile separately')

    # Three points at each corner, one on each adjacent face. Each face gets
    # its own normals so a highlight cannot bleed across a flat panel.
    signs=np.array(list(product((-1,1),repeat=3)))
    corners=signs[:,None,:]*(dims/2-bevel+bevel*np.eye(3))

    def face(p,edge=False):
        corner=len(p)==3
        a,b,c=p[:3]
        back=np.dot(np.cross(b-a,c-a),a)<0
        # Complete the grid for the normal calculation, then keep just its
        # first triangle for the eight clipped corners.
        surface(mat,[[a,b],[c,b+c-a if corner else p[3]]],back=back,wear=[.45,.45] if edge else None)
        if corner:
            vertices,triangles=surfaces[-1]
            surfaces[-1]=vertices[:3],triangles[:1]

    with at(pos,angles):
        for axis in range(3):
            for side in (-1,1):
                face(corners[signs[:,axis]==side,axis])
            if bevel:
                i,j=(axis+1)%3,(axis+2)%3
                for u,v in product((-1,1),repeat=2):
                    pair=corners[(signs[:,i]==u)&(signs[:,j]==v)]
                    face(pair[:,[i,j]].reshape(4,3),edge=True)
        if bevel:
            for points in corners:
                face(points,edge=True)

def cushion(mat,pos,size,radius=3,edge=None,angles=(0,0,0),soft=0,steps=4,taper=0):
    """Rounded rectangle sections with independent lip radius, taper and optional creasing."""
    w,h,d=np.asarray(size)/2
    r=min(w*.98,d*.98,radius)
    e=min(r*.95,h*.95,edge if edge is not None else r*.65)
    theta=np.concatenate([np.linspace(i*pi/2,(i+1)*pi/2,steps+1) for i in range(4)])
    center=np.repeat([[1,1],[1,-1],[-1,-1],[-1,1]],steps+1,axis=0)*[w-r,d-r]
    arc=np.stack([np.sin(theta),np.cos(theta)],axis=1)
    rows=[(-h,e),(-h+e*.32,e*.23),(-h+e,0)]
    if soft:
        rows += [(i*(h-e)/4,0) for i in range(-3,4)]
    rows += [(h-e,0),(h-e*.32,e*.23),(h,e)]
    points=[]
    with at(pos,angles):
        for y,b in rows:
            q=center+arc*(r-b)
            if soft:
                t=np.arange(len(q))*tau/len(q)
                ripple=.48*np.sin(7*t+y*.054)+.32*np.cos(11*t-y*.14)+.20*np.sin(4*t+.12*y)
                q+=arc*(min(soft,(r-b)*.28)*ripple)[:,None]
            q*=1+taper*y/h
            row=np.insert(q,1,y,axis=1)
            points.append(np.vstack([row,row[0]]))
        surface(mat,points,wrap=True,wear=[0,.6,.18]+[0]*(len(rows)-6)+[.18,.8,0])
        cap(mat,points[0],False)
        cap(mat,points[-1],True)

def sweep(mat,path,r,n=10,flat=1,axis=None,loop=False):
    p=np.asarray(path,dtype=float)
    tangent=unit(np.gradient(p,axis=0))
    if loop:
        tangent[0]=tangent[-1]=unit(p[1]-p[-2])
    if axis is None:
        axis=np.eye(3)[np.argmin(np.abs(tangent).max(axis=0))]
    u=unit(np.cross(tangent,axis))
    v=unit(np.cross(u,tangent))
    theta=np.linspace(0,tau,n+1)[None,:,None]
    rings=p[:,None,:]+r*(u[:,None,:]*np.sin(theta)+v[:,None,:]*flat*np.cos(theta))
    surface(mat,rings,wrap=True)
    if not loop:
        cap(mat,rings[0],False)
        cap(mat,rings[-1],True)

def ring(mat,pos,r,tube,angles=(0,0,0),ratio=1,n=36):
    with at(pos,angles):
        sweep(mat,radial(np.linspace(0,tau,n+1),r,0)*[1,1,ratio],tube,8,loop=True,axis=[0,1,0])

def bead(mat,pos,size,n=24):
    with at(pos):
        turn(mat,[(sin(a)*size[1],cos(a)*size[0]) for a in np.linspace(-1.55,1.55,13)],n,shape=(1,size[2]/size[0]))

def finish(key):
    verts,indices=[],[]
    count=0
    for a,i in surfaces:
        verts.append(a)
        indices.append(i+count)
        count+=len(a)
    a=np.concatenate(verts).astype('<f4')
    idx=np.concatenate(indices).astype('<i4')
    assert np.isfinite(a).all() and np.linalg.norm(a[:,3:6],axis=1).min()>.9, key
    a[:,1]-=a[:,1].min()
    a[:,:3]*=.001
    with (STAGE/(key+'.bin')).open('wb') as f:
        f.write(struct.pack('<II',len(a),idx.size))
        for data in [a[:,:3],a[:,3:6],a[:,6:10],a[:,10:12],a[:,12:],idx]:
            f.write(data.tobytes())
    return dict(triangles=len(idx),stocks=sorted(media),size_mm=np.rint(np.ptp(a[:,:3],axis=0)*1000).astype(int).tolist())
