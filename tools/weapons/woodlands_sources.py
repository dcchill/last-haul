"""Check all Woodlands exports in Blender and produce editable family files.

Run with bpy 4.3. Use an output directory outside the Godot resource tree.
Each collection is a separate model at its original pivot. Toggle visibility
in the outliner to inspect another model without superimposing the set.
"""
import argparse
import json
import struct
from collections import defaultdict
from contextlib import contextmanager
from pathlib import Path
from tempfile import TemporaryDirectory

import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[2] / 'assets/weapons'
# The supplied Parallax bakes the finish into its primary PBR atlas.
# Separate catalog accessories still require the second mask layer.
SINGLE_UV = {'parallax/receiver.glb', 'parallax/scope_thermal.glb', 'parallax/suppressor.glb'}


@contextmanager
def import_source(path):
    """Blender discards coincident triangles with opposite winding on import.

    Split their vertex indices in a temporary copy only. Keep UVs, normals,
    materials and both visible sides of the original surface.
    """
    raw = path.read_bytes()
    size = struct.unpack_from('<I', raw, 12)[0]
    doc = json.loads(raw[20:20+size])
    data = bytearray(raw[28+size:])
    accessors = doc['accessors']
    views = doc['bufferViews']
    total = 0
    changed = False
    for mesh in doc['meshes']:
        for prim in mesh['primitives']:
            idx = accessors[prim['indices']]
            total += idx['count'] // 3
            iv = views[idx['bufferView']]
            dtype = {5121: 'u1', 5123: '<u2', 5125: '<u4'}[idx['componentType']]
            offset = iv.get('byteOffset', 0) + idx.get('byteOffset', 0)
            faces = np.frombuffer(data, dtype, idx['count'], offset).copy().reshape(-1, 3)
            _, unique = np.unique(np.sort(faces, axis=1), axis=0, return_index=True)
            if len(unique) == len(faces):
                continue
            extra = np.setdiff1d(np.arange(len(faces)), unique)
            duplicate = faces[extra].flatten()
            base = accessors[prim['attributes']['POSITION']]['count']
            if base + len(duplicate) > np.iinfo(dtype).max:
                raise ValueError(f'Index buffer needs widening in {path}')
            for key, index in list(prim['attributes'].items()):
                acc = accessors[index]
                view = views[acc['bufferView']]
                if (acc['count'] != base or acc.get('byteOffset') or 'byteStride' in view
                        or view['byteLength'] % base):
                    raise ValueError(f'Expected tightly packed attributes in {path}')
                step = view['byteLength'] // base
                start = view.get('byteOffset', 0)
                block = data[start:start+view['byteLength']]
                for vertex in duplicate:
                    at = int(vertex) * step
                    block.extend(data[start+at:start+at+step])
                prim['attributes'][key] = len(accessors)
                accessors.append(dict(acc, count=base+len(duplicate), bufferView=len(views)))
                views.append(dict(view, byteOffset=len(data), byteLength=len(block)))
                data.extend(block)
                data.extend(bytes(-len(data) % 4))
            faces[extra] = np.arange(base, base+len(duplicate)).reshape(-1, 3)
            if 'max' in idx:
                idx['max'] = [int(faces.max())]
            data[offset:offset+faces.nbytes] = faces.tobytes()
            changed = True
    if not changed:
        yield path, total
        return
    for image in doc.get('images', []):
        if 'uri' in image:
            image['uri'] = (path.parent / image['uri']).resolve().as_posix()
    doc['buffers'][0]['byteLength'] = len(data)
    header = json.dumps(doc).encode()
    header += b' ' * (-len(header) % 4)
    with TemporaryDirectory() as tmp:
        copy = Path(tmp) / path.name
        copy.write_bytes(struct.pack('<4sIII4s', b'glTF', 2, 28+len(header)+len(data),
                                     len(header), b'JSON') + header +
                         struct.pack('<I4s', len(data), b'BIN') + data)
        yield copy, total


def build(paths, dest):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    counts = {}
    for i, path in enumerate(paths):
        required_uv = 1 if path.relative_to(ROOT).as_posix() in SINGLE_UV else 2
        previous = set(bpy.data.objects)
        with import_source(path) as (source, expected):
            bpy.ops.import_scene.gltf(filepath=str(source))
        objects = set(bpy.data.objects) - previous
        group = bpy.data.collections.new(path.stem)
        scene.collection.children.link(group)
        count = 0
        for ob in objects:
            for parent in list(ob.users_collection):
                parent.objects.unlink(ob)
            group.objects.link(ob)
            if ob.type != 'MESH':
                continue
            mesh = ob.data
            if mesh.validate(clean_customdata=False):
                raise RuntimeError(f'Invalid mesh: {path} {ob.name}')
            if len(mesh.uv_layers) < required_uv:
                raise RuntimeError(f'Expected {required_uv} UV layers: {path} {ob.name}')
            count += len(mesh.polygons)
        if not count or count != expected:
            raise RuntimeError(f"Triangle count changed for {path}: {expected} to {count}")
        counts[group.name] = expected
        group.hide_render = group.hide_viewport = i != 0
        print(f'Checked {path.relative_to(ROOT)} {count}')
    dest.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(dest), compress=True)
    bpy.ops.wm.open_mainfile(filepath=str(dest), load_ui=False, use_scripts=False)
    saved = {group.name: sum(len(ob.data.loop_triangles) for ob in group.objects
                             if ob.type == 'MESH')
             for group in bpy.context.scene.collection.children}
    if saved != counts:
        raise RuntimeError(f'Geometry changed while saving {dest}')
    for image in bpy.data.images:
        if image.source == 'FILE' and (not image.packed_file or not image.size[0]):
            raise RuntimeError(f'Missing packed texture in {dest}: {image.name}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--output', required=True, type=Path)
    args = parser.parse_args()
    families = defaultdict(list)
    for model in sorted(ROOT.rglob('*.glb')):
        families[model.relative_to(ROOT).parent].append(model)
    for family, files in families.items():
        build(files, (args.output.resolve()/family).with_suffix('.blend'))
    print('Validated', sum(map(len, families.values())), 'models in', len(families), 'families')

