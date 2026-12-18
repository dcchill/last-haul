"""Compile shared, periodic PEDS height / fracture / aggregate / drainage masks."""
import json
import numpy as np
from scipy.ndimage import gaussian_filter, zoom
from scipy.spatial import cKDTree
from PIL import Image
from core import CFG, ROOT
from materials import normal, saturate

DEST = ROOT / "addons/peds/library"


def build(n=512, seed=207):
    DEST.mkdir(exist_ok=True, parents=True)
    rng = np.random.default_rng(seed)

    def field(size):
        noise = zoom(rng.normal(size=(size, size)), n/size, mode="grid-wrap")
        return noise / noise.std()

    # One tile spans 1.6 m. Distort brittle fracture paths on two scales.
    y, x = np.indices((n, n)) / n
    warped = np.stack([x+.014*field(12)+.003*field(96),
                       y+.014*field(12)+.003*field(96)], axis=-1)
    cells = cKDTree(rng.random((28, 2)), boxsize=1)
    d, _ = cells.query(warped % 1, k=2)
    cracks = saturate(1-(d[:, :, 1]-d[:, :, 0])*260)*saturate(.48+.57*field(6))
    grit = field(128)*.55 + field(256)*.32 + field(n)*.13
    aggregate = saturate(.45 + grit*.34)
    height = saturate(.49 + field(5)*.115 + field(23)*.09 + field(64)*.08 + grit*.1)
    drips = gaussian_filter(rng.normal(size=(n, n)), (54, 2), mode="wrap")
    drips = saturate(.34 + drips/drips.std()*.24 + field(9)*.08)
    packed = np.dstack((height, cracks, aggregate, drips))
    Image.fromarray(np.rint(packed*255).astype("uint8")).save(DEST/"relief.png")
    Image.fromarray(np.rint(normal((height - cracks*.45)*2)*255).astype("uint8")).save(DEST/"relief_n.png")
    profiles = {k: CFG[k] for k in ["exposure", "maintenance"]}
    profiles["exposure"]["western_airbase"] = [.83, .065, .12, 0]
    (DEST/"profiles.json").write_text(json.dumps(profiles, indent=2, sort_keys=True)+"\n")


if __name__ == "__main__":
    build()
