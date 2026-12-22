"""Extract removable factory art from the existing, editable host exports.

Run after changing a host. Keep the original artwork for direct previews
and preserve node transforms, materials and UV masks. The fitted versions
use the factory slots to exclude the same host groups. Repartition three
mesh regions before extraction. Run scoped_hosts.py afterwards if the
Vektor or Zenit was regenerated.
"""
import argparse
import copy
import json
import struct
from pathlib import Path

import numpy as np


ROOT = Path(__file__).resolve().parents[3]
ART = ROOT / "assets/weapons"
# Modular receivers and barrels select their own meshes. Single-piece hosts
# use the groups from the catalog to suppress fitted or removed furniture.
MODULES = {"grip": ["PistolGrip"], "muzzle": ["FlashHider"]}
HOSTS = [
    # host, source stem, slots, source variant, part variant, assembled muzzle
    ("smg_hornet", "smg", ["handguard", "stock", "muzzle"], "", "", None),
    ("smg_vektor_m45", "vektor_m45", ["handguard", "stock", "muzzle"], "", "", None),
    ("rifle_ak47", "ak47", ["grip", "muzzle"], "", "", None),
    ("rifle_mcx", "receiver", ["muzzle"], "", "", 0.349),
    ("rifle_m16_service", "receiver", ["grip"], "", "", None),
    ("rifle_m4_carbine", "barrel_145", ["muzzle"], "", "", 0.545),
    ("rifle_m16_service", "barrel_20", ["muzzle"], "", "_long", 0.685),
    ("rifle_galil", "receiver", ["grip"], "", "", None),
    ("rifle_galil", "receiver", ["grip"], "_ace", "_ace", None),
    ("rifle_galil", "barrel_long", ["muzzle"], "", "", 0.54),
    ("rifle_galil", "barrel_long", ["muzzle"], "_ace", "_ace", 0.54),
]


def read_glb(path):
    raw = path.read_bytes()
    magic, version, size, length, kind = struct.unpack_from("<4sIII4s", raw)
    assert (magic, version, size, kind) == (b"glTF", 2, len(raw), b"JSON")
    doc = json.loads(raw[20:20 + length])
    binary = raw[28 + length:]
    assert len(doc["buffers"]) == 1 and not doc.get("animations") and not doc.get("skins")
    assert all("uri" in image for image in doc["images"])
    return doc, binary


def pack(doc, data):
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    data.extend(bytes(-len(data) % 4))
    result = struct.pack("<4sIII4s", b"glTF", 2, 28 + len(header) + len(data), len(header), b"JSON")
    return result + header + struct.pack("<I4s", len(data), b"BIN\0") + data


def repair(path, check, *, ace=False, zenit=False):
    """Move complete original faces. All vertex channels follow the same indices."""
    doc, binary = read_glb(path)
    views = doc["bufferViews"]
    acc = doc["accessors"]
    assert sorted(a["bufferView"] for a in acc) == list(range(len(views)))
    chunks = [binary[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]] for v in views]

    def array(i):
        a = acc[i]
        assert not a.get("byteOffset") and not views[a["bufferView"]].get("byteStride")
        dtype = {5126: "<f4", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
        return np.frombuffer(chunks[a["bufferView"]], dtype).reshape(a["count"], -1)

    def primitive(name):
        node = next(n for n in doc["nodes"] if n["name"] == name)
        assert set(node) == {"name", "mesh"}
        prim, = doc["meshes"][node["mesh"]]["primitives"]
        return prim

    def read(p):
        return {k: array(i) for k, i in p["attributes"].items()}, array(p["indices"]).reshape(-1, 3)

    def write(p, mesh):
        vertices, faces = mesh
        for k, i in {**p["attributes"], "faces": p["indices"]}.items():
            data = faces.reshape(-1, 1) if k == "faces" else vertices[k]
            a = acc[i]
            dtype = array(i).dtype
            if k == "faces":
                assert data.max() <= np.iinfo(dtype).max
            chunks[a["bufferView"]] = data.astype(dtype).tobytes()
            a["count"] = len(data)
            if "min" in a:
                a.update(min=data.min(0).tolist(), max=data.max(0).tolist())

    def select(mesh, mask):
        vertices, faces = mesh
        used, indices = np.unique(faces[mask], return_inverse=True)
        return {k: a[used] for k, a in vertices.items()}, indices.reshape(-1, 3)

    def join(a, b):
        x, y = a[0], b[0]
        return ({k: np.vstack([x[k], y[k]]) for k in x},
                np.vstack([a[1], b[1].astype(int) + len(x["POSITION"])]))

    if zenit:
        # The Zenit tip is a separate welded shell within the barrel primitive.
        from scipy.sparse import coo_matrix
        from scipy.sparse.csgraph import connected_components

        if any(n["name"] == "F_muzzle" for n in doc["nodes"]):
            assert len(read(primitive("F_muzzle"))[1]) == 768
            return
        if check:
            raise ValueError(f"{path} needs a factory split")
        body = primitive("Artwork_barrel")
        a = read(body)
        _, ids = np.unique((a[0]["POSITION"][a[1]].reshape(-1, 3).astype(float) * 1000).round(3),
                           axis=0, return_inverse=True)
        edges = ids.reshape(-1, 3)
        graph = coo_matrix((np.ones(ids.size), (edges.ravel(), np.roll(edges, 1, axis=1).ravel())))
        count, labels = connected_components(graph, directed=False)
        take = labels[edges[:, 0]] == 9
        assert count == 26 and take.sum() == 768
        assert (-a[0]["POSITION"][a[1][take], 2] + 0.18).min() > 0.499
        tip = copy.deepcopy(body)
        for table, key in [(tip, "indices")] + [(tip["attributes"], k) for k in tip["attributes"]]:
            original = acc[table[key]]
            table[key] = len(acc)
            acc.append(dict(original, bufferView=len(views)))
            views.append(views[original["bufferView"]].copy())
            chunks.append(chunks[original["bufferView"]])
        doc["scenes"][doc.get("scene", 0)]["nodes"].append(len(doc["nodes"]))
        doc["nodes"].append(dict(name="F_muzzle", mesh=len(doc["meshes"])))
        doc["meshes"].append(dict(name="F_muzzle", primitives=[tip]))
        write(body, select(a, ~take))
        write(tip, select(a, take))
        return write_glb(path, doc, chunks)

    body = primitive("Barrel" if ace else "Body")
    tip = primitive("FlashHider" if ace else "F_muzzle")
    assert body["material"] == tip["material"] and body["attributes"].keys() == tip["attributes"].keys()
    a, b = read(body), read(tip)
    # Two M45 collar islands stayed on the body. On the ACE, the old tip
    # name belongs to a lower clamp. Split at the first complete edge loop.
    cutoff = 0.052 + 0.45865 if ace else 0.060413 + 0.328
    z = -a[0]["POSITION"][a[1], 2]
    take = z.min(1) >= cutoff
    assert not np.any((z.max(1) > cutoff + 0.0001) & ~take)
    if not take.any():
        assert len(b[1]) == (1220 if ace else 676)
        return
    if check:
        raise ValueError(f"{path} needs a factory split")
    assert (take.sum(), len(b[1])) == ((1220, 56) if ace else (82, 594))
    keep, move = select(a, ~take), select(a, take)
    write(body, join(keep, b) if ace else keep)
    write(tip, move if ace else join(b, move))
    write_glb(path, doc, chunks)


def write_glb(path, doc, chunks):
    data = bytearray()
    for view, chunk in zip(doc["bufferViews"], chunks):
        data.extend(bytes(-len(data) % 4))
        view.update(byteOffset=len(data), byteLength=len(chunk))
        data.extend(chunk)
    doc["buffers"][0]["byteLength"] = len(data)
    path.write_bytes(pack(doc, data))


def subset(path, names):
    doc, binary = read_glb(path)
    # Match the ordering of the assembled host, including both sling loops.
    lookup = {n.get("name"): n for n in doc["nodes"]}
    nodes = [lookup[name] for name in names]
    assert len(nodes) == len(names) and all("mesh" in n and "children" not in n for n in nodes)
    # K-45 uses an identity root. Never drop a nonidentity parent transform.
    for parent in doc["nodes"]:
        if any(doc["nodes"][i] in nodes for i in parent.get("children", [])):
            assert set(parent) <= {"name", "children"}

    meshes, accessors, views, materials = [], [], [], []
    data = bytearray()

    def copy_array(index):
        acc = doc["accessors"][index].copy()
        assert "sparse" not in acc
        view = doc["bufferViews"][acc["bufferView"]].copy()
        offset = view.get("byteOffset", 0)
        data.extend(bytes(-len(data) % 4))
        view["byteOffset"] = len(data)
        data.extend(binary[offset:offset + view["byteLength"]])
        acc["bufferView"] = len(views)
        views.append(view)
        accessors.append(acc)
        return len(accessors) - 1

    triangles = 0
    for node in nodes:
        mesh = doc["meshes"][node["mesh"]]
        node["mesh"] = len(meshes)
        meshes.append(mesh)
        for prim in mesh["primitives"]:
            assert prim.get("mode", 4) == 4 and "targets" not in prim
            triangles += doc["accessors"][prim["indices"]]["count"] // 3
            prim["indices"] = copy_array(prim["indices"])
            prim["attributes"] = {k: copy_array(i) for k, i in prim["attributes"].items()}
            material = doc["materials"][prim["material"]]
            if material not in materials:
                materials.append(material)
            prim["material"] = materials.index(material)
    doc.update(nodes=nodes, meshes=meshes, scene=0, scenes=[{"nodes": list(range(len(nodes)))}],
               accessors=accessors, bufferViews=views, buffers=[{"byteLength": len(data)}],
               materials=materials)
    return pack(doc, data), triangles


def export(check):
    catalog = json.loads((ROOT / "data/attachments.json").read_text(encoding="utf8"))
    items = json.loads((ROOT / "data/items.json").read_text(encoding="utf8"))["items"]
    repair(ART / "galil/barrel_long_ace.glb", check, ace=True)
    repair(ART / "vektor_m45/vektor_m45_split.glb", check)
    zenit = ART / "attachments/ak47/zenit_ak47.glb"
    repair(zenit, check, zenit=True)
    mesh, count = subset(zenit, ["F_muzzle"])
    meta = json.loads(zenit.with_suffix(".json").read_text(encoding="utf8"))
    sidecar = dict(nodes=["F_muzzle"], origin=meta["origin"], absolute=True,
                   markers={"Muzzle": meta["markers"]["Muzzle"]}, mounts={}, triangles=count)
    save(zenit, "zenit_muzzle_factory", mesh, sidecar, check)
    for host, stem, slots, variant, suffix, tip in HOSTS:
        assembly = items[host]["weapon"]
        folder = assembly["model"]
        base = ART / folder
        config = catalog["hosts"].get(f"{folder}/{stem}", {})
        original = base / (config.get("glb", stem) + variant + ".glb")
        meta = json.loads((base / f"{stem}.json").read_text(encoding="utf8"))
        assert meta["forward"] == "-z"
        for slot in slots:
            assert slot in assembly["separated_factory"]
            part_id = assembly["factory"][slot]
            part = catalog["items"][part_id]["part"]
            assert part["slot"] == slot and part.get("set", part["platform"]) == folder
            assert part["hosts"] == [folder]
            names = config.get("groups", MODULES)[slot]
            if "groups" not in config:
                assert not set(names) & set(meta["nodes"])
            mesh, count = subset(original, names)
            sidecar = dict(nodes=names, origin=meta["origin"], absolute=True, markers={}, mounts={},
                           triangles=count)
            if slot == "muzzle":
                sidecar["markers"]["Muzzle"] = [tip, 0, 0] if tip else meta["markers"]["Muzzle"]
            print(f"{part_id} {suffix}  {count} triangles  {' + '.join(names)}")
            save(original, part["model"] + suffix, mesh, sidecar, check)


def save(original, stem, mesh, sidecar, check):
    for ext, payload in [(".glb", mesh), (".json", (json.dumps(sidecar, indent=1) + "\n").encode())]:
        target = original.with_name(stem + ext)
        if check:
            if target.read_bytes() != payload:
                raise ValueError(f"{target} differs from {original}")
        else:
            target.write_bytes(payload)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Compare candidate bytes without writing")
    export(parser.parse_args().check)
