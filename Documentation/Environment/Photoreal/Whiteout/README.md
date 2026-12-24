# Borealis wet services

See the [23 December regional pass](Pass/README.md) for current buildings, terrain, comparisons and verification. The earlier review follows.

The single-player Whiteout raid loads [C04](../../../../scenes/maps/whiteout/buildings/c04.tscn) and [F06](../../../../scenes/maps/whiteout/buildings/f06.tscn) through [Whiteout](../../../../scripts/world/zone_whiteout.gd). The service annex sits at (−55, 150.12, −325) on the upper research cut, with the laundry on the lower housing terrace at (338, 10.12, 183). Investigation started on `bdd54b43` with the [architecture skill](../../../../.agents/skills/last-haul-architecture/SKILL.md) at SHA-256 `8138e4f178604b2be2465cc20629e2a5d979253af31bb9a4e6af30d9d4595b0b`.

## Survey and design

[The deck survey](../../../../data/terrain/whiteout_plans.json) sets the one-storey 4 m pitch and aligned 2 m end portals. Local +Z faces the main entrance in each sketch. Keep the through route clear for people, carts, doors, cameras and patrols. Sealed plant above is reached by maintenance crews in the history of the site. It has no accessible floor, stock or reward. No changes to the sector, security or archive system.

```
        C04 · 20 × 15 m                 F06 · 18 × 12 m
     service / extract canopy       soiled receiving canopy
   ┌──────────────┐  ┌───────────┐   ┌────────────┐  ┌───────────┐
   │ Dirty change │  │  Showers  │   │Soiled      │  │ Laundry   │
   └─────  ───────┘  └────  ─────┘   │intake      ┆  ┆           │
            2.8 m cross aisle        ├────────────┤  │           │
   ┌─────  ───────┐  ┌────  ─────┐   │Sorting     │  ├───────────┤
   │ Disposal     │  │ Clean     │   │            ┆  ┆ Clean     │
   │              │  │ change    │   │            │  │ issue     │
   └──────────────┘  └───────────┘   └────────────┘  └───────────┘
      research approach                   staff approach
```

The supplied inspection guide identified two useful tests. Check the downhill connection and transfer canopy of the annex. Follow the wet route from the change room through to a stall. The first in-engine sweep confirmed a duplicate room banner, idle apron corners and large volumes of empty wet work space. Both properties already have distinct exhaust stacks, real window reveals, drains, sheltered readers, operational lights and cabinet reservations. Replacing the shell or enclosing the entire covered walk would lose those relationships or move the security and thermal boundary. A partial wind screen carried by the existing outer canopy line leaves the user approaching from the centre and keeps the airlock in its original location.

The offline photo matrix in the package gives the original filenames, authors and licences in `photographs/SOURCES.csv`. Observations used for construction follow. No photograph or external model is part of the Godot assets.

| Study | Observed detail and application |
| --- | --- |
| `whiteout/mount_washington_rime_building.jpg`, `mount_washington_observatory_rime.jpg` and `mount_washington_rime_detail.jpg` | Windward edges retain accretions while other faces still show their stock and courses. Keep lower campus metalwork visible and use the operating ledge material where snow can settle. |
| `whiteout/waumbek_station_snow.jpg`, `alpine_cable_car_terminal.jpg` and `mount_washington_summit.jpg` | A sheltered transfer route needs a solid edge, steel picked up on bearings and an open working face. Preserve the larger exposed approach and distant skyline. |
| `props/hoover_dam_controls.jpg`, `california_gas_meters.jpg` and `hagley_lathe.jpg` | Separate painted housings, repeat unions on the same stock, route pipework to function, leave working clearance, polish contact surfaces and let recesses collect grime. |
| [Station 07 door](../../../Woodlands/station07/after-door.jpg), [desk](../../../Woodlands/station07/after-desk.jpg), [office](../../../Woodlands/station07/after-office.jpg), [equipment wear](../../../Loot/wear/near-pair.jpg) | Match the physical depth of fittings, shadows under the work surface, the scale of fasteners and the lower image's uneven wear. |

## Installation and matched review

[Camera manifest](capture_manifest.csv) · [source and instance counts](architecture_and_prop_rollout.csv) · [GA33–40](building_and_prop_checks.csv). Each pair uses the same world-space eye, target and field of view. The [review scene](../../../../tools/maps/whiteout/review.tscn) streams the actual procedural buildings. The four threshold stills are stations along a path. The elevated shots inspect fabric and connections. Neither substitutes for movement testing.

| Inspection | Original | Revision | Result |
| --- | --- | --- | --- |
| C04 structure | [Entrance](baseline/C04_street.jpg) · [neutral](old_clay/C04_wind.jpg) | [Entrance](revised/C04_street.jpg) · [neutral](clay/C04_wind.jpg) · [roof](revised/C04_quarter.jpg) · [service](revised/C04_return.jpg) | The research canopy now bears on an outer return. The split cap, base kerb and louvres close off the gust at the exposed end. The duct returns to the roof curb. The rear cage clears the elbows. |
| F06 structure | [Apron](baseline/F06_street.jpg) · [neutral](old_clay/F06_return.jpg) | [Apron](revised/F06_street.jpg) · [neutral](clay/F06_return.jpg) · [roof](revised/F06_quarter.jpg) · [rear](revised/F06_load.jpg) | Matching the shallower steel frame keeps the lower terrace distinct from the research cut. The return frames a receiving lane beside the intake window. Cart guards stop at every jamb. |
| C04 work areas | [Change](baseline/C04_dirty_change.jpg) · [bays](baseline/C04_showers.jpg) | [Aprons](revised/C04_dry.jpg) · [bays](revised/C04_showers.jpg) · [mixer](revised/C04_mix.jpg) · [scoops](revised/C04_scoops.jpg) | Removed the second hand basin. Repositioned the bench and added a separate utility rinse station with a slotted cradle, trapped waste, valve, gauge, hose reel and docked lance. Hooks carry shaped aprons below the shelf. |
| F06 work areas | [Washers](baseline/F06_control.jpg) · [sink](baseline/F06_sink.jpg) | [Washers](revised/F06_control.jpg) · [sink](revised/F06_sink.jpg) · [packing](revised/F06_iron.jpg) · [load](revised/F06_cage.jpg) | Six machine fronts have recessed gaskets, curved glazing, hinges, bridged grips and calibrated selectors. The two packing tables have clips, count sheets and pens. The mixer also fits the intake chase. The yellow lane stays visible to the left of the receiving cart. |
| Ordinary reuse | [Dormitory](old_parts/F01_stall_02.jpg) · [clinic](old_parts/F04_stall_00.jpg) | [Dormitory](parts/F01_stall_02.jpg) · [clinic](parts/F04_stall_00.jpg) · [underground](parts/B2-10_stall_03.jpg) | Replaced seven rectangular bars with a continuous two-sided pleated sheet. Checked all [32 placements](parts/) at the runner and drain. The same curtain folds remain conspicuous in adjacent stalls. |

The [service builder](../../../../scripts/world/whiteout/service_buildings.gd) constructs both screens, collision, shovels and cages. Enamel and blue fluted panels take the exposed weather. The plinth retains a tapered bank outside. D grips and polished wear strips face the user. The rear carts carry three and six returned rolls on slatted decks with crossed restraints. [Furnishing](../../../../scripts/world/whiteout/fitout.gd) reserves the new footprint. [Fixture geometry](../../../../scripts/world/whiteout/room_fixtures.gd), [supports and light](../../../../scripts/world/whiteout/finishes.gd) and [room dressing](../../../../scripts/world/whiteout/outfit.gd) build at runtime. These additions are fixed environmental equipment. Existing loot containers, lights, reservations, power circuits and movable doors keep their production behavior. No inventory meshes or rewards changed.

### Rejected iterations

* [C04](trial/C04_street.jpg) and [F06](trial/F06_street.jpg) had ice competing with the narrower entrance IDs. Restrict the [fascia exception](../../../../scripts/world/whiteout/fabrication.gd) to the two gates. Both revised street views above retain the route and access markers. Remove duplicate interior banners at C04 and keep the room numbers, safety markings, phone and reader.
* [A second sink](trial2/C04_showers.jpg) still competed with the rinse trough. The [wall beside the rack](trial2/C04_dirty_change.jpg) gave little indication of the contaminated side. Move the picking bench into the vacated position, retain the vanity, and hang the working aprons. Revisit [the work surface](revised/C04_mix.jpg) and [the dirty return](revised/C04_dirty_change.jpg).
* [The first F06 load](trial3/F06_cage.jpg) broke through its orange restraint. Shorten the rolls and put the second strap outboard on separate clips. [Recheck the nearest face](revised/F06_cage.jpg) and [the lighter load](revised/C04_cage.jpg).
* [Five new exterior probes](clearance.txt) assumed an extension of the finished floor behind F06. The terrain rises above that plane. Sample the surveyed grade at the same horizontal coordinates and apply existing sloping-ground capsule clearance. [Alternate roll](clearance2.txt) and [live retest](postflight.txt) both pass all 5,867 checks.

## Gameplay and state checks

* [Original](preflight.txt) and [current](postflight.txt) roll 13 ran 886 local routes, 15 tile snaps, four actor routes, 106 shaft segments, 857 room centres, 1,006 openings and 124 flights. Added 70 physical checks at service approaches and work stations. [Fixture checks](fixtures.txt) include dimensions, triangle counts and material bindings. The Whiteout suite recorded 2,644 checks with zero assertion failures.
* [Eight room round trips before](paths_before.txt) and [after](paths.txt) cover 86.38 m in 1,816 ticks with player movement from the room approaches. The traversal harness protects the player and positions them between routes. Both audits completed 330 timed searches and reopens with 574 stacks, 26 initially empty and zero locked. C04 retained one clean locker stack and F06 retained three shelf stacks.
* [Facility commissioning](commission.txt) exercised weather rolls, pane loss, sector incidents, access recovery and ten archive stages. [Departures](departures.txt) tested all five exits with cancellation, credentials and service availability. A [separate haul](haul.txt) carried a stabilizer from a cabinet to Lower Mountain Road in 137.62 seconds.
* Day, dusk and night compare the stable seed with an emergency raid disabling A, C, F and G. The [powered rinse light](lit/night/C04_mix.jpg) goes [dark on emergency](outage/night/C04_mix.jpg). [F06 access](outage/night/F06_walk_1.jpg) retains a dim emergency path. The dark fascia is difficult to read from the apron. The state captures precede only the rear restraint correction.
* In the accelerated 10 Hz [original](bands_before.txt) and [revised endurance](bands_final.txt) trials the untreated player died at 1,656 seconds. The diagnostic recorded HELIX infection. Both missed the duration and MIA assertions. With death disabled explicitly for a [clock-only check](clock.txt), the simulation reached MIA at 3,000.1 seconds, advanced 4.994 world hours, covered all five weather bands, accumulated 0.097–1.0 snow cover and issued 31 announcements. This leaves a full unaided survival playthrough open.

## Render cost

[Baseline](baseline.txt) and [revision](revised.txt) used Godot 4.7.2 Forward+ Vulkan, RTX 4090, 1920 × 1080 High 100%, VSync off, grade snap, camera FOV 80°, 90 settled frames and 150 timed frames per sample. Time values are milliseconds. The FPS overlay can include startup and capture stalls. Use the logged samples. Scene load measured 6,483 → 6,504 ms. Maximum sampled video memory changed from 1,325 to 1,329 MiB and sampled texture memory from 940 to 939 MiB. These observations include simultaneous regional work and CPU contention from other tests. No production frame-rate trend or full peak allocation was established.

| Camera | Mean | p95 | p99 | CPU | GPU | Draw calls | Primitives |
| --- | --- | --- | --- | --- | --- | --- | --- |
| C04 oblique | 1.35 → 1.42 | 1.68 → 1.87 | 1.86 → 2.64 | .78 → .83 | .90 → .90 | 1083 → 1133 | 1406789 → 1652521 |
| F06 front | 1.62 → 1.38 | 2.24 → 1.69 | 2.54 → 2.49 | .74 → .82 | 1.38 → .99 | 859 → 928 | 2028365 → 2598699 |
| F06 threshold | 1.40 → 1.44 | 1.75 → 1.73 | 1.82 → 2.60 | .79 → .86 | 1.03 → .98 | 1008 → 1074 | 1965211 → 2500013 |
| F06 laundry | 1.39 → 1.48 | 1.78 → 2.02 | 2.25 → 2.35 | .80 → .89 | 1.05 → 1.06 | 1115 → 1182 | 2379984 → 2895286 |

## Reproduction and open review

From the repository root, launch Godot 4.7.2 with a fresh data directory. The review scene redirects its profile and rebuilds the production zone. Keep a separate output folder for each pass. The same camera harness can target revision `bdd54b43` by carrying over only the review and camera scripts. Extra rear details and neutral originals used that checkout. The standard elevation pass saves 46 frames. Add `clay quick` for the eight envelope overrides or `fittings quick` for 32 stall views and four repeated close-ups. Add `wet_light quick` for the three stable lighting states and `live emergency` for an emergency roll.

```bash
export XDG_DATA_HOME="$(mktemp -d)"
godot --path "$PWD" --disable-vsync --resolution 1920x1080 res://tools/maps/whiteout/review.tscn -- "$XDG_DATA_HOME/day" architecture service wet_sites
godot --path "$PWD" --headless --fixed-fps 60 res://tools/maps/whiteout/review.tscn -- "$XDG_DATA_HOME/test" live layouts access props routes shafts room_walk roll=13
godot --path "$PWD" --headless --fixed-fps 60 res://tools/maps/whiteout/review.tscn -- "$XDG_DATA_HOME/searches" live wet_walk search_all roll=13
godot --path "$PWD" --headless --fixed-fps 10 res://tools/maps/whiteout/review.tscn -- "$XDG_DATA_HOME/weather" endurance protected_clock
```

The [materials audit](materials.txt) reported seven failures among 26,325 checks. The Redline cap, wrap and gloves lack sewing and wear assets. Rook ammunition lacks a wear assignment. The Linux runs log missing native scavenger and latency extensions, existing navigation edge warnings and occasional Jolt job pressure. Both installations ran the Whiteout scene despite these diagnostics.

The photographic acceptance gate stays open. At C04 the stronger edge and visible mechanical connections improve V1 and V8. The open apron still lacks the depth and broken wind crust at Waumbek. At F06 the route and warm roof light remain legible on emergency power, but snow partly buries a rear caster and the tray and washer fronts show repeated wear. V2–V4 and V9 need another pass on contact staining, local compression, gasket reflections and light around small fittings. V5 and V6 benefit from the separated transfer functions and visible cold-weather gear. Disposal storage and the adjacent open yard remain sparse. The V7 checks cover movement and interactions in isolated single-player runs. Long uninterrupted video, human adversaries, populated combat, co-op, low-spec hardware, B04 approach, B1-01 freight repetition and the remaining facility buildings remain outside this local review.
