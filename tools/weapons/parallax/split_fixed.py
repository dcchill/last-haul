"""Extract the existing fixed M-77 exterior island without remeshing.

Usage: python tools/weapons/parallax/split_fixed.py OLD_PARALLAX_DIR STAGE_DIR
Use the unsplit Field 07 directory from a2c6c003b484. The two GLBs reference
the original adjacent atlas files. Stage outside the source directory.
"""
import argparse
import hashlib
import json
import struct
from collections import Counter, defaultdict
from pathlib import Path

SOURCE = "a2d9ceb53a57b1462d846d0728891510bc2bd0da1cb62ead3e930c7f3a9cdf98"


def read(path):
    raw = path.read_bytes()
    n = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20+n])

    def array(i):
        acc = doc["accessors"][i]
        view = doc["bufferViews"][acc["bufferView"]]
        fmt = {"SCALAR": "<H", "VEC2": "<2f", "VEC3": "<3f"}[acc["type"]]
        start = 28+n+view["byteOffset"]
        return list(struct.iter_unpack(fmt, raw[start:start+view["byteLength"]]))

    for mesh in doc["meshes"]:
        prim, = mesh["primitives"]
        attrs = {key: array(i) for key, i in prim["attributes"].items()}
        indices = iter(i for i, in array(prim["indices"]))
        yield doc, mesh["name"], attrs, list(zip(indices, indices, indices, strict=True))


def island(points, faces):
    # This shell overlaps the receiver along Z. Never slice on a plane.
    # Match exact positions across the atlas seams for traversal only.
    neighbors = defaultdict(set)
    for number, face in enumerate(faces):
        for i in face:
            neighbors[points[i]].add(number)
    selected = set()
    pending = set(neighbors[min(points, key=lambda p: p[2])])
    while pending:
        f = pending.pop()
        selected.add(f)
        for i in faces[f]:
            pending.update(neighbors[points[i]] - selected)
    if len(selected) != 346:
        raise ValueError("Unexpected Field 07 island")
    return selected


def write(source, target, shell):
    data = bytearray()
    accessors, views, meshes, nodes = [], [], [], []

    def append(rows, kind):
        fmt = {"SCALAR": "<H", "VEC2": "<2f", "VEC3": "<3f"}[kind]
        start = len(data)
        for row in rows:
            data.extend(struct.pack(fmt, *row))
        index = len(views)
        views.append(dict(buffer=0, byteOffset=start, byteLength=len(data)-start,
                          target=34963 if kind == "SCALAR" else 34962))
        data.extend(bytes(-len(data) % 4))
        accessors.append(dict(bufferView=index, count=len(rows), type=kind,
                              componentType=5123 if kind == "SCALAR" else 5126))
        return index

    for doc, name, attrs, faces in read(source):
        if name == "Receiver":
            selected = island(attrs["POSITION"], faces)
            faces = [f for i, f in enumerate(faces) if (i in selected) == shell]
        elif shell:
            continue
        node = next(n for n in doc["nodes"] if n["name"] == name)
        label = "Suppressor" if shell else name
        nodes.append(dict(node, mesh=len(meshes), name=label))
        used = sorted({i for f in faces for i in f})
        remap = {old: new for new, old in enumerate(used)}
        slots = {}
        for key, values in attrs.items():
            rows = [values[i] for i in used]
            slots[key] = append(rows, "VEC2" if key == "TEXCOORD_0" else "VEC3")
            if key == "POSITION":
                accessors[-1].update(min=list(map(min, zip(*rows))), max=list(map(max, zip(*rows))))
        indices = append([(remap[i],) for f in faces for i in f], "SCALAR")
        meshes.append(dict(name=label, primitives=[dict(attributes=slots, indices=indices, material=0)]))

    root = dict(name="Parallax_"+target.stem, children=list(range(1, len(nodes)+1)))
    doc.update(nodes=[root]+nodes, meshes=meshes, accessors=accessors, bufferViews=views,
               buffers=[dict(byteLength=len(data))])
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    target.write_bytes(struct.pack("<4sIII4s", b"glTF", 2, 28+len(header)+len(data), len(header), b"JSON")
                       + header + struct.pack("<I4s", len(data), b"BIN\0") + data)


def triangles(path):
    """Check every ordered corner including position, split normal and UV."""
    result = Counter()
    for doc, name, attrs, faces in read(path):
        node = next(n for n in doc["nodes"] if n["name"] == name)
        key = "Receiver" if name == "Suppressor" else name
        vertices = list(zip(*attrs.values()))
        for f in faces:
            result[key, tuple(node["translation"]), tuple(vertices[i] for i in f)] += 1
    return result


def split(src, dst):
    original = src / "receiver.glb"
    if src.resolve() == dst.resolve() or hashlib.sha256(original.read_bytes()).hexdigest() != SOURCE:
        raise ValueError("Supply the original Field 07 receiver and a separate staging directory")
    dst.mkdir(parents=True, exist_ok=True)
    core, fixed = dst / "receiver.glb", dst / "suppressor.glb"
    write(original, core, False)
    write(original, fixed, True)
    a, b = triangles(core), triangles(fixed)
    if a+b != triangles(original):
        raise ValueError("Ordered triangle attributes or transforms changed")
    counts = [sum(a.values()), sum(b.values()), sum(triangles(src / "scope_thermal.glb").values())]
    if counts != [3876, 346, 1306]:
        raise ValueError(counts)
    receiver = json.loads((src / "receiver.json").read_text(encoding="utf8"))
    receiver["fixed"] = {"suppressor": "muzzle"}
    suppressor = dict(real=receiver["real"], forward=receiver["forward"], origin=receiver["origin"],
                      absolute=True, nodes=["Suppressor"], markers={}, mounts={})
    for path, meta in [(core, receiver), (fixed, suppressor)]:
        path.with_suffix(".json").write_text(json.dumps(meta, indent=1)+"\n", encoding="utf8", newline="\n")
    print("Validated core, fixed shell, optic:", counts, "total", sum(counts))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("stage", type=Path)
    args = parser.parse_args()
    split(args.source, args.stage)
