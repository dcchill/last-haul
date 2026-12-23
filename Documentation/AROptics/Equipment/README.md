# Using and servicing the two sights

The [attachment](../../../scripts/inventory/ar_optic.gd) holds its own charge, optical condition, power switch and display settings. Two units of the same model can have different settings. A new unit starts in visible recognition with automatic brightness. Inspect the loose part to see its current controls, compatibility and service needs.

| Default input | Action while holding the weapon |
| --- | --- |
| O | Toggle power. The Northline startup takes 0.45 seconds and the Eidolon startup takes 0.62 seconds. |
| N | Cycle modes. Sentinel offers basic holographic and visible recognition. Spectre adds manual scan after recognition. |
| Semicolon | Cycle ring, dot and chevron. |
| Apostrophe | Cycle red, green, amber and white. |
| Minus and equals | Lower or raise brightness through eight levels. Either key selects manual brightness. |
| Left bracket | Toggle automatic brightness. |
| Right bracket | Toggle classification labels. |

The [weapon controls](../../../scripts/player/ar_display.gd) use the existing input settings. Power and mode use the support hand. Opening a menu or sprinting interrupts the reach. The basic mode switches off recognition. Only the Spectre hardware permits scanning. Switching weapons, detaching, powering off and settling a raid clear an active scan. Aiming again does not restart a powered unit.

The audible click, relay, confirmation and fault cues use [credited CC0 recordings](../../../assets/audio/CREDITS.md) through the existing SFX bus. The short chirp changes pitch on startup, shutdown, low charge and scan selection. Recognition results are silent.

## Power and wear

The held weapon accounts for elapsed real seconds, including time out of ADS. Charge stays fixed in storage and when powered off. Basic mode halves recognition draw. A low warning sounds once at 10% and the indicator turns amber. Depletion leaves the sight attached with its markings off. Recharging a switched-off sight leaves the switch off.

| Continuous operation at full condition | Fresh pack | Used over 30 minutes | Used over 50 minutes |
| --- | ---: | ---: | ---: |
| Sentinel recognition | 8 hours | 6.25% | 10.42% |
| Spectre recognition | 6 hours | 8.33% | 13.89% |
| Spectre scan | 45 minutes | 66.67% | Empty at 45 minutes |

The time references are the [baseline infection progression](../../../scripts/core/infection.gd) and the [Whiteout deadline](../../../scripts/world/whiteout/manifest.gd). These are continuous-use calculations. Starting charge and condition on recovered units vary. A full healthy Spectre can run recognition for 45 minutes and scan for five minutes on about 24% of its pack. Continuous scanning would exhaust it before the Whiteout deadline.

Each shot removes 0.014 percentage points of condition. An impact removes 0.18 points per damage point, doubled for a fall. Below 75% condition every percentage point lost below that threshold raises the draw by 1% of the healthy rate. Scan drops out below 50% condition. Recognition drops out below 25%. At zero condition the electronics fail.

## At the workbench

Use Weapon Maintenance in the quarters. The basic bench services sights on equipped weapons. The improved bench also accepts stashed weapons and loose sights in the stash. The sealed pack charges in place. Ordinary batteries and thermal service kits cannot replenish or repair these optics.

| Service in scrip | Sentinel | Spectre |
| --- | ---: | ---: |
| Full charge from empty | 350 | 1,500 |
| Minimum repair | 950 | 5,700 |
| Repair from zero condition | 11,000 | 57,000 |

Prices scale with missing charge or condition and round up to whole scrip. Spectre repairs below 50% also consume one [Eidolon photonic processor](../../../data/loot_tables.json) from the stash. The bench verifies ownership, range, the current price, available funds and the component before charging. A failed write restores the component, balance and service history. Repair and recharge are separate transactions. [Market pricing](../ECONOMY.md) accounts for both wear and missing charge.

## Godot evidence

These captures use test profiles with known equipment and prices. The panels and models are the in-game versions. Green on a selected part is the rail editor's existing placement highlight.

| Check | Evidence |
| --- | --- |
| Grid icon, manufacturer, worn value, charge and condition | [Sentinel](sentinel_stash.jpg) and [Spectre](spectre_stash.jpg) |
| Exact mounted and loose units in Modify | [Sentinel mounted, Spectre loose](sentinel_modify.jpg) |
| Review actual stock or refuse an unavailable order | [Owned Sentinel](sentinel_order.jpg) and [unavailable Spectre](spectre_preview.jpg) |
| Improved bench and equipped weapon service | [Stashed Sentinel](sentinel_service.jpg) and [Spectre processor and repair confirmation](spectre_service.jpg) |
| Persistent bunker display and guest view | [Sentinel on the service rifle](sentinel_case.jpg) |

The first pass exposed a clipped rail caption and a soft enlarged inspection icon. The caption now fits and wraps. Inspection uses 320 × 320 renders, with the existing 96 × 96 list images and 76 × 36 grid assets retained. Rechecked in Godot 4.7.2 Forward+ on a GeForce RTX 4090 at 1600 × 900. The bench, Modify and Gunsmith checks also passed at 1024 × 600 and 1920 × 900.

The [display tests](../../../tests/test_ar_display.gd) passed 170 checks under Vulkan. They exercise remappable controls, grip recovery, interrupted input, a second unit of the same model, collimation after camera and gun movement, third-person handoff, fixed 3× projection, flip transitions and power loss. Together with [equipment tests](../../../tests/test_ar_equipment.gd), the headless run passed 439 checks. The broader equipment, service history, field case, inventory, profile, weapon parts, attachments and audio run passed 84,884 checks. Counts overlap. The service and field case fixtures now use the current M16 service rifle in place of the retired carbine, retaining barrel coverage and testing guest ownership of an installed optic.

Two local [co-op peers](../../../tests/coop/peer.gd) deployed into Everglades, extracted and reopened their separate profiles. The host verified the guest's scan, color change, label toggle and drain. The host's powered-off Sentinel retained 72% charge. The guest's Spectre fell from 72% to 71.4593%, kept color and label settings and returned to recognition. Both retained 81% condition. The owner receives charge, condition, mode and power through the existing vitals channel. Sensor results stay local.

| Local comparison | Without AR | With AR |
| --- | ---: | ---: |
| Host replication median / p95 / p99, 441 samples | 0.163 / 0.306 / 0.391 ms | 0.198 / 0.348 / 0.425 ms |
| Host ticks over 40 ms | 1 | 1 |
| Field case close view median / p95, 90 frames | 4.152 / 4.650 ms | 4.229 / 4.835 ms |
| Field case draw calls / primitives | 962 / 384,882 | 967 / 392,021 |
| Field case reported video memory | 1,092.9 MiB | 1,126.2 MiB |

These are short local samples. The field case comparison used identical M16 builds with and without the Sentinel. Both field case capture runs reported seven texture RIDs still allocated at renderer shutdown. The dedicated display run did not report a leak. This Linux installation reports the missing latency-upscaling extension at startup. The two peer scenes ran directly with separate user directories because the Windows runner treats that startup diagnostic as a failure. Audio checks covered cue routing, timing and repeats with a dummy output driver. Listening balance, long-term battery use and high-latency co-op remain playtest items.

## Repeat the checks

Run from the imported project root with isolated test profiles. The visual tests write captures when their destination directory exists.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
LH_SUITES=ar_display,ar_equipment godot --headless --path . res://tests/test_runner.tscn
mkdir -p "$XDG_DATA_HOME/images"
LH_AR_STATION="$XDG_DATA_HOME/images" LH_SUITES=ar_equipment,ar_display godot --resolution 1600x900 --path . res://tests/test_runner.tscn
LH_CASE_CAPTURE="$XDG_DATA_HOME/images" LH_SUITES=field_case LH_TESTS=field_case_hub godot --resolution 1600x900 --path . res://tests/test_runner.tscn
```

For the co-op check, set `LH_COOP_AR=1` and run `python tests/coop/run.py 2 --raid` with the supported Windows console executable. To run the scenes directly, use separate profile directories and the same open loopback port. Launch `res://tests/coop/peer.tscn -- host 2 PORT raid`, wait for `COOP_LISTENING` and launch the guest with `-- guest 2 PORT raid`. Both logs should contain `COOP_AR` and a passing `COOP_RESULT`.
