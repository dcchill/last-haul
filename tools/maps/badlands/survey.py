"""Acquire, compare and pin civilian 3DEP windows using GeoWorld's DEM interface.

Run once with --acquire to refresh the external cache. Normal map builds use
only the committed, ungraded float grid. East is +X, south +Z, metres throughout.
"""
import argparse
from datetime import datetime, timezone
import json
from pathlib import Path
import shutil
import sys
from urllib.request import urlopen

import numpy as np
from PIL import Image, ImageDraw
from pyproj import Transformer
import rasterio
import shapely as shp
from scipy import ndimage as ndi

ROOT = Path(__file__).resolve().parents[3]
GEO = ROOT / "tools/geo"
sys.path.insert(0, str(GEO))
from geoworld import dem

CACHE = GEO / "cache/badlands"
RAW = GEO / "cache/high_desert"
SOURCE = Path(__file__).with_name("source")
REPORT = ROOT / "Documentation/Badlands/geo"
WINDOWS = {
    "Owens Valley": (405000,4053400,["n37w119","n37w118"]),
    "Rainbow Basin": (493248,3874376,["n36w118","n35w118"]),
    "Anza Borrego": (563372,3674774,["n34w117"]),
}
SELECTED = "Owens Valley"
EAST, NORTH, TILES = WINDOWS[SELECTED]
STEP, HALF = 8, 6000
GRID = SOURCE/"owens.npz"
SKY = shp.box(-HALF,-HALF,HALF,HALF)
# Outward jogs follow the piedmont and keep the runway ends unobstructed.
PLAY = shp.Polygon([
    (-1980,-1390),(-1810,-1820),(-1460,-1990),(-940,-2050),(-440,-2010),
    (-80,-2050),(380,-2110),(840,-2070),(1310,-2000),(1700,-1920),
    (1950,-1660),(2050,-1080),(2020,-590),(2110,40),(2060,740),
    (1970,1280),(1790,1780),(1400,1980),(890,2060),(300,2110),
    (-460,2050),(-970,2080),(-1520,1970),(-1850,1730),(-2020,1250),
    (-2100,670),(-2010,130),(-2080,-540)])
assert SKY.contains(PLAY.buffer(250))


def acquire(tile, download, previous):
    name = f"USGS_13_{tile}.tif"
    url = f"https://prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/13/TIFF/current/{tile}/{name}"
    path = RAW/name
    if download and not path.exists():
        with urlopen(url, timeout=180) as response, path.with_suffix(".part").open("wb") as out:
            shutil.copyfileobj(response, out, 1 << 20)
        path.with_suffix(".part").replace(path)
    info = dem.inspect_dem(path)
    sha = dem.sha256_file(path)
    if tile in previous and previous[tile]["sha256"] != sha:
        raise ValueError(f"USGS tile {tile} changed. Review new edition before replacing the survey.")
    info.pop("path")
    info.pop("crs_wkt")
    return dict(info, sha256=sha, url=url, retrieved_utc=previous.get(tile, {}).get(
        "retrieved_utc", datetime.fromtimestamp(path.stat().st_mtime, timezone.utc).isoformat()))


def sample(name):
    east,north,tiles = WINDOWS[name]
    paths = [RAW/f"USGS_13_{t}.tif" for t in tiles]
    crs = dem.inspect_many(paths)["work_crs"]
    assert crs.to_epsg() == 32611
    # 1501 vertex centres, 1500 intervals; expand by half a cell on both ends.
    r = HALF+STEP/2
    size = 2*HALF//STEP+1
    y = dem.resample_dem(paths, crs, (east-r,north-r,east+r,north+r), size, size)
    assert np.isfinite(y).all() and y.shape == (size,size)
    return y


def runoff(y):
    """Steepest downhill neighbour per cell, with diagonal distance correction.
    Stop at local sinks. This is contributing area, not a permanent stream map.
    """
    h = ndi.gaussian_filter(y, 1)
    padded = np.pad(h,1,mode="edge")
    rows, cols = y.shape
    drop = np.zeros_like(y)
    offsets = np.zeros(y.shape, np.int32)
    for i,j in ((0,1),(0,-1),(1,0),(-1,0),(-1,-1),(-1,1),(1,-1),(1,1)):
        d = (h-padded[1+i:1+i+rows,1+j:1+j+cols]) / float(np.hypot(i,j))
        offsets[d>drop] = i*cols+j
        np.maximum(drop,d,out=drop)
    count = np.ones(h.size, np.int32)
    shift = offsets.ravel()
    for k in np.argsort(h.ravel())[::-1]:
        if shift[k]:
            count[k+shift[k]] += count[k]
    return count.reshape(h.shape)


def controls(y):
    # Cross-check GeoWorld's warp with independent inverse projection and
    # bilinear interpolation in the raw NAD83 raster, not another grid lookup.
    project = Transformer.from_crs(32611,4269,always_xy=True)
    result = []
    with rasterio.open(RAW/"USGS_13_n37w119.tif") as ds:
        for x,z in [(-1760,-1360),(0,0),(1552,1440),(-960,1184),(1424,-1168)]:
            col,row = (~ds.transform)*project.transform(EAST+x,NORTH-z)
            c,r = int(col-.5),int(row-.5)
            patch = ds.read(1,window=((r,r+2),(c,c+2)))
            src = float(ndi.map_coordinates(patch,[[row-r-.5],[col-c-.5]],order=1)[0])
            val = float(y[(HALF+z)//STEP,(HALF+x)//STEP])
            assert abs(src-val)<1.0, (x,z,src,val)
            result.append(dict(x=x,z=z,raw_m=src,grid_m=val,error_m=round(val-src,4)))
    return result


def compare():
    RAW.mkdir(parents=True,exist_ok=True)
    REPORT.mkdir(parents=True,exist_ok=True)
    manifest = REPORT/"survey.json"
    prior = json.loads(manifest.read_text())["sources"] if manifest.exists() else {}
    sources = {t:acquire(t,args.acquire,prior) for _,_,tiles in WINDOWS.values() for t in tiles}
    report = dict(source="USGS 3DEP seamless 1/3 arc second, public domain",
                  horizontal="NAD83 degrees to EPSG:32611", vertical="NAVD88 metres",
                  mesh="1501 x 1501 vertex centres, X east Z south, step 8 m",
                  selected=SELECTED,sources=sources,windows={})
    board = Image.new("RGB",(1600,1090),"#18252a")
    draw = ImageDraw.Draw(board)
    for j,title in enumerate(["Hillshade","Grade 0 to 30%","Elevation min to max","D8 contributing area","25 m contours"]):
        draw.text((j*320+8,7),title,fill="#ffdfa2",font_size=17)
    for i,(name,(e,n,tiles)) in enumerate(WINDOWS.items()):
        y = sample(name)
        dz,dx = np.gradient(y,STEP)
        grade = np.hypot(dx,dz)
        flow = runoff(y)
        core = np.s_[500:1001,500:1001]
        flat = float((grade[core]<.03).mean())
        area, _ = ndi.label(grade[core]<.03)
        stats = dict(tiles=tiles,origin=[e,n],extent=[e-HALF,n-HALF,e+HALF,n+HALF],
                     min_m=float(y.min()),max_m=float(y.max()),flat_percent=round(flat*100,2),
                     largest_flat_km2=round(float(np.bincount(area.ravel())[1:].max())*STEP**2/1e6,3),
                     p90_grade=round(float(np.percentile(grade[core],90)),4),nodata_cells=0)
        report["windows"][name] = stats
        print(name,stats,flush=True)
        top = i*351+34
        draw.text((9,top), f"{name}    /    {int(y.min())} to {int(y.max())} m    /    {flat:.1%} below 3% grade in central square    /    north up",fill="white",font_size=16)
        relief = .5+(dx+dz)*1.55
        for j,v in enumerate([relief,grade/.3,(y-y.min())/np.ptp(y),np.log1p(flow)/7,
                              (y%25<np.minimum(grade*STEP,5)).astype(float)]):
            values = np.clip(v,0,1)[...,None]
            rgb = np.array([38,47,56])+values*np.array([199,166,112])
            panel = Image.fromarray(rgb.astype("u1")).resize((316,316),Image.Resampling.LANCZOS)
            ImageDraw.Draw(panel).rectangle((105,105,211,211),outline="#7ce5d4")
            board.paste(panel,(j*320+2,top+24))
        if name == SELECTED:
            report["controls"] = controls(y)
            np.savez_compressed(GRID,elevation=y,flow=flow,origin=[e,n],step=STEP)
    board.save(REPORT/"windows.jpg",quality=93)
    for tile,info in sources.items():
        assert dem.sha256_file(RAW/info["name"]) == info["sha256"]
    report["grid_sha256"] = dem.sha256_file(GRID)
    manifest.write_text(json.dumps(report,indent=2)+"\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--acquire",action="store_true",help="download missing USGS GeoTIFFs")
    args = parser.parse_args()
    compare()
