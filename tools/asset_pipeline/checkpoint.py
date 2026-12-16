"""Game-specific comparison views for the review-only Checkpoint study."""
import argparse
import delivery
import jobs
from core import ROOT, check, exclusive, read, run

ID = 'rifle_m4_carbine'


def build(seed,strength):
    asset = jobs.assets()[ID]
    asset['seed'] = seed
    asset['controls']['edge'] = strength
    folder,j = jobs.prepare(asset)
    try:
        jobs.texture(folder,j)
        if not j['validation'].get('import') or not (folder/'import_check/checked.json').exists():
            jobs.godot(folder,j,False)
    except (KeyError,ValueError,OSError) as error:
        j['diagnostic'] = str(error)
        jobs.record(folder,j,'FAILED')
        raise


def render(raid):
    folder,j = jobs.current(ID)
    check(j['asset']['policy']=='atlas' and j['validation'].get('import'),
          'E_STALE run checkpoint.py build first')
    jobs.verify(folder,j)
    mode = 'woodlands' if raid else 'studio'
    args = ['--path',ROOT,'--position','-5000,-5000','--resolution','1440x840',
            '--disable-vsync','--quit-after','1800','res://tools/asset_pipeline/m4/'+mode+'.tscn','--',folder]
    output = run('godot',args,folder/(mode+'.log'),1100)
    check('ERROR:' not in output and ('WOODLANDS_OK' if raid else 'PBR {') in output,'E_RENDER '+mode)
    if not raid:
        jobs.check_render(j,read(folder/'performance.json'))
        j['validation']['runtime_hash'] = delivery.runtime_hash()
    else:
        check('Visible overrides '+str(len(j['geometry']['uv']))+'\n' in output.replace('\r',''),
              'E_BINDING incomplete player view')
        j['validation']['woodlands'] = True
    if j['validation'].get('engine'):
        jobs.compare(folder,j)
        jobs.record(folder,j,'NEEDS_REVIEW')
    else:
        jobs.record(folder,j,'VALIDATED')
    print(folder)


if __name__=='__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=['build','studio','woodlands'])
    parser.add_argument('--seed',type=int,default=7401)
    parser.add_argument('--strength',type=float,default=1.25)
    args = parser.parse_args()
    with exclusive():
        if args.action=='build':
            build(args.seed,args.strength)
        else:
            render(args.action=='woodlands')
