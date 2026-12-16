"""Local paths, atomic records and serialized, bounded processes."""
import contextlib
import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time
import tomllib
import uuid

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
STAGE = ROOT / 'staging/asset_pipeline'
CFG = tomllib.loads((HERE/'config.toml').read_text())
VERSION = CFG['version']


def check(ok, message):
    if not ok:
        raise ValueError(message)


def digest(data):
    return hashlib.sha256(json.dumps(data, sort_keys=True, allow_nan=False,
                                     separators=(',', ':')).encode()).hexdigest()


def sha(path):
    with path.open('rb') as stream:
        return hashlib.file_digest(stream, 'sha256').hexdigest()


def read(path):
    return json.loads(path.read_text(encoding='utf8'))


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix('.'+uuid.uuid4().hex+'.tmp')
    tmp.write_text(json.dumps(data, indent=2, sort_keys=True, allow_nan=False)+'\n', encoding='utf8')
    tmp.replace(path)


def schema(kind, data):
    from jsonschema import Draft202012Validator
    validator = Draft202012Validator(read(HERE/'schemas'/f'{kind}.schema.json'))
    for error in validator.iter_errors(data):
        raise ValueError(f'E_SCHEMA {kind} {error.json_path} {error.message}')


def confined(base, name):
    result = (base/name).resolve()
    check(result != base.resolve() and result.is_relative_to(base.resolve()), 'E_PATH '+str(name))
    return result


@contextlib.contextmanager
def exclusive():
    STAGE.mkdir(parents=True, exist_ok=True)
    with (STAGE/'worker.lock').open('a+b') as lock:
        if os.name == 'nt':
            import msvcrt
            lock.seek(0)
            msvcrt.locking(lock.fileno(), msvcrt.LK_NBLCK, 1)
        else:
            import fcntl
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
        check(shutil.disk_usage(STAGE).free > CFG['disk_reserve_gib']*2**30, 'E_DISK reserve')
        yield


def locate(tool):
    override = os.getenv('LH_'+tool.upper())
    if override:
        return Path(override).resolve() if Path(override).is_file() else None
    program = Path(os.getenv('ProgramFiles', 'C:/Program Files'))
    local = Path(os.getenv('LOCALAPPDATA', '.'))
    paths = {
        'godot': [ROOT/f"Godot_v{CFG['godot']}-stable_win64_console.exe"],
        'blender': [program/f"Blender Foundation/Blender {CFG['blender']}/blender.exe"],
        'instamat': [program/'InstaMAT Studio/InstaMAT Studio.exe'],
        'material_maker': sorted((local/'Programs/MaterialMaker').glob('*/material_maker.exe')),
    }
    for path in paths[tool]:
        if path.is_file():
            return path
    return Path(shutil.which(tool)) if shutil.which(tool) else None


def gpu():
    if shutil.which('nvidia-smi'):
        raw = subprocess.check_output(['nvidia-smi', '--query-gpu=memory.total,memory.free',
                                       '--format=csv,noheader,nounits'], text=True, timeout=8)
        return [list(map(int, line.split(','))) for line in raw.strip().splitlines()]
    return []


def headroom(estimate):
    for total, free in gpu():
        check(free-estimate >= max(CFG['reserve_mib'], (1-CFG['vram_fraction'])*total),
              'E_PRESSURE retry when GPU memory is free')


def run(tool, args, log, estimate=0):
    exe = locate(tool)
    check(exe, 'E_MISSING set LH_'+tool.upper())
    if estimate:
        headroom(estimate)
    log.parent.mkdir(parents=True, exist_ok=True)
    for attempt in range(2):
        with log.open('wb') as stream:
            try:
                proc = subprocess.run([exe, *args], stdout=stream, stderr=subprocess.STDOUT,
                                      cwd=exe.parent if tool=='material_maker' else ROOT,
                                      timeout=CFG['timeout'], stdin=subprocess.DEVNULL)
            except subprocess.TimeoutExpired:
                if attempt:
                    raise ValueError(f'E_TIMEOUT {tool} {log.name}') from None
                time.sleep(2)
                continue
        output = log.read_text(errors='replace')
        check(proc.returncode == 0 and 'SCRIPT ERROR:' not in output and 'SHADER ERROR:' not in output,
              f'E_TOOL {tool} {proc.returncode} inspect {log}')
        return output


def versions():
    import numpy, scipy, PIL
    addon = Path(os.getenv('APPDATA','.'))/'Blender Foundation/Blender'/CFG['blender']/'extensions/user_default/ucupaint/blender_manifest.toml'
    return {k: (sha(p) if (p := locate(k)) else None)
            for k in ('blender','material_maker','godot','instamat')} | {
                'python':sys.version.split()[0], 'numpy':numpy.__version__, 'scipy':scipy.__version__,
                'pillow':PIL.__version__, 'ucupaint':tomllib.loads(addon.read_text())['version'] if addon.exists() else None}


def source_hash():
    return digest({p.relative_to(HERE).as_posix(): sha(p) for p in HERE.rglob('*')
                 if p.name in ('geometry.py','materials.py','atlas.py','blender.py','config.toml','grain.ptex',
                                 'library.csv','jobs.py','core.py')})
