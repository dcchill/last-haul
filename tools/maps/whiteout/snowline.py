"""Road centre, footway distance and along-road direction for the snow plow.

Run after any survey change. Distances are at half-metre texel centres.
The 2 m collision, navigation, drift and service masks stay authoritative.
"""
import gzip
import json
from pathlib import Path
import numpy as np

DATA = Path(__file__).resolve().parents[3] / 'data/terrain'
COUNT = 2400


def bake(plan):
    field = np.zeros((COUNT,COUNT,3),dtype=np.uint8)
    axis = np.arange(COUNT,dtype=np.float32)*.5-599.75
    for slot,key in enumerate(('roads','walks')):
        distances = np.full((COUNT,COUNT),8,dtype=np.float32)
        for route in plan[key].values():
            for (x,z,_),(u,v,_) in zip(route,route[1:]):
                i,j = np.searchsorted(axis,[min(x,u)-8,max(x,u)+8])
                a,b = np.searchsorted(axis,[min(z,v)-8,max(z,v)+8])
                dx,dz = u-x,v-z
                if not (dx or dz):
                    continue
                X = axis[None,i:j]-x
                Z = axis[a:b,None]-z
                t = np.clip((dx*X+dz*Z)/(dx*dx+dz*dz),0,1)
                d = np.hypot(X-t*dx,Z-t*dz)
                view = distances[a:b,i:j]
                if not slot:
                    theta = np.arctan2(dx,dz) % np.pi
                    field[a:b,i:j,2][d<view] = round(255*theta/np.pi)
                np.minimum(view,d,out=view)
        field[:,:,slot] = np.rint(distances*255/8)
    # Header omitted. Raw order is RGB8, row zero is north.
    (DATA/'whiteout_sweep.gz').write_bytes(gzip.compress(field.tobytes(),7,mtime=0))


if __name__ == '__main__':
    bake(json.loads((DATA/'whiteout.json').read_text()))
