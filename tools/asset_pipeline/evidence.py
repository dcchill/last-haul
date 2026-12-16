"""Assemble the seven verified review records without issuing approval."""
import argparse
import shutil
from PIL import Image, ImageDraw, ImageFont
from core import ROOT, STAGE, check, read, write, sha, exclusive
from jobs import assets, current, verify
from delivery import runtime_hash
from materials import catalog, generate, swatch

def build(out):
    out.mkdir(parents=True,exist_ok=True)
    idx = read(STAGE/'library/index.json')
    sheet = STAGE/'library/swatches.jpg'
    shutil.copyfile(sheet,out/sheet.name)
    index = {k:v for k,v in idx.items() if k!='materials'}
    index['materials'] = [dict(r['recipe'],hash=r['hash'],size=r['size'],backend=r['backend'],
                                status=r['status'],maps={key:value['sha256'] for key,value in r['maps'].items()})
                          for r in idx['materials'].values()]
    write(out/'catalog.json',index)
    pilots = [name for name,a in assets().items() if not a.get('review_only')]
    comparisons = Image.new('RGB',(3*400,len(pilots)*254+64),'#171d21')
    draw = ImageDraw.Draw(comparisons)
    font = ImageFont.load_default(18)
    for i,label in enumerate(('Original','Staged finish','Staged in side light')):
        draw.text((400*i+18,17),label,fill='#f0cc94',font=font)
    metrics = {}
    for row,name in enumerate(pilots):
        folder,j = current(name)
        verify(folder,j)
        check(j['state']=='NEEDS_REVIEW' and j['validation']['runtime_hash']==runtime_hash(),
              'Refresh preview for '+name)
        r = read(folder/'performance.json')
        check(r==j['validation']['engine'],'E_EVIDENCE')
        capture = {}
        for col,k in enumerate(('before_neutral','after_neutral','after_rake')):
            file = folder/(k+'.png')
            capture[k] = sha(file)
            with Image.open(file) as im:
                comparisons.paste(im.resize((320,240),Image.Resampling.LANCZOS),(col*400+40,row*254+52))
        draw.text((47,row*254+59),name,fill='#ffe3b0',font=font,stroke_width=2,stroke_fill='#343e42')
        metrics[name] = dict(job=j['job'],backend=j['backend'],assembly=j['assembly']['binding'],
              source=j['asset']['source'],source_sha256=j['geometry']['source_sha256'],
              recipe=j['asset']['recipe'],size=j['asset']['size'],runtime=j['runtime'],
              map_hashes={k:j['outputs']['maps/'+k+'.png'] for k in j['runtime']},
              preview_hashes=capture,engine=r,static_source_triangles=j['geometry']['triangles'],
              source_uv=j['geometry']['uv'],shader_and_review_hash=runtime_hash())
        shutil.copyfile(folder/'comparison.jpg',out/(name+'.jpg'))
        if j['asset']['condition']:
            for file in ['conditions.jpg','inventory.png','stress.png']:
                shutil.copyfile(folder/file,out/file)
    comparisons.save(out/'pilots.jpg',quality=94)
    write(out/'results.json',metrics)
    inventory = read(STAGE/'inventory.json')
    write(out/'discovery.json',dict(summary=inventory['summary'],total=len(inventory['rows'])))
    order = ['field_paint','medical','canvas','weathered','anodized_black']
    states = Image.new('RGB',(700,180*len(order)+52),'#212125')
    draw = ImageDraw.Draw(states)
    for col,state in enumerate(('clean','service','neglected')):
        draw.text((178+col*171,14),state,fill='#f0cc94',font=font)
        for i,key in enumerate(order):
            path = STAGE/'anchors'/key/state
            generate(catalog()[key],path,256,seed=210,history=state)
            states.paste(swatch(path),(178+col*171,50+i*180))
            draw.text((10,119+i*180),key,fill='white',font=font)
    states.save(out/'history.jpg',quality=94)
    print(out)

if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--documentation',action='store_true',help='Refresh versioned internal evidence')
    with exclusive():
        build(ROOT/'Documentation/AssetProduction/PBR' if parser.parse_args().documentation else STAGE/'review')
