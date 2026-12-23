"""Rebuild Whiteout contact sheets from regional.tscn captures.

Run python tools/environment/snowline_review.py CAPTURE_ROOT OUTPUT_DIR.
See Documentation/Environment/Photoreal/Whiteout/Pass/Ground for the run names.
The archived pilot comparisons are optional. No changes to source images.
"""
import argparse
import csv
from functools import lru_cache
import hashlib
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

FIXED = {
    'route-01': ('Valley to cable station', 'valley ridge approach cable east'),
    'route-02': ('Reservoir and service yards', 'ice north staff freight array'),
    'route-03': ('Approach and rooms', 'near thermal mess washup recovery'),
}
FIELD = {
    'road-01': ('Freight road', 'freight_road freight_verge freight_treads'),
    'road-02': ('Freight connections', 'dam_road staff_loop plant_road east_switchback'),
    'road-03': ('Research climb', 'research_climb research_fir research_crest spall'),
    'stand': ('Spruce grove', 'spruce spruce_bough spruce_roots spruce_lee'),
    'reservoir': ('Talus, crest and ice', 'rock_cut rock_lip switchback_edge lake_ice'),
    'distance': ('Tree distance transition', 'edge_near edge_far bend_outlook'),
}
# These were first captured separately, after the initial terrain survey.
BASES = ['staff_footing_clear', 'hq_footing_clear']
SUBSETS = ['bridge highstation', 'south icebank', 'nave plant', 'intake ward']
PRESET = 'freight_road spruce rock_lip lake_ice edge_near'.split()
RETESTS = [
    ('pilot2', 'pilot5', 'lake_ice_clear'),
    ('pilot2', 'pilot4', 'rock_lip_clear'),
    ('pilot2', 'pilot5', 'freight_road_clear'),
    ('pilot5', 'pilot7', 'spruce_roots_clear'),
]
POSE = ('eye', 'basis', 'fov', 'foot', 'hour', 'snow', 'simulation_s')
SIZE = (640, 360)


@lru_cache(maxsize=None)
def manifest(run):
    data = json.loads((run / 'manifest.json').read_text())
    if data['sample_seed'] != 714023 or data['resolution'] != '(1920, 1080)':
        raise ValueError(f'Unexpected camera setup at {run}')
    return data


def write_sheet(source, out, records, file, title, rows, labels=('Before', 'Deployed')):
    # A final odd installation stands alone on an installation sheet.
    small = ImageFont.load_default(size=17)
    w, h = SIZE
    gap, lead, caption = 16, 68, 30
    canvas = Image.new('RGB', (2*w + gap*3, lead + (h+caption)*len(rows) + gap), '#111b23')
    draw = ImageDraw.Draw(canvas)
    draw.text((gap, 8), 'Whiteout   /   '+title, fill='#e7e7dc', font=ImageFont.load_default(size=22))
    for col, label in enumerate(labels):
        draw.text((gap + col*(gap+w), 40), label, fill='#d9ae6e', font=small)
    for i, row in enumerate(rows):
        y = lead + (h+caption)*i
        first = None
        for col, (run, key) in enumerate(row):
            data = manifest(source/run)
            frame = data['frames'][key]
            pose = [frame.get(name) for name in POSE]
            if labels and first and pose != first:
                raise ValueError(f'Camera or simulation mismatch at {run}/{key}')
            first = pose
            path = source/run/(key+'.jpg')
            x = gap + col*(gap+w)
            draw.text((x, y+4), key.replace('_', ' '), fill='#a3bccb', font=small)
            with Image.open(path) as image:
                if image.size != (1920, 1080):
                    raise ValueError(path)
                canvas.paste(image.resize(SIZE, Image.Resampling.LANCZOS), (x, y+caption))
            records.append(dict(sheet=file, station=key, run=run, load_ms=data['load_ms'],
                                tier=data['tier'], sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                                **frame))
    canvas.save(out/(file+'.jpg'), quality=89, optimize=True)


def generate(source, out):
    records = []
    out.mkdir(exist_ok=True, parents=True)

    def pair(file, title, prefix, names):
        rows = [[(prefix+'before', k), (prefix+'after', k)] for k in names]
        write_sheet(source, out, records, file, title, rows)

    for prefix, sections in [('', FIXED), ('field_', FIELD)]:
        for key, (title, names) in sections.items():
            pair(key, title, prefix, [k+'_clear' for k in names.split()])
    for i, group in enumerate(SUBSETS, 1):
        names = [k+'_'+v for k in group.split() for v in ('clear', 'side')]
        pair(f'sample-{i:02}', f'Seeded stations   /   {i}', '', names)
    rows = [[('more_before', k), ('field_after', k)] for k in BASES]
    write_sheet(source, out, records, 'foundations', 'Snow against occupied walls', rows)
    for site in ('valley', 'staff', 'mess'):
        names = [site+'_'+k for k in ('clear', 'plain', 'gold', 'night', 'snow')]
        pair('states-'+site, site.capitalize()+' under changing conditions', 'states_', names)
    for i in range(3):
        names = [f'step_{j:02}' for j in range(i*5, i*5+5)]
        pair(f'live-{i+1:02}', f'Staged raid with a natural storm   /   {i+1}', 'walk_', names)
    rows = [[('field_after', k+'_clear'), ('low', k+'_clear')] for k in PRESET]
    write_sheet(source, out, records, 'low', 'Preset check', rows, ('Ultra', 'Low'))
    if (source/'pilot2').exists():
        rows = [[(a, k), (b, k)] for a, b, k in RETESTS]
        write_sheet(source, out, records, 'corrections', 'Rejects and retests', rows,
                    ('Early candidate', 'Revised candidate'))

    frames = manifest(source/'footings')['frames']
    for prefix, caption in [('front', 'Snow at the main entrance'), ('wand', 'Trail and road wands')]:
        names = [('footings', v) for v in sorted(frames) if v.startswith(prefix+'_')]
        for i in range(0, len(names), 10):
            group = names[i:i+10]
            rows = [group[j:j+2] for j in range(0, len(group), 2)]
            write_sheet(source, out, records, f'{prefix}-{1+i//10:02}', caption, rows, ())
    if (source/'wand_retest').exists():
        wands = sorted(manifest(source/'wand_retest')['frames'])
        for i in range(0, len(wands), 5):
            rows = [[('footings', key), ('wand_retest', key)] for key in wands[i:i+5]]
            write_sheet(source, out, records, f'contact-{1+i//5:02}', 'Road and trail contact', rows,
                        ('First installation', 'Shadows restored'))
    if (source/'cost_retest').exists():
        checks = sorted(manifest(source/'cost_retest')['frames'])
        for i in range(0, len(checks), 4):
            rows = [[('field_after', key), ('cost_retest', key)] for key in checks[i:i+4]]
            write_sheet(source, out, records, f'profile-{1+i//4:02}', 'Final shadow check', rows,
                        ('First installation', 'Shadows restored'))
    for run in ('before', 'after', 'field_before', 'field_after', 'more_before', 'walk_before',
                'walk_after', 'states_before', 'states_after', 'footings', 'low'):
        missing = set(manifest(source/run)['frames']) - {r['station'] for r in records if r['run'] == run}
        if missing:
            raise ValueError(f'Unreviewed {run} frames {missing}')
    with (out/'stations.csv').open('w', newline='') as file:
        writer = csv.DictWriter(file, fieldnames=list(dict.fromkeys(k for rec in records for k in rec)),
                                lineterminator='\n')
        writer.writeheader()
        writer.writerows(records)
    print(len(records), 'station records in', len({r['sheet'] for r in records}), 'sheets')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('out', type=Path)
    args = parser.parse_args()
    generate(args.source, args.out)
