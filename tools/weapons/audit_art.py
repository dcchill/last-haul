"""Read-only inventory of equipment art. Run from the repository root."""
import csv
import json
from pathlib import Path
import struct
from urllib.parse import unquote

OUT = Path('Documentation/AssetProduction/Equipment')
BASE = Path('assets/weapons')
CHECKPOINT = BASE / 'ar15/checkpoint.glb'


def records(file):
    return json.loads(Path(file).read_text(encoding='utf-8'))['items']


def texture_name(path, image):
    uri = image.get('uri', '')
    if not uri or uri.startswith('data:'):
        return image.get('name', 'embedded')
    relative = unquote(uri)
    source = path.parent / relative
    if not source.is_file():
        raise FileNotFoundError(f'{path} references missing image {relative}')
    return relative


def audit(path):
    with path.open('rb') as f:
        magic, version, _, size, kind = struct.unpack('<4sIII4s', f.read(20))
        assert (magic, version, kind) == (b'glTF', 2, b'JSON'), path
        doc = json.loads(f.read(size))
    parts = [p for mesh in doc['meshes'] for p in mesh['primitives']]
    assert all(p.get('mode', 4) == 4 for p in parts), path
    triangles = sum(doc['accessors'][p.get('indices', p['attributes']['POSITION'])]['count']//3
                    for p in parts)
    flags = [key for key in ('NORMAL','TANGENT','TEXCOORD_0','TEXCOORD_1')
             if all(key in p['attributes'] for p in parts)]
    config = path.with_suffix('.glb.import')
    lod = config.exists() and 'meshes/generate_lods=true' in config.read_text(encoding='utf8')
    return [triangles, len(parts), ' '.join(flags), lod,
            ' | '.join(m.get('name','unnamed') for m in doc.get('materials',[])),
            ' | '.join(texture_name(path, i) for i in doc.get('images', []))]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    links = {}
    armory = records('data/armory.json')
    for key, item in (records('data/items.json') | armory).items():
        if 'weapon' in item:
            model = item['weapon']['model']
            # WeaponModels shares the platform metadata but selects distinct art.
            if key == 'rifle_m4_carbine':
                links.setdefault(CHECKPOINT, []).append(key)
                continue
            for name in (model, model+'_split', 'receiver'):
                candidate = BASE / model / (name+'.glb')
                if candidate.exists():
                    links.setdefault(candidate, []).append(key)
    for key, item in (records('data/attachments.json') | armory).items():
        if 'part' not in item:
            continue
        p = item['part']
        path = BASE / p.get('set',p['platform']) / (p['model']+'.glb')
        if path in (BASE / 'ar15/stock_m4.glb', BASE / 'ar15/handguard_m4.glb'):
            path = CHECKPOINT
        if not path.exists():
            raise FileNotFoundError(path)
        links.setdefault(path, []).append(key)
    with (OUT/'inventory.csv').open('w', encoding='utf8', newline='') as f:
        out = csv.writer(f, lineterminator='\n')
        out.writerow(['source','catalog_ids','triangles','primitives','attributes_on_all',
                      'lod_requested','materials','images'])
        for root in (BASE, Path('assets/weapons_hd')):
            for path in sorted(root.rglob('*.glb')):
                out.writerow([path.as_posix(),' '.join(links.get(path,[])),*audit(path)])


if __name__ == '__main__':
    main()
    from scale.verify import changes, snapshot
    drift = changes(snapshot())
    if drift:
        raise SystemExit("Weapon scale review required (tools/weapons/scale/verify.py): " + ", ".join(drift))
