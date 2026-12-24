"""Convert supplied Last Haul artwork to modular GLBs. See README for Blender extraction."""

import hashlib
import json
import shutil
import struct
import sys
from functools import cache
from pathlib import Path

import meshoptimizer
import numpy as np
from PIL import Image, ImageOps
from scipy.sparse import coo_matrix, csgraph
from specgloss import SLR_ACTIVE_SHEETS, convert as convert_specgloss

# The island selections below are specific to these revisions and Blender's
# triangulation. Fail closed on different source geometry or object ordering.
sources = json.loads(Path(__file__).with_name("sources.json").read_text())
w = Path(sys.argv[2])


def get(i):
    name = sources[i]["folder"]
    p = w / (name + ".npy")
    if hashlib.sha256(p.read_bytes()).hexdigest() != sources[i]["sha256"]:
        raise ValueError(f"{name} has changed. Inspect the connected islands before rebuilding.")
    a = np.load(p)
    tab = json.loads(p.with_suffix(".json").read_text())
    o = np.repeat(np.arange(len(tab)), [t[-1] for t in tab])
    return a, o, tab


def components(a):
    v = a[:, :, :3].reshape(-1, 3).round(6)
    _, ids = np.unique(v.view("V12").ravel(), return_inverse=True)
    n = int(ids.max() + 1)
    ed = coo_matrix(
        (np.ones(len(ids), np.int8), (ids, np.roll(ids.reshape(-1, 3), 1, axis=1).flatten())), shape=(n, n)
    )
    _count, labels = csgraph.connected_components(ed, directed=False)
    group = labels[ids[::3]]
    return np.argsort(np.argsort(-np.bincount(group), kind="stable"))[group]


src = Path(sys.argv[1])
out = Path("assets/weapons")
if out.resolve().is_relative_to(Path(__file__).resolve().parents[3]) or out.resolve().is_relative_to(src.resolve()):
    raise SystemExit("Run from an external review directory. Compare imported candidates before copying selected files.")

# Keep all accessory corners unless a specific source needs a lighter
# inspection mesh. These limits are independent of the receiver budgets.
REDUCTION = {
    ("slr", "receiver"): .74,
    ("m200", "receiver"): .105,
    ("l115a3", "receiver"): .36,
    ("m200", "optic"): .245,
    ("m200", "magazine"): .32,
    ("m200", "bipod"): .42,
}


def maps(i, mat):
    prefix = [
        {"Mount Flashlight": "Mount", "Flashlight Glass": "Lens", "Quick connect": "Metal"}.get(
            mat, mat.replace(" ", "_")
        ),
        "T_asval_" + mat[2:].replace("springs", "springtile"),
        "GHM9",
        mat,
        mat.replace("+", "_"),
        "m249_diy",
        "20_" + mat.capitalize(),
        "Gun",
        "Magazine_Material.001" if mat == "Material.001" else "QBZ_DefaultMaterial",
        "Dg_56_gun_LP_" + mat,
        "vss_test_" + mat,
        "vzor4",
        "ak",
        "AKSU-74_final_Material.001",
    ][i]
    if i in (12, 13):
        folder = src / "textures"
    else:
        folder = w if i == 10 else next(src.rglob(sources[i]["folder"])) / "textures"
    return prefix, {
        p.stem[len(prefix) + 1 :].lower().replace("_", "").replace(".tga", ""): p
        for p in folder.glob(prefix + "_*")
    }


@cache
def texture(folder, i, mat):
    prefix, tex = maps(i, mat)
    limit = 4096

    def read(key, mode="RGB"):
        with Image.open(tex[key]) as source:
            im = source.convert(mode)
        # Keep smaller sheets at their native dimensions, including non-square maps.
        im.thumbnail((limit, limit), Image.Resampling.LANCZOS)
        return im

    color_key = next(k for k in ["basecolor", "diffuse", "albedo"] if k in tex)
    # Avoid a second lossy encode on the supplied AK-105 and M249 albedos.
    with Image.open(tex[color_key]) as original:
        copy_color = original.format == "JPEG" and max(original.size) <= limit
    color = read(color_key)
    normal = read("normaldirectx" if "normaldirectx" in tex else "normal")
    if "normaldirectx" in tex:
        r, g, b = normal.split()
        normal = Image.merge("RGB", (r, ImageOps.invert(g), b))
    if i == 0 and prefix in SLR_ACTIVE_SHEETS:
        # The source uses diffuse/specular/glossiness, including sub-.04
        # dielectric reflectance on coatings. Preserve the original response
        # in the existing three texture slots. No authored AO occupies red.
        color, orm, _ = convert_specgloss(color, read("specular"), read("glossiness"))
        copy_color = False
    elif i == 10:
        orm = read(next(k for k in tex if k.startswith("metallic-")))
    else:

        def channel(k, fallback=0):
            return read(k, "L") if k in tex else Image.new("L", color.size, fallback)

        rough = channel("roughness") if "roughness" in tex else ImageOps.invert(channel("glossiness"))
        metal = channel("metallic")
        if i == 0:
            metal = channel("specular").point(lambda x: min(210, max(0, (x - 40) * 1.8)))
        # The M200 optic uses TD_Checker_Mixed_AO.png. Its base rifle has
        # no supplied AO, so leave that red channel neutral.
        ao = next((k for k in ("ao", "ambientocclusion", "mixedao") if k in tex), None)
        orm = Image.merge("RGB", (channel(ao, 255), rough, metal))
    urls = []
    for im, suffix in [(color, "paint"), (normal, "normal"), (orm, "orm")]:
        name = prefix.lower().replace(".", "_") + "_" + suffix + ".jpg"
        urls.append(name)
        if suffix == "paint" and copy_color:
            shutil.copyfile(tex[color_key], folder / name)
        else:
            im.save(folder / name, quality=98, subsampling=0, optimize=False)
        settings = folder / (name + ".import")
        if not settings.exists():
            normal = 1 if suffix == "normal" else 0
            settings.write_text(
                '[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[params]\ncompress/mode=2\n'
                + f"compress/normal_map={normal}\nmipmaps/generate=true\n"
            )
    return urls


def write(folder, part, i, tab, groups, meta):
    folder.mkdir(exist_ok=True, parents=True)
    blob = bytearray()
    gl = {
        "asset": {"version": "2.0"},
        "scene": 0,
        "scenes": [{"nodes": list(range(len(groups)))}],
        "nodes": [],
        "meshes": [],
        "materials": [],
        "images": [],
        "textures": [],
        "accessors": [],
        "bufferViews": [],
    }

    def accessor(data, kind):
        key = len(gl["accessors"])
        dt = 5125 if kind == "SCALAR" else 5126
        gl["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": data.nbytes})
        blob.extend(data.tobytes())
        gl["accessors"].append(
            {
                "bufferView": key,
                "componentType": dt,
                "count": len(data),
                "type": kind,
                "min": data.min(0).reshape(-1).tolist(),
                "max": data.max(0).reshape(-1).tolist(),
            }
        )
        return key

    materials = {}
    cost = 0
    for name, (a, objects, pivot) in groups.items():
        prims = []
        labels = np.array([t[1] for t in tab])[objects]
        for mat in np.unique(labels):
            raw = a[labels == mat].reshape(-1, 8).copy()
            if not len(raw):
                continue
            if mat == "Optical_Glass" and mat not in materials:
                materials[mat] = len(gl["materials"])
                gl["materials"].append({
                    "name": str(mat), "doubleSided": True, "alphaMode": "BLEND",
                    "pbrMetallicRoughness": {
                        "baseColorFactor": [0.3, 0.75, 0.7, 0.1],
                        "metallicFactor": 0.0, "roughnessFactor": 0.1,
                    },
                })
            elif mat not in materials:
                urls = texture(folder, i, str(mat))
                k = len(gl["images"])
                for url in urls:
                    gl["textures"].append({"source": len(gl["images"])})
                    gl["images"].append({"uri": url})
                materials[mat] = len(gl["materials"])
                gl["materials"].append(
                    {
                        "name": str(mat),
                        "doubleSided": True,
                        "normalTexture": {"index": k + 1},
                        **({"occlusionTexture": {"index": k + 2}} if i in (12, 13) else {}),
                        "pbrMetallicRoughness": {
                            "baseColorTexture": {"index": k},
                            "metallicRoughnessTexture": {"index": k + 2},
                        },
                    }
                )
            raw[:, :3] -= pivot
            raw[:, 7] = 1 - raw[:, 7]
            # Side frame -> Godot. Keep normals split along hard edges.
            raw = raw[:, [2, 1, 0, 5, 4, 3, 6, 7]].copy()
            raw[:, [2, 5]] *= -1
            _, first, ix = np.unique(raw.view("V32").ravel(), return_index=True, return_inverse=True)
            verts = raw[first]
            ix = ix.astype(np.uint32)
            ratio = REDUCTION.get((folder.name, part))
            if ratio and len(ix) > 4500 and mat != "Optical_Glass":
                reduced = np.empty_like(ix)
                print("preview", folder / part, mat, len(ix) // 3, "target fraction", ratio)
                count = meshoptimizer.simplify(
                    reduced, ix, verts, target_index_count=int(len(ix) * ratio) // 3 * 3, target_error=0.002
                )
                if (folder.name, part) == ("m200", "optic"):
                    # Simplification collapsed three faces and produced 14
                    # redundant index triples in the double-sided housing.
                    # Never weld UV seams, lens surfaces or split normals.
                    faces = reduced[:count].reshape(-1, 3)
                    a0, a1, a2 = verts[faces.T, :3].astype(float)
                    faces = faces[np.any(np.cross(a1-a0, a2-a0) != 0, axis=1)]
                    _, unique = np.unique(np.sort(faces, axis=1), axis=0, return_index=True)
                    reduced = faces[np.sort(unique)].ravel()
                    count = len(reduced)
                used, ix = np.unique(reduced[:count], return_inverse=True)
                ix = ix.astype(np.uint32)
                verts = verts[used]
            cost += len(ix) // 3
            # Average across UV seams. Exposed ridges polish, recessed seams collect grime.
            _, vi = np.unique(verts[:, :3].round(6), axis=0, return_inverse=True)
            normals = verts[:, 3:6]
            avg = np.zeros_like(normals)
            np.add.at(avg, vi, normals)
            avg /= np.maximum(1e-7, np.linalg.norm(avg, axis=1, keepdims=True))
            edges = ix.reshape(-1, 3)
            u = ix
            v = np.roll(edges, 1, axis=1).ravel()
            edge = verts[u, :3] - verts[v, :3]
            change = np.einsum("ij,ij->i", edge, avg[vi[u]] - avg[vi[v]]) / np.maximum(
                1e-6, np.linalg.norm(edge, axis=1)
            )
            high = np.zeros(len(avg))
            low = high.copy()
            for idx in [vi[u], vi[v]]:
                np.maximum.at(high, idx, change)
                np.minimum.at(low, idx, change)
            masks = np.column_stack((high[vi] * 0.205, -low[vi] * 0.22)).clip(0, 0.42).astype("f")
            attrs = {
                "POSITION": accessor(verts[:, :3], "VEC3"),
                "NORMAL": accessor(normals, "VEC3"),
                "TEXCOORD_0": accessor(verts[:, 6:], "VEC2"),
                "TEXCOORD_1": accessor(masks, "VEC2"),
            }
            prims.append({"attributes": attrs, "indices": accessor(ix, "SCALAR"), "material": materials[mat]})
        assert prims, name
        gl["nodes"].append(
            {"name": name, "translation": [pivot[2], pivot[1], -pivot[0]], "mesh": len(gl["meshes"])}
        )
        gl["meshes"].append({"name": name, "primitives": prims})
    gl["buffers"] = [{"byteLength": len(blob)}]
    header = json.dumps(gl, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    (folder / (part + ".glb")).write_bytes(
        struct.pack("<4sIIII", b"glTF", 2, 28 + len(header) + len(blob), len(header), 0x4E4F534A)
        + header
        + struct.pack("<II", len(blob), 0x004E4942)
        + blob
    )
    (folder / (part + ".json")).write_text(json.dumps(meta, indent=1) + "\n")
    print(folder.name, part, cost, flush=True)


zero = (0, 0, 0)


def build(
    i, model, sign, axis, origin, scale, left, right, optic, tip, sight, mag, under=None, side=None, variant=0
):
    if len(sys.argv) > 3 and model not in sys.argv[3:]:
        return
    # Some FBXs are one object per texture. Number their connected shells
    # by descending triangle count so a moving piece can keep all its UVs.
    a, o, tab = get(i)
    c = components(a) if i in (3, 4, 5, 7, 8, 9, 10) else o

    def pick(*idx):
        return np.isin(c, idx)

    if i == 5 and variant:
        th = np.radians(15)
        for j in (0, 3):
            x, z = a[:, :, j].copy(), a[:, :, j + 2].copy()
            a[:, :, j] = x * np.cos(th) + z * np.sin(th)
            a[:, :, j + 2] = z * np.cos(th) - x * np.sin(th)
    a[:, :, :3] -= origin
    a[:, :, :3] *= scale
    for j in [0, 3]:
        a[:, :, j : j + 3] = a[:, :, [j + axis, j + 2, j + 1 - axis]] * [sign, 1, sign if axis else -sign]
    folder = out / model
    mounts = {"optic": optic, "magazine": mag} if optic else {"magazine": mag}
    if tip:
        mounts.update(muzzle=(tip, 0, 0), muzzle_base=(tip, 0, 0))
    if side:
        mounts["side"] = side
    if under:
        mounts["under"] = under
    marks = {"GripR": right, "GripL": left, "Muzzle": (tip, 0, 0), "Sight": sight}
    remaining = np.ones(len(a), bool)
    fixed = {}
    groups = {}

    def move(name, mask, pivot=None):
        mask = remaining & mask
        remaining[mask] = False
        if pivot is None:
            pts = a[mask, :, :3]
            pivot = ((pts.min((0, 1)) + pts.max((0, 1))) * 0.5).round(5).tolist()
        groups[name] = a[mask], o[mask], pivot

    def part(name, mask, slot, markers=None, node="Accessory", **opts):
        mask = remaining & mask
        if not mask.any():
            raise ValueError(f"{model} has no geometry for {name}")
        remaining[mask] = False
        sub = a[mask].copy()
        if slot is not None:
            sub[:, :, :3] -= mounts[slot]
        if slot == "magazine":
            node = "Magazine"
        meta = dict(nodes=[node], origin=zero, markers=markers or {}, mounts={}, **opts)
        write(folder, name, i, tab, {node: (sub, o[mask], zero)}, meta)

    def scope(mask, back, height, radius):
        part(
            "optic",
            mask,
            "optic",
            {"Sight": (back - 0.01, height, 0), "ScopeLens": (back, height, 0)},
            optic=True,
            lens_radius=radius,
            open_tube=[height, radius * 1.06],
        )

    def suppress(mask, length):
        part("suppressor", mask, "muzzle", {"Muzzle": (length, 0, 0)}, seat="muzzle_base", hides=["FlashHider"])

    def integral_suppressor(mask):
        # These shells retain receiver coordinates and the receiver's muzzle
        # marker. Neither host exposes a removable muzzle slot.
        fixed["suppressor"] = "muzzle"
        part("suppressor", mask, None)

    def flash_hider(mask, end):
        # A bare receiver keeps the original muzzle seat. Restore the original
        # factory marker only while the detached exterior is present.
        part("flash_hider", mask, "muzzle", {"Muzzle": (round(end - tip, 6), 0, 0)}, seat="muzzle_base")

    def sights(rear, front):
        # Match the kit's paired sights. The inventory model shows the rear
        # unit and the fitted model adds its distant front companion.
        mounts["rear"] = mounts["front"] = zero
        part("sights", rear, "rear", companion={"mount": "front", "model": "front_sight"})
        part("front_sight", front, "front", node="FrontSight")

    if i == 13:
        # The supplied assembly faces -Y with the action on +X. Mirror
        # the lateral axis back to the AK animation frame, including winding.
        a[:, :, [2, 5]] *= -1
        a = a[:, ::-1].copy()
        mounts.update(stock=(-0.082, -0.01, 0), grip=(-0.043, -0.03, 0), rail=(0, 0.041, 0))
        part("magazine", pick(35, 36), "magazine")
        part("stock", pick(*range(47, 58)), "stock")
        part("grip", pick(46), "grip")
        # Built into the 74U cover.
        part("rail", pick(18, 21), "rail")
        suppress(pick(0, 1, 2), 0.2623)
        move("ChargingHandle", pick(31, 34), (0.135, 0.016, 0.013))
        move("Trigger", pick(40), (0, -0.031, 0))
    if i == 12:
        # The supplied front post disappears below the rear notch at the
        # game's fixed camera height. Raise the hood with it, leaving the
        # barrel and the base of the sight in place.
        hood = pick(1)[:, None] & (a[:, :, 0] > 0.418) & (a[:, :, 1] > 0.041)
        a[:, :, 1][hood] += 0.008
        # The inverted spare, its three exposed rounds and the binder are
        # separate objects. Only the seated magazine belongs in this build.
        remaining &= ~pick(13, 14, 15, 16, 17)
        mounts.update(stock=(-0.091, -0.01, 0), grip=(-0.038, -0.035, 0),
                      handguard=(0.178, 0, 0), optic=(0, 0.0491, 0))
        part("handguard", pick(9), "handguard")
        part("stock", pick(2, 3), "stock")
        part("grip", pick(4), "grip")
        flash_hider(pick(10), 0.50962)
        part("magazine", pick(6), "magazine")
        move("ChargingHandle", pick(11), (0.144, 0.016, 0.013))
        move("Trigger", pick(5), (0, -0.031, 0))
    if i == 2:
        part("magazine", pick(3, 4), "magazine")
        move("ChargingHandle", pick(0))
        move("Trigger", pick(10))
        suppress(pick(9), 0.17)
    # Preserve the working assembly only. The source also lays out
    # alternative finishes, ammunition and spare pieces beside it.
    if i == 0:
        remaining &= ~pick(*range(114, 120), *range(125, 129))
        part("magazine", pick(*range(105, 114)), "magazine")
        move("ChargingHandle", pick(*range(8)))
        move("Trigger", pick(44))
        sights(pick(78, 79, 80, 85), pick(81, 82, 83, 84))
        flash_hider(pick(55), 0.436)
        a[pick(121, 122, 123, 124), :, 0] -= 0.054
        suppress(pick(121, 122, 123, 124), 0.162)
        part("angled", pick(*range(129, 136)), "under", {"GripL": (-0.007, -0.022, 0)})
        part("light", pick(*range(63, 78)), "side", {"Light": (0.066, -0.024, -0.022)})
    if i == 1:
        # The supplied scene has loose display hardware above the stock
        # and beside the cover. Keep only the assembled exterior.
        remaining &= pick(
            3, 4, 5, 6, 7, 11, 12, 17, 18, 19, 20, 21, 28, 30, 36, 42, 43, 44, 59
        )
        part("magazine", pick(44), "magazine")
        integral_suppressor(pick(28))
        move("ChargingHandle", pick(43, 42))
        move("Trigger", pick(5))
        marks["Muzzle"] = (0.528, 0, 0)
    if i == 3:
        part("magazine", pick(2, 40, 52, 95), "magazine")
        # The two curved lens disks are independent islands. A radius cut
        # leaves opaque shards around their edges. Keep both disks intact and
        # use the existing sight-glass material on this surface alone.
        scope_mask = o == 1
        lenses = pick(98, 99)
        if not scope_mask[lenses].all() or lenses.sum() != 256:
            raise ValueError("Unexpected M200 lens topology")
        o[lenses] = len(tab)
        tab.append(["Glass", "Optical_Glass", int(lenses.sum())])
        part(
            "optic", scope_mask, "optic",
            {"Sight": (-0.148, 0.03, 0), "ScopeLens": (-0.138, 0.03, 0)},
            optic=True, lens_radius=0.019, see_through="Optical_Glass",
        )
        move("Trigger", pick(53))
        move("ChargingHandle", pick(15))
        part("bipod", pick(11, 12, 42, 45, 46, 54, 55, 56, 59), "under")
    if i == 4:
        part("magazine", pick(17, 53, 54, 55, 56, 57), "magazine")
        # The supplied scope packs four intact lens islands into the opaque
        # housing material. Identify them before cutting the scope out. Keep
        # the entire curved glass, including the wider front rim, at all LODs.
        shell = o == 1
        lenses = np.zeros_like(shell)
        lenses[shell] = np.isin(components(a[shell]), (34, 35, 37, 38))
        if lenses.sum() != 1020:
            raise ValueError("Unexpected L115 lens topology")
        o[lenses] = len(tab)
        tab.append(["Glass", "Optical_Glass", int(lenses.sum())])
        part(
            "optic", shell, "optic",
            {"Sight": (-0.21, 0.031, 0), "ScopeLens": (-0.2, 0.031, 0)},
            optic=True, lens_radius=0.015, see_through="Optical_Glass",
        )
        move("Trigger", pick(89))
        move("ChargingHandle", pick(93, 94, 90))
        suppress(pick(22), 0.174)
        part("bipod", pick(7, 52), "under")
    if i == 5:
        remaining &= o == (2 if variant else 0)
        mounts["bipod"] = (0.36, -0.062, 0)
        legs = pick(106, 107, 347, 96, 359, 363, 381) if variant else pick(104, 105, 346, 95, 368, 371, 382)
        part("legs", legs, "bipod")
        # The two donor assemblies differ in roll, accessory position and rail height.
        if variant:
            part("magazine", pick(39), "magazine")
            suppress(pick(69), 0.15)
            part("grip", pick(67, 170, 305, 293), "under", {"GripL": (0, -0.055, 0)})
            move("ChargingHandle", pick(32))
            sights(pick(48, 301, 255, 257, 302, 215, 220, 282, 62, 53, 242, 269, 318), pick(61))
        else:
            part("magazine", pick(38), "magazine")
            suppress(pick(66), 0.15)
            part("grip", pick(68, 171, 304), "under", {"GripL": (0, -0.055, 0)})
            move("ChargingHandle", pick(31))
            sights(pick(47, 300, 254, 256, 303, 219, 216, 290, 63, 50, 240, 268, 319), pick(60))
        # Preserve the supplied hinge positions. The common rail shoe belongs
        # to the dot. Its Field version sits just below the upper shell cut.
        mn = np.full((c.max() + 1, 3), np.inf)
        np.minimum.at(mn, c, a[:, :, :3].min(1))
        mx = np.full_like(mn, -np.inf)
        np.maximum.at(mx, c, a[:, :, :3].max(1))
        cut = (mn[c, 1] > 0.023) & (mn[c, 0] > -0.14) & (mx[c, 0] < 0.103) & (mn[c, 2] > -0.045)
        shoe = pick(27 if variant else 28)
        dot = (cut & (mx[c, 0] > -0.006)) | shoe
        height = 0.0705 if variant else 0.072
        # Separate complete islands below the holographic housing.
        # Both variants use the Field shoe at runtime.
        riser = dot & (mn[c, 1] < optic[1] + 0.021)
        if variant:
            remaining[riser] = False
        else:
            part("riser", riser, "optic")
        mounts["optic"] = (optic[0], optic[1] + 0.027, optic[2])
        scope(dot, -0.009, round(height - 0.027, 5), 0.0175)
        mounts["optic"] = optic
        # Pair offsets in WeaponRails are relative to the existing optic pivot.
        mounts["magnifier"] = (round(optic[0] - 0.085, 6), optic[1], optic[2])
        # The Para's eyepiece is off the imported mesh origin. Follow its
        # inner rim in the local side frame, leaving the parked Field unit alone.
        markers = ({"Sight": (-0.057, height, 0), "ScopeLens": (-0.041, height, -0.00204)}
                   if variant else {"ScopeLens": (-0.047, 0.035, 0)})
        part(
            "magnifier", cut, "magnifier",
            markers,
            lens_radius=0.012,
            open_tube=[height, 0.01272] if variant else [],
        )
    if i == 7:
        part("magazine", pick(9, 13), "magazine")
        move("Trigger", pick(12))
        move("ChargingHandle", pick(5, 17))
        # Keep the hinge pin on the receiver and the catch on the stock.
        move("FoldingStock", pick(3, 11), (-0.085, -0.012, 0))
        move("FoldingGrip", pick(4, 14, 18, 19, 22, 23, 28, 29), (-0.044, -0.017, 0))
        part("handle", pick(1, 20, 21, 25, 30), "optic", {"Sight": (-0.083, 0.04, 0)}, optic=True)
    if i == 8:
        # Centre the offset display mesh and seat its upper lip inside
        # the housing before converting to the existing animation pivot.
        a[o == 1, :, :3] += (0.003, 0.034, -0.0148)
        part("magazine", o == 1, "magazine")
        move("Trigger", pick(34))
        move("ChargingHandle", pick(14))
        sights(pick(9, 11), pick(8, 18))
    if i == 9:
        remaining &= o != 5
        part("magazine", o == 6, "magazine")
        flash_hider(o == 4, 0.369)
        move("Trigger", pick(15))
        move("ChargingHandle", pick(6))
        # The small post must disappear with its base when an optic is fitted.
        move("FrontSight", pick(10, 32))
    if i == 10:
        remaining &= ~pick(9, 22)
        # Tuck the detached tab into the lower edge of the guard.
        a[pick(21), :, :2] += (-0.004, 0.004)
        part("magazine", pick(3), "magazine")
        integral_suppressor(pick(8))
        move("Trigger", pick(16))
        move("ChargingHandle", pick(12))
        scope((o == 1) & ~pick(2, 8, 14, 19, 20, 29, 31, 35, 36, 37, 49, 56, 61, 62), -0.176, 0.051, 0.018)
        marks["Muzzle"] = (0.53, 0, 0)

    move("Housing", remaining, zero)
    write(
        folder,
        "receiver",
        i,
        tab,
        groups,
        {
            "real": "VSS" if i == 10 else sources[i]["folder"],
            "forward": "-z",
            "origin": zero,
            "nodes": list(groups),
            "markers": marks,
            "mounts": mounts,
            **({"integrated": {"rail": "rail"}} if i == 13 else {}),
            **({"fixed": fixed} if fixed else {}),
        },
    )


if __name__ == "__main__":
    if "aks74u" in sys.argv[3:]:
        build(
            13, "aks74u", -1, 1, (0.00092, 0.021, 0.09665), 1.14,
            (0.225, -0.022, 0), (-0.047, -0.075, 0),
            None, 0.3164, (0.155, 0.0568, 0), (0.091, -0.027, 0),
        )
    if "ak105" in sys.argv[3:]:
        build(
            12, "ak105", 1, 1, (0, -0.8, 0.018), 0.094,
            (0.25, -0.022, 0), (-0.047, -0.075, 0),
            None, 0.443, (0.151, 0.0568, 0), (0.091, -0.027, 0),
        )
    build(
        2,
        "ghm9",
        1,
        1,
        (0, 0.08, 1.369),
        0.052,
        (0.141, -0.025, 0),
        (-0.051, -0.089, 0),
        (0.018, 0.026, 0),
        0.186,
        (-0.04, 0.04, 0),
        (0.067, -0.043, 0),
        side=(0.129, 0, -0.018),
    )

    build(
        0,
        "slr",
        -1,
        1,
        (0, -0.082, 0),
        1,
        (0.217, -0.034, 0),
        (-0.055, -0.094, 0),
        (0.065, 0.03, 0),
        0.39,
        (-0.002, 0.057, 0),
        (0.066, -0.06, 0),
        (0.23, -0.026, 0),
        (0.32, 0, -0.022),
    )
    build(
        1,
        "as_val",
        1,
        0,
        (-0.024, 0, 0.0212),
        3.89,
        (0.17, -0.027, 0),
        (-0.047, -0.085, 0),
        (0.013, 0.027, 0),
        None,
        (-0.04, 0.043, 0),
        (0.09, -0.033, 0),
    )
    build(
        3,
        "m200",
        1,
        1,
        (-0.0072, -0.187, 0.422),
        0.267,
        (0.273, -0.075, 0),
        (-0.064, -0.105, 0),
        (0.058, 0.039, 0),
        1.043,
        (-0.03, 0.052, 0),
        (0.116, -0.067, 0),
        (0.477, -0.024, 0),
    )
    build(
        4,
        "l115a3",
        1,
        1,
        (0, -0.56, 0.5542),
        0.233,
        (0.231, -0.048, 0),
        (-0.055, -0.084, 0),
        (0.154, 0.016, 0),
        0.647,
        (-0.038, 0.035, 0),
        (0.084, -0.046, 0),
        (0.226, -0.04, 0),
    )
    build(
        5,
        "m249",
        -1,
        0,
        (0.101, -0.1955, 0.2975),
        1,
        (0.246, -0.087, 0),
        (-0.063, -0.124, 0),
        (0.003, 0.025, 0),
        0.442,
        (0.004, 0.063, 0),
        (0.073, -0.058, 0),
        (0.231, -0.081, 0),
    )
    build(
        5,
        "m249_para",
        1,
        0,
        (-0.01, 0.1975, 0.204),
        1,
        (0.246, -0.087, 0),
        (-0.063, -0.124, 0),
        (0.003, 0.033, 0),
        0.44,
        (0.004, 0.063, 0),
        (0.068, -0.056, 0),
        (0.224, -0.081, 0),
        variant=1,
    )
    build(
        7,
        "fmg9",
        -1,
        1,
        (0, -0.082, 0.023),
        1,
        (0.126, -0.023, 0),
        (-0.058, -0.076, 0),
        (0.059, 0.042, 0),
        0.165,
        (-0.022, 0.078, 0),
        (-0.061, -0.091, 0),
    )
    build(
        8,
        "qbz191",
        -1,
        1,
        (0.0058, 0.07, -0.0086),
        1.11,
        (0.245, -0.022, 0),
        (-0.062, -0.088, 0),
        (0.09, 0.053, 0),
        0.579,
        (-0.051, 0.077, 0),
        (0.111, -0.056, 0),
        (0.233, -0.023, 0),
        (0.27, 0.005, -0.021),
    )
    build(
        9,
        "qbz97",
        -1,
        0,
        (0.013, 0, 0),
        1,
        (0.124, -0.029, 0),
        (-0.059, -0.079, 0),
        (0.042, 0.072, 0),
        0.298,
        (-0.1, 0.092, 0),
        (-0.181, -0.043, 0),
        (0.128, -0.03, 0),
    )
    build(
        10,
        "vss",
        1,
        1,
        (0, -0.432, 0.0946),
        0.189,
        (0.167, -0.029, 0),
        (-0.061, -0.081, 0),
        (0.009, 0.026, 0),
        None,
        (0.042, 0.043, 0),
        (0.072, -0.035, 0),
    )
    for i, model in [(6, "pmag"), (11, "vzor")]:
        if len(sys.argv) > 3 and model not in sys.argv[3:]:
            continue
        a, o, tab = get(i)
        for idx, name in [(0, "black"), (1, "yellow"), (2, "white")] if i == 6 else [(9, "vzor4")]:
            selected = o == idx
            if i == 11:
                # The next material on this same object owns all four small
                # windows. Do not punch triangles out of the front grille.
                if tab[10] != [tab[9][0], "vzorGlass", 276]:
                    raise ValueError("Unexpected VZOR glass assignment")
                selected |= o == 10
                tab[10][1] = "Optical_Glass"
            sub = a[selected].copy()
            meta = {"nodes": ["Magazine" if i == 6 else "Housing"], "origin": zero, "markers": {}, "mounts": {}}
            if i == 6:
                sub[:, :, :3] -= np.array([sub[:, :, 0].min() + 0.037, sub[:, :, 1].mean(), 0.067])
                for j in (0, 3):
                    sub[:, :, j : j + 3] = sub[:, :, [j, j + 2, j + 1]] * [1, 1, -1]
            else:
                # Centre the main glass ring on the sight axis. The small
                # upper and side windows offset the housing's bounding box.
                sub[:, :, :3] -= (0.02855, -0.033, 0.003)
                for j in (0, 3):
                    sub[:, :, j : j + 3] = sub[:, :, [j + 1, j + 2, j]] * [-1, 1, -1]
                meta.update(
                    optic=True,
                    markers={"Sight": (-0.044, 0.03092, 0), "ScopeLens": (-0.035, 0.03092, 0)},
                    lens_radius=0.0082,
                    see_through="Optical_Glass",
                )
            write(out / model, name, i, tab, {meta["nodes"][0]: (sub, o[selected], zero)}, meta)
