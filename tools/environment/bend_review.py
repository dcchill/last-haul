"""Package paired Godot frames and unfiltered surveys for the River Bend review."""
import argparse
import csv
import hashlib
import json
import re
import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

from bend_stations import ROOT, LAND, SITES, frames, routes

PASS = ROOT/'Documentation/Environment/Photoreal/Badlands/Pass'
LARGE = '''highway_clear channel_clear 150_front_clear 163_lounge_clear 151_lounge_clear
151_oblique_clear 150_pass_clear 155_front_clear 134_oblique_clear 110_front_clear 163_oblique_clear
164_front_clear 164_lounge_clear 162_kitchen_clear 139_front_clear 150_rear_clear
mercy_drive_clear 214_lot_clear 103_clapboard_clear command_clear lounge_clear
curve_clear narrows_clear airstrip_clear bank_clear feeder_clear channel_margin_clear
window_trail_clear terrace_clear juniper_clear rim_clear plateau_clear highway_gold
highway_night channel_overcast highway_plain'''.split()
FIELDS = 'eye basis fov hour cover sky_time exposure sun ambient wind shadow_range wet storm fog'.split()


def load(file):
    return json.loads(file.read_text(encoding='utf8'))


def digest(file):
    return hashlib.sha256(file.read_bytes()).hexdigest()


def contact(out, files, section, sheets):
    """Each row retains its survey label. Never omit a dark or blocked view."""
    font = ImageFont.load_default(size=16)
    names = list(files)
    for first in range(0,len(names),20):
        chunk = names[first:first+20]
        path = f'sheets/{section}-{first//20+1:02}.jpg'
        board = Image.new('RGB',(1920,296*((len(chunk)+3)//4)),'#252623')
        draw = ImageDraw.Draw(board)
        for i,name in enumerate(chunk):
            if name in sheets:
                raise ValueError(f'Duplicate survey name {name}')
            x,y = i%4*480,i//4*296
            with Image.open(files[name]) as frame:
                if frame.size not in ((1920,1080),(1280,720)):
                    raise ValueError(files[name])
                board.paste(frame.resize((480,270),Image.Resampling.LANCZOS),(x,y))
            draw.text((x+8,y+273),name.replace('_',' '),fill='#f7eee3',font=font)
            sheets[name] = path
        board.save(out/path,quality=86,optimize=True)


def review(folder, out, report):
    plan = load(LAND)
    for batch in ('properties','district'):
        path = folder/batch
        expected = frames(True) if batch=='properties' else dict(routes(plan))
        if load(path/'cameras.json')!=expected:
            raise ValueError('Stale camera list '+batch)
        if batch=='district':
            expected = load(path/'resolved.json')
        text = (folder/(batch+'.log')).read_text()
        seen = dict(re.findall(r'^VIEW (\S+) (\([^)]+\)) ms',text,re.M))
        if seen.keys()!=expected.keys() or 'SCRIPT ERROR' in text or 'SHADER ERROR' in text:
            raise ValueError((batch, list(expected.keys()-seen.keys())[:5]))
        report[batch] = {name:[expected[name],eye] for name,eye in seen.items()}
        groups = {}
        for key in seen:
            if batch=='properties':
                tag = 'blocks'
            else:
                tag = key.split('_')[0]
                if tag not in ('sector','road','park','yard','stop'):
                    tag = 'facilities'
            groups.setdefault(tag,{})[key]=path/(key+'.jpg')
        for group,files in groups.items():
            contact(out,files,group,report['sheets'])
    with (ROOT/'Documentation/Environment/Badlands/coverage.csv').open() as f:
        sectors = list(csv.DictReader(f))
    with (out/'routes.csv').open('w',newline='',encoding='utf8') as f:
        writer = csv.writer(f,lineterminator='\n')
        writer.writerow(['station','survey','site','family','eye','sheet','review'])
        for key,(_,eye) in report['district'].items():
            if key.startswith('sector_'):
                row = sectors[int(key[-3:])]
                site = f"B{int(row['west_m']):+d}_{int(row['north_m']):+d}"
                family = row['survey_class']
                source = 'coverage.csv'
            elif key.startswith('road_'):
                site = list(plan['roads'])[int(key[-2:])]
                family = 'graded route'
                source = 'river_bend.json'
            elif key.startswith('park_'):
                site = plan['frontages']['props'][int(key[-3:])][0]
                family = 'parked vehicle'
                source = 'river_bend.json'
            elif key.startswith('stop_'):
                site = plan['stops'][int(key[-2:])][0]
                family = 'layby'
                source = 'river_bend.json'
            else:
                continue
            writer.writerow([key,source,site,family,eye,report['sheets'][key],
                             'Sampled in Godot. Full site review open'])


def assemble(folder,out):
    for dest in ['before','after','sheets']:
        (out/dest).mkdir(parents=True,exist_ok=True)
    report = {'runs':{},'sheets':{},'pairs':{},'large':LARGE}
    files = {}
    for batch in ('before','after','sites_before','sites_after','walk_final','low'):
        run = load(folder/batch/'manifest.json')
        report['runs'][batch] = run
        pictures = {}
        for key in run['frames']:
            name = 'before_'+key if batch.endswith('before') else key
            if batch=='low':
                name = 'low_'+key
            pictures[name]=folder/batch/(key+'.jpg')
        files.update(pictures)
        contact(out,pictures,batch,report['sheets'])
    for tag in ('','sites_'):
        a,b = (report['runs'][tag+t] for t in ('before','after'))
        if a['frames'].keys()!=b['frames'].keys():
            raise ValueError(tag+'survey changed')
        if tag and set(b['frames'])!={k+'_clear' for k in SITES}:
            raise ValueError('Missing matched property views')
        for key,old in a['frames'].items():
            now = b['frames'][key]
            different = [k for k in FIELDS if old[k]!=now[k]]
            if different:
                raise ValueError((key,different))
            report['pairs'][key]=tag+'after'
    for key in LARGE:
        shutil.copyfile(files[key],out/'after'/(key+'.jpg'))
        shutil.copyfile(files['before_'+key],out/'before'/(key+'.jpg'))
    review(folder,out,report)
    # These compare individual installed bodies before town-wide deployment.
    # Both frames came from the same camera during the same session.
    pilot = folder/'third/manifest.json'
    cars = ['pickup_truck','car_red','car_white','car_rust','car_green']
    if pilot.exists():
        records = load(pilot)['frames']
        report['fleet'] = {key: records[key] for k in cars for key in (k+'_original',k+'_clear')}
        for key in cars:
            for stage,state in [('before','original'),('after','clear')]:
                shutil.copyfile(folder/'third'/(key+'_'+state+'.jpg'),out/stage/(key+'.jpg'))
    else:
        report['fleet'] = load(PASS/'frames.json')['fleet']
        if out.resolve()!=PASS.resolve():
            for key in cars:
                for stage in ('before','after'):
                    shutil.copyfile(PASS/stage/(key+'.jpg'),out/stage/(key+'.jpg'))
    # Extra timings use the same poses as the reference, including the
    # seeded turn at Mercy. Exclude four-frame diagnostics from statistics.
    for name in ('time','uhd'):
        run = load(folder/name/'manifest.json')
        for key,frame in run['frames'].items():
            if any(frame[k]!=report['runs']['after']['frames'][key][k] for k in FIELDS):
                raise ValueError('Timing camera changed '+key)
        report['runs'][name] = run
    with (out/'timings.csv').open('w',newline='',encoding='utf8') as f:
        writer = csv.writer(f,lineterminator='\n')
        fields = 'samples mean_ms p95 p99 worst cpu_ms gpu_ms calls primitives vram'.split()
        writer.writerow(['run','station','resolution','tier','load_ms']+fields)
        for label in ('before','after','time','uhd'):
            run = report['runs'][label]
            for key,frame in run['frames'].items():
                if frame['samples']==100:
                    writer.writerow([label,key,run['resolution'],run['tier'],run['load_ms']]+
                                    [frame[k] for k in fields])
    gallery = {'pairs':LARGE, 'fleet':cars, 'sheets':list(dict.fromkeys(report['sheets'].values()))}
    (out/'gallery.js').write_text('const gallery = '+json.dumps(gallery,indent=1)+';\n')
    paths = set(report['sheets'].values()) | {'routes.csv','gallery.js','timings.csv'}
    paths.update(stage+'/'+key+'.jpg' for stage in ('before','after') for key in LARGE+cars)
    report['sha256']={p:digest(out/p) for p in sorted(paths)}
    (out/'frames.json').write_text(json.dumps(report,indent=1)+'\n')
    print(len(report['pairs']),'matched pairs,',len(report['sheets']),'frames in',
          len(set(report['sheets'].values())),'sheets')


if __name__=='__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('captures',type=Path)
    cli.add_argument('--output',type=Path,default=ROOT/'.godot/bend-review')
    args = cli.parse_args()
    assemble(args.captures,args.output)
