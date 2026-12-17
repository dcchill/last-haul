"""Two arm chains. Positions are fractions of the calibrated square image."""
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.optimize import least_squares

# Rows per side: shoulder, upper axis, elbow, forearm axis, wrist,
# palm axes, then proximal and distal markers on each index segment.


class Chains:
    def __init__(self, info, cfg):
        self.c = cfg
        self.names = [s+n for s in cfg["sides"] for n in cfg["chain"]]
        self.rest = [info["rig"][n] for n in self.names]
        if len(self.rest) != 12 or len(set(self.names)) != 12:
            raise ValueError("Expected two six-bone chains")
        for j, bone in enumerate(self.rest):
            if j%6 and bone[0] != self.names[j-1]:
                raise ValueError("Incompatible parent "+bone[0])
        self.offset = np.array([r[3] for r in self.rest])
        self.basis = Rotation.from_quat([r[4] for r in self.rest])
        self.base = [(np.array(r[1]), Rotation.from_quat(r[2]).as_matrix())
                     for r in self.rest[::6]]
        self.marker = [np.array(cfg["markers"][n]) for n in cfg["chain"]]
        self.limit = np.tile(cfg["limits"], 2)
        self.zero = np.zeros(24)

    def rotation(self, x):
        a = np.zeros((2,6,3))
        a[:,:3] = x.reshape(2,12)[:,:9].reshape(2,3,3)
        a[:,3:,0] = x.reshape(2,12)[:,9:]
        return Rotation.from_rotvec(a.reshape(-1,3))

    def pose(self, x):
        return dict(zip(self.names,(self.basis*self.rotation(x)).as_quat().tolist()))

    def project(self, x):
        local = (self.basis*self.rotation(x)).as_matrix()
        points = []
        for side, (pos, mat) in enumerate(self.base):
            for j, marker in enumerate(self.marker):
                k = side*6+j
                pos = pos + mat @ self.offset[k]
                mat = mat @ local[k]
                points.append(pos + marker @ mat.T)
        a,b,d = np.concatenate(points).T
        cam = self.c["camera"]
        f = .5/np.tan(np.deg2rad(cam["fov"])/2)
        u,v = f/(cam["z"]-d), f/(cam["z"]-a)
        return .5+np.stack([a*u,(cam["y"]-b)*u,-d*v,(cam["y"]-b)*v], axis=1)

    def solve(self, x, goal, confidence, budget, coarse, contour):
        bounds = np.concatenate([np.repeat(self.limit[:3],3), self.limit[3:6]])
        hi = np.tile(bounds,2)
        lo = -hi.copy()
        lo.reshape(2,12)[:,9:] = 0
        active = np.arange(24).reshape(2,12)[:,:6 if coarse else 12].flatten()
        weights = np.sqrt(confidence)
        if coarse:
            weights = weights.copy().reshape(2,13,4)
            weights[:,5:] = 0
            weights = weights.reshape(-1,4)

        edge_goal = self.project(x)+contour
        active_edges = np.any(contour!=0,axis=1)

        def residual(z):
            trial = x.copy()
            trial[active] = z
            p = self.project(trial)
            delta = (p-goal)*weights
            edges = (p-edge_goal)[active_edges,:2]
            return np.r_[delta.ravel(),.15*edges.ravel(), .00015*(z-x[active])]

        fit = least_squares(residual,x[active],bounds=(lo[active],hi[active]),
                            max_nfev=budget,ftol=1e-7,gtol=1e-9)
        out = x.copy()
        out[active] = fit.x
        return out

    def temporal(self, x, i, keys, times):
        # Check every triple touching this key, including both insertion boundaries.
        poses = {**keys,i:x}
        order = sorted(poses)
        j = order.index(i)
        velocities, steps = [], []
        for a,b in zip(order,order[1:]):
            dt = times[b]-times[a]
            velocities.append((self.rotation(poses[a]).inv()*self.rotation(poses[b])).as_rotvec()/dt)
            steps.append(dt)
        speed = max([0.]+[np.linalg.norm(velocities[k],axis=1).max()
                           for k in (j-1,j) if 0<=k<len(steps)])
        accel = max([0.]+[np.linalg.norm(velocities[k]-velocities[k-1],axis=1).max()
                          *2/(steps[k]+steps[k-1]) for k in (j-1,j,j+1) if 0<k<len(steps)])
        return float(speed),float(accel)


def sample(points,t):
    wrist = points.reshape(len(t),2,13,4)[:,:,[2,4]]
    vel = np.diff(wrist,axis=0)/np.diff(t)[:,None,None,None]
    motion = np.linalg.norm(vel,axis=-1).max((1,2))
    accel = np.r_[0,np.linalg.norm(np.diff(vel,axis=0),axis=-1).max((1,2))/np.diff(t)[1:]]
    picked = [0]
    for i,(s,a) in enumerate(zip(motion,accel),1):
        gap = 16 if s<.05 else 8 if s<.35 else 4 if s<1.6 else 1
        if t[i]-t[picked[-1]] >= gap/60-.0006 or a>18:
            picked.append(i)
    return sorted(set(picked+[len(t)-1])),motion.tolist(),accel.tolist()
