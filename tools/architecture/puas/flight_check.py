"""Verify East Main straight flights against the original walking surface.

blender -b --factory-startup --python-exit-code 1 --python tools/architecture/puas/flight_check.py
"""
import json
from pathlib import Path
import sys


def check():
    here = Path(__file__).resolve().parent
    sys.path.insert(0,str(here))
    from city_build import f, profiles, ROOT
    from lunch_build import stair
    from east_flight_build import flight

    def emit(fn,*args):
        f.groups.clear()
        profiles.solids.clear()
        fn(*args)
        return profiles.solids.copy()

    signatures = set()
    for number,kind in [(1783,"hall"),(1787,"works"),(1791,"club"),(1793,"flat")]:
        document = ROOT/"assets/puas/downtown"/f"main_{number}.json"
        plan = json.loads(document.read_text())
        plan.update(stairs=plan["stairs"][:1], floors=plan["floors"][:2])
        baseline = emit(stair,plan)
        candidate = emit(flight,plan,kind)
        if len(baseline)!=1 or candidate!=baseline or set(f.groups)!={"Stairs","Lighting"}:
            raise ValueError(f"{number} changed stair collision or group partition")
        assembly = json.loads(document.with_suffix(".assembly.json").read_text())
        if json.loads(json.dumps(candidate[0])) not in assembly["solids"]:
            raise ValueError(f"{number} did not install this walking surface")
        spec = plan["stairs"][0]
        lo,end,hi,front = spec["rect"]
        rise = plan["floors"][1]["y"]
        bare = []
        for mat,verts,_,_ in f.groups["Stairs"]:
            # Bracket anchors enter the plaster by 6 mm.
            seat = .007 if mat in ("gilt","cast") else .001
            if min(v.x for v in verts)<lo-seat or max(v.x for v in verts)>hi+seat:
                raise ValueError(f"{number} step or rail outside well")
            if mat in ("walnut","wood") and max(v.x for v in verts)-min(v.x for v in verts)>hi-lo-.116:
                bare.append((max(v.y for v in verts),max(v.z for v in verts)))
        count = spec["steps"]
        expected = [((i+1)*rise/count,front-i*(front-end)/count+.0285) for i in range(count)]
        if len(bare)!=count or any(abs(y-a)>.0001 or abs(z-b)>.0001 for (y,z),(a,b) in zip(bare,expected)):
            raise ValueError(f"{number} altered tread count, nosing or rise")
        glass = [verts for m,verts,_,_ in f.groups["Lighting"] if m=="opal"]
        if len(glass)!=3:
            raise ValueError(f"{number} missing stair lights")
        for i,verts in enumerate(glass):
            center = sum(verts[1:],verts[0].copy())/len(verts)
            station = f.V((lo+.256,2.47+.36*rise*i,front-.594-.3635*(front-end)*i))
            if (center-station).length>.09:
                raise ValueError(f"{number} lighting displaced")
        signatures.add(tuple(sorted(set(m for m,*_ in f.groups["Stairs"]))))
        print(f"Verified {number} {kind} {count} steps, unchanged rake and three light stations")
    if len(signatures)!=4:
        raise ValueError("Shared finish schedule across different uses")


if __name__=="__main__":
    check()
