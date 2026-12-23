"""Register the shared parlor pieces and check deployed regional evidence."""
import csv
import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
WORLD = ROOT/'scripts/world'
PHOTO = ROOT/'Documentation/Environment/Photoreal'
CHAIRS = ('ArmChair_01','mid_century_lounge_chair','Rockingchair_01')
SOFAS = ('Sofa_01','sofa_02','vintage_day_bed')
TABLES = ('CoffeeTable_01','modern_coffee_table_01')
IMPORTS = CHAIRS + SOFAS + TABLES
FITS = {
    'armchair': CHAIRS + ('modern_arm_chair_01',),
    'sofa': SOFAS + ('sofa_03',),
    'sofa_red': SOFAS + ('sofa_03',),
    'coffee_table': TABLES + ('reading',),
}


def require(ok, reason):
    if not ok:
        raise ValueError('Regional furniture: '+str(reason))


def source_checks():
    library = (WORLD/'regional/parlor.gd').read_text(encoding='utf8')
    for token in (*IMPORTS, 'bend/parlor/', '_scans.furniture_parts(id,PARLOR)', 'fit*part[1]'):
        require(token in library, 'parlor.gd missing '+token)
    for name, bindings in {
        'whiteout/fitout.gd': ('seating.reserve(', 'seating.batches(', 'visible.erase(kind)'),
        'whiteout/seating.gd': ('regional/parlor.gd', 'stock.parts('),
        'terrain/blackwater_parlor.gd': ('regional/parlor.gd', '.parts(', '.furnish_body('),
    }.items():
        text = (WORLD/name).read_text(encoding='utf8')
        for binding in bindings:
            require(binding in text, f'{name} missing {binding}')
    for name, bindings in {
        'everglades/fixtures.gd': ('Parlor.PROFILES.has(', 'item.set_script(Parlor)'),
        'eden/dress.gd': ('chair := Parlor.new()', 'seat := Parlor.new()', 'seat.kind = "sofa"'),
    }.items():
        generator = (ROOT/'tools/maps'/name).read_text(encoding='utf8')
        for binding in ('terrain/blackwater_parlor.gd', *bindings):
            require(binding in generator, f'{name} missing {binding}')
    bend = ROOT/'assets/terrain/bend'
    credits = (bend/'CREDITS.md').read_text(encoding='utf8')
    for name in IMPORTS:
        file = bend/'parlor'/name/(name+'.gltf')
        model = json.loads(file.read_text())
        require(f'polyhaven.com/a/{name})' in credits and
                'meshes/generate_lods=true' in file.with_suffix('.gltf.import').read_text(),file)
        for buf in model['buffers']:
            require((file.parent/buf['uri']).stat().st_size==buf['byteLength'],file)
        for image in model['images']:
            tex = file.parent/image['uri']
            settings = Path(str(tex)+'.import').read_text()
            require(tex.is_file() and 'mipmaps/generate=true' in settings and 'compress/mode=2' in settings
                    and ('compress/normal_map=1' in settings)==('_nor_gl_' in tex.name),tex)


def authored_slots(path):
    """Read the actual Everglades scene bindings, including both Eden sofas."""
    text = path.read_text(encoding='utf8')
    require('eden_headquarters_sofa_' not in text, f'{path.name} contains a baked sofa')
    script = re.search(r'path="res://scripts/world/terrain/blackwater_parlor.gd" id="([^"]+)"',text)
    slots = Counter()
    for node in text.split('[node ')[1:]:
        kind = re.search(r'^kind = "([^"]+)"',node,re.M)
        if kind and kind[1] in FITS:
            require(script and f'script = ExtResource("{script[1]}")' in node,
                    f'{path.name} legacy {kind[1]}')
            header = re.match(r'name="([^"]+)" [^\n]*parent="([^"]+)"',node)
            require(header, f'{path.name} missing furniture node path')
            slots[(header[2]+'/'+header[1],kind[1])] += 1
    return slots


def installations(region, rows):
    """Match repeated floor plans by a unique scene node or deck camera."""
    folder = PHOTO/region.capitalize()/'Furniture'
    grouped = {}
    seen = set()
    for row in rows:
        block = row['block']
        slot = row['camera' if region=='whiteout' else 'node']
        require(slot and (block,slot) not in seen, f'Duplicate {region} placement {block} {slot}')
        seen.add((block,slot))
        require(row['model'] in FITS.get(row['kind'],()),f'{block}/{slot} incompatible model')
        require(row['room'] and (folder/row['sheet']).is_file(),f'{block}/{slot} missing room comparison')
        grouped.setdefault(block,[]).append(row)
    require({r['model'] for r in rows}==set(IMPORTS)|{'modern_arm_chair_01','sofa_03','reading'},
            f'{region} missing furniture designs')
    if region=='whiteout':
        require(Counter(r['kind'] for r in rows)==dict(armchair=53,sofa=24,sofa_red=14,coffee_table=21)
                and len({r['approach'] for r in rows})==37 and len(grouped)==11,
                'Whiteout deck coverage changed')
        views = json.loads((folder/'cameras.json').read_text())
        expected = {r[key] for r in rows for key in ('camera','approach')} | {'lounge'}
        require(set(views)==expected and len(views)==150, 'Whiteout camera coverage changed')
        for row in rows:
            eye = views[row['camera']]
            target_height = .41 if row['kind']=='coffee_table' else .56
            require(len(eye)==6 and abs(eye[1]-eye[4]+target_height-1.62)<.001,
                    row['camera']+' standing height')
    else:
        require(Counter(r['kind'] for r in rows)==dict(armchair=8,sofa=5,sofa_red=1,coffee_table=3)
                and len(grouped)==6,'Blackwater coverage changed')
    return grouped


def extend_coverage(rows):
    source_checks()
    source = rows[0].index('source')
    for region in ('everglades','whiteout'):
        folder = PHOTO/region.capitalize()/'Furniture'
        with (folder/'placements.csv').open(newline='',encoding='utf8') as file:
            groups = installations(region,list(csv.DictReader(file)))
        for row in rows[1:]:
            if row[0]!=region:
                continue
            pieces = groups.pop(row[1],[])
            if region=='everglades':
                require(authored_slots(ROOT/row[source])==Counter((r['node'],r['kind']) for r in pieces),
                        f'{row[1]} furniture coverage')
            if not pieces:
                continue
            count = len(pieces)
            furniture = f'{count} fixed furnishing' + ('s' if count!=1 else '')
            row[-3] = furniture if row[-3]=='Existing allocation and geometry' else row[-3]+' + '+furniture
            row[-1] += f'. Furniture views in ../Environment/Photoreal/{region.capitalize()}/Furniture/placements.csv'
        require(not groups, f'Unknown {region} building {list(groups)}')
