"""Audit per-item source fingerprints against the reviewed manifest.

Run after export, before a selective bake. The no-argument Godot bake always
renders all entries. The partial mode of the baker accepts this program's CSV.
"""
import hashlib
import json
from functools import lru_cache
from pathlib import Path

@lru_cache(None)
def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

@lru_cache(None)
def tree(root):
    files=sorted(p for p in Path(root).rglob('*') if p.is_file() and p.suffix.lower() in
                 ('.glb','.png','.json','.jpg','.webp','.res','.tres','.import'))
    return hashlib.sha256(''.join(p.as_posix()+sha(p) for p in files).encode()).hexdigest()

def fingerprint(k,d):
    common=['scripts/art/item_models.gd','scripts/art/item_studio.gd','scripts/field_os/preview.gd',
            'tools/icons/bake_item_icons.gd','scripts/ui/item_icons.gd',
            'shaders/loot_wear.gdshaderinc','assets/loot/wear/patina.png','assets/loot/wear/patina.png.import']
    cat=d['category']
    if cat in ['weapon','part'] or k=='helmet_overseer':
        common+=['scripts/art/equipment_surface.gd','shaders/equipment.gdshader']
    if cat in ['weapon','part']:
        common+=['scripts/art/weapon_models.gd','data/attachments.json']
        extra=tree('assets/weapons')+tree('assets/weapons_hd')
    else:
        common+=['assets/loot/grain.png','shaders/loot.gdshader','assets/loot/wear/fibre.png','assets/loot/wear/fibre.png.import']
        chart=Path('assets/loot/wear')/(k+'.png')
        if chart.exists():
            common += [str(chart),str(chart)+'.import']
        extra=''
        for ext in ['.res','.png','.png.import']:
            p=Path('assets/loot')/(k+ext)
            if p.is_file():
                common.append(str(p))
        if d.get('model','').endswith('.glb') or cat=='helmet':
            p=Path('assets/props')/(('collectors_pack' if k=='bag_collector' else k)+'.glb')
            if p.exists():
                common += [str(p),str(p)+'.import']
            if k=='helmet_overseer':
                common+=['assets/props/helmet_overseer.res']
    h=hashlib.sha256(extra.encode())
    for file in common:
        h.update(sha(Path(file)).encode())
    h.update(json.dumps([k,d['name'],d['grid'],cat],sort_keys=True).encode())
    return h.hexdigest()

def changed():
    report=json.loads(Path('Documentation/Loot/manifest.json').read_text(encoding='utf8'))
    rows=json.loads(Path('.tmp/loot_audit/inventory.json').read_text(encoding='utf8'))
    for k,d in sorted(rows.items()):
        old=report['items'].get(k,{})
        if old.get('fingerprint')!=fingerprint(k,d):
            yield k
            continue
        assets=[(Path(v['thumbnail']),v['sha256']) for v in old['variants']]
        assets.append((Path(old['grid_image']),old['grid_sha256']))
        if any(not p.is_file() or sha(p)!=expected for p,expected in assets):
            yield k

if __name__=='__main__':
    print(','.join(changed()))
