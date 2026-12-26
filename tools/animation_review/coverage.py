"""Reconcile the animation ledger with motion_lab's runtime ItemDB snapshot."""
import argparse
import csv
import json
from pathlib import Path

LEDGER = Path(__file__).resolve().parents[2]/'Documentation/HumanAnimation/coverage.csv'
ACTIONS = ('idle ready draw holster aim ads fire recovery reload empty interrupt inspect '
           'ammo_check mechanism grip_change walk sprint crouch jump land directional '
           'cycle clear fold').split()
FIELDS = ['weapon', 'pose', 'feed', *ACTIONS, 'evidence']
STATES = {'N', 'E', 'R', 'P', 'V', 'X', 'A', '-'}


def fresh(weapon, spec):
    row = dict.fromkeys(ACTIONS, 'N')
    row.update(weapon=weapon, pose=spec.get('pose', weapon), feed=spec['reload_style'], evidence='')
    # The ammunition check is an event within inspection. Track that take once.
    row['ammo_check'] = '-'
    if spec['reload_style'] == 'rocket':
        row['reload'] = '-'
    if not spec.get('cycle'):
        row['cycle'] = '-'
    if weapon != 'smg_fmg9':
        row['fold'] = '-'
    return row


def reconcile(catalog, previous):
    if not catalog:
        raise ValueError('Empty runtime register')
    known = {row['weapon']: row for row in previous}
    if len(known) != len(previous):
        raise ValueError('Duplicate weapon')
    result = []
    for weapon, spec in sorted(catalog.items()):
        expected = fresh(weapon, spec)
        row = known.get(weapon, expected)
        for field in FIELDS:
            if field in ACTIONS:
                status = row[field]
                if status not in STATES or (status == '-') != (expected[field] == '-'):
                    raise ValueError(f'Check applicability of {weapon} {field}')
                if status in ('A', 'E') and not row['evidence'].strip():
                    raise ValueError(f'Missing evidence for {weapon} {field}')
            elif field != 'evidence' and row[field] != expected[field]:
                raise ValueError(f'Re-audit {weapon} after {field} change')
        result.append(row)
    # Never lose a private or unavailable installation when refreshing elsewhere.
    for weapon in sorted(known.keys() - catalog.keys()):
        print('Unavailable in snapshot, retaining', weapon)
        result.append(known[weapon])
    return sorted(result, key=lambda row: row['weapon'])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('catalog', type=Path)
    parser.add_argument('--update', action='store_true')
    args = parser.parse_args()
    if LEDGER.exists():
        with LEDGER.open(newline='') as stream:
            previous = list(csv.DictReader(stream))
    else:
        previous = []
    rows = reconcile(json.loads(args.catalog.read_text()), previous)
    if args.update:
        with LEDGER.open('w', newline='') as stream:
            writer = csv.DictWriter(stream, FIELDS, lineterminator='\n')
            writer.writeheader()
            writer.writerows(rows)
    elif rows != previous:
        raise SystemExit('Weapon register changed. Review and refresh coverage.')
    print(len(rows), 'weapons,', sum(row[k] != '-' for row in rows for k in ACTIONS), 'applicable cells')


if __name__ == '__main__':
    main()
