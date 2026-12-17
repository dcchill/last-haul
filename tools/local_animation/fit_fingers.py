"""Fit the ViewHands chains against contact meshes exported by the Godot review."""
import json
import sys
from pathlib import Path

import numpy as np
from scipy.optimize import least_squares
from scipy.spatial import ConvexHull
from scipy.spatial.transform import Rotation as R

DIGITS = ["thumb", "f_index", "f_middle", "f_ring", "f_pinky"]
TIP_MM = np.array([19, 17, 18, 17, 14])


def names(side):
    return [f"DEF-{digit}.0{i}.{side}" for digit in DIGITS for i in (1, 2, 3)]


def planes(vertices):
    hull = ConvexHull(np.asarray(vertices)*1000)
    # Keep one supporting plane per direction, including the six axial faces.
    eq = hull.equations
    keep = np.unique(np.round(eq[:,:3],1),axis=0,return_index=True)[1]
    return eq[keep]


def gaps(p, surface):
    """Approximate skin clearance in mm from a convex envelope, by phalanx."""
    segments = p[:,1:] - p[:,:-1]
    samples = p[:, :-1,None] + segments[:,:,None]*np.array([0,.5,1.])[None,None,:,None]
    centers = (samples @ surface[:,:3].T + surface[:,3]).max(-1)
    return centers - np.array([8,7,6])[None,:,None]


def chain(points):
    tip = points[:,2,:3] + points[:,2,3:6]*TIP_MM[:,None]/1000
    return 1000*np.concatenate([points[:,:,:3],tip[:,None]],axis=1)


def fit(mode, snap, rig):
    labels = names(snap["side"])
    src = np.array([snap["joints"][n] for n in labels])
    p = chain(src.reshape(5,3,-1))
    axes = R.from_quat([snap["axes"][n] for n in labels])
    local = R.from_quat(src[:,6:10])
    parent = (axes*local.inv()).as_matrix().reshape(5,3,3,3)
    baseline = axes.inv().apply(np.diff(p,axis=1).reshape(15,3)).reshape(5,3,3)
    # Recover each child's parent orientation relative to the previous segment.
    relative = (axes.inv()*R.from_matrix(np.roll(parent, -1, axis=1).reshape(15,3,3))).as_matrix().reshape(5,3,3,3)
    rest = R.from_quat([rig[n][0] for n in labels])
    bend = (rest.inv()*R.from_quat([rig[n][1] for n in labels])).as_rotvec()
    pivot = np.array(snap["pivot"])*1000
    wrist = R.from_quat(snap["wrist"])
    surface = planes(snap["vertices"])
    desired = np.array([.38,.49,.54,.58,.62])
    if mode=="right":
        desired = np.array([.52,.09,.63,.69,.75])
    if mode=="support":
        desired = np.array([.37,.44,.5,.52,.47])
    target = np.repeat(desired,3)
    # First parameter group controls the whole palm. The others retain the
    # captured flexion axes and allow limited adjustments at the knuckles.
    def pose(x):
        correction = R.from_rotvec(x[:3])
        palm = (wrist*correction*wrist.inv()).as_matrix()
        knuckles = R.from_rotvec(x[18:].reshape(5,3))
        rotations = (rest*R.from_rotvec(bend*x[3:18,None])).as_matrix().reshape(5,3,3,3)
        rotations[:,0] = rotations[:,0] @ knuckles.as_matrix()
        mat = palm @ parent[:,0]
        points = [pivot+(p[:,0]-pivot) @ palm.T]
        for j in range(3):
            mat = mat @ rotations[:,j]
            points.append(points[-1]+(mat @ baseline[:,j,:,None])[:,:,0])
            mat = mat @ relative[:,j]
        return np.stack(points,axis=1),rotations

    def residual(x, detail=True):
        out,_ = pose(x)
        distance = gaps(out,surface)
        if mode == "support":
            # Allow for wrist variation as the forearm IK follows the rifle.
            distance -= 1.5
        contact = distance[:,1:].min((1,2))
        if mode=="right":
            contact[1] = 0
        delta = (x[3:18]-target).reshape(5,3)
        # Keep the thumb opposed. Avoid neighboring finger crossings.
        apart = np.linalg.norm(np.diff(out[1:],axis=0),axis=-1)
        safe = np.minimum(apart-13,0)
        anatomy = []
        if mode == "right":
            # Index along the receiver outside the trigger guard.
            anatomy.extend((out[1,1:]-[[29,-46,-12],[29,-40,-34],[28,-38,-51]]).ravel())
            anatomy.extend((out[0,-1]-[-23,-49,35])*.45)
            anatomy.extend(np.maximum(out[2,1:,1]+86,0)*1.2)
        if detail and mode in ("strip","insert"):
            # Oppose on the rear face. Encourage the palm and middle phalanges
            # to share pressure instead of balancing the mesh on the tips.
            anatomy.extend((out[0,-1]-[-19,-83,14])*.6)
            anatomy.extend(np.maximum(out[0,:,0]+18,0)*1.1)
            anatomy.extend(np.maximum(out[:,:,1]+81,0).ravel()*.9)
            anatomy.extend((out[1:,0,0]+25)*.3)
            anatomy.extend((out[1:,-1,0]-11)*.32)
            anatomy.extend(distance[1:,1,1]*.35)
        if mode=="support":
            anatomy.extend(distance[1:,1,1]*.35)
        return np.concatenate([np.minimum(distance,0).ravel()*(4 if detail else 2),contact*.8,
                               x[:3]*9,x[18:]*11,delta.ravel()*6,
                               np.diff(delta,axis=1).ravel()*7,safe.ravel()*2,anatomy])

    limit = np.repeat([.48,.24,.19,.19,.22],3)
    trials = []
    for palm,start in [([0,0,0],1),([0,0,0],.15),([.3,.35,0],.3),([-.3,-.35,0],.3)]:
        x0 = np.r_[palm,target*start,np.zeros(15)]
        if mode=="strip":
            x0 = least_squares(lambda z:residual(z,False),x0,
                    bounds=(np.r_[[-.55]*3,[0]*15,-limit],np.r_[[.55]*3,[.95]*15,limit]),max_nfev=75).x
        trials.append(least_squares(residual,x0,bounds=(np.r_[[-.55]*3,[0]*15,-limit],
                           np.r_[[.55]*3,[.95]*15,limit]),max_nfev=75))
        if gaps(pose(trials[-1].x)[0],surface).min()>-.5:
            break
    result = min(trials,key=lambda trial:trial.cost)
    out,rotations = pose(result.x)
    if gaps(out,surface).min() < -3:
        raise ValueError(f"{mode} grip intersects the model by over 3 mm")
    q = R.from_matrix(rotations.reshape(15,3,3)).as_quat()
    print(mode,"minimum clearance mm by digit before / after")
    for points in (p,out):
        print(np.round(gaps(points,surface).min((1,2)),1))
    return dict(wrist=R.from_rotvec(result.x[:3]).as_quat().round(7).tolist(),
                bones=dict(zip(labels,q.round(7).tolist())))


if __name__ == "__main__":
    root = Path(sys.argv[1])
    data = json.loads((root/"calibrate.json").read_text())
    profile = {k:fit(k,data[k],data["rig"]) for k in ("right","support","strip","insert")}
    (root/"fingers.json").write_text(json.dumps(profile,indent=2)+"\n")
    lines = ["extends RefCounted", "# Generated by tools/local_animation/fit_fingers.py.",
             "const POSES := {"]
    for mode,entry in profile.items():
        lines.append(f'\t"{mode}": {{')
        for name,rotation in {"wrist":entry["wrist"],**entry["bones"]}.items():
            lines.append(f'\t\t"{name}": Quaternion({", ".join(map(str,rotation))}),')
        lines.append("\t},")
    lines.append("}")
    (root/"finger_poses.gd").write_text("\n".join(lines)+"\n",newline="\n")
