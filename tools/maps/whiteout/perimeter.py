"""Check continuous routes from the interior to the outer grid edge.
Triangles match the split used for Whiteout physics. Skip other obstacles,
so this tests the bare terrain independently of the forest and rock cover.
A slope test does not simulate jumping or vaulting.
"""
from pathlib import Path
import gzip
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components


def audit(h,limit):
    a,b,c,d=h[:-1,:-1],h[:-1,1:],h[1:,:-1],h[1:,1:]
    # First triangle uses the top left vertex. It shares its other two
    # edges with the second triangle in the left and upper cells.
    n=a.size
    walk=np.hstack([(np.hypot(b-v,c-v)<=2*np.tan(np.radians(limit))).ravel() for v in [a,d]])
    ids=np.arange(n).reshape(a.shape)
    edges=np.vstack([np.stack([x.ravel(),y.ravel()+n],axis=1) for x,y in
        [(ids,ids),(ids[:,1:],ids[:,:-1]),(ids[1:],ids[:-1])]])
    edges=edges[np.all(walk[edges],axis=1)]
    g=coo_matrix((np.ones(len(edges),dtype=np.int8),edges.T),shape=(2*n,2*n))
    _,island=connected_components(g,directed=False)
    labels=island.reshape((2,*a.shape))
    rim=np.ones_like(a,dtype=bool)
    rim[1:-1,1:-1]=False
    shared=np.intersect1d(labels[:,rim],labels[:,24:-24,24:-24])
    return len(shared)


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[3]
    packed = gzip.decompress((root / "data/terrain/whiteout_height.gz").read_bytes())
    field = np.frombuffer(packed,"<i2",601*601).reshape(601,601)*.01
    for angle in (42,45,50,55,58):
        crossings = audit(field,angle)
        print(f"{angle} degrees, {crossings} connected components reach both the interior and outer edge")
        assert crossings==0
