"""Last Haul texture factory. Run from any working directory."""
import argparse
from collections import Counter
import json
import os
import shutil
import sys

from core import (CFG, HERE, ROOT, STAGE, VERSION, check, confined, exclusive, gpu, locate,
                  read, run, schema, write)
import delivery
import jobs
import materials


def inventory(category):
    pilots = {r['source']:r['id'] for r in jobs.assets().values()}
    rows = []
    for base in ('assets','scenes'):
        for p in sorted((ROOT/base).rglob('*')):
            if p.suffix not in ('.glb','.gltf','.res','.tscn','.obj','.tres'):
                continue
            rel = p.relative_to(ROOT).as_posix()
            group = next((k for k in ('whiteout','everglades','woodlands','bunker','attachments',
                         'vehicles','weapons','loot','survivor','scavs','kit') if k in rel.lower()),
                         rel.split('/')[1])
            if category and category not in (group,'all'):
                continue
            rows.append(dict(source=rel,category=group,bytes=p.stat().st_size,
                             pilot=pilots.get(rel),status='discovery only'))
    summary = dict(Counter(r['category'] for r in rows))
    report = STAGE/('inventory.json' if not category else 'batch.json')
    write(report,dict(dry_run=True,summary=summary,rows=rows))
    print(json.dumps(summary,indent=2),report)


def doctor():
    report = dict(version=VERSION,pins={k:CFG[k] for k in ('blender','godot','material_maker','ucupaint')},
                  disk_gib=shutil.disk_usage(STAGE).free//2**30,gpu_total_free_mib=gpu(),
                  studio_license='unverified, Studio manual only',tools=jobs.versions())
    if os.name=='nt':
        import ctypes
        status = (ctypes.c_ulonglong*8)()
        status[0] = 64
        if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status)):
            report['free_ram_mib'] = status[2]//2**20
    out = STAGE/'doctor'
    out.mkdir(exist_ok=True)
    for key in ('blender','godot','material_maker','instamat'):
        exe = locate(key)
        report[key] = exe.name if exe else 'E_MISSING configure LH_'+key.upper()
    if locate('godot'):
        report['godot_version'] = run('godot',['--version'],out/'version.log').strip().splitlines()[-1]
    grain,status = jobs.material_maker()
    report['grain_export'] = status
    if locate('blender'):
        expr = ("import bpy; print('LH_PROBE',bpy.app.version_string,"
                "'bl_ext.user_default.ucupaint' in bpy.context.preferences.addons,"
                "hasattr(bpy.ops.wm,'y_open_images_as_single_layer'))")
        log = run('blender',['-b','--disable-autoexec','--python-expr',expr],out/'blender.log')
        report['blender_ucupaint'] = [line for line in log.splitlines() if 'LH_PROBE' in line][-1:]
    report['completed_imports'] = [p.parent.parent.name for p in (STAGE/'jobs').glob('*/import_check/checked.json')]
    frames = sorted((STAGE/'jobs').glob('*/performance.json'),key=lambda p:p.stat().st_mtime)
    if frames:
        result = read(frames[-1])
        report['last_preview'] = {k:result[k] for k in ('device','renderer','resolution')}
    report['vram_policy'] = 'nvidia-smi preflight' if report['gpu_total_free_mib'] else 'no discrete counters, serial jobs'
    write(out/'status.json',report)
    print(json.dumps(report,indent=2))


def parser():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--version',action='version',version=VERSION)
    sub = p.add_subparsers(dest='cmd',required=True)
    sub.add_parser('doctor',help='Probe installed programs and graph export')
    for cmd in ('inventory','batch'):
        s = sub.add_parser(cmd,help='Read-only discovery. Writes a staging report only')
        s.add_argument('--dry-run',action='store_true',required=True)
        if cmd=='batch':
            s.add_argument('--class',dest='category',required=True)
    s = sub.add_parser('materials')
    s.add_argument('action',choices=['list'])
    s.add_argument('--search',default='')
    s = sub.add_parser('build-materials')
    s.add_argument('--changed',action='store_true')
    s.add_argument('--size',type=int,choices=(256,512,1024),default=512)
    s = sub.add_parser('report')
    s.add_argument('--job',required=True)
    for cmd in ('prepare','texture','resume','validate','preview','compare','approve','publish','rollback'):
        s = sub.add_parser(cmd)
        s.add_argument('--asset',required=True,choices=list(jobs.assets()))
        if cmd in ('prepare','texture'):
            s.add_argument('--force',action='store_true',help='Start a new immutable job directory')
            s.add_argument('--seed',type=int)
            s.add_argument('--history',choices=list(CFG['history']))
            s.add_argument('--set',dest='controls',action='append',default=[],metavar='NAME=VALUE')
        if cmd=='texture':
            s.add_argument('--studio',action='store_true',help='Prepare manual Studio handoff and wait')
        if cmd=='resume':
            s.add_argument('--fallback',action='store_true',help='Continue without a Studio return')
        if cmd=='rollback':
            s.add_argument('--job',help='Published job ID if it is no longer the latest')
        if cmd in ('approve','publish'):
            s.add_argument('--token',required=True)
        if cmd=='approve':
            s.add_argument('--reviewer',required=True)
            s.add_argument('--rights',required=True,help='Provenance and distribution clearance record')
    return p


def preview(folder,j):
    # Use Godot's real importer cache for static assets. Only ItemStack needs game autoloads.
    jobs.verify(folder,j)
    if not j['validation'].get('import') or not (folder/'import_check/checked.json').exists():
        jobs.godot(folder,j,False)
    if j['asset']['id']=='rifle_m4_carbine':
        import checkpoint
        return checkpoint.render(False)
    project = ROOT
    if not j['asset']['condition']:
        project = folder/'import_check'
        base = project/'tools/asset_pipeline'
        base.mkdir(parents=True,exist_ok=True)
        shutil.copytree(HERE/'runtime',base/'runtime',dirs_exist_ok=True)
        shutil.copyfile(HERE/'studio.gd',base/'studio.gd')
        (base/'review.tscn').write_text((HERE/'review.tscn').read_text().replace('review.gd','studio.gd'))
    j['validation']['runtime_hash'] = delivery.runtime_hash()
    output = run('godot',['--path',project,'--position','-5000,-5000','--resolution','640x480',
                 '--disable-vsync','--quit-after','900','res://tools/asset_pipeline/review.tscn',
                 '--',folder],folder/'preview.log',768)
    check('ERROR:' not in output and 'PBR {' in output,'E_RENDER inspect preview.log')
    result = read(folder/'performance.json')
    jobs.check_render(j,result)
    jobs.compare(folder,j)
    j.pop('diagnostic',None)
    jobs.record(folder,j,'NEEDS_REVIEW')


def execute(args):
    cmd = args.cmd
    if cmd=='doctor':
        return doctor()
    if cmd in ('inventory','batch'):
        return inventory(getattr(args,'category',None))
    if cmd=='materials':
        for r in materials.catalog().values():
            if args.search.lower() in str(r).lower():
                print(f"{r['id']:20} {r['family']:12} {r['tile_m']:.2f} m   {r['description']}")
        return
    if cmd=='build-materials':
        grain,status = jobs.material_maker()
        print(status)
        return materials.library(args.changed,args.size,grain)
    if cmd=='report':
        job = read(confined(STAGE/'jobs',args.job)/'job.json')
        schema('job',job)
        print(json.dumps(job,indent=2))
        return
    if cmd in ('prepare','texture'):
        a = jobs.assets()[args.asset]
        if args.seed is not None:
            a['seed'] = args.seed
        if args.history:
            a['history'] = args.history
        for control in args.controls:
            k,v = control.split('=',1)
            a['controls'][k] = float(v)
        latest = STAGE/'latest'/(args.asset+'.json')
        if cmd=='texture' and not (args.force or args.controls or args.history or args.seed is not None) and latest.exists():
            folder,j = jobs.current(args.asset)
            check(j['version']==VERSION,'E_STALE run prepare or texture --force for this pipeline version')
            check(not args.studio or j['state'] in ('PREPARED','BAKED','FAILED','AWAITING_STUDIO'),
                  'E_STATE use --force for a separate Studio handoff')
        else:
            folder,j = jobs.prepare(a,args.force)
        if cmd=='prepare':
            return
    else:
        folder,j = jobs.current(args.asset)
    if cmd=='approve':
        return delivery.approve(folder,j,args.token,args.reviewer,args.rights)
    if cmd=='publish':
        return delivery.publish(folder,j,args.token)
    if cmd=='rollback':
        if args.job:
            folder = confined(STAGE/'jobs',args.job)
            j = read(folder/'job.json')
            schema('job',j)
            check(j['asset']['id']==args.asset and j['job']==args.job,'E_JOB')
        return delivery.rollback(folder,j)
    check(j['state'] not in ('PUBLISHED','ROLLED_BACK','APPROVED'),'E_STATE use --force for new work')
    if cmd=='compare':
        check(j['state']=='NEEDS_REVIEW','E_STATE run preview first')
        check(j['validation'].get('runtime_hash')==delivery.runtime_hash(),'E_STALE run preview')
        jobs.verify(folder,j)
        jobs.compare(folder,j)
        if j['asset'].get('review_only'):
            print('Internal comparison only. No release token.')
        else:
            print('Operator review token',delivery.approval_token(folder,j))
        return
    try:
        if cmd=='resume' and j['state']=='FAILED' and j['outputs']:
            jobs.verify(folder,j)
            jobs.record(folder,j,'TEXTURED')
        if cmd in ('resume','texture'):
            jobs.texture(folder,j,getattr(args,'studio',False),getattr(args,'fallback',False))
            if cmd=='texture' or j['state']=='AWAITING_STUDIO':
                return
        if cmd=='preview':
            return preview(folder,j)
        jobs.godot(folder,j,False)
    except (ValueError,OSError,KeyError) as exc:
        if j['state']!='AWAITING_STUDIO':
            j['diagnostic'] = str(exc)
            jobs.record(folder,j,'FAILED')
        raise


if __name__=='__main__':
    args = parser().parse_args()
    try:
        if args.cmd in ('materials','report','inventory','batch'):
            execute(args)
        else:
            with exclusive():
                execute(args)
    except (KeyError,ValueError,OSError) as exc:
        print('E_PIPELINE',exc,file=sys.stderr)
        sys.exit(2)
