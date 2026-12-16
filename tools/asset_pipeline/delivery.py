"""Immutable external texture packs. No edit to existing resources or scene mappings."""
import shutil
import uuid

from core import HERE, ROOT, check, confined, digest, read, sha, write
from jobs import record, verify


def evidence(folder):
    return {p.name:sha(p) for p in [folder/'comparison.jpg',folder/'performance.json',
            *folder.glob('conditions.jpg'), *folder.glob('*.png')]}


def approval_token(folder,j):
    return digest([j['job'], j['key'], j['outputs'], j['runtime'], evidence(folder),
                   j['validation'], runtime_hash()])


def runtime_hash():
    return digest({p.relative_to(HERE).as_posix():sha(p) for p in [HERE/'review.gd',HERE/'review.tscn',HERE/'studio.gd',
                  *(HERE/'m4').glob('*'),
                  HERE/'adapters/import_check.gd',*(HERE/'runtime').glob('*')] if p.is_file()})


def approve(folder,j,token,reviewer,rights):
    check(not j['asset'].get('review_only'),'E_REVIEW_ONLY')
    verify(folder,j)
    check(j['state']=='NEEDS_REVIEW' and token==approval_token(folder,j),'E_APPROVAL stale evidence')
    check(j['validation'].get('runtime_hash')==runtime_hash(),'E_STALE run preview')
    check(reviewer and rights and rights.strip() and reviewer.strip(),'E_RIGHTS review required')
    r = j['validation']['engine']
    check(r==read(folder/'performance.json') and r['geometry_equal'] and r['bindings']>0,
          'E_VALIDATION missing renderer evidence')
    check(r['before']['draws']>=r['after']['draws'] and
          r['before']['primitives']==r['after']['primitives'],'E_PERF regression')
    check(r['renderer']=='forward_plus' and all(
          j['validation']['import'][k]['width']==j['asset']['size'] for k in j['runtime']),
          'E_IMPORT unverified runtime')
    check(not j['asset']['condition'] or r.get('gpu_budget'),'E_PERF dynamic branch disabled')
    j['approval'] = dict(token=token,reviewer=reviewer,rights=rights)
    record(folder,j,'APPROVED')


def target(j):
    root = confined(ROOT/'assets','pipeline')
    return confined(root,j['job'])


def contents(path):
    return {p.relative_to(path).as_posix():sha(p) for p in path.rglob('*') if p.is_file()}


def publish(folder,j,token):
    check(not j['asset'].get('review_only'),'E_REVIEW_ONLY')
    verify(folder,j)
    check(j['state']=='APPROVED' and token==j['approval']['token']==approval_token(folder,j),
          'E_APPROVAL use the signed review hash')
    dest = target(j)
    check(not dest.exists(),'E_CONFLICT version already present')
    package = folder/('release-'+uuid.uuid4().hex)
    package.mkdir()
    for name in j['runtime']:
        check(name in ('wear','basecolor','normal','orm'),'E_CONTRACT')
        shutil.copyfile(folder/'maps'/(name+'.png'),package/(name+'.png'))
        settings = (folder/'import_check'/(name+'.png.import')).read_text().split('[params]')[-1]
        (package/(name+'.png.import')).write_text('[remap]\nimporter="texture"\ntype="CompressedTexture2D"\n[params]'+settings)
    write(package/'bindings.json',dict(asset=j['asset'],runtime=j['runtime'],contract=j['contract'],
          source_sha256=j['geometry']['source_sha256'],approval=j['approval'],job=j['job'],
          studio=j.get('studio_rights')))
    j['rollback'] = contents(package)
    write(folder/'rollback.json',j['rollback'])
    dest.parent.mkdir(parents=True,exist_ok=True)
    package.rename(dest)
    record(folder,j,'PUBLISHED')


def rollback(folder,j):
    dest = target(j)
    check(j['state']=='PUBLISHED' and dest.is_dir(),'E_STATE no published package')
    files = contents(dest)
    check(files.keys()==j['rollback'].keys(),'E_CONFLICT unexpected files')
    for name,h in j['rollback'].items():
        matches = files[name]==h
        if name.endswith('.png.import'):
            current = (dest/name).read_text()
            expected = (folder/'import_check'/name).read_text()
            matches = matches or ('importer="texture"' in current and
                       current.split('[params]')[-1].strip()==expected.split('[params]')[-1].strip())
        check(matches,'E_CONFLICT '+name)
    archive = folder/'withdrawn'
    check(not archive.exists(),'E_CONFLICT rollback archive exists')
    dest.rename(archive)
    record(folder,j,'ROLLED_BACK')
