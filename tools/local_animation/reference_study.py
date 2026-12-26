"""Cache private observations from the calibrated source. No writes to the install."""
import argparse
import json
from pathlib import Path

import numpy as np
from scipy.spatial.transform import Rotation
from ar15 import BASE, HASHES, ROOT, SCALE, Take, rigid

JOINTS = [*range(23, 27), *range(108, 112), 214, 248, 215, 219, 223, 227, 250]
RECEIVER = 214


def spans(mask):
    edges = np.flatnonzero(np.diff(np.r_[0, mask, 0]))
    return (edges.reshape(-1, 2) - [0, 1]).tolist()


def analyze(take, clip, rest, dst):
    frame = take.pose(clip)
    gun = rigid(frame(RECEIVER), SCALE)
    count = len(gun)
    # Include every joint, including metacarpals, secondary skin and camera controls.
    ids = sorted(set(take.doc['skins'][0]['joints']) | set(JOINTS))
    world = np.stack([rigid(frame(i), SCALE) for i in ids], axis=1)
    local = np.stack([rigid(np.linalg.inv(frame(take.parents[i])) @ frame(i), 1)
                      for i in ids], axis=1)
    rotations = Rotation.from_matrix(local[:, :, :3, :3].reshape(-1, 3, 3))
    relative = np.linalg.inv(gun)[:, None] @ world
    camera = np.linalg.inv(rigid(frame(258), SCALE))[:, None] @ world
    xyz = camera[:, :, :3, 3]
    slope = np.tan(take.doc['cameras'][0]['perspective']['yfov'] / 2)
    uv = .5 + xyz[:, :, :2] * [-9/16, 1] / (2 * slope * xyz[:, :, 2:])
    vel = np.gradient(world[:, :, :3, 3], axis=0) * 60 if count > 1 else np.zeros_like(xyz)
    acc = np.gradient(vel, axis=0) * 60 if count > 1 else vel
    speed = np.linalg.norm(vel[:, ids.index(RECEIVER)], axis=1)
    samples = dict(ids=ids, names=[take.nodes[i]['name'] for i in ids],
                   seconds=np.arange(count)/60, phase=np.linspace(0, 1, count),
                   world_m=world, local_xyzw=rotations.as_quat().reshape(count, -1, 4),
                   receiver_m=relative, uv_16_9=uv, depth_m=-xyz[:, :, 2], velocity=vel,
                   acceleration=acc)
    np.savez_compressed(dst / (clip['name'] + '.npz'), **samples)
    summary = dict(frames=count, duration=(count-1)/60, peak_frame=int(speed.argmax()),
                   peak_m_s=float(speed.max()), receiver_travel_m=np.ptp(gun[:, :3, 3], axis=0).tolist(),
                   fast_frames=spans(speed > speed.max() * .4), away_from_ready={}, local_turn_deg={})
    for i in JOINTS:
        k = ids.index(i)
        if i != RECEIVER:
            dist = np.linalg.norm(relative[:, k, :3, 3] - rest[i], axis=1)
            summary['away_from_ready'][i] = spans(dist > .005)
    for k, i in enumerate(ids):
        q = Rotation.from_matrix(local[:, k, :3, :3])
        summary['local_turn_deg'][i] = round(float(np.degrees((q[0].inv()*q).magnitude().max())), 2)
    return summary


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, nargs='?', default=Path.home()/'Downloads'/BASE)
    args = parser.parse_args()
    take = Take(args.source)
    dst = ROOT / '.animation-local' / 'reference-study'
    dst.mkdir(exist_ok=True, parents=True)
    report = dst / 'summary.json'
    key = dict(hashes=HASHES, revision=1, scale=SCALE)
    if report.exists() and json.loads(report.read_text())['source'] == key:
        if all((dst/(c['name']+'.npz')).exists() for c in take.doc['animations']):
            return
    ready = take.pose(next(c for c in take.doc['animations'] if c['name'] == 'Fire'))
    rest = {i: (np.linalg.inv(rigid(ready(RECEIVER), SCALE)[0]) @ rigid(ready(i), SCALE)[0])[:3, 3]
            for i in JOINTS}
    clips = {c['name']: analyze(take, c, rest, dst) for c in take.doc['animations']}
    report.write_text(json.dumps(dict(source=key, clips=clips), indent=2))


if __name__ == '__main__':
    main()
