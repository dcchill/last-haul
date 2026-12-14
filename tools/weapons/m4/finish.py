"""Run with Python, NumPy and Pillow. Pass the supplied Archive directory."""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw

src = Path(sys.argv[1]) / "Texture"
out = Path("assets/weapons/ar15")
rng = np.random.default_rng(7031)
size = (2048, 2048)


def read(key, mode="L"):
    file = src / ("m4_Material.001_" + key + ".png" if key != "curve" else "Curvature Material.001.png")
    return np.asarray(Image.open(file).convert(mode), dtype=np.float32) / 255


def noise(n):
    return np.asarray(Image.fromarray(rng.standard_normal((n, n), dtype=np.float32)).resize(size, Image.Resampling.BICUBIC))


def save(key, channels):
    rgb = np.stack(channels, axis=-1).clip(0, 1)
    Image.fromarray(np.rint(rgb * 255).astype("uint8")).save(out / f"checkpoint_{key}.png")


ao = read("AO")
alloy = read("Metallic")
curve = read("curve")
grain = noise(2048)
rub = noise(43) + noise(206) * .5
edge = np.clip((curve - .535) * 3.7, 0, 1)
scuffs = Image.new("L", size)
pen = ImageDraw.Draw(scuffs)
for x, y, length in rng.integers(0, 2048, (9200, 3)):
    dx = int(length / 95)
    pen.line((x, y, x + dx, y + int(dx * rng.normal(0, .46))), int(rng.integers(60, 230)))
marks = np.array(scuffs, dtype=np.float32) / 255
wear = np.clip(edge * (.39 + rub * .27 + grain * .12) + marks * (.21 + .35 * edge), 0, 1) * ao
dust = np.clip((1 - ao) * .75 + .04 * rub + .035 * noise(14), 0, .64)
# Charcoal polymer, cool graphite coating, warm embedded dirt, silver edge breakthroughs.
value = .146 + .082 * alloy + .006 * grain + .008 * rub + .04 * (read("BaseColor") - .15)
value += wear * (.13 + .31 * alloy)
save("albedo", [value * .945 + dust * .176, value + dust * .119, value * 1.038 + dust * .056])
rough = .33 + read("Roughness") * .47 + dust * .26 - wear * .26 + .018 * grain - .02 * rub
save("orm", [ao, rough, alloy * (.32 + .84 * wear) * (1 - dust)])
normal = read("Normal", "RGB")
dy, dx = np.gradient(grain * .009 - marks * .047)
save("normal", [normal[:,:,0] - dx, 1 - normal[:,:,1] + dy, normal[:,:,2]])
