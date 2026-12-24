"""Validate the eastern operating polygon or reconstruct its isolated study.

Run with the GeoWorld interpreter. The original downtown review remains
independently rebuildable. Only the smaller district uses the east manifest.
"""
import argparse
import shutil

from . import city_study as study, district_trial, site_frame, site_program, city_credentials
from .city_check import file_digest
from .plan import ROOT, require
from .district_trial import read, write

DATA = ROOT/study.DATA
LOT = ROOT/study.LOT
REVIEW = ROOT/"Documentation/Architecture/Richmond/east"


def check():
    import shapely as sh
    east = read(DATA/"east.json")
    survey = read(DATA/"boundary.json")
    area = sh.Polygon(east["polygon_xz"])
    # The field sketch follows the west edge of the highway. The outer
    # lines extend past Broad and Canal to close the clipping polygon.
    mask = sh.Polygon(east["cut"] + [[1200,1200],[1200,-1200]])
    source = sh.Polygon(survey["polygon_xz"])
    require(area.is_valid and east["boundary"]==survey["id"] and
            area.symmetric_difference(mask.intersection(source)).area<.001, "wrong eastern cut")
    for road in east["roads"]:
        for line in road["xz"]:
            require(area.buffer(.001).covers(sh.LineString(line)),"map road beyond cordon")
    stage = read(DATA/"stage.json")["properties"]
    original = {k:read(LOT/(k+".json")) for k in stage}
    stay = [k for k,p in original.items() if area.contains(sh.Polygon(p["site"]["footprint"]))]
    require(east["properties"]==stay+list(east["reuse"]) and
            len(set(east["reuse"].values()))==len(east["reuse"]) and
            set(east["reuse"].values())<=set(stage)-set(stay),"duplicate or missing reuse")
    reports = read(REVIEW/"lots.json")
    placed = {r["id"]:r for r in reports["placements"]}
    require(not reports["unresolved"] and reports["boundary"]==survey["id"] and
            set(placed)==set(east["properties"]) and not any(r["issues"] for r in reports["adjacent"]),
            "incomplete placement review")
    plans = []
    for k in east["properties"]:
        path = LOT/("east" if k in east["reuse"] else "")/(k+".json")
        p = read(path)
        row = placed[k]
        require(p["id"]==k and p["parcel_id"]==row["parcel"] and not row["issues"] and
                area.contains(sh.Polygon(p["site"]["footprint"])), "out of bounds "+k)
        for f in [path,path.with_suffix(".assembly.json"),LOT/(k+".glb")]:
            require(file_digest(f)==row["files"][str(study.LOT/f.name)],"changed asset "+str(f))
        if k in east["reuse"]:
            prior = original[east["reuse"][k]]
            require(all(prior[field]==p[field] for field in ("archetype","seed","access","title"))
                    and p["parcel_id"]!=prior["parcel_id"],"lease mismatch "+k)
        plans.append(p)
    require(len({p["parcel_id"] for p in plans})==len(plans),"duplicate parcel")
    impacts = read(DATA/"blasts.json")
    require([r["id"] for r in impacts] == ["mill","shops","warehouse"], "wrong blast layout")
    occupied = sh.union_all([sh.Polygon(p["site"]["footprint"]) for p in plans])
    for r in impacts:
        debris = sh.Point(r["x"],r["z"]).buffer(1.32*r["radius"]+1.2)
        require(area.contains(debris) and debris.disjoint(occupied), "blast conflict "+r["id"])
        occupied = occupied.union(debris)
    city_credentials.validate_stations(plans)
    print(f"{area.area/10000:.2f} ha, {len(stay)} retained, {len(east['reuse'])} refitted")
    return east


def prepare(east):
    frames = site_frame.SiteFrames()
    records = {}
    for k in east["reuse"]:
        brief = read(DATA/"east"/(k+".json"))
        records[k] = site_program.record(brief,frames)
    keys = east["properties"]
    work = study.prepare(keys,programs=records)
    for k in keys:
        if k not in records:
            district_trial._copy(ROOT,work,k)
    stage = read(work/study.DATA/"stage.json")
    old = read(DATA/"stage.json")["programs"]
    stage["programs"] = [k for k in keys if k in old or k in records]
    write(work/study.DATA/"stage.json",stage)
    # The scene and probe in the scratch project must use the same cordon.
    scenes = work/"scenes"
    require(scenes.is_symlink(),"unexpected local scene folder")
    scenes.unlink()
    shutil.copytree(ROOT/"scenes",scenes)
    shutil.copyfile(scenes/"puas/east.tscn",scenes/"puas/downtown.tscn")
    with (work/study.TOOLS/"joint_probe.tscn").open("a") as f:
        f.write("\neast_only = true\n")
    nav = work/study.LOT/"baked"
    nav.mkdir(exist_ok=True)
    shutil.copyfile(LOT/"baked/east_damage.scn",nav/"east_damage.scn")
    (nav/"routes.res").symlink_to("east_routes.res")
    return work


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--prepare",action="store_true")
    if parser.parse_args().prepare:
        print(prepare(read(DATA/"east.json")))
    else:
        check()
