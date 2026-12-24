"""Offline street sections, frontage grading and joined pavement for Woodlands.

All dimensions are metres. Partition the surface once, then share the vertices
between the material groups, streaming tiles, the collider and the Recast bake.
Requires Shapely >= 2.1, SciPy and NumPy.
"""
import math
from collections import defaultdict

import numpy as np
import shapely as sh
from scipy.interpolate import RBFInterpolator
from shapely.geometry import LineString, Point, Polygon, box


def terrain(dem, points):
    x,z = ((np.asarray(points)+[4500,7000])/4).T
    i,j = x.astype(int),z.astype(int)
    u,v = x-i,z-j
    a,b,c,d=dem[j,i],dem[j,i+1],dem[j+1,i],dem[j+1,i+1]
    return np.where(u+v<=1,a+(b-a)*u+(c-a)*v,d+(c-d)*(1-u)+(b-d)*(1-v))


def controls(rows,plans,dem,world):
    # A soft control inside each wall prevents uphill ground breaking
    # through a room. Hold steps and column feet much more tightly.
    samples=[]
    for r in rows:
        p=plans[r['id']]
        x,y,z=r['destination']
        def anchor(u,v,h,weight):
            a,b=world(x,z,r['turn'],u,v)
            samples.append([a,b,y+h,weight])
        for a in p['aprons']:
            o=next(o for o in p['openings'] if o['id']==a['portal'])
            dx,dz={'front':(0,1),'rear':(0,-1),'west':(-1,0),'east':(1,0)}[o['wall']]
            u,_,v=o['at']
            for lateral in (-.35,0,.35):
                anchor(u+dx*a['length']+lateral*dz,v+dz*a['length']+lateral*dx,-a['drop']-.012,.08)
        for f in p.get('streetscape',[]):
            u,h,v=f['at']
            if f['kind'] in ('weeds','grass'):
                continue
            anchor(u,v,h,.42 if 'maple' in f['kind'] else .09)
        for u in [-.42*p['width'],.42*p['width']]:
            for v in [-.5,-p['depth']+.4]:
                original=terrain(dem,[world(x,z,r['turn'],u,v)])[0]
                anchor(u,v,np.clip(original-y,-.77,-.29),12.)
    # Regularise the surface toward the unaltered survey between parcels.
    for x in range(-2540,-2000,12):
        for z in range(60,428,12):
            samples.append([x,z,dem[(z+7000)//4,(x+4500)//4],32.])
    s=np.array(samples)
    return RBFInterpolator(s[:,:2],s[:,2],smoothing=s[:,3],kernel='thin_plate_spline')


def smooth(t):
    t=np.clip(t,0,1)
    return (3-2*t)*t*t


def deck(rows,plans,plots,paths,lots,dem,world,links,regional):
    # The carriageways join before offsetting the curb. Protect both
    # existing regional ribbons and keep their centreline and grades.
    streets={k:p.buffer(w/2,cap_style='flat') for k,(w,p) in paths.items() if k!='Historic approach'}
    road=sh.union_all(list(streets.values())).buffer(2.6).buffer(-2.6).simplify(.035)
    protected=sh.union_all([regional[i][1].buffer(regional[i][0]+.1) for i in (17,34)])
    shell=sh.union_all(list(plots.values()))
    pads=sh.union_all(list(lots.values()))
    foot=sh.union_all([p.buffer(2.2,join_style='mitre') for p in plots.values()])
    # Walks follow developed frontages. The end of the mill run and the
    # creek approach get a gravel verge, without a kerb in the meadow.
    walks=sh.union_all([streets[k].buffer(2.2) for k in ('Market','East Main','Court','Hotel','Orchard')])
    walks=walks.intersection(pads.buffer(15)).union(pads.buffer(.85,join_style='mitre'))
    walks=walks.union(box(-2319,211,-2236,218.95)).union(box(-2245,151,-2238,314))
    apron=sh.union_all([foot,walks,road.buffer(1.4)])
    apron=apron.buffer(1.2).buffer(-1.2).difference(protected).simplify(.045)
    # Keep a return on the blind end by the last pair of apartment buildings.
    apron=apron.union(Point(-2034,124).buffer(7.1))
    road=road.union(Point(-2034,124).buffer(5.6))
    curb=road.buffer(.27).difference(road).intersection(walks)
    access=sh.union_all([LineString(line).buffer(2.65) for line in links.values()])
    brick=box(-2325,196,-2228,319).union(box(-2234,210,-2146,240))
    cross=[]
    paint=[]
    for (x,z),direction in [((-2234,223),'both'),((-2234,332),'east'),((-2331,221),'east')]:
        for j in range(-5,6):
            if direction=='both':
                for side in [-1,1]:
                    cross.append(box(x+j*.78-.18,z+side*8-1.28,x+j*.78+.18,z+side*8+1.28))
            for side in ([1,-1] if direction=='both' else [1]):
                cross.append(box(x+side*8-1.28,z+j*.65-.17,x+side*8+1.28,z+j*.65+.17))
    cuts=access.union(sh.union_all(cross).buffer(1.7)).union(protected.buffer(2.5))
    for k in ('Market','East Main','Court','Hotel'):
        line=paths[k][1]
        other=sh.union_all([p for n,p in streets.items() if n!=k]).buffer(6.5)
        for dist in np.arange(4,line.length-4,7.):
            stripe=LineString([line.interpolate(dist),line.interpolate(dist+2.6)])
            if stripe.disjoint(other):
                paint.append(stripe.buffer(.063,cap_style='flat'))
    yellow,white=sh.union_all(paint),sh.union_all(cross)
    # No second layer under shop floors. Elevation interpolation retains a
    # short overlap under the masonry, including at oblique corner parcels.
    skin=apron.difference(shell.buffer(-.18))
    layers=[('white',white.intersection(road)),('yellow',yellow.intersection(road)),
            ('asphalt',road),('granite',curb),('brick',walks.intersection(brick)),
            ('concrete',walks),('yard',foot),('gravel',apron)]
    shapes=[]
    for name,area in layers:
        patch=skin.intersection(area)
        skin=skin.difference(area)
        shapes.append((name,patch))
    # Node all edges in the same operation to prevent cracks wherever a
    # crossing, material seam, tile edge or grading break meets another edge.
    lines=[p.boundary for _,p in shapes if not p.is_empty]
    lines.extend(apron.buffer(-margin).simplify(.06).boundary for margin in (.6,1.8))
    lines.extend(LineString([(x,50),(x,430)]) for x in range(-2532,-2010,3))
    lines.extend(LineString([(-2540,z),(-2010,z)]) for z in range(60,430,3))
    parts=sh.get_parts(sh.polygonize([sh.union_all(lines,grid_size=.002)]))
    parts=parts[sh.area(parts)>.0001]
    centres=sh.point_on_surface(parts)
    triangles=[]
    labels=[]
    for name,p in shapes:
        sh.prepare(p)
        chosen=sh.contains(p,centres)
        tris=sh.get_parts(sh.constrained_delaunay_triangles(parts[chosen]))
        if not len(tris):
            continue
        xy=sh.get_coordinates(tris).reshape(-1,4,2)[:,:3,:]
        # Clockwise front faces in Godot's right-handed X,Y,Z space.
        triangles.append(xy[:,::-1,:])
        labels.extend([name]*len(xy))
        parts,centres=parts[~chosen],centres[~chosen]
    tris=np.concatenate(triangles)
    points,indices=np.unique(tris.reshape(-1,2),axis=0,return_inverse=True)
    indices=indices.reshape(-1,3)
    heights=controls(rows,plans,dem,world)
    grid=np.array([(x,z) for x in range(-2540,-2008,4) for z in range(52,428,4)])
    near=sh.distance(apron,sh.points(grid))
    keep=(near<12)&(sh.distance(protected,sh.points(grid))>1.5)
    grid=grid[keep]
    original=terrain(dem,grid)
    level=heights(grid)
    inside=sh.distance(apron.boundary,sh.points(grid))
    depth=.21+.14*smooth(inside/3)
    dst=np.round((original+(level-depth-original)*smooth((12-near[keep])/9))/.02)*.02
    subgrade=dem.copy()
    subgrade[(grid[:,1]+7000)//4,(grid[:,0]+4500)//4]=dst
    ground=terrain(subgrade,points)
    border=sh.distance(apron.boundary,sh.points(points))
    dr=sh.distance(road.boundary,sh.points(points))
    outside=sh.distance(road,sh.points(points))
    rise=.102*smooth(outside/.24)*smooth(sh.distance(cuts,sh.points(points))/1.2)
    rise*=smooth((2.3-sh.distance(walks,sh.points(points)))/2.3)
    h=heights(points)+rise
    # Feather out through the verge below grade. Transitions at existing
    # road edges finish flush with the DEM instead of a double surface.
    rim=sh.distance(protected,sh.points(points))
    h=ground+np.maximum(.048,h-ground)*smooth(border/1.75)-.032*(1-smooth(border/.45))*smooth(rim)
    vertices=np.column_stack((points[:,0],h,points[:,1],np.clip(1.-dr/2,0,1)))
    tiles=defaultdict(lambda:defaultdict(list))
    for tri,name in zip(indices,labels):
        a,b,c=points[tri]
        cross=(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
        if abs(cross)<.00001:
            continue
        x,z=np.floor((a+b+c)/288).astype(int)
        tiles[f'Tile_{x}_{z}'][name].extend((tri if cross>0 else tri[::-1]).tolist())
    fixtures=[]
    # Reuse the installed 8 pedestrian signals, 15 manholes and 52 inlets.
    for z in (223,332):
        for sx in (-1,1):
            for sz in (-1,1):
                fixtures.append(['signal',-2234+sx*6.25,z+sz*(5.6 if z==223 else 4.8),0 if sz<0 else math.pi])
    for path,count,drains in [('Market',4,14),('East Main',4,12),('Hotel',2,6),('Works',2,6),
                              ('Franklin',1,4),('Court',1,4),('Orchard',1,4),('Mill',0,2)]:
        w,line=paths[path]
        for i in range(count):
            fixtures.append(['cover',*line.interpolate((.5+i)/count,normalized=True).coords[0],0])
        for i in range(drains//2):
            d=line.length*(i+.5)/(drains//2)
            a,b=line.interpolate(d-.5),line.interpolate(d+.5)
            angle=math.atan2(a.y-b.y,b.x-a.x)
            for side in (-1,1):
                u,v=world(*line.interpolate(d).coords[0],math.degrees(angle),0,side*(w/2-.31))
                fixtures.append(['drain',u,v,angle])
    assert len(fixtures)==75
    print('Streets',len(tiles),'tiles',len(indices),'faces',len(grid),'grades',
          'cut/fill',np.round([min(dst-original),max(dst-original)],2),'area',round(apron.area))
    # Reserve the paved strips and buildings only. Keep undergrowth and
    # the local tree stream in the irregular yards and vacant land.
    mask=[]
    for z in range(52,426,2):
        runs=apron.intersection(LineString([(-2540,z),(-2000,z)]))
        for run in sh.get_parts(runs):
            a,_,b,_=run.bounds
            mask.append([round(a,2),z,round(b-a,2)])
    return dict(mask=mask,vertices=vertices.round(5).tolist(),tiles=tiles,
                cuts=np.column_stack((grid[:,0],dst,grid[:,1])).round(3).tolist(),fittings=fixtures)
