"""Build the offline civil review chart and architectural schedule from the bake."""
import base64
from io import BytesIO
import json
from pathlib import Path
import sys

import numpy as np
from PIL import Image

from plan import SITES
from survey import DOCS, ROOT


def main(cache):
    site = np.load(cache / "site.npz")
    h, raw, mask = site["h"], site["raw"], site["mask"]
    dz, dx = np.gradient(raw, 2)
    slope = np.degrees(np.arctan(np.hypot(dx,dz)))
    shade = (0.7+0.6*dx+0.4*dz)/np.sqrt(1+dx**2+dz**2)
    # A numerical raster, sampled in the browser for each map mode.
    pixels = np.stack([raw+2, slope*2, 128+4*(h-raw), 150+shade*95], axis=-1)
    pixels[:,:,1] = np.where(mask[:,:,1]>.5, 255, pixels[:,:,1])
    buf = BytesIO()
    Image.fromarray(np.clip(np.rint(pixels),0,255).astype('u1')).save(buf,format='PNG')
    meta = json.loads((ROOT/"data/terrain/whiteout.json").read_text())
    tmpl = Path(__file__).with_name("atlas.html.in").read_text(encoding="utf8")
    text = tmpl.replace("$PLAN",json.dumps(meta)).replace("$RASTER",base64.b64encode(buf.getvalue()).decode())
    (DOCS/"Atlas.html").write_text(text,encoding="utf8")
    schedule()


def schedule():
    rows = ["# Borealis · architectural schedule", "",
            "Generated from [the placement schedule](../../tools/maps/whiteout/plan.py). The [site atlas](Atlas.html) shows the terraces, service network and first proposed deployment points. Metres from centre, east and south positive. Front identifies the public or working face. Elevation is the finished apron. A03 lies underground. Programmes describe intended use and do not certify access.", "",
            "| Site | Centre x, z | Elevation | Front | Width × depth | Levels | Floor pitch |",
            "|---|---:|---:|---|---:|---:|---:|"]
    for a in SITES.values():
        rows.append(f"| {a.code} {a.name} | {a.x}, {a.z} | {a.y} | {a.front} | {a.width} × {a.depth} | {len(a.programme) or 'Open'} | {a.pitch or '—'} |")
    rows += ["", "## Floor programmes", "",
             "A01 has a separate mechanical basement and protected crossover to A03 at +187 m. Use 4 m structural bays and a 1 m partition grid as a starting point. Preserve 2.4 m circulation in offices, 3 to 4 m clear through plant rooms, two escape directions from long floors and an unobstructed landing at each stair.", ""]
    for a in SITES.values():
        if a.programme:
            rows += [f"### {a.code} · {a.name}", ""]
            for i, use in enumerate(a.programme):
                rows.append(f"- +{a.y+i*a.pitch:g} m · {use}")
            rows.append("")
    (DOCS/"Schedule.md").write_text("\n".join(rows),encoding="utf8")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
