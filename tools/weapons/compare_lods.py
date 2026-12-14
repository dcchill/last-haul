"""Measure coverage and color changes for the Godot distance sweep. Requires NumPy and Pillow."""
import csv
from pathlib import Path
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont


def compare(folder):
    with (folder/'samples.csv').open() as f:
        samples = list(csv.DictReader(f))
    rows = [sample for sample in samples if float(sample['threshold']) > 0]
    refs = [sample for sample in samples if float(sample['threshold']) == 0]
    if len(rows) != 61 or len(refs) != 7:
        raise ValueError('Incomplete distance sweep')
    sheet = Image.new('RGB', (1200,len(refs)*150),'#3b4046')
    draw = ImageDraw.Draw(sheet)
    with (folder/'comparison.csv').open('w', newline='') as out:
        writer = csv.writer(out,lineterminator='\n')
        writer.writerow(['metres','auto','full','silhouette_iou','mean_color_change_255'])
        for index,ref in enumerate(refs):
            frame = int(ref['frame'])
            auto = rows[frame]
            assert auto['frame'] == ref['frame']
            images = [Image.open(folder/f'{frame:02d}_{kind}.png').convert('RGBA')
                      for kind in ['full','auto']]
            a,b = [np.asarray(im) for im in images]
            masks = (a[:,:,3]>127, b[:,:,3]>127)
            union = masks[0] | masks[1]
            overlap = masks[0] & masks[1]
            if not overlap.any():
                raise ValueError('No overlapping object pixels')
            iou = overlap.sum()/union.sum()
            delta = np.abs(a[overlap,:3].astype('int16')-b[overlap,:3]).mean()
            writer.writerow([auto['metres'],auto['primitives'],ref['primitives'],f'{iou:.5f}',f'{delta:.2f}'])
            box = Image.fromarray(union).getbbox()
            for column,im in enumerate(images):
                tile = im.crop(box)
                factor = min(500/tile.width,140/tile.height)
                tile = tile.resize((round(tile.width*factor),round(tile.height*factor)),
                                   Image.Resampling.NEAREST if factor>1 else Image.Resampling.LANCZOS)
                sheet.paste(tile,(175+column*510,index*150+5),tile)
            draw.text((10,index*150+44),f"{float(auto['metres']):.2f} m\nFull / Automatic\nIoU {iou:.3f}",fill='white')
    sheet.save(folder/'comparison.png')


def catalog(root, output):
    """Keep full-size intermediate images outside the tracked evidence folder."""
    output.mkdir(parents=True,exist_ok=True)
    items = sorted(p for p in root.iterdir() if (p/'samples.csv').is_file())
    if not items:
        raise ValueError('No review folders')
    font = ImageFont.load_default(size=14)
    with (output/'distance.csv').open('w',newline='') as stream:
        writer = csv.writer(stream,lineterminator='\n')
        for i,path in enumerate(items):
            compare(path)
            with (path/'comparison.csv').open() as f:
                rows = list(csv.reader(f))
            if i == 0:
                writer.writerow(['item',*rows[0]])
            for row in rows[1:]:
                writer.writerow([path.name,*row])
            if i%15 == 0:
                canvas = Image.new('RGB',(1200,1150),'#30363b')
                draw = ImageDraw.Draw(canvas)
            # Tall or foreshortened models can extend past the nearest frame.
            for sample in range(0, 61, 10):
                tile = Image.open(path/f'{sample:02d}_auto.png').convert('RGBA')
                box = tile.getbbox()
                if box and min(box[0], box[1], tile.width-box[2], tile.height-box[3]) > 0:
                    tile = tile.crop(box)
                    break
            else:
                raise ValueError(f'No complete silhouette for {path.name}')
            tile.thumbnail((374,178),Image.Resampling.LANCZOS)
            x,y = i%3*400, (i%15)//3*230
            draw.rectangle((x+5,y+5,x+395,y+193),fill='#60696e')
            canvas.paste(tile,(x+200-tile.width//2,y+99-tile.height//2),tile)
            draw.text((x+12,y+200),path.name,font=font,fill='white')
            draw.text((x+384,y+200),rows[1][2],anchor='ra',font=font,fill='#efb776')
            if i%15 == 14 or i == len(items)-1:
                canvas.save(output/f'sheet-{i//15+1}.jpg',quality=94)


if __name__ == '__main__':
    if len(sys.argv) == 2:
        compare(Path(sys.argv[1]))
    else:
        catalog(Path(sys.argv[1]), Path(sys.argv[2]))
