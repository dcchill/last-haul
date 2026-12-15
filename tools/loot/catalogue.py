"""Reconcile live Godot measurements and enum variants with disk and render proofs."""
import hashlib
import json
from pathlib import Path
from collections import defaultdict, Counter
from PIL import Image, ImageDraw
from press import face
from cache import fingerprint

ROOT=Path('Documentation/Loot')
SHEET=ROOT/'sheets'
SHEET.mkdir(exist_ok=True)
ICONS=Path('assets/ui/items')
PROOF=Path('.tmp/loot_proofs')
CELLS=Path('.tmp/loot_cells')
LINEUP=Path('.tmp/loot_stills')
ART=Path('assets/loot')
def unique(pairs):
    result={}
    for k,v in pairs:
        if k in result:
            raise ValueError('duplicate JSON key '+k)
        result[k]=v
    return result

def read(path):
    return json.loads(Path(path).read_text(encoding='utf-8-sig'),object_pairs_hook=unique)

def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()

def save(path,data):
    path.write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n',encoding='utf8')

def sources():
    definitions={}
    for file in ['items','whiteout_items','attachments']:
        path='data/'+file+'.json'
        for k,v in read(path)['items'].items():
            assert k not in definitions,k
            definitions[k]=(path,v)
    return definitions

def family(k,d):
    cat=d['category']
    if cat in ('weapon','part'):
        return 'WeaponModels.'+('build_stack' if cat=='weapon' else 'build_part')
    if k=='helmet_overseer':
        return 'ItemModels._command_shell'
    if k=='helmet_haha':
        return 'haha.build'
    import studio
    fn,_=studio.build(k,d)
    if not fn and d['model']:
        return 'ItemModels._glb_model'
    assert fn,k
    return fn.__module__+'.'+fn.__name__

def model(k,d,item):
    cat=d['category']
    if cat=='weapon':
        return 'scripts/art/weapon_models.gd#'+item['weapon']['model']
    if cat=='part':
        part=item['part']
        return 'scripts/art/weapon_models.gd#'+part.get('set',part['platform'])+'/'+part['model']
    if k=='helmet_overseer':
        return 'assets/props/helmet_overseer.res'
    if (ART/(k+'.res')).exists():
        return 'assets/loot/'+k+'.res'
    return d['model'].removeprefix('res://')

def grid_plate(title,keys):
    # Godot rendered both panels. This just lays pixels on an unscaled review page.
    n=5
    height=480
    page=Image.new('RGB',(n*292+40,91+height*((len(keys)+n-1)//n)),'#11191b')
    g=ImageDraw.Draw(page)
    g.text((25,18),title.upper(),font=face(29,False),fill='#f2c27d')
    g.text((26,56),'STUDIO   /   FIELD OS AT 40 PX PER CELL',font=face(15,True),fill='#b0bebc')
    for j,k in enumerate(keys):
        x,y=20+j%n*292,85+j//n*height
        g.rounded_rectangle((x,y,x+281,y+468),radius=7,fill='#222d30')
        pic=Image.open(PROOF/(k+'.png')).convert('RGBA')
        pic.thumbnail((233,224),Image.Resampling.LANCZOS)
        page.paste(pic,(x+(281-pic.width)//2,y+6+(224-pic.height)//2),pic)
        cell=Image.open(CELLS/(k+'.png')).convert('RGB')
        page.paste(cell,(x+(281-cell.width)//2,y+234+max(0,(200-cell.height)//2)))
        g.text((x+140,y+449),k,font=face(min(15,418//len(k)),True),anchor='mm',fill='#cbd5ce')
    page.save(SHEET/(title+'.jpg'),quality=94,subsampling=0)

def angles_plate(title,keys):
    page=Image.new('RGB',(1600,94+692*((len(keys)+2)//3)),'#11191b')
    g=ImageDraw.Draw(page)
    g.text((16,15),title.upper(),font=face(29,False),fill='#f2c27d')
    g.text((16,53),'SIDE   /   REVERSE   /   BUNKER AT 1:1',font=face(15,True),fill='#b0bebc')
    for j,k in enumerate(keys):
        x,y=16+j%3*528,84+j//3*692
        g.rectangle((x,y,x+511,y+675),fill='#222d30')
        for i,angle in enumerate(['side','back']):
            pic=Image.open(LINEUP/(k+'_'+angle+'.png')).convert('RGBA')
            assert pic.size==(320,320) and pic.getbbox(),k
            pic.thumbnail((256,256),Image.Resampling.LANCZOS)
            page.paste(pic,(x+256*i,y),pic)
        floor=Image.open(LINEUP/(k+'_floor.png')).convert('RGB')
        assert floor.size==(512,384),k
        page.paste(floor,(x,y+256))
        g.text((x+256,y+657),k,font=face(17,True),anchor='mm',fill='#cbd5ce')
    page.save(SHEET/('angles-'+title+'.jpg'),quality=92,subsampling=0)

def checks(k,d,key,hashes):
    icon=ICONS/'large'/(key+'.png')
    pic=Image.open(icon)
    assert pic.size==(96,96) and pic.getbbox(),key
    pic=Image.open(PROOF/(key+'.png'))
    box=pic.getbbox()
    assert box and min(box[:2])>0 and max(box[2:])<256,key
    hashes[digest(icon)].append(key)
    if key==k:
        assert Image.open(ICONS/(k+'.png')).size==tuple(n*40-4 for n in d['grid']),k
    assert Image.open(CELLS/(key+'.png')).size==tuple(n*40 for n in d['grid']),key
    return {'key':key,'thumbnail':icon.as_posix(),'sha256':digest(icon)}

def benchmark(directory,views):
    for view in views:
        images=[Image.open(directory/mode/(view+'.jpg')) for mode in ['before','after']]
        w,h=images[0].size
        page=Image.new('RGB',(w,h*2+116),'#131e20')
        draw=ImageDraw.Draw(page)
        for i,pic in enumerate(images):
            y=i*(h+58)
            draw.text((20,y+12),('BEFORE' if i==0 else 'REVISED')+'    /    '+view.upper(),font=face(25,False),fill='#e5b471')
            page.paste(pic,(0,y+58))
        page.save(directory/(view+'-pair.jpg'),quality=94,subsampling=0)

def gallery(entries):
    rows=[]
    for k,d in entries.items():
        for v in d['variants']:
            rows.append(dict(name=d['name'],key=v['key'],group=d['category'],state=d['disposition'],
                sheet=v['evidence'],angles=v['views'],n=v['tile'],variant=v['key'].partition('__')[2],issues=d['issues'],
                acceptance=d['acceptance'],edits=d['edits'],measures=' × '.join(str(round(n*1000)) for n in d['size_m'])+
                ' mm · '+str(d['triangles'])+' triangles · '+str(d['surfaces'])+' surfaces'))
    template=Path('tools/loot/gallery.html').read_text(encoding='utf8')
    (ROOT/'index.html').write_text(template.replace('/*CATALOGUE*/',json.dumps(rows).replace('<',r'\u003c')),encoding='utf8')

def main():
    before=read(ROOT/'before/inventory.json')
    now=read(ROOT/'after/inventory.json')
    source=sources()
    previous_art=read(ROOT/'wear/previous-thumbnails.json')
    library=read('.tmp/loot_export/library.json')
    retired=read('data/retired_items.json')['items']
    assert set(now)==set(source)|{k for k,v in now.items() if v['category']=='book'}
    assert not set(retired)&set(now)
    sheets=defaultdict(list)
    hashes=defaultdict(list)
    entries={}
    recipes=read('data/build/buildables.json')['buildables']
    for k,d in sorted(now.items()):
        cat=d['category']
        file,item=source.get(k,('scripts/progression/skill_db.gd',d))
        assert d['name']==item['name'] and d['category']==item['category'],k
        assert d['triangles'] and d['icons_present'] and d['icon']==k and 'missing' not in d['materials'],k
        assert abs(d['floor_m'])<=.002,(k,d['floor_m'])
        path=model(k,d,item)
        assert path and Path(path.split('#')[0]).is_file(),k
        d['size_m']=[round(v,4) for v in d['size_m']]
        original=d['model']
        d['model']=path
        d['registry']=file
        d['family']=family(k,{**d,'model':original})
        d['materials']=[m or 'embedded surface' for m in d['materials']]
        d['grid_image']=(ICONS/(k+'.png')).as_posix()
        d['grid_sha256']=digest(d['grid_image'])
        d['fingerprint']=fingerprint(k,d)
        d['recipe_references']=[i for i,r in recipes.items() if '"'+k+'"' in json.dumps(r)]
        d['previous']={field:before[k][field] for field in ['name','triangles','icon']} if k in before else {}
        d['variants']=[]
        d['pickup']='LooseItem.setup > ItemModels.build_stack'
        d['inspection']='FIELD OS > '+('WeaponModels.build_stack' if cat=='weapon' else 'ItemModels.build_stack')
        d['use']='ItemModels.build (bulky carry)' if d.get('bulky') else 'No separate use mesh in player item action'
        if d.get('bulky'):
            d['held_evidence']='raid/carry_'+k+'.jpg'
        d['equipped']=None
        d['issues']=[]
        if cat in ('weapon','part'):
            d['use']='PlayerWeapons > WeaponModels.build_stack'
            d['variant_binding']='WeaponParts.signature plus per-part finish, depletion state and factory HD selection'
            d['equipped']='WeaponModels.build_stack via WeaponParts.signature'
            d['dependency']='Dedicated host, named nodes and cosmetic material sets in scripts/art/weapon_models.gd'
            d['edits']='Mesh-derived thumbnails, finish-aware stack display and shared neutral studio. Original rig retained.'
            d['disposition']='blocked'
            d['issues'].append('Dedicated rig art requires per-asset close inspection and fitted-state sign-off. Review with the weapon art pipeline.')
        else:
            d['disposition']='rebuilt' if k in library else 'materially refined'
            d['edits']='Original geometry and substrate shader' if k in library else 'Existing fitted geometry, fabric and trim shader'
            if k=='helmet_haha':
                d['edits']='Supplied shell with a woodland cover, visor, sensors and separate worn harness'
            if k=='helmet_overseer':
                d['edits']='Preserved command shell with seal stamp, indicator collar and fasteners'
            if k in library:
                d['materials']=library[k]['stocks']
                d['shader']='shaders/loot.gdshader'
                if (ART/(k+'.png')).exists():
                    d['print']=(ART/(k+'.png')).as_posix()
            if d['worn']:
                worn=Path('assets/props/'+k+'_worn.glb')
                d['equipped']=worn.as_posix() if worn.exists() else 'ItemModels.worn_gear > '+path
                d['dependency']='PlayerBody torso origin, spine scale and upper layer'
            elif cat=='helmet':
                d['equipped']='ItemModels.worn_helmet'
                d['dependency']='assets/loot/helmet_haha_strap.res' if k=='helmet_haha' else original or 'Overseer head offset and seal'
            elif cat=='clothing' or k=='rig_chest':
                d['equipped']='Slot data only. No separate wearable in the original PlayerBody path.'
            if k.startswith('eframe_'):
                d['issues'].append('Boss character gear is a separate body asset. Check against updated Overseer rig.')
            if k in ['bio_gland','bio_adrenal','treat_serum']:
                d['issues'].append('Tinted vessel is opaque. Review transmitted light and internal contents before final sign-off.')
            if k in ['bag_frame','bag_hiker','bag_sling','bag_collector','armor_plate','armor_soft']:
                d['issues'].append('Check body overlap throughout crouch, sprint and outfit combinations.')
            if k in ['armor_soft','armor_plate']:
                d['dependency']+=' with existing built-in vest exclusion'
            if k in ['veh_key','wo_employee']:
                d['variant_binding']='Interaction identity remains on stack tag, never printed as an access hint'
            if cat in ['book','ammo'] or k.startswith('fot_'):
                d['issues'].append('Fine print below reading size in one cell. Check identification via color, shape and hover name at target resolution.')
            if k in ['bag_trader','rig_hunter','rig_trader','rig_outlaw','rig_militia','rig_scavenger','rig_survivalist','armor_leather','bag_militia','bag_survivalist','bag_scavenger']:
                d['issues'].append('Retained fitted and loose GLBs. Review faceting and stitching on the original fitted geometry.')
        d['wear']=['assets/loot/wear/patina.png']
        if cat in ('weapon','part') or k=='helmet_overseer':
            d['shader']='shaders/equipment.gdshader'
        else:
            d['shader']='shaders/loot.gdshader'
            d['wear'].append('assets/loot/grain.png')
        chart=ART/'wear'/(k+'.png')
        if d.get('sewn') and not chart.is_file():
            raise ValueError(f'{k} needs its sewing map. Run weather.py and reimport before baking.')
        if chart.exists() or (d['disposition']=='materially refined' and k!='helmet_overseer'):
            d['wear']=['assets/loot/wear/patina.png','assets/loot/wear/fibre.png']
        if chart.exists():
            d['wear'].append(chart.as_posix())
            d['edits']+='. Panel seams, compressed fibres, edge wear and recessed dirt.'
        else:
            d['edits']=d['edits'].rstrip('.')+'. Uneven fading, surface wear and grime.'
        variants=['']+item.get('part',{}).get('finishes',[])+(['hd'] if k=='rifle_ak47' else [])
        for suffix in variants:
            key=k+('__'+suffix if suffix else '')
            bucket=cat if not suffix else 'finish-'+suffix
            page=bucket+'-'+str(1+sum(len(v) for p,v in sheets.items() if p.startswith(bucket+'-'))//20)
            sheets[page].append(key)
            variant=checks(k,d,key,hashes)
            variant['wear_icon_change']=variant['sha256']!=previous_art[key] if key in previous_art else None
            variant['tile']=len(sheets[page])-1
            variant['evidence']='sheets/'+page+'.jpg'
            variant['views']='sheets/angles-'+page+'.jpg'
            d['variants'].append(variant)
        exceptions=[v['key'] for v in d['variants'] if v['wear_icon_change'] is False]
        if exceptions:
            d['issues'].append('Unchanged at 96 px after the wear pass. Retain the source finish for review on '+', '.join(exceptions)+'.')
            if len(exceptions)==len(d['variants']):
                d['edits']='Original dedicated finishes retained. Re-rendered studio and floor views.'
                d['wear']=[]
                d.pop('shader',None)
        entries[k]=d
    for page,keys in sheets.items():
        grid_plate(page,keys)
        angles_plate(page,keys)
    repeats=[keys for keys in hashes.values() if len(keys)>1]
    for keys in repeats:
        for k in set(i.split('__')[0] for i in keys):
            entries[k]['issues'].append('Identical 96 px output for '+', '.join(keys)+'. Check the source tint mask and finish eligibility.')
    for k,d in entries.items():
        d['acceptance']='blocked'
        if k in ['med_kit','food_canned','ammo_9mm','bag_hiker','wo_security','elec_radio']:
            d['gameplay_evidence']=['after/world.jpg','after/display.jpg','after/inspection.jpg','after/reverse.jpg','raid/world.jpg','raid/approach.jpg']
            if not d['issues']:
                d['acceptance']='reviewed benchmark views'
            if k=='bag_hiker':
                d['gameplay_evidence'].append('after/equipped.jpg')
        elif not d['issues']:
            d['issues'].append('Individual raid review outstanding. Compare the bunker pickup and both turns with approach and near views in a raid. Check surface response and any equipped state in motion.')
        if d.get('bulky'):
            d['issues'].append('Check lower-screen occlusion and hand alignment while carrying, turning and dropping the object.')
        d['release_gate']='blocked pending hardware and lighting checks in Documentation/Loot/README.md'
    for k,d in retired.items():
        entries[k]={'name':d['name'],'registry':'data/retired_items.json','disposition':'intentionally abstract',
                    'reason':'Migration value record outside ItemDB. Legacy images kept unreferenced.','variants':[]}
    files=['data/'+name+'.json' for name in ['items','attachments','whiteout_items','loot_tables','retired_items','progression/skills','build/buildables']]
    save(ROOT/'manifest.json',{'live':len(now),'retired':len(retired),'proofs':sum(map(len,sheets.values())),
        'duplicate_images':repeats,'registries':{k:digest(k) for k in files},'items':entries})
    benchmark(ROOT,['inspection','display','world','equipped'])
    benchmark(ROOT/'wear',['gear','clothes','goods','near','approach'])
    gallery(entries)
    print(len(now),'live',len(retired),'retired',len(sheets),'sheet pairs',Counter(v['disposition'] for v in entries.values()),'repeats',repeats)
if __name__=='__main__':
    main()
