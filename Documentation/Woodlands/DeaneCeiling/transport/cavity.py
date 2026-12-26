"""Sky-only back cards, resolved first-hit paths independent of voxel interpolation."""
import csv
import numpy as np
from pathlib import Path

root=Path(__file__).parent
rng=np.random.default_rng(715)
n=192
i=np.arange(n)
z=1-(2*i+1)/n
theta=i*np.pi*(3-np.sqrt(5))
r=np.sqrt(1-z*z)
dirs=np.column_stack([r*np.cos(theta),r*np.sin(theta),z])
normals=np.vstack((np.eye(3),-np.eye(3)))
weights=np.maximum(dirs@normals.T,0)
weights/=weights.sum(0)
y,x=np.indices((20,20)).reshape(2,-1)
origin=np.column_stack(((x-9.5)/96,(y-9.5)/96,np.zeros_like(y)))
measured={(a['capture'],a['sample']):np.mean([float(a[k]) for k in 'rgb'])
          for a in csv.DictReader((root/'chart.csv').open())}
with (root/'cavity.csv').open('w') as f:
    w=csv.writer(f,lineterminator='\n')
    w.writerow(['card','depth_m','forward','visible','three_returns','cycles'])
    for name,depth in zip(['flush','recess','deep'],[.03,.55,1.25]):
        p=np.repeat(origin,n,axis=0)
        d=np.tile(dirs,(len(origin),1))
        energy=np.tile(weights[:,2],len(origin))*.18*.782*np.mean([.65,.78,1.])/len(origin)
        flux=0.
        for b in range(4):
            plane=np.where(d>0,[.86,.41,depth],[-.86,-.41,0])
            t=np.divide(plane-p,d,out=np.full_like(d,np.inf),where=d!=0)
            face=t.argmin(1)
            inside=(face!=2)|(d[:,2]<0)
            flux+=energy[~inside].sum()
            if b==0: visible=flux
            p=(p+d*t.min(1)[:,None])[inside]
            axis=face[inside]
            normal=axis+3*(d[inside,axis]>0)
            energy=energy[inside]*.18
            d=np.empty_like(p)
            for j in range(6):
                mask=normal==j
                d[mask]=dirs[rng.choice(n,mask.sum(),p=weights[:,j])]
        w.writerow([name,depth,*np.round([measured['g_unit',name],visible,flux,measured['c_sky',name]],5)])
