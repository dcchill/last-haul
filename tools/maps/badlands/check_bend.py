"""Independent survey checks and dense lane samples for the natural review."""
import json
import numpy as np
from scipy import ndimage as ndi

from bend import SOURCE, DATUM, STEP, canyon_road, channel, rills, triangle_height
from redrock import REPORT, CORE


def main():
    with np.load(SOURCE) as source:
        h = source["elevation"]-DATUM
        stage, shore, bed = channel(h)
        water = (shore<24) & (bed<stage)
        assert ndi.label(water)[1]==1
        assert water[-1].any() and water[:,-1].any()
        assert not water[0].any() and not water[:,0].any()
        depth = stage[water]-bed[water]
        y = bed.copy()
        rills(y,stage,shore,source["flow"])
        initial = y.copy()
        route,(vertices,_,_) = canyon_road(y,water)
    assert np.array_equal(bed[water],y[water])
    assert np.min(triangle_height(y-stage,route.data))>1.8
    crown = vertices.reshape(-1,9,3)[:,3:6]
    maximum = 0
    minimum = np.inf
    clearance = np.inf
    count = 0
    for offset in np.linspace(-1,1,17):
        strip = crown[:,1]*(1-abs(offset))+crown[:,0 if offset<0 else 2]*abs(offset)
        delta = np.diff(strip,axis=0)
        maximum = max(maximum,np.max(abs(delta[:,1])/np.hypot(delta[:,0],delta[:,2])))
        points = np.linspace(strip[:-1],strip[1:],9,endpoint=False).reshape(-1,3)
        count += len(points)
        clearance = min(clearance,np.min(points[:,1]-triangle_height(y,points[:,[0,2]])))
        minimum = min(minimum,np.min(points[:,1]-triangle_height(stage,points[:,[0,2]])))
    assert maximum<.085 and minimum>1.8 and clearance>0
    slope = np.hypot(*np.gradient(y,STEP))[CORE]
    stats = dict(
        surveyed_relief_m=float(np.ptp(h[CORE])),
        graded_core_below_3_pct=100*float((slope<.03).mean()),
        water_vertex_count=int(water.sum()),water_max_depth_m=float(depth.max()),
        stage_east_m=float(np.median(stage[water[:,-1],-1])+DATUM),
        stage_south_m=float(np.median(stage[-1,water[-1]])+DATUM),
        road_length_m=float(np.linalg.norm(np.diff(route.data,axis=0),axis=1).sum()),
        max_grade_pct=float(100*maximum),lane_samples=count,
        pavement_min_ground_gap_m=float(clearance),pavement_min_stage_gap_m=float(minimum),
        road_cut_m=float((y-initial).min()),road_fill_m=float((y-initial).max()),
        road_edited_vertices=int(np.count_nonzero(y!=initial)),submerged_road_edits=0)
    assert stats["stage_east_m"]>stats["stage_south_m"]
    print(json.dumps(stats,indent=2))
    (REPORT/"engineering.json").write_text(json.dumps(stats,indent=2)+"\n",encoding="utf-8")


if __name__=="__main__":
    main()
