"""Compare ungraded 3DEP crops with the project's GeoWorld DEM adapter.

Run using tools/geo/.venv, then open redrock.gd with the Godot review command.
The raw tiles stay in GeoWorld's ignored cache. No production bake is touched.
"""
import argparse
import json

import numpy as np
from PIL import Image, ImageDraw
import rasterio
from scipy import ndimage as ndi
from pyproj import Transformer

from survey import ROOT, GEO, RAW, STEP, HALF, acquire, dem, runoff
from build import block

REPORT = ROOT / "Documentation/Badlands/redrock"
WORK = GEO / "cache/redrock"
# Each site uses a different 1-degree tile and a 12 km window.
# Lon, lat, ground station (east, south, look azimuth clockwise from north).
SITES = {
    "Moab": ("n39w110", -109.574, 38.590, (80, 600, 309)),
    "River Bend": ("n39w110", -109.565, 38.595, (360, -800, 31)),
    "Sedona": ("n35w112", -111.769, 34.817, (200, 880, 160)),
    "Valley of Fire": ("n37w115", -114.518, 36.427, (-120, 920, 326)),
    "Snow Canyon": ("n38w114", -113.634, 37.175, (-560, 640, 36)),
    "Capitol Reef": ("n39w112", -111.253, 38.291, (-320, 320, 17)),
}
CORE = np.s_[500:1001, 500:1001]


def sample(tile, lon, lat):
    path = RAW / f"USGS_13_{tile}.tif"
    crs = dem.inspect_many([path])["work_crs"]
    project = Transformer.from_crs(4326, crs, always_xy=True)
    e, n = [round(v / STEP) * STEP for v in project.transform(lon, lat)]
    size = HALF * 2 // STEP + 1
    r = HALF + STEP / 2
    y = dem.resample_dem([path], crs, (e-r, n-r, e+r, n+r), size, size)
    assert np.isfinite(y).all() and y.shape == (1501, 1501)
    controls = []
    with rasterio.open(path) as ds:
        inverse = Transformer.from_crs(crs, ds.crs, always_xy=True)
        for x, z in [(-1920, -1560), (0, 0), (1560, 1800), (1760, -1040), (-560, 744)]:
            col, row = (~ds.transform) * inverse.transform(e+x, n-z)
            c, t = int(col-.5), int(row-.5)
            patch = ds.read(1, window=((t, t+2), (c, c+2)))
            src = ndi.map_coordinates(patch, [[row-t-.5], [col-c-.5]], order=1)[0]
            err = float(y[(HALF+z)//STEP, (HALF+x)//STEP] - src)
            controls.append([x, z, round(err, 4)])
    return y, dict(origin=[e, n], epsg=crs.to_epsg(), tile=tile, controls_xz_error_m=controls)


def perspective(file, y, flow, dx, dz):
    # Nonuniform sampling preserves the whole core. Shared edge vertices, no skirts.
    seq = np.r_[0:450:4, 450:1051, 1054:1501:4, 1500]
    grid = np.ix_(seq, seq)
    x, z = np.meshgrid(seq * STEP - HALF, seq * STEP - HALF)
    pts = np.stack((x, y[grid], z), -1)
    n = np.stack((-dx[grid], np.ones_like(x), -dz[grid]), -1)
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    # Survey curvature and runoff inform material distribution, never height.
    hollow = (ndi.gaussian_filter(y, 5) - y)[grid]
    wash = ndi.maximum_filter(flow, 3)[grid]
    uv = np.stack((hollow, np.log1p(wash)), -1)
    ids = np.arange(x.size).reshape(x.shape)[:-1, :-1].ravel()
    w = len(seq)
    faces = ids[:, None] + [0, 1, w, w, 1, w+1]
    with file.open("wb") as out:
        for a in (pts, n, uv):
            block(out, a.astype("<f4"))
        block(out, faces.astype("<i4"))


def survey(name, info):
    tile, lon, lat, station = SITES[name]
    y, data = sample(tile, lon, lat)
    flow = runoff(y)
    dz, dx = np.gradient(y, STEP)
    g = np.hypot(dx, dz)
    hill = np.clip((.55*dx + .51*dz + .66)/np.sqrt(1+g*g), 0, 1)
    file = WORK / name.replace(" ", "_")
    np.savez_compressed(file, elevation=y, flow=flow, origin=data["origin"], step=STEP)
    perspective(file.with_suffix(".bin"), y, flow, dx, dz)
    # Screen parcels at 104 m width, masking drainage and the lowest river flats.
    relief = ndi.maximum_filter(y, 13) - ndi.minimum_filter(y, 13)
    pads = (relief < 6) & (ndi.maximum_filter(flow, 13) < 600)
    if tile == "n39w110":
        pads &= y > y[CORE].min() + 6
    core = y[CORE]
    hist, limits = np.histogram(core, bins=32)
    data.update(min_m=float(y.min()), max_m=float(y.max()), ground=station,
                grid_sha256=dem.sha256_file(file.with_suffix(".npz")),
                central_range_m=[float(core.min()), float(core.max())],
                central_histogram=hist.tolist(), bin_edges_m=limits.tolist(),
                grade_percentiles=np.percentile(g[CORE], [10, 50, 90]).round(4).tolist(),
                below_3_pct=round(float((g[CORE]<.03).mean()*100), 2),
                below_15_pct=round(float((g[CORE]<.15).mean()*100), 2),
                parcel_centres_pct=round(float(pads[CORE].mean()*100), 2))
    info[name] = data
    print(name, data["origin"], data["central_range_m"], data["grade_percentiles"],
          data["parcel_centres_pct"], data["controls_xz_error_m"], flush=True)
    board = Image.new("RGB", (1488, 1258), "#15222b")
    draw = ImageDraw.Draw(board)
    draw.text((20, 14), f"{name.upper()}    /    12 km     +     north up     /     UTM {data['epsg']}    /    8 m grid", fill="white", font_size=24)
    draw.text((20, 52), f"4 km test boundary in cyan     /     {core.min():.0f} - {core.max():.0f} m inside     /     {data['below_15_pct']}% under 15% grade", fill="#86e6d8", font_size=18)
    contour = np.floor(y / 25)
    line = (ndi.maximum_filter(contour, 2) != ndi.minimum_filter(contour, 2))
    parcels = np.repeat((hill[CORE]*.65)[..., None], 3, axis=2)
    parcels[pads[CORE]] = (.98, .69, .23)
    parcels[flow[CORE] > 600] = (.25, .76, .94)
    panels = [
        (f"Elevation    /    {y.min():.0f} - {y.max():.0f} m", (y-y.min())/np.ptp(y)),
        ("Hillshade    /    NW illumination", hill),
        ("Slope    /    0 - 45 degrees", np.arctan(g)*4/np.pi),
        ("Contours    /    25 m interval", .52*hill+.48*line),
        ("Downslope flow    /    log catchment", np.log1p(flow)/8),
        ("Core    /    possible pads & channels", parcels),
    ]
    for i, (label, values) in enumerate(panels):
        xx, yy = 16+(i%3)*490, 96+(i//3)*522
        draw.text((xx, yy), label, fill="#f5dbaf", font_size=18)
        rgb = values if values.ndim == 3 else .06+np.clip(values, 0, 1)[..., None]*np.array([.91, .83, .72])
        im = Image.fromarray((rgb*255).astype("u1")).resize((476, 476), Image.Resampling.LANCZOS)
        if i < 5:
            ImageDraw.Draw(im).rectangle((159,159,317,317), outline="#58fbea", width=2)
        else:
            pen = ImageDraw.Draw(im)
            x, z, az = station
            cx, cy = 238+x*.119, 238+z*.119
            pen.ellipse((cx-5, cy-5, cx+5, cy+5), fill="white")
            pen.line((cx, cy, cx+32*np.sin(np.radians(az)), cy-32*np.cos(np.radians(az))), fill="white", width=3)
        board.paste(im, (xx, yy+28))
    draw.text((16, 1156), "Core elevation distribution", fill="white", font_size=20)
    draw.text((16, 1190), f"{core.min():.0f} to {core.max():.0f} m, equal bins", fill="#86e6d8", font_size=17)
    for j, count in enumerate(hist):
        left = 310+j*36
        draw.rectangle((left, 1230-92*count/hist.max(), left+32, 1230), fill="#eeab69")
    board.save(REPORT/(file.name+".jpg"), quality=94, subsampling=0)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--acquire", action="store_true")
    args = parser.parse_args()
    for folder in (REPORT, RAW, WORK):
        folder.mkdir(parents=True, exist_ok=True)
    path = REPORT / "survey.json"
    previous = json.loads(path.read_text())["sources"] if path.exists() else {}
    sources = {t:acquire(t, args.acquire, previous) for t in sorted({row[0] for row in SITES.values()})}
    info = {}
    for name in SITES:
        survey(name, info)
    for record in sources.values():
        assert dem.sha256_file(RAW / record["name"]) == record["sha256"]
    report = dict(sources=sources, windows=info, horizontal="NAD83 to per-window WGS84 UTM",
                  vertical="NAVD88 m", step_m=STEP, half_extent_m=HALF, scale=1,
                  grade_percentiles=[10, 50, 90])
    path.write_text(json.dumps(report, indent=2)+"\n")


if __name__ == "__main__":
    main()
