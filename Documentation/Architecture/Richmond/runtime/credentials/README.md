# A different issuer for a claims pass

The [walk](issuer.txt) starts at Tidewater Mutual with no pass. The reader refuses the request. The player walks to Canal Cycle, opens its front door, copies the pass from the shop’s register through FIELD OS and shuts the door on the way out. Back at Tidewater, sending Release unlocks the latch. The player opens the entrance by hand, searches both storage points in each camera mode, and closes both the archive and entrance doors. This took 87.13 m of movement, six door operations and 157 checks.

Run `python -m tools.architecture.puas.credential_trial`. The [test](../../../../../tools/architecture/puas/credential_trial.py) copies the relevant project inputs to an isolated directory under `.godot`, changes the issuer and reader inscription there, and builds only the two premises. Deane Market is absent from the trial. The tests use disposable player data and run headlessly. The trial adds no deployed properties. Its reader inscription still needs visual review before any use on a live street.

The new destination plan pairs a unique `condition` value on the building and entrance with this field.

```json
{
  "credential": {
    "source": "main_1809",
    "fixture": "register",
    "pass": "Claims pass"
  }
}
```

The public source must contain the named terminal in a reachable room. The terminal position is relative to the fixture. Its `operator` coordinates are in building space on the room’s storey. The [source check](../../../../../tools/architecture/puas/city_credentials.py) validates the operator position against the room and screen. It rejects ambiguous file keys, distant readers and routes that bypass the lock. The [negative tests](check.txt) rejected 13 invalid schedules. A [separate observer run](observer.txt) confirmed that camera staging can also use the new issuer and return the observer to its original position. It did not render gallery images. As in the main suite, the engine logs here start at the Godot banner after Linux reports the unavailable native scav and latency extensions.

## Existing assignments

The [four original routes](../../../../../data/puas/richmond/issuers.json) remain available to the original plans. In the private copy of the 20-lot review, the [Franklin](main_1787.txt), [Tidewater](main_1813.txt), [Riverbend](n19_101.txt) and [Porters’ Exchange](n18_hall.txt) walks passed 1,303 checks across 1,153.99 m. The [observer](pilot_gates.txt) released all four gates and restored its position each time. These repeats are separate from the published [stage totals](../../Runtime.md).

The alternate issuer was on the ground floor behind one operable street door. The trial leaves issuers behind multiple interior doors, hidden upstairs and at larger city scales unverified. The map’s radio and Operations objective remain specific to Franklin Coil.

## Testing a subset

In the private project, run `python -m tools.architecture.puas.route_suite` against its own stage, imported assets and navigation bake. Include the destination and its public issuer together. Their order in the register does not determine which party receives or issues the pass. The [walk at Tidewater](pair_main_1813.txt) and [Deane Market walk](pair_main_1801.txt) passed 143 and 191 checks with those two properties alone. The [Deane cycle](pair_cycle.txt) passed 275 checks after retiring its interior, returning and inspecting the emptied drawer. [Camera staging](pair_observer.txt) also passed.

The runner reports when a companion site is absent. It omits the Juniper and Bell sidewalk circuit if either is absent and keeps the in-store patrol. The profiler reports receiving timings and omits street timings without both endpoints. In a separate Deane and North 18th study the [two-flight stair patrol](subset_stairs.txt) still walked up and down when no street patrol pair was present. These samples cannot establish the missing street behaviour.

Use `--cycle` to check the installed Deane and Franklin controls. The `--skyline` option also builds local exterior packets and follows the returning camera at six metres per second. The [partial skyline run](subset_skyline.txt) passed 289 checks. A [deliberately occupied camera destination](subset_relocate.txt) in the private test triggered a second choice outside both shop footprints and their retention distances. Both interiors retired and returned. The player stayed at the entrance.

## Broadleaf search clearance

The [original stage probe](cafe_before.txt) checked 235 points on 18 approach ramps plus 14 start points, 14 operator positions and 39 search positions. The Broadleaf cartons stance was 302.5 mm from the stove, intersecting the 320 mm player capsule. The ordinary walk had succeeded within its position tolerance. A shift to the middle of the shelf cleared the stove but [lost interaction focus](cafe_side.txt).

Moving the stance 97.5 mm straight toward the shelf provided 400 mm clearance behind the player. The physical search target, inventory and meshes stayed in place. In the private study all [29 sample points](cafe_pair.txt) cleared the conservative 340 mm radius. The [Broadleaf walk](cafe_adjusted.txt) passed 93 checks, including using the cartons in both camera modes. The [Fennel control](fennel_control.txt) passed 153 checks. Both exported models matched the originals byte for byte. These results cover a private correction to the fitting source.

## Installed checks after the correction

On bake 42 the [clearance check](approaches42.json) passed at all 235 points along 18 approaches, 14 insertions, 14 terminal operators and 39 storage positions. Repeat with `python -m tools.architecture.puas.approaches`.

The [interruption check](interruptions42.txt) passed 142 assertions across Franklin, Tidewater, the meeting hall and the loft. The test moves the observer between actual FIELD OS stations to exercise unpowered issuers, duplicate requests, a paused transfer, unrelated credentials, range loss, radio failure and power loss during release. It verifies latch, panel, thermal and navigation states, terminal availability and manual egress with a dead reader. Normal walking routes are tested separately. An early run reported a shutdown leak with Dummy audio. Stopping active effects and allowing the mixer to settle before teardown yielded three clean runs. Repeat with `python -m tools.architecture.puas.approaches --interruptions`.

The [emergency power trial](../Backup.md) exercises a different access path at the same Franklin latch in a private project.
