"""Repair three existing game art meshes into a separate review directory.

Run on the original optics folder or its unchanged backup. A second run on
the repaired exports is rejected. The input layout and material streams are
specific to these GLBs. No converter, shared import setting or marker changes.
"""
import argparse
import hashlib
import json
from pathlib import Path
import struct

import numpy as np


ORIGINALS = {
    "elcan_3x": "751aa3e97c93def08bb17109fba45ba72222f91d37c406cf0f321146fc78871d",
    "digital_night_vision_scope": "e4048a348ea53f506c64a504c4ec2f4a7e9028367599bb81138b419c9bcf72a4",
    "experimental_thermal_scope": "491208be53e71ce22e1313a95a340c2d636093992966c390c6cc989546ca778f",
}


def repair(source, output, key):
    filename = key + ".glb"
    data = (source / filename).read_bytes()
    if hashlib.sha256(data).hexdigest() != ORIGINALS[key]:
        raise ValueError(f"Unexpected version of {filename}. Use the unmodified source.")
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20 + size])
    body = bytearray(data[28 + size:])

    def attribute(number):
        item = doc["accessors"][number]
        view = doc["bufferViews"][item["bufferView"]]
        dtype = {5126: "<f4", 5123: "<u2"}[item["componentType"]]
        width = {"VEC3": 3, "VEC2": 2, "SCALAR": 1}[item["type"]]
        return np.frombuffer(body, dtype, item["count"] * width,
                             view["byteOffset"]).reshape(-1, width)

    if key == "elcan_3x":
        # The loose metallic chip in the three comparison views is an
        # isolated 36-triangle island. Keep all original UVs and normals.
        x, y, z = attribute(0).T * 1000
        chip = (abs(x) < 2.4) & (y > 81) & (y < 83) & (z > 44) & (z < 47)
        triangles = attribute(3).reshape(-1, 3)
        hits = chip[triangles].sum(axis=1)
        if chip.sum() != 40 or (hits == 3).sum() != 36 or ((hits > 0) & (hits < 3)).any():
            raise ValueError("Unexpected prism island")
        remap = np.cumsum(~chip) - 1
        faces = remap[triangles[hits == 0]].reshape(-1, 1)
        # Leave buffer offsets fixed. Truncate only the declared streams
        # and clear their alignment gaps without touching the texture data.
        for number in range(4):
            array = attribute(number)
            kept = faces if number == 3 else array[~chip]
            array[:len(kept)] = kept
            array[len(kept):] = 0
            item = doc["accessors"][number]
            item["count"] = len(kept)
            doc["bufferViews"][item["bufferView"]]["byteLength"] = array[:len(kept)].nbytes
    else:
        # Close three 1 mm breaks between the four rubber ribs. Extend
        # each adjoining straight wall by half the break, carrying its
        # bevel and end face together. Preserve the original masked edges,
        # outside envelope, aperture, front glass and markings.
        z = attribute(36)[:, 2]
        start = 121 if key == "digital_night_vision_scope" else 105
        for seam in range(start, start + 13, 6):
            for side in (-1, 1):
                distance = side * (z * 1000 - seam)
                moved = np.isclose(distance, 0.5, atol=0.0001) | np.isclose(distance, 1.25, atol=0.0001)
                if moved.sum() != 216:
                    raise ValueError(f"Unexpected ring at {seam}")
                z[moved] = np.where(distance[moved] < 1, seam, seam + side * 0.75) / 1000

    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    header = struct.pack("<4sIII4s", b"glTF", 2, 28 + len(text) + len(body), len(text), b"JSON")
    output.mkdir(parents=True, exist_ok=True)
    with (output / filename).open("xb") as stream:
        stream.write(header + text + struct.pack("<I4s", len(body), b"BIN\x00") + body)
    print(output / filename)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("models", nargs="*")
    args = parser.parse_args()
    for name in args.models or ORIGINALS:
        repair(args.source, args.output, name)
