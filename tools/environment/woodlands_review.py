"""Reconcile the existing Woodlands survey, controller and timed Godot runs.

Run from the root with <capture parent> <owner goal directory>. See the Pass
ledger for the run names. Only the contact proof sheets are downsampled.
"""
import argparse
import hashlib
import json
from pathlib import Path
import shutil

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
APPROVED = ROOT / 'Documentation/Environment/Photoreal/Woodlands/Pass'
OUT = ROOT / '.godot/woodlands-review'
OLD = APPROVED.parent / 'Phase2'
BATCHES = 'region plus RAIN time extra slope campus'.split()
LARGE = '''pharmacy_evening_west hay_barn_approach farmhouse_approach motor_service_approach
cove_diner_approach roadside_garage_approach chapel_approach valley_bank_evening_west
farmhouse_inside motor_service_lift pharmacy_stock meadow_cabin_table hay_barn_inside
hay_barn_gear hay_barn_jamb cove_diner_inside cove_diner_table farmhouse_drive farmhouse_tractor
forest road_03 road_07 plain lookout eidolon_bunker_bank_rear eidolon_bunker_approach
headwaters grade step_06'''.split()


def digest(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()


def contact(views, name, files, sheets):
    # The same order as the previous survey. No exposure, colour, sharpening
    # or crop changes. Keep obstructed frames in their original places.
    font = ImageFont.load_default(size=17)
    for start in range(0, len(views), 16):
        filename = f'sheets/{name}-{1+start//16:02}.jpg'
        chunk = views[start:start+16]
        board = Image.new('RGB', (4*576, ((len(chunk)+3)//4)*352), '#17201c')
        for i, view in enumerate(chunk):
            x, y = (i % 4)*576, (i//4)*352
            with Image.open(files[view]) as frame:
                if frame.size != (1920, 1080):
                    raise ValueError(files[view])
                board.paste(frame.resize((576, 324), Image.Resampling.LANCZOS), (x, y))
            ImageDraw.Draw(board).text((x+8, y+328), view.replace('_',' '), font=font, fill='#eff2e7')
            sheets[view] = filename
        board.save(OUT / filename, quality=88, optimize=True)


def assemble(parent, goal):
    for folder in ['after', 'before', 'sheets']:
        (OUT/folder).mkdir(parents=True, exist_ok=True)
    base = json.loads((OLD/'frames.json').read_text())
    old = base['matched']
    files, records, provenance, runs = {}, {}, {}, {}
    for batch in BATCHES:
        folder = parent/('woods'+batch)
        run = json.loads((folder/'manifest.json').read_text())
        for field in ['resolution', 'scale', 'tier', 'renderer', 'sample_seed']:
            if run[field] != base[field]:
                raise ValueError((batch, field))
        if batch != 'RAIN' and run['conditions'] != base['conditions']:
            raise ValueError((batch, 'raid conditions'))
        runs[batch] = run
        for tag, frame in run['frames'].items():
            key = tag.removesuffix('_clear')
            if key in old and not old[key].items() <= frame.items():
                raise ValueError((batch, key, old[key].items() - frame.items()))
            files[key] = folder/(tag+'.jpg')
            provenance[key] = batch
            records[key] = frame
    missing = set(old) - records.keys()
    if missing:
        raise ValueError(missing)
    for batch in BATCHES:
        if batch == 'RAIN':
            continue
        run = runs[batch]
        names = {name.removesuffix('_clear').replace('_evening_west','_evening') for name in run['frames']}
        wanted = set(run['args']) - {'woodlands','range','states','select','preview','sectors','roads'}
        if not wanted <= names:
            raise ValueError(f'Missing requested {batch} cameras {sorted(wanted - names)}')
    sheets = {}
    # The archived grid interleaves roads and sectors. Preserve station order
    # within each family, including the second half of both surveys.
    families = {'places': ('sites-',), 'streets': ('doors.', 'drives.'),
                'rooms': ('rooms-', 'counters.', 'farm.', 'tables.', 'school.'),
                'routes': ('services.', 'station.', 'pitches.', 'route.'),
                'sectors': ('land-',), 'roads': ('road-',),
                'conditions': ('conditions.', 'insertion.')}
    for name, prefixes in families.items():
        subset = [k for k in old if base['sheets'][k].startswith(prefixes)]
        contact(subset, name, files, sheets)
    if sheets.keys() != old.keys():
        raise ValueError('Unclassified historical stations')
    contact(sorted(records.keys()-old.keys()), 'extra', files, sheets)
    for batch in ['low', 'market', 'diner']:
        folder = parent/('woods'+batch)
        run = json.loads((folder/'manifest.json').read_text())
        if batch == 'low':
            expected = set(run['args']) - {'woodlands','range','preview','low','select'}
            if (run['tier'] != 'Low' or run['conditions'] != base['conditions']
                    or {k+'_clear' for k in expected} != run['frames'].keys()):
                raise ValueError('Incorrect Low survey')
            for key in expected:
                # The Low preset shortens the directional shadow range.
                station = {k:v for k,v in old[key].items() if k != 'shadow_range'}
                if not station.items() <= run['frames'][key+'_clear'].items():
                    raise ValueError(('low', key))
        else:
            if not run.get('visited') or len(run['frames']) != {'market':19, 'diner':17}[batch]:
                raise ValueError(f'Incomplete walk in {batch}')
            if any(not (p['grounded'] and p['reached'] and p['route_samples']) for p in run['frames'].values()):
                raise ValueError(f'Failed stop in {batch}')
        runs[batch] = run
        subset = {}
        for key in run['frames']:
            subset[batch+'_'+key] = folder/(key+'.jpg')
        contact(list(subset), batch, subset, sheets)
    before = {f.stem:f for f in (goal/'rejected_phase2').glob('*.webp')}
    if len(before)!=16 or not before.keys() <= set(LARGE):
        raise ValueError('Expected the sixteen supplied views')
    for name, source in before.items():
        shutil.copyfile(source, OUT/'before'/source.name)
    for key in LARGE:
        shutil.copyfile(files[key], OUT/'after'/(key+'.jpg'))
    output = {'runs': runs, 'source': provenance, 'sheets': sheets, 'views': LARGE,
              'matched': {k:{f:records[k][f] for f in old[k]} for k in old},
              'sha256': {f.relative_to(OUT).as_posix():digest(f)
                         for d in ['before','after','sheets'] for f in sorted((OUT/d).iterdir()) if f.is_file()}}
    (OUT/'frames.json').write_text(json.dumps(output,indent=1)+'\n')
    print(len(records), 'unique views,', len(old), 'matched,', len(set(sheets.values())), 'sheets')


if __name__=='__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('captures',type=Path)
    cli.add_argument('goal',type=Path)
    cli.add_argument('--output',type=Path,default=OUT)
    args=cli.parse_args()
    OUT=args.output.resolve()
    if OUT == APPROVED or OUT.is_relative_to(APPROVED):
        cli.error('Choose a separate review folder to preserve the approved Woodlands frames.')
    assemble(args.captures,args.goal)
