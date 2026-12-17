import cv2
import numpy as np


def mask(im):
    # Calibrated uniform studio backdrop. Never infer a new key from the candidate.
    return np.max(cv2.absdiff(im, np.full_like(im,[195,188,179])),axis=2)>15


def contour_correction(a,b,result):
    # Nearest reference contour correspondence for each rendered edge sample.
    # Local translation approximates edge motion around the nearest joint.
    from scipy.spatial import cKDTree
    def edge(binary):
        contour = cv2.morphologyEx(binary.astype(np.uint8),cv2.MORPH_GRADIENT,
                                   np.ones((3,3),np.uint8))
        return np.argwhere(contour)[:,::-1]/len(binary)
    ref,render = edge(a),edge(b)
    delta = np.zeros_like(result)
    if not len(ref) or not len(render):
        return delta
    distance,index = cKDTree(ref).query(render)
    gap,joint = cKDTree(result[:,:2]).query(render)
    for j in range(len(result)):
        use = (joint==j)&(distance<.035)&(gap<.09)
        if use.sum()>=5:
            delta[j,:2] = (ref[index[use]]-render[use]).mean(0)
    return delta


def compare(job, tag, i, target, result, confidence, c, previous=None):
    im = cv2.imread(str(job/(tag+".png")))
    h,w = im.shape[:2]
    ref = cv2.resize(cv2.imread(str(job/f"ref{i:04}.png")),(w,h),interpolation=cv2.INTER_AREA)
    a,b = mask(ref),mask(im)
    iou = float((a&b).sum()/max(1,(a|b).sum()))
    overlay = cv2.addWeighted(ref,1-c["alpha"],im,c["alpha"],0)
    heat = im//4
    heat[a&~b] = [0,80,255]
    heat[b&~a] = [255,180,0]
    dist = np.linalg.norm((result-target).reshape(-1,2),axis=1).reshape(2,13,2)
    for p,q in zip(target,result):
        start,end = [tuple(np.rint(x[:2]*w).astype(int)) for x in (p,q)]
        cv2.circle(heat,start,3,(0,220,255),1)
        cv2.arrowedLine(heat,start,end,(0,0,255),1)
        cv2.circle(heat,end,1,(80,255,50),-1)
    panes = [ref,im,overlay,heat]
    if previous is not None:
        panes.append(cv2.resize(cv2.imread(str(previous)),(w,h)))
    if not cv2.imwrite(str(job/(tag+"-review.png")),np.hstack(panes)):
        raise IOError(tag)
    conf = confidence.reshape(2,13,2,2).min(-1)

    def position(idx, scale):
        return float((conf[:,idx]*np.maximum(0,1-dist[:,idx]/scale)).mean())

    def angle(edges):
        def vectors(points):
            z = points.reshape(2,13,2,2)
            return np.stack([z[:,b]-z[:,a] for a,b in edges])
        x,y = vectors(target),vectors(result)
        cosine = (x*y).sum(-1)/np.maximum(1e-12,np.linalg.norm(x,axis=-1)*np.linalg.norm(y,axis=-1))
        radians = np.arccos(np.clip(cosine,-1,1))
        certainty = np.stack([np.minimum(conf[:,a],conf[:,b]) for a,b in edges])
        return float((certainty*np.maximum(0,1-radians/(np.pi/2))).mean())

    components = [position([4],.1),position([2],.1),angle([(0,2),(2,4),(0,1),(2,3)]),
                  angle([(4,5),(4,6)]),iou,angle([(7,8),(9,10),(11,12)])]
    weights = np.array(c["weights"])
    if len(weights)!=6 or min(weights)<=0 or not np.isfinite(weights).all():
        raise ValueError("Invalid weights")
    score = float(np.average(components,weights=weights))
    reasons = []
    if score < max(.9,c["threshold"]):
        reasons.append("similarity")
    if conf.min()<.6:
        reasons.append("missing or occluded markers")
    if dist.max()>c["critical"]:
        reasons.append("local displacement")
    if iou<.95:
        reasons.append("silhouette")
    return dict(frame=i,tag=tag,score=score,components=components,
                contour=contour_correction(a,b,result).tolist(),
                errors=dist.tolist(),worst=float(dist.max()),reasons=reasons)
