import os
import shutil
import time
import uuid
from pathlib import Path

from PIL import Image
from core import (HERE, ROOT, STAGE, CFG, VERSION, check, confined, digest, locate,
                  read, run, schema, sha, source_hash, versions, write)
import geometry
import atlas
from materials import CONTRACT, RUNTIME, catalog, generate, parameters, validate


def material_maker():
    exe = locate('material_maker')
    if not exe:
        return None, 'missing Material Maker'
    graph = HERE/'recipes/grain.ptex'
    key = digest([sha(graph),sha(exe),'Blender'])
    out = STAGE/'patterns'/key
    result = out/'grain_albedo.png'
    stamp = out/'export.json'
    if stamp.exists() and result.exists() and read(stamp)['sha256']==sha(result):
        return result, 'Material Maker cached'
    out.mkdir(parents=True,exist_ok=True)
    try:
        run('material_maker',['--verbose','--log-file',out/'engine.log','--export-material','--target',
            'Blender','-o',str(out)+'/',graph],out/'process.log',768)
        with Image.open(result) as image:
            lo,hi = image.convert('L').getextrema()
            check(hi-lo>10 and image.width==image.height, 'E_MM invalid grain')
        write(stamp,dict(sha256=sha(result),source=key))
        return result,'Material Maker Blender preset'
    except (ValueError,OSError) as exc:
        return None,'procedural CPU fallback: '+str(exc)


def assets():
    return {r['id']:r for r in read(HERE/'pilots.json')}


def resolve(a):
    schema('asset',a)
    check(a['recipe'] in catalog(),'E_RECIPE')
    parameters(a['controls'])
    if a['policy']=='atlas':
        check(not set(a['controls']).intersection(('scale','corrosion')), 'E_CONTROL fixed atlas scale, no rust layer')
    for key,group in [('environment','exposure'),('faction','maintenance'),('history','history')]:
        check(a[key] in CFG[group],'E_PRESET '+key)
    check(a['size']<=CFG['budgets'][a['category']], 'E_BUDGET')
    check(not a['condition'] or a['id']=='helmet_steel','E_CONDITION unsupported pilot')
    deps,geo = geometry.inspect(a)
    tools = versions()
    key = digest([a,deps,tools,source_hash(),CONTRACT])
    return key,tools,deps,geo


def record(folder,j,state):
    j['events'].append({'time':int(time.time()),'state':state})
    j['state'] = state
    schema('job',j)
    write(folder/'job.json',j)
    print(j['job'],state,flush=True)


def current(asset):
    name = read(STAGE/'latest'/(asset+'.json'))['job']
    folder = confined(STAGE/'jobs',name)
    j = read(folder/'job.json')
    schema('job',j)
    check(j['asset']['id']==asset and j['job']==name,'E_JOB')
    return folder,j


def prepare(a, force=False):
    key,tools,deps,geo = resolve(a)
    latest = STAGE/'latest'/(a['id']+'.json')
    if not force and latest.exists():
        folder,j = current(a['id'])
        if j['key']==key and j['state'] not in ('FAILED','ROLLED_BACK','PENDING'):
            verify_inputs(folder,j)
            print('Reusing',j['job'],j['state'])
            return folder,j
    name = a['id']+'-'+uuid.uuid4().hex[:12]
    folder = STAGE/'jobs'/name
    folder.mkdir(parents=True)
    route = {'tile':'tile','gear':'character','hero':'hero','specialty':'specialty'}.get(a['category'],'standard')
    if a['condition']:
        route = 'hero'
    j = dict(job=name,asset=a,version=VERSION,key=key,tools=tools,geometry=geo,dependencies=deps,
             route=route,renderer='Forward+',contract=CONTRACT,events=[],outputs={},validation={},
             recipe=catalog()[a['recipe']],uv_policy=geo['policy'],
             reason=f"{a['category']} / {a['policy']}, {len(a['slots'])} selected slots, "
                    f"{a['size']}px. Preserve source UVs, no verified Studio SDK entitlement.",
             instamat='Studio detected, entitlement unverified' if tools['instamat'] else 'missing')
    record(folder,j,'PENDING')
    (folder/'input').mkdir()
    for rel in deps:
        src = ROOT/rel
        if rel==a['source']:
            shutil.copyfile(src,folder/'input/model.glb')
        elif src.parent==(ROOT/a['source']).parent and src.suffix!='.import':
            shutil.copyfile(src,folder/'input'/src.name)
    record(folder,j,'PREPARED')
    write(latest,dict(job=name))
    return folder,j


def verify_inputs(folder,j):
    check(resolve(j['asset'])[0]==j['key'],'E_STALE run prepare again')
    for p in (folder/'input').iterdir():
        original = Path(j['asset']['source'])
        rel = original if p.name=='model.glb' else original.parent/p.name
        check(sha(p)==j['dependencies'][rel.as_posix()],'E_SOURCE '+p.name)
    check(sha(folder/'input/model.glb')==j['geometry']['source_sha256'],'E_GEOMETRY')


def validate_maps(folder,j,path=None):
    if j['asset']['policy']=='atlas':
        return atlas.verify(folder,j,path)
    return validate(path or folder/'maps',j['asset']['size'])


def verify(folder,j):
    verify_inputs(folder,j)
    check(j['outputs'] and j['validation'].get('maps')==validate_maps(folder,j),
          'E_OUTPUT rebuild with texture --force')
    for rel,h in j['outputs'].items():
        check(sha(confined(folder,rel))==h,'E_HASH '+rel)


def texture(folder,j,studio=False,fallback=False):
    verify_inputs(folder,j)
    a = j['asset']
    if j['state']=='AWAITING_STUDIO' and not fallback:
        destination = folder/'studio/return'
        if not (destination/'rights.json').exists():
            print('AWAITING_STUDIO. Supply return/rights.json or resume --fallback')
            return
        rights = read(destination/'rights.json')
        check(rights.get('confirmed') is True and rights.get('license') and rights.get('attribution'),
              'E_LICENSE review Studio rights')
        validate_maps(folder,j,destination)
        for k in CONTRACT:
            shutil.copyfile(destination/(k+'.png'),folder/'maps'/(k+'.png'))
        j['studio_rights'] = rights
        j['backend'] = 'Studio manual return'
    elif j['state'] in ('PREPARED','FAILED','AWAITING_STUDIO'):
        grain,status = material_maker()
        j['backend'] = status+' + seeded CPU layers'
        j['pattern'] = sha(grain) if grain else None
        if a['policy']=='atlas':
            j['backend'] = status+' + authored atlas wear'
            atlas.generate(folder,j,grain)
        else:
            masks = geometry.masks(a,folder) if a['policy']=='overlay' else None
            generate(j['recipe'],folder/'maps',a['size'],a['seed'],a['environment'],a['faction'],
                     a['history'],a['controls'],grain,masks)
    elif j['state']!='BAKED':
        verify(folder,j)
        return
    j['validation']['maps'] = validate_maps(folder,j)
    run('blender',['-b','--disable-autoexec','-t',str(CFG['threads']),'--python-exit-code','1',
                   '-P',HERE/'adapters/blender.py','--',folder],folder/'assembly.log')
    j['assembly'] = read(folder/'assembly.json')
    record(folder,j,'BAKED')
    if studio:
        handoff = folder/'studio'
        handoff.mkdir(exist_ok=True)
        shutil.copytree(folder/'input',handoff/'input',dirs_exist_ok=True)
        (handoff/'return').mkdir(exist_ok=True)
        for p in ['editable.blend','atlas_ao.png','assembly.json']:
            if (folder/p).exists():
                shutil.copyfile(folder/p,handoff/p)
        write(handoff/'brief.json',dict(asset=a,slots=j['geometry']['slots'],contract=CONTRACT,
              warning='AO is BAKE_ONLY atlas space. Keep GLB UVs. Supply rights.json per README.'))
        record(folder,j,'AWAITING_STUDIO')
        return
    j['outputs'] = {p.relative_to(folder).as_posix():sha(p) for p in
        [*list((folder/'maps').glob('*.png')),folder/'editable.blend',folder/'assembly.json',*folder.glob('atlas_ao.png')]}
    if a['condition'] or a['policy']=='overlay':
        j['runtime'] = ['wear']
    elif a['policy']=='detail':
        j['runtime'] = ['orm'] if any(u['collapsed'] for u in j['geometry']['uv']) else ['normal','orm']
    else:
        j['runtime'] = list(RUNTIME)
    j['uncompressed_mip_bytes_upper'] = int(len(j['runtime'])*a['size']**2*4*4/3)
    record(folder,j,'TEXTURED')


def godot(folder,j,preview):
    verify(folder,j)
    project = folder/'import_check'
    project.mkdir(exist_ok=True)
    (project/'project.godot').write_text('config_version=5\n[application]\nconfig/name="LH PBR staging"\n')
    shutil.copytree(folder/'input',project,dirs_exist_ok=True)
    for k in j['runtime']:
        name = k+'.png'
        shutil.copyfile(folder/'maps'/name,project/name)
        (project/(name+'.import')).write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n'
            '[params]\ncompress/mode='+('2' if j['asset']['policy']=='atlas' else '0')+
            '\ncompress/normal_map='+('1' if k=='normal' else '2')+
            '\nmipmaps/generate=true\nprocess/normal_map_invert_y=false\ndetect_3d/compress_to=0\n')
    shutil.copyfile(HERE/'adapters/import_check.gd',project/'check.gd')
    args = ['--headless','--path',project]
    for cmd,log in [(['--import'],'import'),(['--script','res://check.gd','--',*j['runtime']],'check')]:
        output = run('godot',args+cmd,folder/(log+'.log'))
        check('ERROR:' not in output,'E_IMPORT '+log)
    j['validation']['import'] = read(project/'checked.json')
    for key in j['runtime']:
        info = j['validation']['import'][key]
        check(info['width']==info['height']==j['asset']['size'],'E_IMPORT dimensions '+key)
        if j['asset']['policy']=='atlas':
            check(info['compressed'],'E_IMPORT expected GPU compression '+key)
    record(folder,j,'VALIDATED')
    if preview:
        args = ['--path',ROOT,'--position','-5000,-5000','--resolution','640x480','--disable-vsync','--quit-after','900',
                'res://tools/asset_pipeline/review.tscn','--',folder]
        output = run('godot',args,folder/'preview.log',768)
        check('ERROR:' not in output and 'PBR {' in output, 'E_RENDER inspect preview.log')
        result = read(folder/'performance.json')
        check_render(j,result)
        record(folder,j,'NEEDS_REVIEW')
        compare(folder,j)


def check_render(j,result):
    check(result['bindings']>0 and result['geometry_equal'],'E_BINDING')
    if j['asset']['policy']=='atlas':
        expected = len(j['geometry']['uv'])
        check(result['bindings']==expected and result.get('inventory_bindings',expected)==expected,
              'E_BINDING incomplete atlas')
        if j['asset']['id']=='rifle_m4_carbine':
            check(result.get('inventory_bindings')==expected,'E_BINDING missing inventory')
    before,after = result['before'],result['after']
    check(before['primitives']==after['primitives'] and before['draws']>=after['draws'],
          'E_PERF changed draw or primitive count')
    j['validation']['engine'] = result
    j['validation']['preview_delta'] = dict(
        texture_bytes=after['texture_bytes']-before['texture_bytes'],
        gpu_ms=round(after['gpu_ms']-before['gpu_ms'],4),
        cpu_ms=round(after['cpu_ms']-before['cpu_ms'],4))


def compare(folder,j):
    from PIL import ImageDraw
    pairs = ['neutral','rake','approach']
    if j['validation']['engine'].get('inventory_bindings'):
        pairs = ['neutral','detail','reverse','rake','approach','inventory']
        if j['validation'].get('woodlands'):
            pairs.append('woodlands')
    with Image.open(folder/'before_neutral.png') as frame:
        w,h = frame.size
    sheet = Image.new('RGB',(2*w,h*len(pairs)))
    for row,name in enumerate(pairs):
        for col,state in enumerate(('before','after')):
            with Image.open(folder/f'{state}_{name}.png') as image:
                check(image.size==(w,h),'E_CAPTURE mismatch '+name)
                sheet.paste(image,(w*col,h*row))
    sheet.save(folder/'comparison.jpg',quality=94)
    if j['asset']['condition']:
        strip = Image.new('RGB',(5*384,312),'#212529')
        for i,n in enumerate((100,75,50,25,0)):
            with Image.open(folder/f'condition_{n}.png') as image:
                strip.paste(image.resize((384,288)),(i*384,0))
            ImageDraw.Draw(strip).text((i*384+14,290),str(n)+'%',fill='white')
        strip.save(folder/'conditions.jpg',quality=95)
    print(folder/'comparison.jpg')
