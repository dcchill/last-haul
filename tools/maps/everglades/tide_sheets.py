"""Publish the recorded Blackwater camera pairs, walk and frame distributions."""
import argparse
import csv
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
OUT = ROOT/'Documentation/Environment/Photoreal/Everglades/Pass/Ground'
SIZE = 576, 324
FONT = ImageFont.truetype('DejaVuSans.ttf', 16)


def sheet(name, cells, columns=2):
    width, height = SIZE
    poster = Image.new('RGB',(columns*(width+3), ((len(cells)+columns-1)//columns)*(height+32)), '#13191a')
    pen = ImageDraw.Draw(poster)
    for i,(file,caption) in enumerate(cells):
        x,y = i%columns*(width+3), i//columns*(height+32)
        with Image.open(file) as image:
            assert image.width*9 == image.height*16, file
            poster.paste(image.resize(SIZE,Image.Resampling.LANCZOS),(x,y))
        pen.text((x+7,y+height+5),caption,fill='#e8dcc5',font=FONT)
    poster.save(OUT/(name+'.webp'),quality=83)


def publish(folder):
    OUT.mkdir(exist_ok=True,parents=True)
    def frames(group):
        return json.loads((folder/group/'frames.json').read_text())
    def cell(group,key,label=''):
        return folder/group/(key+'.jpg'), key + ('   /   '+label if label else '')
    runs = {'before':frames('base'), 'live projection':frames('final'), 'after':frames('deployed')}
    names = list(runs['before'])
    assert all(list(data)==names for data in runs.values()) and len(names)==56
    stations = [['run','station','eye_x','eye_y','eye_z','aim_x','aim_y','aim_z','sheet']]
    for i in range(0,len(names),8):
        name = f'route-{1+i//8:02d}'
        cells = []
        for key in names[i:i+8]:
            a = runs['before'][key]
            for step in runs.values():
                for field in ['eye','target']:
                    assert step[key][field]==a[field],(key,field)
            cells.extend([cell('base',key,'before'),cell('deployed',key,'after')])
            stations.append(['pair',key,*a['eye'],*a['target'],name+'.webp'])
        sheet(name,cells)
    with (OUT/'frames.csv').open('w',newline='') as f:
        writer=csv.writer(f,lineterminator='\n')
        writer.writerow(['run','station','median_ms','p95_ms','p99_ms','max_ms','cpu_ms','gpu_ms','calls','primitives','vram_mib'])
        for run,data in runs.items():
            for key,view in data.items():
                if 'median' in view:
                    writer.writerow([run,key,*[round(view[k],3) for k in ['median','p95','p99','max','cpu','gpu']],
                                     int(view['calls']),int(view['primitives']),round(view['vram']/2**20,2)])
    sites = frames('field2')
    assert len(sites)==50
    for title,subset in [('tracks',[k for k in sites if k.startswith('track')]),
                         ('vehicles',[k for k in sites if not k.startswith('track')])]:
        for i in range(0,len(subset),14):
            group = f'{title}-{i//14+1}'
            keys = subset[i:i+14]
            sheet(group,[cell('field2',key) for key in keys])
            for key in keys:
                stations.append([title,key,*sites[key]['eye'],*sites[key]['target'],group+'.webp'])
    with (OUT/'stations.csv').open('w',newline='') as f:
        csv.writer(f,lineterminator='\n').writerows(stations)
    trials = [('soil','low_road'),('deployed','low_road'),('retest','fronds'),('deployed','fronds'),
              ('retest','reeds'),('deployed','reeds'),('road','west_arm'),('deployed','west_arm'),
              ('sites','01_car_burnt'),('field2','01_car_burnt'),('sites','04_car_rust'),('field2','04_car_rust')]
    sheet('corrections',[cell(r,k,'revised' if i%2 else 'earlier trial') for i,(r,k) in enumerate(trials)])
    for run in ['circuit','rain2']:
        files = sorted((folder/run).glob('*.jpg'))
        assert len(files)==(16 if run=='circuit' else 6)
        sheet(run.rstrip('2'),[(p,p.stem) for p in files])
    modes = ['plain2','dusk2','night2']
    keys = list(frames(modes[0]))
    assert len(keys)==19
    for i in range(0,len(keys),7):
        cells = [cell(group,key,group.rstrip('2')) for key in keys[i:i+7] for group in modes]
        sheet(f'light-{i//7+1}',cells,3)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root',type=Path)
    publish(parser.parse_args().root)
