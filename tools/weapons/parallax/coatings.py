"""Atlas, editable Blender copy and grouped game exports for whiteout.py."""

import json
import struct
from collections import defaultdict
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[3]
SIZE = 2048
PAD = 8
# sRGB, linear roughness, metal fraction
PALETTE = {
    "slate": ("4a4c50", 0.57, 0.21),
    "grey": ("5a5b5e", 0.54, 0.23),
    "graphite": ("3a3b3e", 0.53, 0.18),
    "ink": ("23262a", 0.61, 0.23),
    "steel": ("494b4d", 0.44, 0.62),
    "nickel": ("90918e", 0.41, 0.78),
    "rubber": ("313134", 0.77, 0),
    "olive": ("565944", 0.62, 0.04),
    "grip": ("363739", 0.73, 0),
    "void": ("161619", 0.87, 0.05),
    "glass": ("1c4254", 0.23, 0.34),
    "amber": ("ffb533", 0.35, 0),
}
TWO_SIDES = {"identity", "badge", "shroud", "mag", "sensor", "stripes", "bus"}
DENSITY = {
    "identity": 2.85,
    "badge": 2.35,
    "shroud": 1.95,
    "mag": 1.86,
    "bus": 2.25,
    "sensor": 2.9,
    "serial": 3,
    "checkering": 2.75,
}


def lettering(img, tag, reverse, project, scale):
    """Hand-positioned transfers, separately typeset on both readable sides."""
    pen = ImageDraw.Draw(img)

    def line(x, y, w, size, value, mono=False, ink=206):
        file = "ibmplexmono/IBMPlexMono-Medium.ttf" if mono else "chakrapetch/ChakraPetch-Bold.ttf"
        font = ImageFont.truetype(str(ROOT / "assets/ui/type" / file), 72)
        left, top, right, base = font.getbbox(value)
        mask = Image.new("L", (right - left, base - top))
        ImageDraw.Draw(mask).text((-left, -top), value, fill=ink, font=font)
        mask = mask.resize((round(w * scale), round(size * scale)), Image.Resampling.LANCZOS)
        if tag == "serial":
            mask = mask.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        img.paste(mask, project((x + w if reverse else x, y)))

    def bars(x, y, w, h):
        for i in range(3):
            a = x + i * w
            k = -0.69 * h if reverse else 0.69 * h
            pen.polygon(
                [project(pt) for pt in [(a, y + h), (a + w * 0.64, y + h), (a + w * 0.64 + k, y), (a + k, y)]], 202
            )

    if tag == "identity":
        if reverse:
            bars(575, 137, 10, 11)
            line(613, 137, 165, 11, "EIDOLON   /   M-77")
            line(553, 168, 74, 7, "FIELD GROUP  07", True)
            line(555, 181, 72, 6, "S/N   PX-004128", True)
        else:
            line(546, 138, 125, 12, "EIDOLON  M-77")
            line(679, 139, 80, 11, "PARALLAX", True)
            bars(768, 139, 10, 11)
            line(551, 169, 86, 6, "PRECISION SYSTEM", True)
            line(551, 179, 79, 6, "SER.  M77-004128", True)
            line(551, 189, 84, 6, "CAL.  7.62 x 51", True)
        pen.line([project((534, 160)), project((768, 160))], fill=130, width=2)
        for x in [548, 772]:
            pen.line([project((x, 166)), project((x, 170))], fill=210, width=2)
            pen.line([project((x, 166)), project((x + (4 if x == 548 else -4), 166))], fill=210, width=2)
    elif tag == "badge":
        bars(181 if reverse else 111, 191, 8, 26)
        line(117 if reverse else 151, 198, 51, 8, "EIDOLON")
        line(117 if reverse else 151, 209, 55, 4, "DEFENSE SYSTEMS", True)
    elif tag == "stripes":
        bars(470 if reverse else 453, -11, 11, 14)
    elif tag == "sensor":
        line(649, 5, 71, 8, "EO   /   THERMAL")
        line(649, 20, 68, 5, "M-77   SERIES   07", True, 151)
    elif tag == "serial":
        line(313, 161, 66, 6, "PX-004128", True)
        rng = np.random.default_rng(77)
        for x in range(314, 379):
            if rng.random() > 0.44:
                pen.line([project((x, 171)), project((x, 180))], fill=185, width=rng.integers(1, 4).item())
    elif tag == "bus":
        line(743, 211, 48, 6, "E-07   /   AUX", True, 179)
    elif tag == "shroud":
        x = 1417 if reverse else 1326
        pen.line([project(pt) for pt in [(x, 165), (x + 9, 181), (x - 9, 181), (x, 165)]], fill=191, width=2)
        line(x - 1, 171, 2, 7, "!")
        line(1344 if reverse else 1345, 166, 60, 5, "SUPPRESSOR SHROUD", True)
        line(1355 if reverse else 1345, 175, 50, 5, "INT. MODEL P-77", True, 173)
    elif tag == "mag":
        bars(315 if reverse else 219, 386, 4, 7)
        line(249 if reverse else 240, 382, 48, 7, "7.62 x 51", True)
        line(276 if reverse else 240, 393, 21, 6, "DMR", True, 179)


def surface(w, h, finish, chart, rev, scale, rng, pale):
    hex_color, rough, metal = PALETTE[finish]
    if pale and finish in ("slate", "grey", "graphite", "olive"):
        hex_color = {"slate": "bebeb3", "grey": "d7d5c7", "graphite": "707373", "olive": "8d9688"}[finish]
    base = np.frombuffer(bytes.fromhex(hex_color), dtype="u1").astype("f")

    def grain(a, b):
        m = rng.standard_normal((max(2, h // b), max(2, w // a)), dtype="f")
        return np.asarray(Image.fromarray(m).resize((w, h), Image.Resampling.BICUBIC))

    def clamp(a):
        return np.clip(a, 0, 1)

    def blur(mask, amount):
        return np.asarray(mask.filter(ImageFilter.GaussianBlur(amount)), dtype="f") / 255

    dust, speck, patch, stroke = grain(10, 9), grain(1, 1), grain(49, 40), grain(27, 1)
    y, x = np.ogrid[:h, :w]
    mask = Image.new("L", (w, h))
    edge = Image.new("L", (w, h))
    scratch = Image.new("L", (w, h))
    tag = None
    if chart:
        tag, path, holes = chart

        def project(p):
            return (
                round(PAD + ((max_x - p[0]) if rev else (p[0] - min_x)) * scale),
                round(PAD + (p[1] - min_y) * scale),
            )

        min_x, min_y = np.min(path, axis=0)
        max_x = max(i for i, _ in path)
        for row in (path, *holes):
            ImageDraw.Draw(edge).line([project(v) for v in row + [row[0]]], fill=255, width=4, joint="curve")
        lettering(mask, tag, rev, project, scale)

        pen = ImageDraw.Draw(scratch)
        for _ in range(w * h // 1900):
            px, py = rng.integers(w), rng.integers(h)
            dx, dy = rng.normal(7, 14), rng.normal(-4, 8)
            pen.line([(px, py), (px + dx, py + dy)], fill=int(rng.uniform(50, 226)))
    ink = np.asarray(mask, dtype="f") / 255
    scar = blur(scratch, 0.48)
    rim, seam = blur(edge, 1.8), blur(edge, 9)
    rubber = finish in ("grip", "rubber", "void")
    # Raised lips rub through first. Recesses collect fine dust and scattered stains.
    use = 1.32 if tag in ("checkering", "floor", "tread", "shield", "optic", "brace") else 0.93
    touch = clamp(0.22 * patch + 0.17 * dust + 0.25 + rim * use + 0.17 * stroke)
    chip = clamp((rim * (0.65 + dust * 0.5 + speck * 0.48 + patch * 0.3) + scar * 1.25 - 0.34) * 2.1) * use
    chip = clamp(chip * 0.84)
    relief = 0.052 * speck + 0.023 * stroke - 0.15 * scar - 0.08 * chip + 0.12 * ink
    dirt = clamp(seam * 2 + 0.22 * dust - 0.17 * patch - 0.14)
    variation = 3.7 * patch + 2.4 * dust + 2.65 * speck + stroke * 1.5 + rim * 11 - 9 * dirt
    if finish in ("amber", "glass", "void"):
        variation *= 0.16
        relief *= 0.12
        touch *= 0
    if tag == "checkering":
        v = (x * 0.92 + y * 0.4) / scale
        u = (y * 0.92 - x * 0.4) / scale
        tooth = clamp(np.minimum(np.abs((v + u) % 7 - 3.5), np.abs((v - u) % 7 - 3.5)) * 0.85)
        relief += tooth * 1.25
        variation += 19 * tooth - 15
    if tag == "tread":
        relief += 0.5 * np.sin(y / scale * 1.2)
    ink *= clamp(1.14 - 0.22 * dust - 0.15 * speck - scar)
    albedo = base + variation[..., None] + dirt[..., None] * [12, 4, -5]
    albedo = albedo * (1 - ink[..., None]) + ink[..., None] * [227, 224, 209]
    albedo += chip[..., None] * ([39, 37, 32] if rubber else [100, 97, 93])
    ao = 255 - 88 * dirt - rim * 23 - 15 * scar
    r = 255 * rough + 7 * dust + 6 * speck + 6 * patch + 13 * dirt - 33 * touch - 39 * chip
    m = metal * (1 - ink) + (0 if rubber else 0.66) * chip
    dy, dx = np.gradient(relief)
    normal = np.stack((-dx, dy, np.ones_like(dx)), axis=-1)
    normal /= np.linalg.norm(normal, axis=-1, keepdims=True)
    return [
        Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
        for a in (albedo, np.stack((ao, r, 255 * m), axis=-1), 127.5 * (normal + 1))
    ]


def atlas(parts, out, pale):
    # Mirrors share unlettered paint. Every label gets its own reverse chart.
    charts = {}
    for items in parts.values():
        for _, finish, chart in items:
            if not chart:
                continue
            tag, path, _ = chart
            for rev in range(2 if tag in TWO_SIDES else 1):
                charts[tag, rev] = (finish, chart, *np.ptp(path, axis=0), DENSITY.get(tag, 1.42))
    for finish in PALETTE:
        w = 448 if finish in ("graphite", "steel", "slate", "grey", "olive", "rubber", "ink") else 178
        charts[finish, 0] = (finish, None, w, 104, 1)
    # Keep all charts axis aligned for the brushing direction and letter edges.
    floor = np.zeros(SIZE, dtype=int)
    layout = {}
    for key, (finish, chart, dx, dy, scale) in sorted(charts.items(), key=lambda row: -row[1][2] * row[1][4]):
        w, h = np.ceil(np.array([dx, dy]) * scale).astype(int) + 2 * PAD + 1
        offsets = np.lib.stride_tricks.sliding_window_view(floor, w).max(axis=1)
        x = int(offsets.argmin())
        y = int(offsets[x])
        floor[x : x + w] = y + h
        layout[key] = (x, y, int(w), int(h), scale)
    print("Atlas occupied height", floor.max())
    assert floor.max() <= SIZE
    maps = [Image.new("RGB", (SIZE, SIZE), c) for c in ((58, 58, 58), (255, 150, 32), (128, 128, 255))]
    rng = np.random.default_rng(7704128)
    for key, (x, y, w, h, scale) in layout.items():
        finish, chart, *_ = charts[key]
        for sheet, tile in zip(maps, surface(w, h, finish, chart, key[1], scale, rng, pale)):
            sheet.paste(tile, (x, y))
    for sheet, name in zip(maps, ["albedo", "orm", "normal"]):
        sheet.save(out / ("eidolon_" + name + ".png"), compress_level=3)
    return layout


def unwrap(mesh, layout, finish, art, point, seed):
    layer = mesh.uv_layers.new()
    unit, y0, z0 = point(0, 0, 1)
    coords = np.array([(v.co.y - y0, z0 - v.co.z, v.co.x) for v in mesh.vertices]) / unit
    lo, hi = coords.min(axis=0), coords.max(axis=0)
    rng = np.random.default_rng(seed)
    # Use the longest tile axis along the longest return. Share only unprinted
    # stock grain, at the same density wherever the blank allows.
    trim = {}
    for axis, pair in enumerate([[0, 1], [2, 1], [0, 2]]):
        a, b = sorted(pair, key=lambda i: lo[i] - hi[i])
        origin = np.array([lo[a], lo[b]])
        x, y, w, h, _ = layout[finish, 0]
        span = np.array([hi[a], hi[b]]) - origin
        available = np.array([w, h]) - PAD * 2
        rate = min(2.2, *list(available / np.maximum(span, 1)))
        ofs = [x + PAD, y + PAD] + rng.random(2) * (available - span * rate)
        trim[axis] = (coords[:, [a, b]] - origin) * rate + ofs
    printed = {}
    if art:
        tag, path, _ = art
        bottom = np.min(path, axis=0)
        for reverse in [0, 1]:
            mirror = reverse and tag in TWO_SIDES
            x, y, w, h, scale = layout[tag, mirror]
            t = coords[:, :2] - bottom
            if mirror:
                t[:, 0] = np.ptp(path, axis=0)[0] - t[:, 0]
            printed[reverse] = [x + PAD, y + PAD] + t * scale
    for f in mesh.polygons:
        axis = max(range(3), key=lambda k: abs(f.normal[k]))
        uv = printed[f.normal.x < 0] if art and axis == 0 else trim[axis]
        for loop in f.loop_indices:
            x, y = uv[mesh.loops[loop].vertex_index]
            layer.data[loop].uv = (x / SIZE, 1 - y / SIZE)
    mesh.calc_tangents()


def materials(out):
    images = []
    for name in ["albedo", "orm", "normal"]:
        im = bpy.data.images.load(str(out / ("eidolon_" + name + ".png")))
        if name != "albedo":
            im.colorspace_settings.name = "Non-Color"
        im.pack()
        images.append(im)
    mats = []
    for name in ["Eidolon Field 07", "Eidolon indicator", "Eidolon Optical"]:
        mat = bpy.data.materials.new(name)
        mat.use_nodes = True
        nodes, link = mat.node_tree.nodes, mat.node_tree.links.new
        p = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
        textures = []
        for i, img in enumerate(images):
            t = nodes.new("ShaderNodeTexImage")
            t.image, t.location = img, (-810, 420 - 315 * i)
            textures.append(t.outputs[0])
        nodes.active = textures[0].node
        link(textures[0], p.inputs["Base Color"])
        separate = nodes.new("ShaderNodeSeparateColor")
        separate.location = (-420, 60)
        link(textures[1], separate.inputs[0])
        link(separate.outputs[1], p.inputs["Roughness"])
        link(separate.outputs[2], p.inputs["Metallic"])
        normal = nodes.new("ShaderNodeNormalMap")
        normal.location = (-420, -200)
        link(textures[2], normal.inputs["Color"])
        link(normal.outputs[0], p.inputs["Normal"])
        if name.endswith("Optical"):
            p.inputs["Coat Weight"].default_value = 0.7
        if name.endswith("indicator"):
            p.inputs["Emission Color"].default_value = (1, 0.305, 0.01, 1)
            p.inputs["Emission Strength"].default_value = 1
        mats.append(mat)
    return mats


def write_glb(out, stem, groups):
    # Store the RGB maps once alongside the three GLBs, exactly as the loader
    # expects. The working Blender collection never goes into the game files.
    pivot = {
        "ChargingHandle": (0, 0.0958300008252263, 0.18991299493312835),
        "Magazine": (0, -0.046747998446226124, 0.12350699825286865),
        "Trigger": (0, 0.032842000834643836, -0.059355000424385074),
    }
    offset = (0, 0.05328, -0.03279) if stem == "scope_thermal" else (0, -0.092, 0.059)
    raw = bytearray()
    views, accessors, meshes, nodes, mats = [], [], [], [{"name": "Parallax_" + stem, "children": []}], []
    counts = {}

    def add(a, kind, position=False):
        i = len(views)
        is_index = kind == "SCALAR"
        arr = np.ascontiguousarray(a, dtype="<u2" if is_index else "<f4")
        views.append(
            {"buffer": 0, "byteOffset": len(raw), "byteLength": arr.nbytes, "target": 34963 if is_index else 34962}
        )
        entry = {"bufferView": i, "componentType": 5123 if is_index else 5126, "count": len(arr), "type": kind}
        if position:
            entry.update(min=arr.min(axis=0).tolist(), max=arr.max(axis=0).tolist())
        accessors.append(entry)
        raw.extend(arr.tobytes())
        raw.extend(bytes(-len(raw) % 4))
        return i

    for name, surfaces in groups.items():
        pos = pivot.get(name, (0, 0, 0))
        primitives = []
        counts[name] = 0
        nodes[0]["children"].append(len(nodes))
        nodes.append({"name": name, "mesh": len(meshes), "translation": pos})
        meshes.append({"name": name, "primitives": primitives})
        for material, rows in sorted(surfaces.items()):
            if material not in mats:
                mats.append(material)
            a = np.asarray(rows, dtype="f")
            # Blender Z up to glTF Y up, independent animation anchors.
            a[:, :3] -= np.add(pos, offset)
            vertices, indices = np.unique(a, axis=0, return_inverse=True)
            assert len(vertices) < 65536 and np.isfinite(vertices).all()
            corners = a.reshape(-1, 3, 12)
            e1, e2 = (corners[:, j] - corners[:, 0] for j in (1, 2))
            normals = np.cross(e1[:, :3], e2[:, :3])
            assert (np.sum(normals * corners[:, :, 3:6].mean(axis=1), axis=1) > 0).all(), name
            assert (np.abs(e1[:, 10] * e2[:, 11] - e2[:, 10] * e1[:, 11]) > 1e-15).all(), name
            assert (np.abs(a[:, 10:] - 0.5) < 0.5).all(), name
            attrs = {
                key: add(vertices[:, start:end], "VEC" + str(end - start), key == "POSITION")
                for key, start, end in [
                    ("POSITION", 0, 3),
                    ("NORMAL", 3, 6),
                    ("TANGENT", 6, 10),
                    ("TEXCOORD_0", 10, 12),
                ]
            }
            primitives.append(
                {"attributes": attrs, "indices": add(indices.ravel(), "SCALAR"), "material": mats.index(material)}
            )
            counts[name] += len(a) // 3
    gltf = {
        "asset": {"version": "2.0", "generator": "Last Haul / Whiteout"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": nodes,
        "meshes": meshes,
        "bufferViews": views,
        "accessors": accessors,
        "buffers": [{"byteLength": len(raw)}],
        "images": [{"uri": "eidolon_" + n + ".png"} for n in ("albedo", "orm", "normal")],
        "textures": [{"source": i} for i in range(3)],
        "materials": [],
    }
    for i in mats:
        name = ["Eidolon Field 07", "Eidolon indicator", "Eidolon Optical"][i]
        mat = {
            "name": name,
            "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 1}},
            "normalTexture": {"index": 2},
            "occlusionTexture": {"index": 1, "strength": 0.7},
        }
        if i == 1:
            mat["emissiveFactor"] = [1, 0.305, 0.01]
        gltf["materials"].append(mat)
    head = json.dumps(gltf, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    (out / (stem + ".glb")).write_bytes(
        struct.pack("<4sIII4s", b"glTF", 2, 28 + len(head) + len(raw), len(head), b"JSON")
        + head
        + struct.pack("<I4s", len(raw), b"BIN\0")
        + raw
    )
    meta = json.loads((ROOT / "assets/weapons/parallax" / (stem + ".json")).read_text())
    meta["real"] = "Eidolon M-77 Parallax, Whiteout exterior"
    for name in groups:
        if name not in meta["nodes"]:
            meta["nodes"].append(name)
    assert set(meta["nodes"]) == set(groups)
    (out / (stem + ".json")).write_text(json.dumps(meta, indent=1) + "\n")
    print(stem, counts, sum(counts.values()))


def bake(out, parts, point, pale):
    layout = atlas(parts, out, pale)
    mats = materials(out)
    scene = bpy.context.scene
    editable = bpy.data.collections.new("Editable panels and bevels")
    scene.collection.children.link(editable)
    for items in parts.values():
        for obj, _, _ in items:
            editable.objects.link(obj)
            scene.collection.objects.unlink(obj)
            tri = obj.modifiers.new("Export triangles", "TRIANGULATE")
            tri.keep_custom_normals = True
    dg = bpy.context.evaluated_depsgraph_get()
    exports = defaultdict(dict)
    seed = 77
    for group, items in parts.items():
        stem = (
            "scope_thermal" if group.startswith("Scope") else ("suppressor" if group == "Suppressor" else "receiver")
        )
        surfaces = defaultdict(list)
        exports[stem][group] = surfaces
        coll = bpy.data.collections.new(group)
        scene.collection.children.link(coll)
        for obj, finish, art in items:
            mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(dg))
            copy = bpy.data.objects.new(obj.name + " finish", mesh)
            coll.objects.link(copy)
            i = {"amber": 1, "glass": 2}.get(finish, 0)
            mesh.materials.append(mats[i])
            seed += 1
            unwrap(mesh, layout, finish, art, point, seed)
            for f in mesh.polygons:
                if f.area < 1e-14:
                    raise ValueError("Degenerate face in " + obj.name)
                for j in f.loop_indices:
                    loop = mesh.loops[j]
                    x, y, z = mesh.vertices[loop.vertex_index].co
                    nx, ny, nz = loop.normal
                    tx, ty, tz = loop.tangent
                    u, v = mesh.uv_layers.active.data[j].uv
                    surfaces[i].append((x, z, -y, nx, nz, -ny, tx, tz, -ty, -loop.bitangent_sign, u, 1 - v))
    for stem, groups in exports.items():
        write_glb(out, stem, groups)
    editable.hide_viewport = True
    editable.hide_render = True
    # Frame the assembled, textured side of the working file when it opens.
    for screen in bpy.data.screens:
        if screen.name != "Layout":
            continue
        for area in screen.areas:
            if area.type != "VIEW_3D":
                continue
            view = area.spaces.active
            view.overlay.show_overlays = False
            view.shading.color_type = "TEXTURE"
            view.clip_start = 0.001
            view.region_3d.view_perspective = "ORTHO"
            view.region_3d.view_distance = 0.81
            view.region_3d.view_location = (0, 0.107, -0.019)
            view.region_3d.view_rotation = Vector((-1, -0.33, -0.21)).to_track_quat("-Z", "Y")
    bpy.ops.wm.save_as_mainfile(filepath=str(out / "Parallax.blend"), compress=True)
