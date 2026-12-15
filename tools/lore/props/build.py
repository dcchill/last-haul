"""Run from the project root, optionally with a list of site IDs.
Only the selected assemblies and their print atlases are touched.
"""
import json
import sys
from pathlib import Path
import numpy as np

sys.path.insert(0, 'tools/loot')
import form
from fittings import speakers
from printwork import atlas
from sites import SITES


def build(site, records, out):
    documents = [row for row in records if row['site'] == site and row['kind'] == 'document']
    if len(documents) != 2:
        raise ValueError(f'{site} expects two authored document faces')
    form.start()
    speakers.clear()
    sign, ticket, focus, parts = SITES[site]()
    arr = np.concatenate([v[:, :3] for v, _ in form.surfaces])
    # Lock the floor and horizontal midpoint to the interaction owner's pivot.
    lo, hi = arr.min(axis=0), arr.max(axis=0)
    pivot = (lo+hi)/2
    pivot[1] = lo[1]
    assert (hi-lo <= [1200, 1850, 650]).all(), (site, lo, hi)
    assert abs(lo[1]) < 1.0, (site, 'bad floor contact', lo)
    assert np.isfinite(arr).all()
    for v, _ in form.surfaces:
        v[:, :3] -= pivot
    info = form.finish(site)
    info['focus'] = np.round((np.array(focus)-pivot)/1000, 4).tolist()
    assert len(speakers) == 1, site
    info['speaker'] = np.round((speakers[0]-pivot)/1000, 4).tolist()
    info['documents'] = [row['id'] for row in documents]
    info['parts'] = parts
    info['sign'] = sign[1]
    info['owner'] = sign[0]
    atlas(documents, sign, ticket, out/(site+'.png'))
    print(f'{site:16s}', info['size_mm'], info['triangles'], info['documents'])
    return info


if __name__ == '__main__':
    out = Path('assets/lore/props')
    form.STAGE = Path('.tmp/lore_props')
    for folder in [form.STAGE, out]:
        folder.mkdir(parents=True, exist_ok=True)
    records = json.loads(Path('data/lore/evidence.json').read_text(encoding='utf8'))
    jobs = {site: build(site, records, out) for site in sys.argv[1:] or SITES}
    (form.STAGE/'jobs.json').write_text(json.dumps(jobs, indent=2))
    manifest = out/'manifest.json'
    if sys.argv[1:] and manifest.exists():
        jobs = json.loads(manifest.read_text(encoding='utf8')) | jobs
    manifest.write_text(json.dumps(jobs, indent=2, ensure_ascii=False)+'\n', encoding='utf8')
