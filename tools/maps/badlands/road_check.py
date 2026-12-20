"""Check the shipped road triangles against their ground and deck supports.
Run after engineering.py in the GeoWorld environment, from the project root.
"""
import numpy as np
from bend import triangle_height
from deployment import Heights, read


def check():
    data=Heights()
    sections=read("districts")["roads"]
    # A shared X/Z alone can hide a step. Check both ends including
    # the design height, even where a loop rejoins its original street.
    local=("Juniper drive","Schoolhouse lane","Mesa circle","Cider street","Packinghouse lane",
           "Cottonwood road","School court","South quarters","Officers row")
    vertices_by_road={k:set(map(tuple,r["centreline_xyz"])) for k,r in sections.items()}
    for name in local:
        path=sections[name]["centreline_xyz"]
        for end in (path[0],path[-1]):
            assert any(k!=name and tuple(end) in samples for k,samples in vertices_by_road.items()),(name,end)
    print(len(local)*2,"neighbourhood street ends share position and elevation")
    vertices,index=np.unique(data.road.reshape(-1,3),axis=0,return_inverse=True)
    faces=index.reshape(-1,3)
    edges=np.concatenate([faces[:,[i,(i+1)%3]] for i in range(3)])
    edges,count=np.unique(np.sort(edges,axis=1),axis=0,return_counts=True)
    assert count.max()==2
    rim=vertices[edges[count==1]].astype(float)
    radius=np.inf
    decks=[]
    for name,r in sections.items():
        p=np.array(r["centreline_xyz"])[:,[0,2]]
        if name.endswith("bridge"):
            decks.append((p[0],p[-1],r["width_m"]*.5+1.4))
            continue
        # Turns along individual approaches. Crossing angles between
        # different roads do not count as curvature within either road.
        t=np.r_[0,np.linalg.norm(np.diff(p,axis=0),axis=1).cumsum()]
        q=np.array([np.interp(np.arange(0,t[-1],3.),t,col) for col in p.T]).T
        yaw=np.unwrap(np.arctan2(*np.diff(q,axis=0).T))
        turn=np.abs(np.diff(yaw)).max()
        if turn>1e-6 and 3/turn<radius:
            radius=3/turn
            sharpest=name
    print("Sections",len(sections),"length",round(sum(r["length_m"] for r in sections.values()),1),
          "m, tightest sampled radius",round(radius,2),"m on",sharpest)
    assert radius>25
    worst=-np.inf
    supported=0
    for f in np.linspace(0,1,11):
        q=rim[:,0]*(1-f)+rim[:,1]*f
        xz=q[:,[0,2]]
        gap=q[:,1]-triangle_height(data.grid,xz)
        deck=np.zeros(len(gap),bool)
        for a,b,w in decks:
            length=np.linalg.norm(b-a)
            direction=(b-a)/length
            along=(xz-a)@direction
            across=(xz-a)@(direction[::-1]*[1,-1])
            deck|=(along>=6.26)&(along<=length-6.26)&(np.abs(across)<w)
        supported+=np.sum(~deck)
        worst=max(worst,gap[~deck].max())
        if np.any(~deck&(gap>.005)):
            print("Exposed",q[~deck&(gap>.005)][:3])
    print(len(rim),"boundary edges",supported,"off-deck samples, highest relative to ground",round(worst,4),"m")
    assert worst<=.005


if __name__=="__main__":
    check()
