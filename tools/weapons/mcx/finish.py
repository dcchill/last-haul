"""Paint Dispatch from Blender's triangle and exposure bake. Run with Python, Pillow, SciPy."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy.ndimage import distance_transform_edt

out = Path("assets/weapons/mcx")
rng = np.random.default_rng(731)
size = 2048
field = np.zeros((size, size, 8), np.float32)
for tri in np.load(".tmp/mcx/corners.npy"):
    xy = tri[:, :2] * [size, -size] + [-.5, size-.5]
    u, v = xy[1:] - xy[0]
    det = u[0]*v[1] - v[0]*u[1]
    if abs(det) < 1e-6:
        continue
    x0, y0 = np.maximum(np.ceil(xy.min(0)).astype(int), 0)
    x1, y1 = np.minimum(np.floor(xy.max(0)).astype(int)+1, size)
    y, x = np.ogrid[y0:y1, x0:x1]
    x, y = x-xy[0, 0], y-xy[0, 1]
    b, c = (x*v[1]-y*v[0])/det, (y*u[0]-x*u[1])/det
    inside = (b >= 0) & (c >= 0) & (b+c <= 1)
    bary = np.stack([1-b[inside]-c[inside], b[inside], c[inside]], axis=1)
    heights = abs(det)/np.maximum(np.linalg.norm([u-v, v, u], axis=1), .001)
    edges = (1-bary*heights/3.4).clip(0, 1)**2 * np.clip(tri[:, 6]*1.1, -1, 1)
    field[y0:y1, x0:x1][inside] = np.column_stack((
        bary @ tri[:, 2:6], edges.max(1), -edges.min(1), bary @ tri[:, 7:9]))

valid = field[:, :, 3] > 0
print("Atlas coverage", valid.mean())
nearest = distance_transform_edt(~valid, return_distances=False, return_indices=True)
x, y, z, ao, edge, seam, kind, facing = field[valid].T
kind = kind.round().astype(int)
# sRGB coating, roughness and metal fraction for the eight original material families.
palette = np.array([
    [41, 45, 48, .51, .39], [86, 91, 81, .59, .23], [62, 67, 63, .56, .28],
    [68, 72, 74, .41, .70], [37, 39, 38, .74, .01], [142, 111, 60, .42, .77],
    [13, 14, 15, .85, .01], [64, 68, 61, .71, .01]], np.float32)[kind]
polymer = (kind == 4) | (kind == 7)
metal = palette[:, 4]


def noise(n):
    tile = rng.standard_normal((n, n), dtype=np.float32)
    return np.asarray(Image.fromarray(tile).resize((size, size), Image.Resampling.BICUBIC))[valid]


grain, cloud, rub = noise(size), noise(40), noise(340)
scuffs = Image.new("L", (size, size))
pen = ImageDraw.Draw(scuffs)
for a, b, length in rng.integers(0, size, (6500, 3)):
    pen.line((a, b, a+length//89, b+int(rng.normal(0, 4))), int(rng.integers(90, 255)))
nicks = np.asarray(scuffs)[valid]/255.
# Local polish on exposed corners and handled panels. Dirt settles in sheltered seams.
contact = np.exp(-((y+.068)/.043)**2 - ((z+.1)/.06)**2) + .55*np.exp(-((y-.2)/.072)**2)
wear = (edge*(.46+.22*cloud+.28*rub+.18*grain+.23*contact) + nicks*(.25+.4*edge)).clip(0, 1)*ao
dust = ((1-ao)*.79 + seam*.31 + .055*cloud + .027*rub).clip(0, .75)
rgb = palette[:, :3] + (grain*2.3 + cloud*3.3 + rub*2.1)[:, None]
rgb += dust[:, None]*[40, 26, 12] + (wear*(43 + 114*metal))[:, None]*[1, .99, .95]

# Paint directly in model space so lettering stays upright across UV seams.
stamp = Image.new("L", (480, 220))
draw = ImageDraw.Draw(stamp)
font = ImageFont.truetype("arialbd.ttf", 104)
draw.text((12, -12), "HELIX", font=font, fill=255)
draw.text((18, 104), "07 / 031", font=ImageFont.truetype("arialbd.ttf", 67), fill=230)
a = ((.5 + np.sign(x)*(y-.077)/.049)*480).astype(int)
b = ((.5 - (z+.044)/.022)*220).astype(int)
mask = (a>=0) & (a<480) & (b>=0) & (b<220) & (abs(facing)>.95) & (abs(x)>.015)
ink = np.zeros_like(ao)
ink[mask] = np.asarray(stamp)[b[mask], a[mask]]/255.
stripe = (y>.259) & (y<.264) & (z>-.025) & (z<.04) & (kind==1)
ink = np.maximum(ink, stripe) * (.79-.25*wear+.11*cloud+.12*rub).clip(.15, 1)
paint = np.where(stripe[:, None], [195, 135, 54], [207, 201, 175])
rgb += (paint-rgb)*ink[:, None]
rough = palette[:, 3] + .025*grain + .038*rub + .16*dust - .22*wear - .09*contact
alloy = (metal + wear*(~polymer)*.52)*(1-dust)*(1-ink)
height = np.zeros_like(valid, dtype=np.float32)
height[valid] = grain*(.036+.077*polymer) - .16*nicks + .037*ink - .08*seam
dy, dx = np.gradient(height[tuple(nearest)])
normal = np.stack([-dx, dy, np.ones_like(dx)], axis=-1)
normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
for label, pixels in (("albedo", rgb), ("orm", np.column_stack((ao, rough, alloy))*255),
                      ("normal", (normal[valid]+1)*127.5)):
    atlas = np.zeros((size, size, 3), np.uint8)
    atlas[valid] = pixels.round().clip(0, 255).astype(np.uint8)
    Image.fromarray(atlas[tuple(nearest)]).save(out/f"dispatch_{label}.png")
