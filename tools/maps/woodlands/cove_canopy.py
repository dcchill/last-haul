"""Rebuild the five trial Woodlands trees, including all eight impostor bearings.

From the root, with Blender 5.3 and Pillow, run
blender -b --factory-startup --python-exit-code 1 -P tools/maps/woodlands/cove_canopy.py -- /external/cache
Reimport canopy.glb and its textures in Godot. The generated editable Blender
file stays in the external cache. The original scans are checked on each run.
"""
from math import cos, sin, tau
from pathlib import Path
from random import Random
import sys

import bpy
from mathutils import Vector
import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from canopy_scans import DEST, prepare, border

UP = Vector((0, 0, 1))
ROUGH = "jolcham_oak_bark_01"
PLATED = "trident_maple_bark"


def heading(angle):
    return Vector((cos(angle), sin(angle), 0))


def along(points, t):
    x = (len(points) - 1) * t
    i = min(int(x), len(points) - 2)
    return points[i].lerp(points[i + 1], x - i)


class Tree:
    def __init__(self, name, seed, bark, leaf):
        self.name = name
        self.rand = Random(seed)
        self.range = self.rand.uniform
        self.bark = bark
        self.leaf = leaf
        self.verts = []
        self.normals = []
        self.faces = []
        self.coords = []
        self.slots = []

    def face(self, corners, uvs, leaf=0):
        self.faces.append(corners)
        self.coords.append(uvs)
        self.slots.append(leaf)

    def wood(self, points, radii, sides, root=False):
        # Parallel transport along each fork. The bark wraps once around a
        # mature stem, while a smaller limb gets a strip of the same scan.
        rand = self.range
        ref = (points[1] - points[0]).orthogonal().normalized()
        wrap = 1.0 if root else min(1., tau * radii[0] / 1.14)
        u, v = rand(0, 1), rand(0, 1)
        height = 1.95 if self.bark == ROUGH else 1.64
        ribs = [rand(.92, 1.07) for _ in range(sides)]
        for i, (p, radius) in enumerate(zip(points, radii)):
            tangent = (points[min(len(points) - 1, i + 1)] - points[max(0, i - 1)]).normalized()
            bit = tangent.cross(ref).normalized()
            ref = bit.cross(tangent)
            start = len(self.verts)
            u1 = u + rand(-.02, .02)
            v1 = v + ((p - points[i - 1]).length / height if i else 0)
            for j in range(sides):
                a = tau * j / sides
                normal = ref * cos(a) + bit * sin(a)
                radius_at = radius * ribs[j] * rand(.977, 1.025)
                if root:
                    radius_at *= 1. + max(0, 1. - abs(p.z)) * .31 * (sin(6*a) + .32 * cos(5*a))
                self.verts.append(p + normal * radius_at)
                self.normals.append(normal)
                if i:
                    m = start + j
                    n = start + (j + 1) % sides
                    a0, a1 = j / sides * wrap, (j + 1) / sides * wrap
                    self.face((m - sides, n - sides, n, m),
                              ((u+a0, v), (u+a1, v), (u1+a1, v1), (u1+a0, v1)))
            u, v = u1, v1

    def spray(self, p, direction, length, droop=False):
        # The stem runs along the curved midline. Leaves shade as a tuft,
        # with normals splayed to the sides and tilted slightly skyward.
        rand = self.range
        axis = direction.normalized()
        twist = rand(-1.3, 1.3) if not droop else rand(-.83, .83)
        across = axis.cross(UP).normalized()
        across = across * cos(twist) + axis.cross(across) * sin(twist)
        pivot = len(self.verts)
        column, row = self.rand.randrange(2), self.rand.randrange(2)
        width = rand(.39, .52) * length
        flex = rand(-.18, .16) if not droop else rand(-.29, -.05)
        outward = Vector((p.x, p.y, .2)).normalized()
        for i, f in enumerate([0., .49, 1.]):
            point = p + length * (axis * f + UP * (flex * f * f))
            for sign in [-1, 1]:
                offset = across * sign
                self.verts.append(point + offset * width)
                self.normals.append((axis * (.2 + f * .46) + offset * .48 + outward * .47 + UP * .69).normalized())
            if i:
                m = pivot + i * 2
                y = .5 * row + f * .5
                top = .5 * row + (i-1)*.245
                left = .5 * column
                self.face((m-2, m-1, m+1, m), ((left,top),(left+.5,top),(left+.5,y),(left,y)), 1)

    def trunk(self, height, radius, bend):
        rand = self.range
        lean = heading(rand(0, tau))
        flow = heading(rand(0, tau))
        levels = [-.50, .025, .21, .58, 1.2, 1.88, 2.57, 3.28]
        levels.extend(np.linspace(4., height, 13))
        stem = []
        widths = []
        for z in levels:
            phase = z / height
            p = UP * float(z)
            p += lean * (phase ** 2 * bend) + flow * (sin(z * .86) * .05 + sin(z * 1.77) * phase * .097)
            p += heading(rand(0, tau)) * max(0, phase) * .056
            stem.append(p)
            r = (1. - max(0, phase)) ** .69 + .05 + .54 * max(0, 1. - abs(z) * 1.15) ** 2
            widths.append(radius * r)
        self.wood(stem, widths, 18, True)
        for j in range(6):
            d = heading(j * tau / 6. + rand(-.31, .31))
            self.wood([UP * .36 + d * .14, d * .27 + UP * .13,
                       d * rand(.42, .54) + UP * .035, d * rand(.6, .83) - UP * .14],
                      [.093, .116, .075, .018], 7)
        # Low scars and broken snags. Keep collision at the survey center.
        for _ in range(8):
            root = along(stem, rand(.235, .48))
            d = heading(rand(0, tau))
            length = rand(.18, .49)
            self.wood([root, root + d * .17 + UP * .024, root + d * length + UP * rand(.05, .21)],
                      [.047, .033, .014], 5)
        return stem

    def broadleaf(self, height, spread, base, bend):
        rand = self.range
        trunk = self.trunk(height, .214, bend)
        # Co-dominant crotches rise from the sides of the central leader.
        # Older field forms branch lower and carry longer lateral scaffold limbs.
        season = rand(0., tau)
        for i in range(19):
            t = (i + rand(.12, .86)) / 19.
            pos = base + (.987 - base) * t
            start = along(trunk, pos)
            a = season + i * 2.4 + rand(-.42, .42)
            d = heading(a)
            side = d.cross(UP)
            span = spread * (1.0 - .68 * t ** 2) * rand(.61, 1.18)
            rise = min(height - start.z + .1, span * rand(.2, .83))
            if i in (1, 3, 6):
                rise = (height - start.z) * rand(.76, 1.02)
                span *= .76
            tip = start + d * span + UP * rise
            crook = rand(-.62, .62)
            path = [start]
            for j in range(1, 8):
                f = j / 7
                point = start.lerp(tip, f)
                point += side * (crook * sin(f * 4.1) + rand(-.12, .12))
                point += UP * (.21 * sin(f * 5.4) + rand(-.13, .13))
                path.append(point)
            girth = (.124 if i in (1, 3, 6) else .088) * (1 - t * .59)
            self.wood(path, [girth * (1. - j / 7) ** .82 + .009 for j in range(8)], 8 if i < 9 else 6)
            for j in range(8):
                root = along(path, rand(.25, .42) if j == 0 else .32 + j * .097)
                turn = a + (-1) ** j * rand(.46, 1.65)
                branch = heading(turn)
                reach = rand(.59, 1.37) * (1.18 - t * .31)
                lift = rand(-.42, 1.22) + t * .23
                twig = [root]
                for step in range(1, 5):
                    f = step / 4
                    twig.append(root + branch * (reach * f) + UP * (lift * f + .14 * sin(6. * f))
                                + heading(rand(0, tau)) * rand(.03, .19))
                self.wood(twig, [.029, .022, .015, .011, .006], 4)
                for k in range(self.rand.randint(5, 9)):
                    origin = along(twig, rand(.2, 1.))
                    direction = heading(turn + rand(-1.65, 1.65)) + UP * rand(-.72, 1.55)
                    self.spray(origin, direction, rand(.69, 1.13))
                self.spray(twig[-1], branch + UP * .23, rand(.70, 1.16))
            for _ in range(6):
                self.spray(path[-1], heading(rand(0, tau)) + UP * rand(-.14, 1.37), rand(.65, 1.0))
        for _ in range(12):
            self.spray(trunk[-1], heading(rand(0, tau)) + UP * rand(.21, 2.), rand(.6, .98))

    def hemlock(self):
        rand = self.range
        trunk = self.trunk(12.9, .20, .37)
        for j in range(59):
            t = (j + rand(.04, .95)) / 59.
            start = along(trunk, .38 + t * .612)
            a = j * 2.4 + rand(-.46, .46)
            span = (2.18 * (1. - t ** 1.53) + .22) * rand(.61, 1.18)
            drop = rand(-.4, .06) + t * .38
            twig = [start]
            for k in range(1, 6):
                f = k / 5.
                point = start + heading(a + rand(-.096, .096)) * (span * f)
                twig.append(point + UP * span * (drop * f - .1 * sin(f * 3.14)))
            self.wood(twig, [.056, .041, .032, .022, .014, .007], 6)
            for k in range(10):
                s = .23 + k * .076
                root = along(twig, s)
                angle = a + (-1) ** k * rand(.41, 1.18)
                for side in [-1, 1]:
                    direction = heading(angle + side * .29) + UP * rand(-.54, .43)
                    self.spray(root, direction, rand(.83, 1.34) * (1 - .61 * t ** 2), True)
            self.spray(twig[-1], heading(a) + UP * .34, rand(.44, .82), True)

    def export(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts, [], self.faces)
        for key in (self.bark, self.leaf):
            mesh.materials.append(bpy.data.materials.get(key) or bpy.data.materials.new(key))
        uv = mesh.uv_layers.new()
        for f, coords, mat in zip(mesh.polygons, self.coords, self.slots):
            f.use_smooth = True
            f.material_index = mat
            for i, v in zip(f.loop_indices, coords):
                uv.data[i].uv = v
        mesh.normals_split_custom_set_from_vertices(self.normals)
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        print(f"{self.name}: {len(self.faces) * 2} triangles", flush=True)


def raster(tree, angle, radius, height, maps, top=False):
    # Rasterize the exact textured stem and spray mesh orthographically.
    # Chunk by screen bounds to keep the memory independent of total overdraw.
    res = 384
    image = np.zeros((res, res, 4), dtype=np.uint8)
    depth = np.full((res, res), -np.inf)
    basis = np.eye(3) if top else np.array([heading(angle), UP, heading(angle).cross(UP)])
    normals = np.array(tree.normals) @ basis.T
    field = np.zeros_like(image)
    positions = np.array(tree.verts)
    if top:
        projected = np.c_[(positions[:,0]/(2*radius)+.5)*res,
                          (.5-positions[:,1]/(2*radius))*res,
                          positions[:,2]]
    else:
        projected = np.c_[(positions @ np.array(heading(angle)) / (2 * radius) + .5) * res,
                          (1. - positions[:, 2] / height) * res,
                          positions @ np.array(heading(angle).cross(UP))]
    tris = np.asarray(tree.faces)[:, [[0, 1, 2], [2, 3, 0]]].reshape(-1, 3)
    uvs = np.asarray(tree.coords)[:, [[0, 1, 2], [2, 3, 0]]].reshape(-1, 3, 2)
    for slot, pixels in enumerate(maps):
        selected = np.repeat(np.array(tree.slots) == slot, 2)
        pos = projected[tris[selected]]
        tex = uvs[selected]
        dirs = normals[tris[selected]]
        lo = pos[:, :, :2].min(axis=1).astype(int).clip(0, res - 1)
        size = pos[:, :, :2].max(axis=1).astype(int).clip(0, res - 1) - lo + 1
        counts = size[:, 0] * size[:, 1]
        offsets = counts.cumsum() - counts
        all_faces = np.repeat(np.arange(len(counts)), counts)
        for start in range(0, len(all_faces), 120000):
            ix = all_faces[start:start+120000]
            cell = np.arange(start, start + len(ix)) - offsets[ix]
            x = lo[ix, 0] + cell % size[ix, 0]
            y = lo[ix, 1] + cell // size[ix, 0]
            a, b, c = pos[ix].transpose(1, 0, 2)
            bx, by, bz = (b - a).T
            cx, cy, cz = (c - a).T
            dx, dy = x + .5 - a[:, 0], y + .5 - a[:, 1]
            det = bx * cy - by * cx
            det[abs(det) < 1.e-10] = np.nan
            u, v = (dx * cy - dy * cx) / det, (dy * bx - dx * by) / det
            z = a[:, 2] + bz * u + cz * v
            show = (u >= 0) & (v >= 0) & (u+v <= 1) & (z > depth[y, x])
            x, y, z = x[show], y[show], z[show]
            coords = tex[ix[show]]
            weights = np.stack([(1-u-v)[show], u[show], v[show]], axis=1)
            s, t = (coords * weights[:, :, None]).sum(axis=1).T
            color = pixels[((1. - t) % 1 * pixels.shape[0]).astype(int), (s % 1 * pixels.shape[1]).astype(int)]
            opaque = color[:, 3] > 105
            x, y, z, color = x[opaque], y[opaque], z[opaque], color[opaque]
            np.maximum.at(depth, (y, x), z)
            front = depth[y, x] == z
            x, y, z, color = x[front], y[front], z[front], color[front]
            # Tangent frame of this bearing: screen right, up, toward eye.
            # Keep the full sphere for the lower faces of the crown.
            surface = dirs[ix[show][opaque][front]]
            n = (surface * weights[opaque][front, :, None]).sum(axis=1)
            field[y, x, :3] = (128 + 127 * n).clip(0, 255)
            field[y, x, 3] = 255
            if top:
                # Height and the splayed leaf normals describe the original
                # crown relief without baking a hard directional shadow.
                shade = (.58+.33*z/height+.16*np.abs(n[:,2])+.06*n[:,0]).clip(.48,1.12)
            else:
                shade = (.86 - .35 * y / res + .36 * z / radius).clip(.40, 1.12)
            color[:, :3] = (color[:, :3] * shade[:, None]).clip(0, 255)
            color[:, 3] = 255
            image[y, x] = color
    packed = Image.fromarray(field).resize((res // 2, res // 2), Image.Resampling.BOX)
    return border(Image.fromarray(image), 4), border(packed, 2).convert("RGB")


def horizon(tree):
    vertices = np.array(tree.verts)
    radius = np.linalg.norm(vertices[:, :2], axis=1).max() + .15
    height = vertices[:, 2].max() + .08
    name = tree.name + "_far"
    maps = [np.asarray(Image.open(DEST / (key + ext)).convert("RGBA"))
            for key, ext in [(tree.bark, "_Diffuse.jpg"), (tree.leaf, "_Diffuse.png")]]
    atlas = Image.new("RGBA", (1536, 768))
    normals = Image.new("RGB", (768, 384))
    for idx in range(8):
        color, field = raster(tree, tau * idx / 8, radius, height, maps)
        atlas.paste(color, (idx % 4 * 384, idx // 4 * 384))
        normals.paste(field, (idx % 4 * 192, idx // 4 * 192))
    normals.save(DEST / (name + "_field.jpg"), quality=94, subsampling=0)
    atlas.save(DEST / (name + ".png"))
    impostor = Tree(name, 0, name, tree.leaf)
    impostor.verts = [(-radius, 0, 0), (radius, 0, 0), (radius, 0, height), (-radius, 0, height)]
    impostor.normals = [(0, -1, 0)] * 4
    impostor.face((0, 1, 2, 3), ((0, 0), (1, 0), (1, 1), (0, 1)))
    impostor.export()


def main(cache):
    prepare(cache)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    trees = [
        Tree("ridge_hardwood", 2833, ROUGH, "serrate"),
        Tree("hemlock", 1278, PLATED, "needles"),
        Tree("forked_maple", 6018, PLATED, "palmate"),
        Tree("pasture_hardwood", 1861, ROUGH, "serrate"),
        Tree("pasture_maple", 3312, PLATED, "palmate")]
    trees[0].broadleaf(12.28, 2.48, .46, .72)
    trees[1].hemlock()
    trees[2].broadleaf(10.05, 2.31, .426, 1.19)
    trees[3].broadleaf(9.53, 3.32, .379, .62)
    trees[4].broadleaf(7.68, 2.35, .326, 1.12)
    for tree in trees:
        tree.export()
        horizon(tree)
    bpy.ops.wm.save_as_mainfile(filepath=str(cache / "canopy.blend"))
    bpy.ops.export_scene.gltf(filepath=str(DEST / "canopy.glb"), export_format="GLB",
                              export_normals=True, export_animations=False)


if __name__ == "__main__":
    main(Path(sys.argv[sys.argv.index("--") + 1]).resolve())
