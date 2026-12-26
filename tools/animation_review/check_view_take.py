"""Check the Godot round trip. Geometry and timing checks cannot approve a take."""
import argparse
import json
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation, Slerp


def matrix(rows):
    a = np.asarray(rows)
    result = np.broadcast_to(np.eye(4), a.shape[:-1] + (4, 4)).copy()
    result[..., :3, 3] = a[..., :3]
    result[..., :3, :3] = Rotation.from_quat(a[..., [4, 5, 6, 3]]).as_matrix()
    return result


def check(spec, bake, trace):
    if bake['id'] != spec['id'] or bake['fps'] != 60:
        raise ValueError('Wrong weapon or sample rate')
    required = {'gun', 'mag', 'action', 't'} | {
        f'DEF-{part}.{side}' for part in ('upper_arm', 'forearm', 'hand') for side in 'LR'
    }
    if not all(required.issubset(row) for row in trace):
        raise ValueError('Missing camera-space pose')
    if (bake['tracks'][:4] != ['.', 'Mag', 'Action', 'Trigger']
            or len(bake['tracks']) != 4 + len(spec['bones'])
            or set(bake['tracks'][4:]) != set(spec['bones'])):
        raise ValueError('Baked bone list changed')
    frames = np.asarray(bake['frames'], dtype=float)
    if len(frames) != len(trace) or not np.isfinite(frames).all() or len(trace) < 2:
        raise ValueError('Incomplete or rescaled take. Use the original factory clock')
    if frames.shape != (len(trace), len(bake['tracks']), 7):
        raise ValueError('Incomplete transform data')
    if not np.allclose(np.linalg.norm(frames[:, :, 3:], axis=2), 1, atol=1e-5):
        raise ValueError('Invalid rotation')
    clock = np.array([row['t'] for row in trace])
    if (not np.isfinite(clock).all() or np.any(np.diff(clock) <= 0)
            or not np.allclose(clock[:-1], np.arange(len(clock)-1)/60, atol=.00001)
            or clock[-1] > (len(clock)-1)/60+.00001):
        raise ValueError('Unexpected timestamps')
    # Godot samples the normalized action clock, including a partial last tick.
    sample = clock / clock[-1] * (len(clock)-1)
    if not np.allclose(sample, np.arange(len(clock)), atol=.0001):
        times = np.arange(len(clock))
        for i in range(frames.shape[1]):
            for axis in range(3):
                frames[:, i, axis] = np.interp(sample, times, frames[:, i, axis])
            keys = Rotation.from_quat(frames[:, i, [4, 5, 6, 3]])
            frames[:, i, 3:] = Slerp(times, keys)(sample).as_quat()[:, [3, 0, 1, 2]]
    actual = {k: matrix([row[k] for row in trace]) for k in trace[0]
              if k.startswith('DEF-') or k in ('gun', 'mag', 'action')}
    expected = {'gun': matrix(frames[:, 0]), 'mag': matrix(frames[:, 1]), 'action': matrix(frames[:, 2])}
    if any('trigger' in row for row in trace):
        actual['trigger'] = matrix([row['trigger'] for row in trace])
        expected['trigger'] = matrix(frames[:, 3])

    def bone(k):
        if k not in expected:
            parent = spec['bones'][k][0]
            base = bone(parent) if parent else matrix(spec['camera'])
            expected[k] = base @ matrix(frames[:, bake['tracks'].index(k)])
        return expected[k]

    if 'local' in trace[0]:
        for i, k in enumerate(bake['tracks'][4:], 4):
            actual['local/' + k] = matrix([row['local'][k] for row in trace])
            expected['local/' + k] = matrix(frames[:, i])
    report = {}
    for k, obs in actual.items():
        delta = np.linalg.inv(bone(k)) @ obs
        mm = np.linalg.norm(delta[:, :3, 3], axis=1) * 1000
        angle = np.degrees(Rotation.from_matrix(delta[:, :3, :3]).magnitude())
        report[k] = [float(mm.max()), float(angle.max())]
    if not all(mm < .1 and angle < .1 for mm, angle in report.values()):
        raise ValueError(f'Unexpected transform error (mm, degrees) {report}')
    return report


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('rig', 'bake', 'trace'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    result = check(json.loads(args.rig.read_text()), json.loads(args.bake.read_text()),
                   [json.loads(row) for row in args.trace.read_text().splitlines()])
    print(json.dumps(result, indent=2))
