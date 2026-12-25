"""Acquire the individually reviewed CC0 Poly Haven surface maps for Woodlands.

The native maps are retained with their published scale and digests. No study
photographs or unlicensed material enters this pipeline.
"""
from concurrent.futures import ThreadPoolExecutor
from hashlib import md5
from pathlib import Path
import json
import subprocess

ROOT = Path(__file__).resolve().parents[4]
OUT = ROOT / 'assets/terrain/cove/fidelity'
AGENT = 'LastHaul asset development (contact repository owner)'
SOURCES = {
    'concrete': ('4k', 4.0, 'Rob Tuytel'),
    'concrete_wall_008': ('4k', 2.7, 'Charlotte Baglioni; Dario Barresi'),
    'road_damaged': ('4k', 2.2, 'Dimitrios Savva'),
    'herringbone_pavement': ('2k', 2.0, 'Charlotte Baglioni'),
    'worn_brick_wall': ('2k', 2.0, 'Amal Kumar'),
}
CHANNELS = {'Diffuse': 'diffuse', 'nor_gl': 'nor_gl', 'arm': 'arm'}


def fetch(url, output=None):
    args = ['curl', '--fail', '--silent', '--show-error', '--location', '--retry', '2',
            '--max-time', '120', '-A', AGENT, url]
    if output:
        subprocess.run(args + ['-o', str(output)], check=True)
    else:
        return subprocess.check_output(args)


def material(entry):
    key, (size, metres, artist) = entry
    files = json.loads(fetch('https://api.polyhaven.com/files/' + key))
    receipt = {'page': 'https://polyhaven.com/a/' + key, 'creator': artist,
               'license': 'CC0 1.0', 'metres': metres, 'resolution': size, 'maps': {}}
    for channel, suffix in CHANNELS.items():
        info = files[channel][size]['jpg']
        target = OUT / f'{key}_{suffix}.jpg'
        if not target.is_file() or md5(target.read_bytes()).hexdigest() != info['md5']:
            temp = target.with_suffix('.tmp')
            fetch(info['url'], temp)
            if md5(temp.read_bytes()).hexdigest() != info['md5']:
                temp.unlink()
                raise ValueError(f'Digest mismatch: {key} {suffix}')
            temp.replace(target)
        receipt['maps'][suffix] = info
        print(key, suffix, info['size'], flush=True)
    return key, receipt


if __name__ == '__main__':
    OUT.mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(max_workers=5) as pool:
        result = dict(pool.map(material, SOURCES.items()))
    (OUT / 'sources.json').write_text(json.dumps(result, indent=2) + '\n')
