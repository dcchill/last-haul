"""Check active River Bend visual sources and the field survey against the raid plan."""
import csv
import hashlib
import json
from pathlib import Path

import cameras
import regional_furniture

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'Documentation/Environment/Photoreal/Badlands/Pass'
CODE = ROOT / 'scripts/world/badlands'
PARLOR = OUT.parent / 'Furniture'
FIELDS = 'eye basis fov hour cover sky_time exposure sun ambient wind shadow_range wet storm fog'.split()


def require(ok, reason):
    if not ok:
        raise ValueError('River Bend survey: '+str(reason))


def source_checks():
    for script, inputs in {
        'river_raid.gd': ['river_bend.gd','frontage.fleet.fit','_basin_shadows'],
        'river_bend.gd': ['bend_surfaces.gd','Surfaces.apply(stone',
                          'Surfaces.apply(apron','Surfaces.apply(tar','sandstone.gdshader','bend_road.gdshader'],
        'bend_surfaces.gd': ['key, load(path+"_diffuse.jpg")', 'key+"_n", load(path+"_nor_gl.jpg")',
                             'key+"_orm", load(path+"_arm.jpg")'],
        'bend_fleet.gd': ['Stock.acquire("fleet")','stock.fit(id,bounds)','bend/registrations.png'],
        'street_frame.gd': ['street_finish.gd'],
        'street_interiors.gd': ['river_fittings.gd','fittings.install','fittings.finish()','fittings.open_book()'],
        'river_fittings.gd': ['regional/parlor.gd', 'stock.parlor.parts(id,dye)', 'block.furnish_body(kind,xf,true)', '_parlor(kind,xf,n)'],
        'building_palette.gd': ['street_masonry.gdshader'],
        'frontage.gd': ['bend_fleet.gd','fleet.fit'],
        'vegetation.gd': ['bend_shale.gd','bend_flora.gd','Flora.new().build(Flora.WILLOW,true)'],
        'bend_flora.gd': ['_coarse','bend_foliage_albedo.png','bend_foliage_normal.jpg','bend_foliage_orm.jpg'],
        'bend_road.gdshader': ['paving.gdshaderinc','shoulder_mix','cloud_shadow'],
        'ellis_strip.gdshader': ['paving.gdshaderinc','shoulder_mix','number(approach'],
        'sandstone.gdshader': ['footpaths','runoff','low_points','texture(grit_orm','texture(earth_orm','texture(bar_orm'],
    }.items():
        source = (CODE/script).read_text(encoding='utf8')
        for value in inputs:
            require(value in source, f'{script} missing {value}')
        for legacy in ('rock_boulder_cracked','dry_ground_rocks','gravelly_sand','cliff_side',
                       'red_mud_stones','materials/asphalt/','func _sprig(', 'func _talus('):
            require(legacy not in source, f'{script} still uses {legacy}')
    source = (CODE/'bend_surfaces.gd').read_text()
    for layer in ('sandstone_cracks','sandy_gravel_02','red_sand','worn_asphalt','rock_face_03','stony_dirt_path'):
        directory = 'bend' if layer in ('sandstone_cracks','sandy_gravel_02','red_sand') else 'cove/woodlot/recovery'
        require('"'+layer+'"' in source,layer)
        for channel in ('diffuse','nor_gl','arm'):
            path = ROOT/'assets/terrain'/directory/f'{layer}_{channel}.jpg'
            settings = Path(str(path)+'.import').read_text()
            require(path.is_file() and 'mipmaps/generate=true' in settings and
                    ('compress/normal_map=1' in settings)==(channel=='nor_gl'),path)
    for file in ['registrations.png','service_print.png','coffee_print.png']:
        path = ROOT/'assets/terrain/bend'/file
        require(path.is_file() and Path(str(path)+'.import').is_file(), file)


def furniture(plan):
    cameras = json.loads((PARLOR/'cameras.json').read_text())
    with (PARLOR/'placements.csv').open(newline='',encoding='utf8') as file:
        rows = list(csv.DictReader(file))
    expected = {}
    for key, block in plan['blocks'].items():
        for i, (kind,x,z,yaw) in enumerate(block['furniture']):
            if kind in ('coffee_table','armchair','sofa','sofa_red'):
                expected[f'{key[6:]}_{i:02d}_{kind}'] = [key,x,z,yaw]
    require(list(cameras)==list(expected)==[r['camera'] for r in rows], 'Furniture coverage')
    visited = {}
    for row in rows:
        name = row['camera']
        key = row['block']
        require(expected[name]==[key,*[float(row[f]) for f in ('x','z','yaw')]] and
                abs(cameras[name][1]-plan['blocks'][key]['floor_y']-1.62)<.001 and
                (PARLOR/row['sheet']).is_file(),name)
        visited.setdefault(key,[]).append(row['model'])
    for model in regional_furniture.IMPORTS:
        require(sum(model in lot for lot in visited.values())>=2,model+' second installation')
    return visited


def survey(plan):
    source_checks()
    report = json.loads((OUT/'frames.json').read_text(encoding='utf8'))
    sheets = report['sheets']
    for name in ['README.md','Plants.md','Fronts.md','Rooms.md','index.html']:
        require((OUT/name).is_file(),name)
    for file, checksum in report['sha256'].items():
        raw = (OUT/file).read_bytes()
        if not file.endswith('.jpg'):
            raw = raw.replace(b'\r\n',b'\n')
        require(hashlib.sha256(raw).hexdigest()==checksum,file)
    require(set(sheets.values()) <= report['sha256'].keys(), 'Unrecorded sheet')
    for tag, count in [('',44),('sites_',32)]:
        before,after = [report['runs'][tag+step] for step in ('before','after')]
        require(before['tier']==after['tier']=='Ultra' and before['scale']==after['scale']==1,tag+'settings')
        require(before['holdouts']==after['holdouts'] and before['frames'].keys()==after['frames'].keys()
                and len(after['frames'])==count,tag+'stations')
        for key,frame in after['frames'].items():
            require(all(before['frames'][key][field]==frame[field] for field in FIELDS),key)
            samples = 100 if not tag and key.endswith('_clear') else 4
            require(key in sheets and 'before_'+key in sheets and
                    frame['samples']==before['frames'][key]['samples']==samples,key)
    gallery = json.loads((OUT/'gallery.js').read_text().removeprefix('const gallery = ').strip().removesuffix(';'))
    require(gallery['pairs']==report['large'] and set(gallery['sheets'])==set(sheets.values()), 'Offline review')
    for key in gallery['pairs']+gallery['fleet']:
        require(all(f'{stage}/{key}.jpg' in report['sha256'] for stage in ('before','after')),key)
    for key in gallery['fleet']:
        a,b = (report['fleet'][key+'_'+side] for side in ('original','clear'))
        require(all(a[field]==b[field] for field in FIELDS),key)
    for run_name, resolution in (('time','(1920, 1080)'), ('uhd','(3840, 2160)')):
        meta = report['runs'][run_name]
        require(meta['tier']=='Ultra' and meta['resolution']==resolution,run_name)
        timed = {k:v for k,v in meta['frames'].items() if v['samples']==100}
        require(len(timed)==8 and all(v[f]==report['runs']['after']['frames'][k][f]
                for k,v in timed.items() for f in FIELDS),'Timing poses '+run_name)
    low = report['runs']['low']
    require(low['tier']=='Low' and len(low['frames'])==15 and
            {'low_'+k for k in low['frames']} <= sheets.keys(),'Low shadow retest')
    reference = json.loads((OUT/'Plants/low.json').read_text())['frames']
    require(low['frames'].keys()==reference.keys() and
            all(frame[k]==reference[name][k] for name,frame in low['frames'].items() for k in FIELDS),
            'Changed Low comparison')
    walk = report['runs']['walk_final']['frames']
    require(len(walk)==15 and set(walk)<=sheets.keys() and
            max(value['from_start'] for value in walk.values())>8 and
            all(walk[f'step_{i:02}']['grounded'] for i in range(1,15)) and
            walk['step_12']['scale']<walk['step_13']['scale'], 'Controller route')
    poses = cameras.frames(True)
    require({k:v[0] for k,v in report['properties'].items()}==poses and poses.keys()<=sheets.keys(),
            'Property poses changed')
    with (OUT/'routes.csv').open(newline='',encoding='utf8') as file:
        rows = list(csv.DictReader(file))
    require([r['site'] for r in rows if r['station'].startswith('road_')]==list(plan['roads']), 'Route coverage')
    with (OUT.parents[2]/'Badlands/coverage.csv').open(newline='',encoding='utf8') as file:
        expected = [(f"B{int(r['west_m']):+d}_{int(r['north_m']):+d}",r['survey_class']) for r in csv.DictReader(file)]
    require([(r['site'],r['family']) for r in rows if r['station'].startswith('sector_')]==expected,'Sector coverage')
    parked = [row for row in plan['frontages']['props'] if row[0] in
              ('car_white','car_rust','car_green','car_red','pickup_truck','delivery_van')]
    require([r['site'] for r in rows if r['station'].startswith('park_')]==[r[0] for r in parked],
            'Parked vehicles')
    require([r['site'] for r in rows if r['station'].startswith('stop_')]==[r[0] for r in plan['stops']],
            'Roadside stops')
    require(all(sheets[r['station']]==r['sheet'] and report['district'][r['station']][1]==r['eye']
                for r in rows),'Route camera or sheet')
    require(len(report['district'])==719 and report['district'].keys()<=sheets.keys(),'District views')
    return sheets


def extend_coverage(rows):
    plan = json.loads(cameras.LAND.read_text())
    sheets = survey(plan)
    models = furniture(plan)
    prefix = '../Environment/Photoreal/Badlands/Pass/'
    yards = {row['name']:i for i,row in enumerate(plan['yards'])}
    seen = set()
    for row in rows[1:]:
        if row[0]!='badlands':
            continue
        key = row[1].removeprefix('Districts/')
        seen.add(key)
        status = 'Godot survey. Owner review open'
        if key in plan['blocks']:
            n = key[6:]
            station = n+('_opposite' if int(n) in cameras.RETURNS else '_lot')
            family = plan['blocks'][key]['family']
            work = 'River Bend • '+family+'. Street finish, facade and approach'
            if family=='house':
                work += ', parlor and dining fittings'
            if key in models:
                work += '. Seating and tables reviewed in Furniture/placements.csv'
                status += '. Matched views for '+', '.join(dict.fromkeys(models[key]))
            if n in ('242','243'):
                status += '. Parking markings clear the stair edges'
        elif key in plan['buildings']:
            station = key+'_approach'
            work = 'Retain bespoke building. Replace approach terrain and vegetation'
            status += '. Bespoke interiors retained'
        else:
            station = f'yard_{yards[key]:02}'
            work = 'Retain service equipment. Replace surrounding soil and vegetation'
        row[-3:] = [work,prefix+sheets[station],status]
    require(seen==set(plan['buildings'])|set(plan['blocks'])|set(yards),'Property IDs')
