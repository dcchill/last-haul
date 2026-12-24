"""Match the Blackwater and Borealis deployments to the property survey."""
import csv
import gzip
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PHOTO = ROOT / 'Documentation/Environment/Photoreal'
YARDS = ('B02', 'D02', 'H03', 'H04')
BINDINGS = {
    'zone_everglades.gd': ('interior.dress(self)', 'interior.doors(self)', 'shore.dress(self)',
                            'fleet.install(self)', 'terrain/blackwater.gd',
                            'force_rebuild_on_load = false', 'blackwater/patches.scn'),
    'terrain/blackwater.gd': ('blackwater_ground.gdshader', 'blackwater_tide.gdshader',
                              'blackwater_crossing.gd', 'blackwater_trees.gd', '_fords(',
                              'footbridge_east_mesh.res', 'footbridge_west_mesh.res'),
    'terrain/blackwater_trees.gd': ('Lod_tree_', 'Batch_', 'rebuild(model,far)',
                                    'blackwater_spray.gdshader', 'blackwater_bark.gdshader'),
    'terrain/blackwater_rooms.gd': ('buildings.fit(zone)', 'buildings.doors(zone)'),
    'terrain/blackwater_buildings.gd': ('walls.dress(', 'Work.new().dress(', 'blackwater_joinery.json'),
    'whiteout/structure.gd': ('lining.gd', 'winter_finish.gd', 'winter_front.gd'),
    'whiteout/winter_front.gd': ('iceworks.gd',),
    'whiteout/finishes.gd': ('bay_stock.gd',),
    'whiteout/terrain.gd': ('Pack.ground(', '_distant = _material.duplicate()'),
    'whiteout/alpine.gd': ('Pack.library(', 'Pack.TREES', 'Pack.LEDGES'),
    'whiteout/snowpack.gd': ('whiteout_spruce.gdshader', 'whiteout_snowpack.gdshader',
                             'treeline/treeline.glb', 'bearing_normals', 'slot.ends_with("_far")'),
    'whiteout/works.gd': ('windrows.gd', 'plant_detail.gd'),
}


def require(ok, reason):
    if not ok:
        raise ValueError('Regional deployment: ' + str(reason))


def sources():
    for name, bindings in BINDINGS.items():
        code = (ROOT/'scripts/world'/name).read_text(encoding='utf8')
        for token in bindings:
            require(token in code, f'{name} missing {token}')
    schedule = json.loads((ROOT/'data/terrain/blackwater_joinery.json').read_text())
    # The glasshouse frame has no opaque stud spans. Headquarters has two floors.
    empty = {k for k,v in schedule.items() if not v}
    require(len(schedule) == 15 and empty == {'conservatory'} and len(schedule.get('headquarters', [])) == 2,
            'incomplete Blackwater wall schedule')
    with gzip.open(ROOT/'data/terrain/whiteout_sweep.gz') as f:
        require(len(f.read()) == 2400 * 2400 * 3, 'wrong Whiteout road field size')
    trees = ROOT/'assets/terrain/whiteout/treeline'
    for name in ['fir', 'spruce', 'subalpine', 'snag']:
        for suffix in ['_far.png', '_far_field.jpg']:
            image = trees/(name+suffix)
            require(image.is_file() and 'mipmaps/generate=true' in Path(str(image)+'.import').read_text(),image)


def join(rows, region, folder, records):
    schedule = json.loads((ROOT/'data/terrain/blackwater_joinery.json').read_text()) if region == 'everglades' else {}
    buildings = {r[1]: r for r in rows[1:] if r[0] == region}
    for entry in records:
        code = entry['block']
        require(code in buildings, f'{region} unknown or duplicate property {code}')
        row = buildings.pop(code)
        sheet = folder/entry['sheet']
        require(entry['sheet'] and sheet.is_file() and entry['work'].strip(), f'{code} missing evidence')
        if region == 'everglades':
            require(Path(row[rows[0].index('source')]).stem in schedule, f'no joinery for {code}')
        previous = row[-2]
        row[-3] = entry['work'] + ('' if row[-3] == 'Existing allocation and geometry' else ' | ' + row[-3])
        row[-2] = '../Environment/Photoreal/' + sheet.relative_to(PHOTO).as_posix()
        row[-1] = f'Inspected in Godot. Owner review open. Earlier record {previous}. ' + row[-1]
    require(not buildings, f'{region} missing properties {sorted(buildings)}')


def matched_views(folder):
    with (folder/'views.csv').open(encoding='utf8',newline='') as file:
        rows = list(csv.DictReader(file))
    keys = {r['key'] for r in rows}
    require(len(keys) == len(rows) == 28 and
            all(sum(r['region'] == m for r in rows) == 14 for m in ('Everglades','Whiteout')),
            'incomplete camera register')
    viewer = (folder/'index.html').read_text(encoding='utf8')
    for key in keys:
        images = [folder/stage/(key+'.jpg') for stage in ('before','after')]
        require(f'value="{key}"' in viewer and all(image.is_file() for image in images),
                f'missing comparison for {key}')
        require(images[0].read_bytes() != images[1].read_bytes(), f'reused frame at {key}')


def extend_coverage(rows, structures):
    sources()
    matched_views(PHOTO/'Passes')
    for region in ('everglades','whiteout'):
        folder = PHOTO/region.capitalize()/'Pass/Buildings'
        with (folder/'coverage.csv').open(encoding='utf8',newline='') as file:
            join(rows,region,folder,csv.DictReader(file))
    for code in YARDS:
        yard = PHOTO/'Whiteout/Pass/Buildings/sites'/(code+'.jpg')
        require(yard.is_file(), f'missing {code} plant yard comparison')
        structures.append(['whiteout', code, 'scripts/world/whiteout/works.gd',
                           'Open plant yard. Service hardware and snow contact. Existing allocation.'])
    for entry in structures:
        if entry[0] == 'everglades' and entry[1] in ('FootbridgeEast','FootbridgeWest'):
            entry[3] = 'Timber and ironwork follow surviving spans. Keep deck, rail gaps and collisions.'
