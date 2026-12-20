# Rail placement audit

## Moving an attachment

In **Modify** or [Gunsmith](gunsmith.png), select a fitted part and drag its highlighted model along the row of dots. **Closer** and **Further** move one stop at a time. **Switch rail** changes sides on a two-sided handguard. **Reset** selects the closest available stop to the preferred position. Fixed mounts have no slider. Each slot still holds one item.

On the M4, remove the carry handle and fit the compact holo. Compare the same sight while aiming in Woodlands at the [nearest stop](m4-near.jpg), [default](m4-default.jpg) and [furthest stop](m4-far.jpg). The sight moves 130 mm across 14 positions. Its apparent size changes while the reticle stays centered. Position does not change weapon stats.

A drag previews the move until release. Release outside the preview to cancel. A field adjustment uses the existing timer, noise and interruption rules. Gunsmith records one undo step per move and applies the design through the order.

## Placement findings

- [All 22 weapons in profile](weapons.png) show representative builds. The receiver, fitted mount, handguard and chassis determine which surfaces are available. A part's mounting foot must sit completely on the rail. Top covers also need clearance from the sight housing.
- The [AK in rain](ak-rain.jpg) has a railed cover and long handguard. The grip and laser/light are at their forward limits. Support-hand and emitter markers move with their parts.
- The separate [MCX 3× magnifier](mcx-pair.jpg) sits behind the holo. Moving either moves both. A short mount can take the sight alone when the pair would overhang.
- The P9 light uses the fixed lower mount. The wooden pump has no side rail. A Model 700 needs a railed chassis for a generic foregrip. The AS VAL, VSS and M249 models lack a seat for generic top optics. Dedicated assemblies keep their own mounts.
- Changing furniture returns unsupported parts to inventory. The operation fails if those items cannot fit. Save migration returns displaced parts to the stash and queues overflow for retry.

## Audit coverage

The [placement table](placements.csv) covers 143 catalog parts on the factory builds and individual rail providers. It contains 967 fits with 9,089 available positions, including repeated positions on variants sharing a rail. Stop zero is the preferred position for that build. Positive steps move 10 mm toward the muzzle. Coordinates are local to the imported weapon, in millimetres.

The [audit](../../../../../tools/weapons/attachments/rail_audit.gd) clears the rear slot for optic checks and supplies a micro red dot for the separate magnifier. It checks finite coordinates and foot support against the [authored rail dimensions](../../../../../scripts/inventory/weapon_rails.gd). The table records fixed and dependent parts separately from adjustable positions. It does not enumerate every multi-part combination or test mesh intersections at every stop.

To regenerate the table in PowerShell with Godot on PATH, run from the repository root in a fresh shell.

```powershell
$env:LH_SUITES = "attachments"
$env:LH_TESTS = "rail_"
$env:LH_RAIL_REPORT = Join-Path $env:TEMP "placements.csv"
godot --headless --path . res://tests/test_runner.tscn
```

## Gameplay samples

Godot 4.7.2, Windows, Forward+ Vulkan, RTX 4090, 1920 × 1080 at native scale. The M4 comparison used the same capture harness, scene and holo with the previous and revised model and player weapon scripts. The small timing difference is within run-to-run variation.

| Woodlands sample | Mean frame | p95 | Draw calls | Primitives |
|---|---:|---:|---:|---:|
| Previous M4 | 2.27 ms | 3.10 ms | 1,470 | 1,191,467 |
| M4 with movable holo | 2.25 ms | 3.11 ms | 1,470 | 1,191,467 |
| MCX with magnifier | 2.21 ms | 3.08 ms | 1,466 | 1,191,504 |
| AK in rain | 2.51 ms | 3.37 ms | 1,478 | 1,206,999 |

The weapon, inventory, migration, grip, third-person and build suites recorded 33,297 checks with zero failed assertions. Godot reported resources and allocator pages still in use at shutdown. A second run of the rail audit reproduced the CSV byte for byte.

The Gunsmith capture run passed 29 checks and reported a shader instance buffer limit. The preview and controls were visible. The separate co-op suite passed 110 of 111 checks. Its Badlands population scaling check failed because that zone has no extra population factor. No live multiplayer session was sampled.
