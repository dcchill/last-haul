from pathlib import Path
from collections import Counter
import numpy as np
import json,gzip,hashlib,re,struct
import io
from survey import PLAY,SKY,shp
from rooms import design_rooms, cutouts
from grounds import exclusions, stop_scene
from layout import rect, STOPS
from argparse import ArgumentParser
parser=ArgumentParser(description="Check the Badlands bake and optionally attach fresh review logs.")
parser.add_argument("--render",type=Path,action="append",default=[],help="Godot review log. Use once for each capture pass.")
parser.add_argument("--report",type=Path,help="Write the checked counts and measurements here.")
args=parser.parse_args()
data=Path("data/terrain/badlands.gz")
meta=json.loads(data.with_suffix(".json").read_text())
def raw(f,dt):
    n=struct.unpack('<I',f.read(4))[0]
    return np.frombuffer(f.read(n),dt)
def flag(f):
    return f.read(1)[0]
counts=Counter()
area=[0.,0.]
shared=[set(),set()]
with gzip.open(data,'rb') as f:
    while (k:=flag(f)):
        x,z=struct.unpack('<ii',f.read(8))
        points=raw(f,'f').reshape(-1,3)
        normals=raw(f,'f').reshape(-1,3)
        rgba=raw(f,'f').reshape(-1,4)
        idx=raw(f,'i').reshape(-1,3)
        mask=raw(f,'B')
        if len(mask):assert bytes(mask[:4])==b'\x89PNG'
        assert len(points)==len(normals)==len(rgba)
        assert np.isfinite(points).all() and np.isfinite(normals).all() and np.min(normals[:,1])>0
        a,b,c=points[idx].astype(float).transpose(1,0,2)
        center=(a+b+c)/3
        membership=shp.contains_xy(PLAY,center[:,0],center[:,2])
        assert all(membership==(k==1))
        assert shp.contains_xy(SKY,center[:,0],center[:,2]).all()
        q,r=b-a,c-a
        projected=(q[:,0]*r[:,2]-q[:,2]*r[:,0])*.5
        assert projected.min()>0
        area[k-1]+=projected.sum()
        counts['play_triangles' if k==1 else 'sky_triangles']+=len(idx)
        # Only boundary vertices can be shared.
        rem=(points[:,[0,2]]%8!=0).any(axis=1)
        shared[k-1].update(tuple(v) for v in points[rem])
    for key in ['play_triangles','sky_triangles']:assert counts[key]==meta['counts'][key]
    assert abs(PLAY.area-area[0])<1 and abs(SKY.area-sum(area))<SKY.length*.0005
    assert len(shared[0]&shared[1])>3000
    while (k:=flag(f)):
        a=raw(f,'f').reshape(-1,3)
        b=raw(f,'f').reshape(-1,3)
        assert len(a)==len(b) and len(a)%3==0 and np.isfinite(a).all()
        counts['solid_building_triangles' if k==1 else 'skyline_triangles']+=len(a)//3
    labels=['mesquite','creosote','bursage','yucca','stone','galleta']
    while (k:=flag(f)):
        a=raw(f,'f').reshape(-1,12)
        assert np.isfinite(a).all() and shp.contains_xy(PLAY,a[:,3],a[:,11]).all()
        counts[labels[k-1]]+=len(a)
    assert f.read(1)==b''
cells=data.with_name("badlands_cells.gz")
with cells.open("rb") as f:
    for x,z,off,n in meta["cells"]:
        assert f.tell()==off
        batch = io.BytesIO(gzip.decompress(f.read(n)))
        while (k:=flag(batch)):
            a=raw(batch,'f').reshape(-1,12)
            assert np.isfinite(a).all() and shp.contains_xy(PLAY,a[:,3],a[:,11]).all()
            assert np.max(np.abs(a[:,[3,11]].mean(axis=0)-[x,z]))<257
            counts[labels[k-1]]+=len(a)
        assert not batch.read()
    assert not f.read()
for key in labels:assert counts[key]==meta['counts'][key]
nav=data.with_name("badlands_nav.gz")
with gzip.open(nav,"rb") as f:
    vertices=raw(f,'f').reshape(-1,3)
    faces=raw(f,'i').reshape(-1,3)
    assert len(faces)==meta['counts']['navigation_triangles']
    assert np.min(faces)>=0 and np.max(faces)<len(vertices)
    assert shp.contains_xy(PLAY,vertices[:,0],vertices[:,2]).all()
plan=json.loads(data.with_name("badlands_plan.json").read_text())
assert len(plan["units"])==meta["counts"]["buildings"]==124
assert len(plan["rooms"])==meta["counts"]["walk_in"]==124
cover=shp.union_all([rect(x,z,w,d,yaw) for kind,x,y,z,w,d,h,yaw in plan["cover"]])
outdoor=[]
for unit, room, (source, expected, boxes) in zip(plan["units"],plan["rooms"],design_rooms(),strict=True):
    assert unit[9] and [*unit[:3],*unit[4:]]==list(source), unit
    assert room==json.loads(json.dumps(expected)) and room["fittings"], room["id"]
    assert all(abs(x)-hw>.9 for x,z,hw,hd in boxes), room["id"]
    for key,x,z,w,d in room["approach"]["plots"]:
        outline=next(cutouts(source,[(x,z+unit[6]/2,w/2,d/2)]))
        assert not outline.intersects(exclusions()) and not outline.intersects(cover),(room["id"],key)
        outdoor.append(outline)
    counts['fittings']+=len(room['fittings'])
    counts['partitions']+=len(room['walls'])
assert len(plan["sites"])==14 and len(plan["stops"])==20
assert len(plan["staging"])==len(STOPS)
for i,(name,x,z) in enumerate(STOPS):
    scene=plan["staging"][name]
    assert scene==stop_scene(i)
    for key,a,b,w,d,*yaw in [scene[:5],*scene[5:]]:
        outline=rect(x-4+a,z+2+b,w,d)
        assert not outline.intersects(exclusions()) and not outline.intersects(cover),(name,key)
        outdoor.append(outline)
assert len(outdoor)==len(shp.STRtree(outdoor).query(outdoor,predicate="intersects")[0])
counts["forecourt_and_roadside_solids"]=len(outdoor)
assert len(meta["strips"])==1
assert .75<1-len(plan["units"])/meta["counts"]["original_buildings"]<.85
for key in ("sites","cover","stops"):
    rows=np.array([row[1:4] for row in plan[key]])
    assert shp.contains_xy(PLAY,rows[:,0],rows[:,2]).all()
assert plan["metrics"]["peak_grade"]<.12
checks={'bytes':data.stat().st_size,'sha256':hashlib.sha256(data.read_bytes()).hexdigest(),
        'played_area_m2':round(area[0],2),'backdrop_area_m2':round(area[1],2),
        'shared_non_grid_vertices':len(shared[0]&shared[1]),'verified_counts':dict(counts),'render':{}}
checks["metrics"]=plan["metrics"]
checks["navigation_faces"]=len(faces)
checks["stream_cells"]=len(meta["cells"])
checks["bytes_with_streaming_and_navigation"]=sum(path.stat().st_size for path in [data,cells,nav])
print(checks["verified_counts"],area,checks["shared_non_grid_vertices"])
for path in args.render:
    log=path.read_text(encoding="utf-8")
    assert "SCRIPT ERROR" not in log and "ERROR:" not in log
    frames={name:dict(mean_frame_ms=float(ms),draw_calls=int(calls),primitives=int(prim)) for name,ms,calls,prim in re.findall(r'VIEW (\w+) .*? ms ([.\d]+) calls (\d+) triangles (\d+)',log)}
    assert frames and path.stem not in checks['render'], path
    checks['render'][path.stem]={'load_ms':int(re.search(r'load_ms (\d+)',log).group(1)),'views':frames}
if args.report:
    args.report.parent.mkdir(parents=True,exist_ok=True)
    args.report.write_text(json.dumps(checks,indent=2)+'\n')

