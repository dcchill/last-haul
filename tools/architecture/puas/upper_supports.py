"""Check upper-storey extensions against the exported solids and street mesh.

Run with the survey interpreter after lots and retained_audit. Include all
eight split footprints, even the civic sites and the open goods court. Read
the current project's stage, assemblies and checked Godot ground packet.
"""
import json
from math import ceil, dist

from .city_check import file_digest
from .city_plan import OUT
from .financial_sections import measured
from .plan import ROOT, require
from .retained_audit import backed, retaining
from .streets_check import read


SITES = {"bank_comptroller", "cary_granary", "cary_tracer", "main_meridian",
         "n17_cord", "n19_exchange", "n19_stewards", "virginia_scale"}
IDENTITY = ((1,0,0), (0,1,0), (0,0,1))


def _member(solids, material, footprint, label, *, plate=False):
    """Require one unrotated box with this centre and extent in the XZ plane."""
    candidates = []
    for i, (kind, (x,y,z), (w,h,d), axes) in enumerate(solids):
        if kind == "concrete" and (h < .35) != plate:
            continue
        if kind == material and dist((x,z,w,d), footprint) < .0005:
            candidates.append((i, y-h/2, y+h/2, axes))
    require(len(candidates) == 1, "missing or repeated support " + label)
    index, low, high, axes = candidates[0]
    require(low < high and all(dist(a,b) < .00001 for a,b in zip(axes,IDENTITY,strict=True)),
            "invalid or rotated support " + label)
    return index, low, high


def _foundation(p, solids, surface, footprint, label):
    index, bottom, top = _member(solids, "concrete", footprint, label)
    _, (x,_,z), (w,_,d), _ = solids[index]
    low,high = measured(p, surface, [x-w/2,z-d/2,x+w/2,z+d/2])
    y = p["origin"][1]
    embed, cover = low-(y+bottom), y+top-high
    require(embed > .09 and cover >= .0789, f"detached or buried support {label} embed {embed:.5f} cover {cover:.5f}")
    return top, dict(index=index, embed_m=round(embed,5), cover_m=round(cover,5))


def _court(p, solids, surface, far, underside):
    """Match each actual beam to the three distinct pier positions below it."""
    name = p["id"]
    w,d = p["width"]/2,p["depth"]
    require(p["former"]["depth"] == far and p["former"]["wing"], "changed court " + name)
    # The court has a continuous timber floor over a line of cast-iron saddles.
    decks = [s for s in solids if s[0] == "wood" and abs(s[1][1]-s[2][1]/2-underside) < .0002]
    _, bottom, top = _member(decks, "wood", (0,-far/2,2*w-.105,far-.155), name+" deck")
    require(abs(top-bottom-.30) < .0002, "changed floor thickness " + name)
    spans = ceil((far-d)/5.341)
    pitch = (far-d-.565)/spans
    beams, screens = [], []
    for i in range(spans+1):
        z = -d-.262-i*pitch
        label = f"{name} line {i+1}"
        index, base, cap = _member(solids, "metal", (0,z,2*w-.04,.517), label)
        require(abs(cap-bottom) < .0002, "beam misses floor " + label)
        piers = []
        for x in (-w+.318,0,w-.318):
            high, record = _foundation(p, solids, surface, (x,z,.593,.581), label)
            require(base < high <= cap and backed(decks, (x,cap,z)), "broken bearing " + label)
            piers.append(record)
        beams.append(dict(index=index, piers=piers))
        if i in (1,2):
            # The two screens enclose the hoist and stop below the slab.
            high, record = _foundation(p, solids, surface, (-w+1.387,z+pitch/2,2.754,pitch+.012), label)
            require(0 <= bottom-high < .03, "changed hoist screen " + label)
            screens.append(record)
    return dict(beams=beams, screens=screens)


def inspect(p, solids, surface):
    name = p["id"]
    w,d = p["width"]/2,p["depth"]
    far = max(-v["rect"][1] for v in p["volumes"])
    require(name in SITES and far > d+.001 and len(p["volumes"]) >= 2 and
            dist(p["volumes"][1]["rect"],[-w,-far,w,0]) < .0005, "changed split footprint " + name)
    underside = p["floors"][1]["y"]-.30
    _, high = measured(p, surface, [-w,-far,w,-d])
    clearance = p["origin"][1]+underside-high
    require(clearance >= .0789, "terrain above upper floor " + name)
    result = dict(id=name, lower_m=d, rear_m=far, underside_clearance_m=round(clearance,5))
    if name == "cary_tracer":
        result.update(_court(p, solids, surface, far, underside))
    elif name in {"bank_comptroller", "main_meridian"}:
        require(p["civic"]["depth"] == far, "changed civic footprint " + name)
        top, record = _foundation(p, solids, surface, (0,-(d+far)/2,2*w,far-d), name)
        _, bottom, upper = _member(solids, "concrete", (0,-(d+far)/2,2*w,far-d), name, plate=True)
        require(abs(top-underside) < .0002 and abs(bottom-top) < .0002 and
                abs(upper-bottom-.30) < .0002, "plinth misses upper floor " + name)
        result["retained"] = record
    else:
        checks = retaining(p, solids, surface)
        require(checks and checks["retained"], "missing retained plinth " + name)
        result["retained"] = checks["retained"]
    return result


def audit():
    from .streets_audit import Surface
    keys = read(ROOT/"data/puas/richmond/stage.json")["properties"]
    require(len(keys) == len(set(keys)) == 200, "expected the complete district")
    surface = Surface()
    results = []
    for name in keys:
        path = OUT/(name+".json")
        p = read(path)
        require(p["id"] == name, "wrong manifest " + name)
        if max(-v["rect"][1] for v in p["volumes"]) <= p["depth"]+.001:
            continue
        report = read(path.with_suffix(".assembly.json"))
        require(report["manifest_sha256"] == file_digest(path) and
                report["geometry_sha256"] == file_digest(path.with_suffix(".glb")),
                "stale assembly " + name)
        results.append(inspect(p, report["solids"], surface))
    require({r["id"] for r in results} == SITES, "changed inventory of split properties")
    return results


if __name__ == "__main__":
    print(json.dumps(audit(), indent=2, allow_nan=False))

