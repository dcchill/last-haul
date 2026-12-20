"""Build the River Bend natural landscape for the pre-construction review.

Input is the pinned, ungraded GeoWorld sample in metres. Cut the submerged
bed and a narrow trial highway grade. Preserve the rest of the survey. Output is reproducible
in the GeoWorld cache, separate from both the source and the active raid.
"""
from pathlib import Path
import json
import struct

import numpy as np
from scipy import ndimage as ndi
from scipy.spatial import cKDTree
from scipy.interpolate import CubicSpline

from build import at, block, tiles
from redrock import ROOT, WORK, STEP

SOURCE = Path(__file__).with_name("source") / "river_bend.npz"
DATUM = 1200
ROCKS = ["namaqualand_cliff_01", "namaqualand_cliff_02", "namaqualand_boulder_02",
         "namaqualand_boulder_05", "rock_face_02"]


def channel(h):
    # Trace the near-horizontal, hydroflattened samples connected to the
    # canyon bend. Close short sampling gaps but leave the islands intact.
    flat = (np.hypot(*np.gradient(h)) < .04) & (h < 8.4)
    labels, _ = ndi.label(ndi.binary_closing(np.pad(flat, 5, mode="edge"), iterations=3)[5:-5, 5:-5])
    tag = labels[550, 804]
    assert tag and labels[1000, 583] == tag
    river = labels == tag
    assert river[0:, -1].any() and river[-1].any()
    # Use only channel samples when continuing the surface into a bank.
    distance, nearest = ndi.distance_transform_edt(~(river & flat), return_indices=True)
    surface = ndi.gaussian_filter(h[tuple(nearest)], 2.5) + .24
    shore = distance * STEP
    wet = (shore < 24) & (h < surface + .22)
    basins, _ = ndi.label(wet)
    wet = basins == basins[550,804]
    # Preserve low oxbows as dry mud bars. Mask their unconnected water
    # triangles separately so an extrapolated stage cannot flood them.
    shore[~wet & (h < surface)] = np.maximum(shore[~wet & (h < surface)], 48)
    edge = ndi.distance_transform_edt(wet) - ndi.distance_transform_edt(~wet)
    depth = np.clip(ndi.gaussian_filter(edge,1.25)*.77+.18, .07, 4.8)
    bed = np.where(wet, np.minimum(h, surface-depth), h)
    assert (bed <= h).all()
    return surface, shore, bed


def triangle_height(y, p):
    # Same diagonal and step as the full resolution review mesh.
    ix, iz = ((p+6000)/STEP).T
    x, z = ix.astype(int), iz.astype(int)
    u, v = ix-x, iz-z
    a, b, c, d = y[z,x], y[z,x+1], y[z+1,x], y[z+1,x+1]
    return np.where(u+v <= 1, a+(b-a)*u+(c-a)*v, d+(c-d)*(1-u)+(b-d)*(1-v))


def write_mesh(out, vertices, faces, uv, normals=None):
    if normals is None:
        normals = np.zeros_like(vertices)
        a, b, c = vertices[faces].transpose(1,0,2)
        unit = np.cross(c-a, b-a)
        unit /= np.maximum(np.linalg.norm(unit, axis=1, keepdims=True), 1e-10)
        for i in range(3):
            np.add.at(normals, faces[:,i], unit)
    normals /= np.maximum(np.linalg.norm(normals, axis=1, keepdims=True), 1e-10)
    assert np.isfinite(vertices).all() and np.isfinite(normals).all()
    for arr in (vertices, normals, uv):
        block(out, arr.astype("<f4"))
    block(out, faces.astype("<i4"))


def canyon_road(h,wet):
    """Fit a trial two-lane approach through the narrow rock shelf.

    The crown and shoulders are separate from the surveyed surface. Only
    grade within 16 m of the centreline. Reject a flooded or broken route.
    """
    line = np.array([(-1144,148),(-1168,-115),(-1116,-247),(-994,-407),(-1008,-641),(-976,-790),(-903,-856),
              (-764,-894),(-627,-904),(-460,-867),(-270,-794),(-75,-729),(56,-724),(183,-731),
              (267,-777),(350,-891),(457,-1099),(521,-1273),(575,-1373),(604,-1488),(590,-1595),
              (572,-1720),(600,-1840),(652,-1955),(733,-2021),(843,-2052)])
    lengths = np.r_[0, np.cumsum(np.linalg.norm(np.diff(line,axis=0),axis=1))]
    chain = np.arange(0,lengths[-1],2.)
    p = CubicSpline(lengths,line)(chain)
    profile = ndi.gaussian_filter1d(at(h,p), 14)
    g = np.gradient(profile,chain)
    assert np.max(abs(g))<.085 and profile.min()>7
    print("Canyon road", chain[-1], "m, maximum grade", np.max(abs(g)))
    tree = cKDTree(p)
    z,x = np.mgrid[0:h.shape[0],0:h.shape[1]]
    near = (x>=595) & (x<=865) & (z>=485) & (z<=775)
    dist, idx = tree.query(np.c_[x[near],z[near]]*STEP-6000)
    # Extend the grade below both outer lanes. Pin the surface a little
    # below the asphalt. The gravel aprons bury their ends in the survey.
    falloff = np.clip((16-dist)/7,0,1)
    cut = (profile[idx]-h[near]-.15)*falloff
    previous = h[near].copy()
    h[near] += np.where(wet[near],0.,cut)
    along = np.gradient(p,axis=0)
    right = np.c_[-along[:,1],along[:,0]]/np.linalg.norm(along,axis=1,keepdims=True)
    span = np.array([-10,-7.8,-5,-3.8,0,3.8,5,7.8,10])
    v = (p[:,None,:]+span[None,:,None]*right[:,None,:]).reshape(-1,2)
    meter = np.tile(span,len(p))
    longitudinal = np.repeat(chain,len(span))
    road = np.repeat(profile,len(span)) + .16 - abs(meter)*.022
    # Along steep cuts a single vertex on the uphill side can intrude
    # into the outside lane through a diagonal. Lower just its supports.
    conflict = (abs(meter)<=5.) & (triangle_height(h,v)>road-.11)
    ix,iz = ((v[conflict]+6000)/STEP).T
    for col,row in [(np.floor(ix),np.floor(iz)),(np.ceil(ix),np.floor(iz)),
                    (np.floor(ix),np.ceil(iz)),(np.ceil(ix),np.ceil(iz))]:
        np.minimum.at(h,(row.astype(int),col.astype(int)),road[conflict]-.16)
    base = triangle_height(h,v)
    cut = h[near]-previous
    print("Road cut/fill", cut.min(), cut.max(), "edited", np.count_nonzero(cut))
    join = np.clip((abs(meter)-5.)/2.8,0,1)
    y = np.maximum(road,base+.03)*(1-join)+(base+.038)*join
    y[abs(meter)>8] -= .12
    assert np.max(abs(np.diff(y.reshape(-1,len(span))[:,3:6],axis=0)))/2 < .085
    pos = np.c_[v[:,0],y,v[:,1]]
    w = len(span)
    i = np.arange(len(pos)).reshape(-1,w)[:-1,:-1].ravel()
    faces = (i[:,None]+[0,1,w,w,1,w+1]).reshape(-1,3)
    if np.cross(pos[faces[0,2]]-pos[0],pos[1]-pos[0])[1]<0:
        faces = faces[:,::-1]
    return tree, (pos,faces,np.c_[meter,longitudinal])


def terrain(out, bed, surface, shore, flow, compacted=None, dunes=None):
    # One continuous mesh with a coarser step beyond helicopter access.
    seq = np.r_[0:390:3, 390:1111, 1113:1501:3]
    z, x = np.meshgrid(seq, seq, indexing="ij")
    q = z.ravel(), x.ravel()
    xz = np.column_stack((q[1],q[0]))*STEP-6000
    pos = np.c_[xz[:,0], bed[q], xz[:,1]]
    w = len(seq)
    ids = np.arange(w*w).reshape(w,w)[:-1,:-1].ravel()
    faces = (ids[:,None]+[0,1,w,w,1,w+1]).reshape(-1,3)
    dz, dx = np.gradient(bed, STEP)
    n = np.c_[-dx[q], np.ones(len(pos)), -dz[q]]
    cavity = ndi.gaussian_filter(bed, 5)-bed
    # Positive moisture is channel proximity. Negative is dry alluvium.
    damp = np.clip(1-shore/55, 0, 1)*np.clip(1-(bed-surface)/5, 0, 1)
    dry = ndi.gaussian_filter(np.clip(np.log1p(flow)-4,0,3), 1.2)/3
    uv = np.c_[cavity[q], np.where(damp[q] > 0, damp[q], -dry[q])]
    if compacted is not None:
        # 13 and -3 already saturate the terrain shader's ambient shading.
        # Reserve the remaining range for rolled fill under the open yards.
        uv[:,0]=np.where(compacted[q]>0,14+compacted[q]*20,np.clip(uv[:,0],-3.,13.))
    if dunes is not None:
        # Values below the usual [-1,1] moisture range carry sand coverage.
        uv[:,1]=np.where(dunes[q]>.01,-1.-2*dunes[q],uv[:,1])
    write_mesh(out, pos, faces, uv, n)
    # Only triangles in the river corridor. Extend beneath the banks.
    flooded = (shore[q] < 24) & (bed[q] < surface[q])
    j, inv = np.unique(faces[flooded[faces].any(axis=1)], return_inverse=True)
    water = pos[j].copy()
    water[:,1] = surface[q][j]
    # Drape the last dry ring under the bank even where the terrain
    # descends into a disconnected oxbow. No exposed cut triangle edge.
    dry_edge = ~flooded[j]
    water[dry_edge,1] = np.minimum(water[dry_edge,1],pos[j[dry_edge],1]-.19)
    write_mesh(out, water, inv.reshape(-1,3), np.c_[water[:,1]-pos[j,1],shore[q][j]],
               np.tile([0.,1.,0.], (len(j),1)))
    return np.hypot(dx,dz), damp, dry


def buttress(x, z, rx, rz, bottom, top, yaw, seed):
    """Undercut the softer beds. Split resistant caps along subvertical joints.

    The cross section changes as whole sheets peel back. Adjacent flutes
    share a top horizon but split to different depths at each joint.
    """
    rng = np.random.default_rng(seed)
    m, n = (144,110) if max(rx,rz)>34 else (74,45) if max(rx,rz)>10 else (49,32)
    a = np.arange(m)*2*np.pi/m
    v = np.linspace(0,1,n)[:,None]
    height = top-bottom
    phase = rng.uniform(-np.pi, np.pi, 15)
    lobes = sum(np.sin(a*k+phase[k])/k for k in range(2, 13))
    crest = np.sin(a*4+phase[0])+.4*np.sin(8*a+phase[1])
    y = bottom + v*height
    joints = np.zeros((n,m))
    for k in range(10):
        axis = k*.6283+rng.uniform(-.16,.16)+v*rng.uniform(-.19,.19)+.022*np.sin(9*v+phase[k])
        gap = (a-axis+np.pi)%(2*np.pi)-np.pi
        joints += np.exp(-np.abs(gap)*rng.uniform(13,36))*rng.uniform(.1,.28)*np.clip(v*2+.2,0,1)
    strike = y + .3*np.sin(2*a+phase[3]) + .15*crest
    # Vertical fractures and slabs persist through many metres of bedding.
    # Vary their angle and depth independently. Keep centimetre grooves
    # small on the skyline, where the old radius-relative cuts grew to 4 m.
    def relief(rows, columns):
        coarse = rng.standard_normal((rows,columns))
        return ndi.map_coordinates(coarse, np.broadcast_arrays(
            v*(rows-1), a*columns/(2*np.pi)), order=1, mode="grid-wrap")
    long = relief(4,21)
    chips = relief(19,58)
    relief_mid = relief(8,35)
    detail = relief(52,102)
    crest = crest + .61*long[-1]+.22*relief_mid[-1]
    joint = np.maximum(0.,.18-np.abs(long+.34*relief_mid))/.18
    taper = .14*v + .13*np.maximum((v-.9)/.1,0)**2
    bedding = (.046*np.sin(strike*2.6)+.073*np.sin(strike*.63)+.055*np.cos(strike*1.15))/min(rx,rz)
    peel = (.064*np.exp(-((v-.29)/.067)**2)+.05*np.exp(-((v-.65)/.028)**2))*min(1.,13/height)
    radius = (1.09-taper-peel-joints+lobes*.154+bedding-.049*joint+
              .044*long+.024*relief_mid+.013*chips+.006*detail)
    radius += .52*(1-np.minimum(1,v/.39))**2
    def angle(c):
        return np.sign(c)*np.abs(c)**.85
    u = radius*angle(np.cos(a))*rx
    w = radius*angle(np.sin(a))*rz
    yaw = np.radians(yaw)
    u, w = u*np.cos(yaw)-w*np.sin(yaw), w*np.cos(yaw)+u*np.sin(yaw)
    y = y + (crest*.039-joints*.27)*height*v**6 + .014*height*np.sin(a*3+phase[2]) + .002*height*chips
    # Low spurs shear along the regional dip towards the valley floor.
    if height<110 and top>24:
        y += np.clip((u-w)*.34,-.16*height,.16*height)*v**1.6
        u += rx*.34*(v-.6)
    points = np.c_[x+u.ravel(),y.ravel(),z+w.ravel()]
    # Weather back the crown in rings. A single triangle fan extending
    # from a split rim to its centre creates long diagonal knife edges.
    rings = 14 if m>100 else 7
    t = np.linspace(0,1,rings+2)[1:-1,None]
    cap_x, cap_z = (1-t)*u[-1], (1-t)*w[-1]
    cap_y = y[-1]*(1-t)**2 + (top+.006*height)*(1-(1-t)**2)
    cap_y += (np.sin(.73*cap_x+.42*cap_z)+.56*np.sin(2.27*cap_z-.18*cap_x)+
              .44*np.cos(2.13*cap_x+cap_z))*np.sin(t*np.pi)*min(.32,.014*height)
    points = np.vstack((points,np.c_[x+cap_x.ravel(),cap_y.ravel(),z+cap_z.ravel()]))
    n += rings
    p = np.arange(m*(n-1))
    r = p+1-(p%m==m-1)*m
    sides = np.stack((p,r,p+m,p+m,r,r+m),-1).reshape(-1,3)
    cap = np.arange(m)+(n-1)*m
    foot = np.arange(m)
    faces = np.r_[sides, np.c_[cap,np.roll(cap,-1),np.full(m,len(points))],
                  np.c_[np.roll(foot,-1),foot,np.full(m,len(points)+1)]]
    points = np.vstack((points, [x,top+.006*height,z],[x,bottom-2,z]))
    return points, faces


def formations(out, y, slope, road):
    # X, Z, half-widths, basal level relative to surveyed centre, exposed
    # height above the centre, bearing. Break the continuous rim at the bend.
    groups = [
        (308,-1612,57,86,-185,20,-14), (339,-1738,54,74,-188,8,-11),
        (347,-1867,62,85,-208,13,6), (372,-1980,61,73,-186,4,13),
        (273,-1497,54,64,-155,22,-14), (250,-1408,42,45,-135,12,-26),
        (176,-1224,58,77,-121,16,-24), (78,-1102,52,38,-82,14,24),
        (-236,-1122,75,45,-86,20,-8), (-497,-1162,83,42,-143,11,-4),
        # A split cap with two surviving fins and a separate eastern needle.
        (585,-457,117,87,-90,102,21), (735,-382,82,68,-90,133,24),
        (816,-313,42,37,-92,109,17), (900,-281,33,24,-99,78,20),
        (1143,55,150,83,-127,55,38), (1329,233,100,68,-128,43,26),
        (-529,-650,62,38,-92,53,52), (-411,-533,30,26,-84,47,30),
        # Low overhangs on both sides of a passage above the river terrace.
        (542,-1513,7,10,-6,7,-15), (561,-1521,6,13,-8,11,-25),
        (562,-1498,8,9,-6,6,20), (567,-1541,11,8,-8,7,3),
    ]
    # Talus aprons and subsidiary spurs descend along the southeast fault.
    # Sample the real scarp before seating any lower ledge. The foot of
    # each buttress is below the lowest sample in its footprint.
    for x,z,rx,rz,height,angle in [
            (-370,-326,62,43,39,48),(-339,-230,34,25,37,7),
            (-192,-207,49,76,47,18),(-115,-110,33,51,31,-9),
            (68,94,94,48,69,47),(118,153,61,37,49,15),(230,209,35,26,30,53),
            (274,298,42,49,54,12),(285,346,25,15,34,-19),
            (398,358,38,43,36,25),(420,423,42,31,33,19),
            (467,433,28,29,35,37),(572,544,63,39,49,17),(677,603,74,40,25,35),
            (849,917,66,41,23,50),(967,1008,39,22,25,57),
            (1508,1235,104,65,47,21),(1537,1331,64,36,37,41),
            (1392,1157,49,43,46,-36),(1460,1225,46,24,25,51)]:
        rr = int(max(rx,rz)*1.67/STEP)+1
        ix,iz = 750+x//STEP,750+z//STEP
        base = float(y[iz-rr:iz+rr+1,ix-rr:ix+rr+1].min() - y[iz,ix])-12
        groups.append((x,z,rx,rz,base,height,angle))
    # Smaller exfoliated fans at cliff toes. Trace a family of spurs
    # instead of stamping one boulder at set intervals across the slope.
    rng = np.random.default_rng(732)
    for x,z,rx,rz,_,height,angle in groups.copy():
        if z < -800 or height < 18:
            continue
        for j in range(rng.integers(4,10)):
            t = rng.uniform(-.35,1.9)
            size = min(rx,rz)*rng.uniform(.12,.58)
            cx = x - rx*np.cos(t)*rng.uniform(.77,1.55)
            cz = z + rz*np.sin(t)*rng.uniform(.95,1.8)
            groups.append((cx,cz,size,size*rng.uniform(.45,1.4),-2.5*size,
                           height*rng.uniform(.10,.51),angle+rng.uniform(-33,32)))
    # Trace the edges of steep beds beyond the authored landmarks.
    # Orient the long axis perpendicular to the fall line. Sample the
    # upper lip upslope to avoid growing unrelated towers on the skyline.
    gz,gx = np.gradient(ndi.gaussian_filter(y,1.5),STEP)
    iz,ix = np.nonzero(slope[448:1052,448:1052]>1.23)
    candidates = np.stack([ix+448, iz+448],axis=1)
    occupied = np.zeros_like(y, dtype=bool)
    apron = []
    for ix,iz in rng.permutation(candidates):
        if occupied[iz,ix]:
            continue
        x,z = (ix-750)*STEP,(iz-750)*STEP
        u = np.array([gx[iz,ix],gz[iz,ix]])
        u /= max(np.linalg.norm(u),.001)
        rx = rng.uniform(12,32)
        rz = rx*rng.uniform(.36,.61)
        if road.query([x,z])[0] < 15+2*rx:
            continue
        lip = triangle_height(y, np.array([np.array([x,z])+u*rz*1.65]))[0]
        height = float(lip-y[iz,ix])+rng.uniform(-5,5)
        if height < 9:
            continue
        span = int(rx/STEP*1.43)+1
        occupied[iz-span:iz+span+1,ix-span:ix+span+1] = True
        apron.append((x,z,rx,rz,-1.3*height,height,np.degrees(np.arctan2(u[1],u[0]))+90))
    groups.extend(apron)
    out.write(struct.pack("<I", len(groups)))
    for i, (x,z,rx,rz,base,height,angle) in enumerate(groups):
        centre = triangle_height(y,np.array([[x,z]]))[0]
        points, faces = buttress(x,z,rx,rz,centre+base,centre+height,angle,38+i)
        # A basal ring cannot hang in the air when it crosses a ravine.
        foot = faces[faces[:,2]==len(points)-1,0]
        anchor = np.r_[foot,len(points)-1]
        floor = triangle_height(y,points[anchor][:,[0,2]])
        points[anchor,1] = np.minimum(points[anchor,1], floor-3)
        write_mesh(out, points, faces, np.zeros((len(points),2)))
    print("Formation sites", len(groups))


def seat_scan(key, y, q, scale, c, s, target):
    """Fit the foot of each adapted GLB against the actual ground triangles."""
    buf = (ROOT/"assets/third_party/polyhaven"/key/"ledge.glb").read_bytes()
    n, = struct.unpack_from("<I",buf,12)
    gltf = json.loads(buf[20:20+n])
    pos = gltf["meshes"][0]["primitives"][0]["attributes"]["POSITION"]
    field = gltf["accessors"][pos]
    view = gltf["bufferViews"][field["bufferView"]]
    assert field["componentType"] == 5126 and view.get("byteStride",12)==12
    xyz = np.frombuffer(buf,"<f4",count=3*field["count"],
                        offset=28+n+view.get("byteOffset",0)+field.get("byteOffset",0)).reshape(-1,3)
    # Lowest actual mesh vertex in each populated cell of the foot.
    uv = xyz[:,[0,2]]
    key = np.floor(5.999*(uv-uv.min(0))/np.ptp(uv,axis=0)).astype(int)@[1,6]
    low = xyz[:,1].argsort()
    foot = xyz[low[np.unique(key[low],return_index=True)[1]]]
    limits = []
    for x,h,z in foot:
        here = q+np.c_[c*x+s*z,c*z-s*x]
        limits.append(triangle_height(y,here)-h*scale)
    # Bury at least half the footprint plus a shallow sediment allowance.
    seated = np.minimum(target, np.median(limits,axis=0)-.04*scale)
    assert np.all(np.max(limits,axis=0)>seated)
    return seated


def population(out, y, slope, damp, dry, shore, surface, road, cleared=None, dunes=None):
    # Linked patches on alluvial slopes and along the two river banks.
    rng = np.random.default_rng(7245)
    p = rng.uniform(-2600,2600,(1580000,2))
    # Smaller satellite groups jut from one side of a patch, leaving open sand.
    parent = p[:610000]
    p = np.concatenate([p, parent+rng.normal(0,2.9,parent.shape),
                        parent+rng.normal(0,1.3,parent.shape)])
    h = triangle_height(y,p)
    grade = at(slope,p)
    water = at(shore,p)
    bank = np.maximum(at(damp,p), np.clip(1-water/92,0,1))
    wash = at(dry,p)
    soil = rng.uniform(-1,1,(151,151))
    patches = ndi.map_coordinates(soil, [(p[:,1]+6000)/80,(p[:,0]+6000)/80], order=3)
    thrive = np.clip(.68+.49*patches+bank*.59+wash*.52-.57*grade,.045,1.)
    if dunes is not None:
        thrive *= np.clip(1.14-1.38*at(dunes,p),.017,1.)
    viable = ((water > 26) | (h > at(surface,p)+.4)) & (grade<.93)
    corridor = (p[:,0] < 910) & (p[:,0] > -1210) & (p[:,1] < 175) & (p[:,1] > -2100)
    if cleared is not None:
        import shapely as shp
        shp.prepare(cleared)
        viable &= ~shp.contains_xy(cleared,p[:,0],p[:,1])
        corridor = np.ones(len(p),bool)
    clear = np.full(len(p), 100.)
    clear[corridor] = road.query(p[corridor], distance_upper_bound=36)[0]
    viable &= clear > 7.4
    kind = rng.choice([1,2,3,4,5],len(h),p=[.23,.24,.13,.18,.22])
    kind[(grade>.45) & (rng.random(len(h))<.7)] = 4
    willows = (water<83)&(h<at(surface,p)+5.4)&(grade<.38)&viable & (patches>-.48)
    kind[willows & (rng.random(len(h))<.116)] = 0
    kind[(bank>.45)&(kind==4)] = 2
    keep = viable & ((rng.random(len(h))<thrive) | (kind==0))
    p, kind, h = p[keep], kind[keep], h[keep]
    # Fragments below steep talus, larger ledges at the foot of the cliff.
    grade = at(slope,p)
    clear = clear[keep]
    low = (kind==4)&(grade<.21)
    kind[low] = rng.choice([4,8,9],low.sum(),p=[.80,.085,.115])
    talus = (grade>.21) & (grade<.78) & (kind==4)
    kind[talus] = rng.choice([4,6,7,8,9,10],talus.sum(),p=[.56,.007,.003,.2,.19,.04])
    kind[(kind==6)&(clear<14) | (kind==7)&(clear<21)] = 4
    gz,gx = np.gradient(y,STEP)
    for k in range(11):
        idx = np.where(kind==k)[0]
        if k==0 or k>=6:
            radius = [4,0,0,0,0,0,10,21,2.5,1.35,4][k]
            pairs = cKDTree(p[idx]).query_pairs(radius,output_type="ndarray")
            idx = np.delete(idx,np.unique(pairs[:,1]))
        q = p[idx]
        scale = rng.uniform(.65,1.35,len(q))
        if k==0:
            scale *= rng.uniform(.57,1.26,len(q))
        elif k in (1,2,3,5):
            scale *= rng.uniform(.9,1.98,len(q))
        elif k==4:
            scale *= rng.uniform(.18,1.06,len(q))
        elif k in (8,9):
            scale *= np.clip(.31+at(slope,q)*2,.24,1.12)
        angle = rng.uniform(-np.pi,np.pi,len(q))
        if k in (6,7):
            angle = (np.arctan2(at(gx,q),at(gz,q))+rng.uniform(-.32,.32,len(q))+
                     np.pi*rng.integers(0,2,len(q)))
        c,s = np.cos(angle)*scale,np.sin(angle)*scale
        zero = np.zeros(len(q))
        sink = [0,.05,.045,.06,.019,.01,2.28,3.74,.36,.21,1.15][k]
        origin = h[idx]-scale*sink
        if k>=6:
            origin = seat_scan(ROCKS[k-6],y,q,scale,c,s,origin)
        buf = np.column_stack([c,zero,s,q[:,0],zero,scale,zero,origin,
                               -s,zero,c,q[:,1]]).astype("<f4")
        for _,_,ids in tiles(q,np.zeros(len(q),bool),384 if k==0 else 128):
            out.write(bytes([k+1]))
            block(out,buf[ids])
        print(k,len(q))
    out.write(b"\0")


def rills(h, surface, shore, flow):
    # Following the survey's D8 catchments, cut channels into fan material.
    # Stay above the water and leave hard walls and the floodplain alone.
    slope = np.hypot(*np.gradient(h, STEP))
    channels = ndi.gaussian_filter(np.clip(np.log1p(flow)-4,0,4)/4,.62)
    erodible = np.clip((h-surface-4)/7,0,1)*np.clip((shore-36)/88,0,1)
    erodible *= np.clip((.73-slope)/.38,0,1)
    h -= erodible*channels*2.6


def main():
    WORK.mkdir(parents=True,exist_ok=True)
    temp = WORK/"landscape.tmp"
    with np.load(SOURCE) as data, temp.open("wb") as out:
        assert list(data["origin"]) == [624968,4272808] and data["step"] == STEP
        h = data["elevation"]-DATUM
        surface, shore, bed = channel(h)
        wet = (shore < 24) & (bed < surface)
        riverbed = bed[wet]
        rills(bed,surface,shore,data['flow'])
        route, ribbon = canyon_road(bed,wet)
        assert np.array_equal(riverbed,bed[wet])
        assert np.min(triangle_height(bed-surface,route.data))>1.8
        slope, damp, dry = terrain(out,bed,surface,shore,data["flow"])
        write_mesh(out,*ribbon)
        formations(out,bed,slope,route)
        population(out,bed,slope,damp,dry,shore,surface,route)
    temp.replace(WORK/"landscape.bin")


if __name__ == "__main__":
    main()
