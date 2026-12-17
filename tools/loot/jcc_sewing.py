"""Cut-piece UVs for JCC web gear. Distances are millimetres on the fabric.

Share mirrored cuts, never an occlusion contour. Print UVs and the substrate
code stay intact. The existing sewing sampler carries the new islands.
"""
import json
import numpy as np

import form

SIZE = np.array([1024, 2048])
PAD = 8
STITCH = 4.1


def length(points):
    return np.r_[0., np.cumsum(np.linalg.norm(np.diff(points, axis=0), axis=1))]


def check_run(key, points):
    """Reject collapsed stitches and loops caused by insetting tight turns."""
    a, b = points[:-1], points[1:]
    if not np.all((points >= PAD) & (points <= SIZE-PAD)) or np.any(np.all(a == b, axis=1)):
        raise ValueError(f'{key}: invalid sewing path or missing gutter')

    # Two segments cross if each straddles the line through the other.
    # Adjacent segments may share endpoints, including the closing stitch.
    def side(p):
        return (b-a)[:,0]*(p[:,None,1]-a[:,1]) - (b-a)[:,1]*(p[:,None,0]-a[:,0])

    straddles = side(a)*side(b) < -1e-7
    if np.any(straddles & straddles.T):
        raise ValueError(f'{key}: sewing path crosses itself')


def inset(outline, margin):
    """Offset a counter-clockwise cutting pattern inwards at each corner."""
    tangent = form.unit(np.roll(outline, -1, axis=0)-outline)
    n = tangent[:, ::-1]*[-1, 1]
    mid = (n+np.roll(n, 1, axis=0))/2
    return outline+mid*(margin/np.sum(mid*mid, axis=1))[:,None]


def rounded(outline, radius):
    """Round sharp turns while leaving short segments in the cut intact."""
    corners = []
    for i,b in enumerate(outline):
        u = outline[i-1]-b
        v = outline[(i+1)%len(outline)]-b
        a = b+u*min(.42, radius/np.linalg.norm(u))
        c = b+v*min(.42, radius/np.linalg.norm(v))
        for t in (0.,.25,.5,.75,1.):
            corners.append((1-t)**2*a+2*t*(1-t)*b+t*t*c)
    return np.array(corners+corners[:1])


class Patterns:
    def __init__(self):
        self.pieces = {}

    def add(self, faces, xy, runs):
        coords = xy.reshape(-1,2)
        low = coords.min(axis=0)
        spans = np.ptp(coords,axis=0)
        paths = [np.round(p-low,3).tolist() for p in runs]
        key = json.dumps([spans.round(3).tolist(),paths])
        # Paired straps and repeated pouches use a common pattern.
        piece = self.pieces.setdefault(key, (spans,paths,[]))
        for vertices in faces:
            assert len(vertices)==len(coords) and np.all(vertices[:,9]==.125)
            piece[2].append((vertices, coords-low))

    def panel(self, faces, xy, margin):
        edge = np.concatenate([xy[0,[0,-1]], xy[1:,-1], xy[-1:0:-1,0]])
        self.add(faces, xy, [rounded(inset(edge,margin), 4.)])

    def keeper(self, vertices, xy):
        w,h = np.ptp(xy,axis=0)
        edge = np.array([[0,0],[w,0],[w,h],[0,h]]) + xy.min(axis=0)
        margin = min(2.6,h*.23)
        self.add([vertices],xy,[rounded(inset(edge,margin),1.8)])

    def strap(self, vertices, width):
        # Sweep columns 0/1 and 4/5 are the two broad faces. The narrow
        # selvedges stay in the margin and cannot borrow a neighbour's seam.
        q = vertices[:,:3].reshape(-1,9,3)
        run = length((q[:,0]+q[:,1]+q[:,4]+q[:,5])*.25)
        bevel = np.linalg.norm(q[0,1]-q[0,2]) / np.sqrt(2)
        u = [width-bevel,bevel,0,0,bevel,width-bevel,width,width,width-bevel]
        xy = np.stack(np.meshgrid(u,run),axis=-1)
        h = run[-1]
        margin = min(3.8,width*.14)
        edge = np.array([[0,0],[width,0],[width,h],[0,h]])
        runs = [rounded(inset(edge,margin), 2.5)]
        if width >= 28 and h > 95:
            for y in (margin+9,h-margin-9):
                runs.append(np.array([[margin,y],[width-margin,y]]))
        self.add([vertices],xy,runs)

    def pouch(self, vertices, steps):
        # Unroll the gusset once around the pouch. The last column rejoins
        # the first at the right front corner, including the thread phase.
        q = vertices[:,:3].reshape(-1,4*(steps+1)+1,3)
        u = length(q[len(q)//2])
        v = np.mean([length(column) for column in q.transpose(1,0,2)],axis=0)
        xy = np.stack(np.meshgrid(u,v),axis=-1)
        lo,hi = 7.,v[-1]-7.
        runs = [np.array([[0.,y],[u[-1],y]]) for y in (lo,hi)]
        for x in (u[steps],u[2*steps+1],u[2*steps+2],u[3*steps+3]):
            runs.append(np.array([[x,lo],[x,hi]]))
        self.add([vertices],xy,runs)

    def pack(self, key):
        """Pack to the existing map size, with one physical pitch per item."""
        pieces = sorted(self.pieces.values(),key=lambda p: -max(p[0]))
        for pitch in (.36,.4,.45,.5,.55,.60,.625):
            skyline = np.zeros(SIZE[0]//4, dtype=int)
            layout = []
            for span, paths, refs in pieces:
                dims = np.ceil((span/pitch+2*PAD)/4).astype(int)
                choices = []
                for flip,(w,h) in enumerate((dims,dims[::-1])):
                    if w>len(skyline):
                        continue
                    heights = np.lib.stride_tricks.sliding_window_view(skyline,w).max(axis=1)
                    x = int(heights.argmin())
                    y = int(heights[x])
                    if (y+h)*4 <= SIZE[1]:
                        choices.append((y+h,y,x,w,flip))
                if not choices:
                    break
                top,y,x,w,flip = min(choices)
                skyline[x:x+w] = top
                layout.append((4*np.array([x,y])+PAD, flip))
            if len(layout)==len(pieces):
                break
        else:
            raise ValueError(f'{key}: fabric patterns exceed sewing map')
        paths_px = []
        for (_,paths,refs),(origin,flip) in zip(pieces,layout):
            def pixels(p):
                return origin+(p[:,::-1] if flip else p)/pitch
            for vertices,coords in refs:
                vertices[:,10:12] = pixels(coords)/SIZE
            paths_px.extend(pixels(np.array(p)).tolist() for p in paths)
        assert paths_px
        (form.STAGE/(key+'.seams.json')).write_text(json.dumps(dict(pitch=pitch,paths=paths_px)))


def bake(key):
    """Sample recessed lockstitch by length along each run, including bends."""
    plan = json.loads((form.STAGE/(key+'.seams.json')).read_text())
    pitch = plan['pitch']
    distance = np.full(SIZE[::-1],6.,np.float32)
    phase = np.zeros_like(distance)
    for path in plan['paths']:
        points = np.array(path)
        check_run(key, points)
        arc = length(points)*pitch
        period = arc[-1]/max(1,round(arc[-1]/STITCH))
        for i,(a,b) in enumerate(zip(points,points[1:])):
            # Only shade a narrow band around the segment. Pixel centres
            # remain sub-texel accurate on curves and diagonal strap ends.
            lo = np.maximum(np.floor(np.minimum(a,b)-5/pitch).astype(int),0)
            hi = np.minimum(np.ceil(np.maximum(a,b)+5/pitch).astype(int),SIZE)
            region = np.s_[lo[1]:hi[1],lo[0]:hi[0]]
            y,x = np.ogrid[region]
            dx,dy = b-a
            u,v = x+.5-a[0],y+.5-a[1]
            t = np.clip((u*dx+v*dy)/(dx*dx+dy*dy),0,1)
            d = np.hypot(u-t*dx,v-t*dy)*pitch
            nearer = d < distance[region]
            distance[region][nearer] = d[nearer]
            phase[region][nearer] = (arc[i]+t[nearer]*(arc[i+1]-arc[i]))/period
    # Rolled thread sits inside a shallow pressed channel. Keep the thread
    # subdued at the punctures and let the filtered mip levels merge to cloth.
    along = np.abs(phase-np.round(phase))
    core = np.maximum(0,.5-along-.20)*STITCH
    thread = np.exp(-.5*((distance/.46)**2+(core/.34)**2))
    channel = np.exp(-.5*(distance/1.12)**2)
    bed = np.exp(-.5*(distance/1.87)**2)
    value = .5-.27*channel+.69*thread
    height = .5-.18*bed-.16*channel+.38*thread
    wear = .23*bed+.15*channel
    return np.stack([value,height,wear,np.ones_like(wear)],axis=-1)
