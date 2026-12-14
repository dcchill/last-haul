"""One shared photographic-grain atlas, baked in model space across island boundaries."""

import math

import bpy
import numpy as np
from evidence import HERE, ROOT, capture, read, write
from PIL import Image
from pilot import DARK, RESIN, RUB, STEEL, WOOD
from subject import MAPS

SIZE = 2048
KEYS = [STEEL, DARK, RUB, RESIN, WOOD]
GRAIN = ROOT / "assets/materials/wood/wood_albedo.jpg"


def unwrap(art):
    bpy.context.view_layer.objects.active = art.objects[0]
    for obj in art.objects:
        obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(
        angle_limit=math.radians(getattr(art, "unwrap_angle", 58)),
        area_weight=0.3,
        island_margin=0.0018,
        margin_method="FRACTION",
    )
    bpy.ops.object.mode_set(mode="OBJECT")
    for obj in art.objects:
        mesh = obj.data
        mesh.uv_layers[0].name = "UVMap"
        uv2 = mesh.uv_layers.new(name="WearCavity", do_init=False)
        # Signed bends carry contact rubs and local cavities without painting every edge white.
        bends = np.zeros((len(mesh.vertices), 2))
        adj = {}
        for p in mesh.polygons:
            for a, b in p.edge_keys:
                if (a, b) in adj:
                    q = adj[a, b]
                    change = min(1.0, (p.normal - q.normal).length)
                    inward = (p.center - q.center).dot(p.normal) < 0
                    idx = int(inward)
                    for v in (a, b):
                        bends[v, idx] = max(bends[v, idx], change)
                else:
                    adj[a, b] = p
        for p in mesh.polygons:
            # A flat n-gon can have a convex corner at every vertex. Interpolating those
            # masks over the full plane previously made broad panels look mottled.
            scale = min(1.0, 7 * art.project.unit / math.sqrt(p.area))
            for i in p.loop_indices:
                rub, cavity = bends[mesh.loops[i].vertex_index] * scale
                uv2.data[i].uv = (float(rub), 1 - float(cavity))
        mesh.uv_layers.active_index = 0
        mesh.uv_layers[0].active_render = True
        mesh.calc_loop_triangles()
    print("Atlas unwrapped", flush=True)


def raster(art, keys=KEYS):
    """Interpolate position and curvature only. The photographs never enter the texture."""
    values = np.zeros((SIZE, SIZE, 5), dtype=np.float32)
    ids = np.full((SIZE, SIZE), -1, dtype=np.int16)
    overlaps = 0
    for obj in art.objects:
        mesh = obj.data
        material = keys.index(obj["finish"])
        points = np.array([v.co for v in mesh.vertices]) / art.project.unit
        verts = np.array([l.vertex_index for l in mesh.loops])
        uv, wear = [np.array([t.uv for t in layer.data]) * [1, -1] + [0, 1] for layer in mesh.uv_layers]
        data = np.c_[points[verts], wear]
        coords = uv * SIZE - 0.5
        for tri in mesh.loop_triangles:
            idx = list(tri.loops)
            a, b, c = coords[idx]
            (x0, y0), (x1, y1) = (
                np.floor(np.min(coords[idx], 0)).astype(int),
                np.ceil(np.max(coords[idx], 0)).astype(int),
            )
            x0, y0, x1, y1 = max(0, x0), max(0, y0), min(SIZE - 1, x1), min(SIZE - 1, y1)
            dx, dy = b - a
            ex, ey = c - a
            det = dx * ey - dy * ex
            if abs(det) < 1e-9:
                raise ValueError(f"Degenerate UV in {obj.name}")
            x = np.arange(x0, x1 + 1) - a[0]
            y = np.arange(y0, y1 + 1)[:, None] - a[1]
            u, v = (x * ey - y * ex) / det, (y * dx - x * dy) / det
            j, i = np.nonzero((u >= 0) & (v >= 0) & (u + v <= 1))
            if not len(i):
                continue
            uu, vv = u[j, i, None], v[j, i, None]
            j, i = j + y0, i + x0
            hits = np.count_nonzero(ids[j, i] >= 0)
            if hits:
                print("Overlapping texels", obj.name, hits, flush=True)
            overlaps += hits
            ids[j, i] = material
            a, b, c = data[idx]
            values[j, i] = a + uu * (b - a) + vv * (c - a)
    print("Raster coverage", np.mean(ids >= 0), "overlap pixels", overlaps, flush=True)
    return values, ids, overlaps


def sample(grid, x, y):
    i, j = np.floor(x).astype(int), np.floor(y).astype(int)
    a, b = x - i, y - j
    i, j = i % grid.shape[1], j % grid.shape[0]
    k, l = (i + 1) % grid.shape[1], (j + 1) % grid.shape[0]
    return (grid[j, i] * (1 - a) + grid[j, k] * a) * (1 - b) + (grid[l, i] * (1 - a) + grid[l, k] * a) * b


def shade(values, ids, valid):
    rng = np.random.default_rng(707)
    grid = rng.standard_normal((512, 512), dtype=np.float32)
    sw = read(HERE.parent / "finishes.json")

    def swatch(key):
        return np.frombuffer(bytes.fromhex(sw[key][0]), dtype=np.uint8).astype(float)

    bases = [
        swatch("blued_steel") + [15, 12, 8],
        swatch("anodized") - [10, 11, 13],
        swatch("satin") - [9, 6, -5],
        [84, 42, 32],
        swatch("wood") + [2, -23, -23],
    ]
    # Continuous UV-independent fields. Separate grain scale, polishing and fine relief.
    x, y, z, bend, cavity = values[valid].T
    code = ids[valid]
    u, v = -y + 0.15 * x, -z + 0.33 * x
    large = sample(grid, u / 71, v / 46)
    medium = sample(grid, u / 14, v / 8)
    fine = sample(grid, u / 1.9, v / 0.95)
    fleck = sample(grid, u * 0.44, v * 1.7)
    edge = np.clip(0.23 + 0.25 * large + 0.29 * medium + 0.14 * fine, 0, 1) * bend
    color = np.array(bases)[code]
    rough = np.array([0.395, 0.55, 0.34, 0.51, sw["wood"][2]])[code]
    metal = np.array([0.81, 0.68, sw["satin"][1], 0.0, 0.0])[code]
    ao = 1 - 0.27 * cavity
    rough += 0.019 * medium + 0.018 * large + 0.025 * fine - 0.12 * edge + 0.065 * cavity
    height = 0.026 * fine + 0.012 * fleck
    cool = code <= 2
    glints = np.maximum(0, sample(grid, u / 9, v * 1.3) - 1.5) * np.clip(medium, 0, 1)
    # A few broken scuffs along the long direction. Avoid isotropic bright speckling.
    scuff = np.clip(sample(grid, u / 15, (v + 0.04 * u) * 1.15) - 1.18, 0, 1) * np.clip(large + 0.28, 0, 1)
    lift = 2 * medium + 2.3 * large + 2.3 * fine + 39 * edge + 10 * glints + 19 * scuff
    rough[cool] -= 0.10 * scuff[cool]
    color[cool] += lift[cool, None]
    timber = code == KEYS.index(WOOD)
    # A single uninterrupted area of the project's CC0 Planks023A, away from board ends.
    grain = np.asarray(Image.open(GRAIN).convert("L"), dtype=float)[498:609, 357:963]
    grain = (grain - grain.mean()) / max(grain.std(), 1)
    warp = sample(grid, u / 107, v / 50)
    fibres = sample(grain, u * 1.02 + x * 0.09, (v - u * 0.12) * 0.91 + warp * 6)
    pores = sample(grain, u * 0.76, v * 2.2 - u * 0.27 + warp * 7)
    tint = 14 * fibres + 4 * pores + 8 * large + 3 * medium + 2 * fleck + 27 * edge
    color[timber] += tint[timber, None] * [1, 0.81, 0.49]
    rough[timber] += 0.022 * fibres[timber] - 0.05
    height[timber] += 0.061 * fibres[timber] + 0.048 * pores[timber]
    resin = code == KEYS.index(RESIN)
    mottling = 5 * medium + 5 * sample(grid, u / 5 + warp, v / 4) + 6 * large + 21 * edge
    color[resin] += mottling[resin, None] * [1, 0.77, 0.4]
    rgba = np.zeros((SIZE, SIZE, 7), dtype=np.float32)
    rgba[valid] = np.column_stack(
        (np.clip(color, 0, 255), 255 * ao, np.clip(rough, 0.21, 0.83) * 255, 255 * metal, height)
    )
    return rgba


def pad(pixels, valid, passes=9):
    """Extend nearest valid texels into gutters before calculating tangent gradients."""
    valid = valid.copy()
    for _ in range(passes):
        pending = []
        for a, b in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            j, i = np.nonzero(np.roll(valid, (a, b), (0, 1)) & ~valid)
            inside = (j - a >= 0) & (i - b >= 0) & (j - a < SIZE) & (i - b < SIZE)
            j, i = j[inside], i[inside]
            pixels[j, i] = pixels[j - a, i - b]
            pending.append((j, i))
        for j, i in pending:
            valid[j, i] = True


def texture(art, folder, keys=KEYS, maps=MAPS, paint=shade):
    unwrap(art)
    values, ids, overlaps = raster(art, keys)
    for angle in getattr(art, "alternate_angles", ()):
        if not overlaps:
            break
        print("Reprojecting overlapping UV islands with angle", angle, flush=True)
        del values, ids
        for obj in art.objects:
            obj.data.uv_layers.remove(obj.data.uv_layers[1])
        art.unwrap_angle = angle
        unwrap(art)
        values, ids, overlaps = raster(art, keys)
    if overlaps:
        raise ValueError(f"Review {overlaps} overlapping texels before baking")
    # The baked maps retain per-face falloff. Share the secondary mask at each original
    # vertex so the importer can reduce continuous surfaces without crossing UV seams.
    for obj in art.objects:
        mesh = obj.data
        layer = mesh.uv_layers[1].data
        points = np.array([loop.vertex_index for loop in mesh.loops])
        sums = np.zeros((len(mesh.vertices), 2))
        np.add.at(sums, points, [loop.uv for loop in layer])
        average = sums / np.bincount(points)[:, None]
        for loop, pair in zip(layer, average[points], strict=True):
            loop.uv = pair
    valid = ids >= 0
    pixels = paint(values, ids, valid)
    pad(pixels, valid)
    dy, dx = np.gradient(pixels[:, :, 6])
    normal = np.stack((-dx, dy, np.ones_like(dy)), axis=2)
    normal = 127.5 + 127.5 * normal / np.linalg.norm(normal, axis=2, keepdims=True)
    images = {}
    for key, data in [("albedo", pixels[:, :, :3]), ("orm", pixels[:, :, 3:6]), ("normal", normal)]:
        path = folder / "assets/weapons" / maps[key]
        path.parent.mkdir(parents=True, exist_ok=True)
        Image.fromarray(np.rint(data).astype(np.uint8)).save(path)
        image = images[key] = bpy.data.images.load(str(path))
        if key != "albedo":
            image.colorspace_settings.name = "Non-Color"
        image.pack()
    materials = {}
    for name in keys:
        mat = bpy.data.materials.new(name)
        materials[name] = mat
        mat.use_nodes = True
        nodes = mat.node_tree.nodes
        link = mat.node_tree.links.new
        shader = nodes.get("Principled BSDF")
        textures = {}
        for i, (key, image) in enumerate(images.items()):
            tex = nodes.new("ShaderNodeTexImage")
            tex.location = (-780, 400 - i * 330)
            tex.image = image
            textures[key] = tex.outputs["Color"]
        normal_map = nodes.new("ShaderNodeNormalMap")
        normal_map.location = (-420, -300)
        split = nodes.new("ShaderNodeSeparateColor")
        split.location = (-420, 40)
        link(textures["normal"], normal_map.inputs["Color"])
        link(textures["orm"], split.inputs["Color"])
        link(split.outputs[1], shader.inputs["Roughness"])
        link(split.outputs[2], shader.inputs["Metallic"])
        link(normal_map.outputs[0], shader.inputs["Normal"])
        link(textures["albedo"], shader.inputs["Base Color"])
    for obj in art.objects:
        obj.data.materials.append(materials[obj["finish"]])
    write(
        folder / "maps.json",
        {
            "size": SIZE,
            "coverage": float(valid.mean()),
            "overlaps": overlaps,
            "grain": GRAIN.relative_to(ROOT).as_posix(),
            "grain_sha256": capture.digest(GRAIN),
            "roughness": {
                name: np.percentile(pixels[:, :, 4][ids == i], [10, 50, 90]).tolist()
                for i, name in enumerate(keys)
                if np.any(ids == i)
            },
        },
    )
