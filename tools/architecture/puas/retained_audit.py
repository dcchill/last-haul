"""Check the exported plinths below uphill returns and the sealed downhill frontages.

Run this in addition to lots, city_barriers and the route suite. This checks
ordinary collision boxes under the far part of split plans, and the fixed
leaves on the exposed retaining base where there is no room-level doorway.
"""
import argparse
from itertools import product
import json
from math import dist
from pathlib import Path

from .city_check import file_digest
from .city_plan import OUT,world
from .financial_sections import measured
from .plan import ROOT,require
from .streets_check import read


def backed(solids,xyz):
    for material,center,dims,axes in solids:
        if material not in ("concrete","metal","wood"):
            continue
        offset=[a-b for a,b in zip(xyz,center)]
        if all(abs(sum(a*b for a,b in zip(axis,offset)))<=width*.5+.0005
               for axis,width in zip(axes,dims)):
            return True
    return False


def retaining(p,solids,surface):
    block=p.get("slope",p.get("block"))
    if not block:
        return None
    uid=p["id"]
    w,d=p["width"]*.5,p["depth"]
    y=p["origin"][1]
    far=block["full"]
    answer=dict(id=uid,closed=[],retained=None)
    if far>d:
        upper=block["extension"]
        expected=[world(p,x,z) for x,z in ((-w,0),(w,0),(w,-far),(-w,-far))]
        require(upper["required"] and upper["feasible"] and upper["footprint"]==expected
                and p["volumes"][1]["rect"]==[-w,-far,w,0],"stale upper footprint "+uid)
        candidates=[]
        for kind,at,size,axes in solids:
            if kind!="concrete" or dist([at[0],at[2],size[0],size[2]],
                                        [0,-(d+far)*.5,w*2,far-d])>.0005:
                continue
            if all(dist(axis,unit)<.00001 for axis,unit in zip(axes,((1,0,0),(0,1,0),(0,0,1)))):
                candidates.append((at[1],size[1]))
        require(len(candidates)==1,"missing or repeated retained plinth "+uid)
        center,h=candidates[0]
        lower,higher=measured(p,surface,[-w,-far,w,-d])
        bearing=y+center+h*.5
        bottom=y+center-h*.5
        require(lower-bottom>.09 and bearing-higher>=.0789 and
                abs(bearing-(y+p["floors"][1]["y"]-.30))<.0002,
                "retained support outside actual ground or plate "+uid)
        answer["retained"]=dict(embed_m=round(lower-bottom,4),cover_m=round(bearing-higher,4),
                                depth_m=round(far-d,5))
    for gate in block.get("closed_front",[]):
        x,base,span=gate["x"],gate["y"],gate["span"]
        # At desk height a full, closed plane must still exist behind the
        # hardware. Agency's entrance uses a recessed upper-storey leaf.
        z=-.15 if base==0 else -.013
        points=[(x+span*dx,base+h,z) for dx,h in product((-.384,-.197,0,.197,.384),(.159,.87,1.24,2.166))]
        require(all(backed(solids,q) for q in points),"unbacked street closure "+uid)
        n=gate.get("treads",0)
        toe=.87+(n-1)*.351 if n else 1.22
        lip=base-(n-1)*gate["rise"] if n else base
        width=1.3 if n else 2.60
        terrain,gap=surface.sample([world(p,x+width*j*.125,toe) for j in range(-8,9)])
        delta=y+lip-terrain
        require(max(gap)<1e-6 and min(delta)>(.028 if n else .79)
                and max(delta)<(.213 if n else 1.528),"recheck exposed step or dock "+uid)
        answer["closed"].append(dict(x=x,fixed_contacts=len(points),
            street_rise_m=[round(float(extreme(delta)),4) for extreme in (min,max)]))
    return answer


def audit(path):
    from .streets_audit import Surface
    surface=Surface()
    results=[]
    stage=read(path/"data/puas/richmond/stage.json")
    for name in stage["properties"]:
        manifest=path/OUT.relative_to(ROOT)/(name+".json")
        p=read(manifest)
        if "slope" not in p and "block" not in p:
            continue
        report=read(manifest.with_suffix(".assembly.json"))
        require(p["id"]==name and report["manifest_sha256"]==file_digest(manifest)
                and report["geometry_sha256"]==file_digest(manifest.with_suffix(".glb")),
                "rebuild stale assembly "+name)
        results.append(retaining(p,report["solids"],surface))
    require(results,"no retained building assemblies")
    return results


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project",type=Path,nargs="?",default=ROOT)
    print(json.dumps(audit(parser.parse_args().project),indent=2,allow_nan=False))

