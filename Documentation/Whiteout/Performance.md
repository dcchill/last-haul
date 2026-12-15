# Whiteout · Freight lift and H05 review

14 December 2026 · [Production journal and commands](Production.md) · [Access](Access.md) · [Measurements](validation/lift14/render.txt) · [Route checks](validation/lift14/tests.txt)

| Before | Revision 14 |
| --- | --- |
| ![D01 approach](validation/lift14/before-landing.jpg) | ![Freight 02, shutter retracted](validation/lift14/landing.jpg) |
| ![Call point](validation/lift14/before-call.jpg) | ![Switch and conduit at arm's length](validation/lift14/call.jpg) |
| ![Original car](validation/lift14/before-cabin.jpg) | ![Pallet buffers, rails and liner](validation/lift14/cabin.jpg) |
| ![Original switches](validation/lift14/before-panel.jpg) | ![Selected floor and transfer restriction](validation/lift14/panel.jpg) |
| ![Gamma rack ends](validation/lift14/before-gamma.jpg) | ![Overhead coolant connections](validation/lift14/gamma.jpg) |

[Night](validation/lift14/night.jpg) · [Out of service](validation/lift14/outage.jpg) · [B3 arrival from the player's camera](validation/lift14/arrival.jpg) · [Gamma racks](validation/lift14/gamma.jpg)

## What changed

The freight lift previously used a camera update to prepare another floor. A call to B3 hid D01 before the gates closed. The next camera update could discard the newly built destination. Powered deployments now prepare the sectors within sight of the car once. These sectors remain resident but follow normal camera visibility. Other underground shells still stream. The disabled profile skips this preparation.

The landing readout names the destination during travel and the current floor on arrival. The selected switches turn amber in transit, green on arrival and red when service is unavailable. A slatted shutter winds into the header. The moving collision, opening width, obstruction check and interaction volumes are unchanged. The [trim](../../scripts/world/whiteout/lift_trim.gd) uses existing object-space metals, rubber and lamps. The [Station 07 doorway](../Woodlands/station07/after-door.jpg) and [locker hardware](../Woodlands/station07/after-lockers.jpg) informed the folded panels, bolted carriers, conduit clamps, worn grip sections and transfer notice. No external assets were added.

Whiteout now uses the existing [navigation tile index](../../scripts/raid/raid_routes.gd) for local actor queries, with full-map fallback for a stale index, missing snap or long detour. The [compute halls](../../scripts/world/whiteout/services.gd) instance a shared rack chassis per sector. Status lights keep their row patterns and each row keeps its original solid. The orange supply and dark return connect to the two overhead mains through collars and elbows. At 4K the Gamma view changed from 261 to 273 calls and 1,072,722 to 1,250,130 primitives. Mean frame time changed from 1.78 to 1.82 ms. Instancing avoids rebuilding the chassis for each cabinet.

## Timings

Godot 4.7.2 stable, Vulkan Forward+, RTX 4090, High, native resolution, uncapped, VSync off. The [review scene](../../tools/maps/whiteout/review.gd) rolls seed 13, enables post effects and disables grain, dithering, scanlines, sharpening and retro modes. The fixed cameras use a 65° field of view, 90 settling frames and 150 timed frames. CPU and GPU counters measure viewport rendering. Frame intervals include simulation. Counters are in milliseconds except where indicated.

### Populated 3840 × 2160 deployment

Both runs included 15 humans and 70 infected, live weather and a forced working lift. The harness placed the invulnerable player in the car, requested B3, timed the entire ride including the request, then moved the player to the B2 junction. The transfer includes the discontinuity. The next 150 frames sampled 37 active infected. The original fixed frame limit could expire before a fast machine reached B3, so both runs use a 45-second timeout.

| Sample | Mean | p95 | p99 | Worst |
| --- | ---: | ---: | ---: | ---: |
| Descent before | 80.96 | 254.06 | 438.74 | 657.18 |
| Tile index alone | 7.12 | 10.31 | 20.50 | 281.90 |
| Descent revised | 6.58 | 9.82 | 11.97 | 16.09 |
| B2 transfer before | 41.97 | 178.40 | 298.14 | 327.49 |
| B2 transfer revised | 7.00 | 10.45 | 15.36 | 18.53 |
| B2 populated before | 31.63 | 99.47 | 140.35 | 203.28 |
| B2 populated revised | 6.77 | 10.34 | 13.59 | 15.21 |

The request took 546.90 ms before and 2.50 ms after. The revised raid reached insertion in 8.28 s. Its player stayed within 0.9 mm of the car at sampled render frames. The same B3 landing instance was hidden at departure and visible with fittings at arrival. At B2 the engine reported 1,592 → 1,630 MiB graphics memory and 1,253 MiB textures in both runs. An earlier revised ride before the shutter correction peaked at 50.13 ms. Host load, cache state and live encounters vary. A consistent 16.67 ms budget remains unproven.

### Fixed 1920 × 1080 D01 views

| View | Mean | p95 | p99 | Worst | CPU / GPU | Calls | Primitives |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Landing before | 1.60 | 2.13 | 2.63 | 3.02 | 0.98 / 1.04 | 1,254 | 2,400,173 |
| Landing revised | 2.47 | 3.27 | 3.35 | 3.38 | 1.02 / 2.27 | 1,248 | 2,406,537 |
| Cabin before | 1.58 | 1.75 | 1.85 | 1.96 | 1.03 / 1.43 | 1,228 | 2,368,883 |
| Cabin revised | 1.63 | 2.14 | 2.34 | 2.39 | 1.00 / 1.04 | 1,234 | 2,375,385 |
| Panel before | 1.52 | 1.76 | 1.83 | 1.84 | 0.99 / 1.31 | 1,147 | 2,360,871 |
| Panel revised | 1.56 | 2.05 | 2.88 | 3.24 | 0.96 / 1.01 | 1,147 | 2,366,357 |

The fixed scene took 5.26 → 6.21 s to build. Graphics memory rose from 1,142 to 1,154 MiB, textures held at 867 MiB. The [full counters](validation/lift14/render.txt) also include 4K exterior, interior, night, heavy snow and storm settings. These weather views prescribe haze and accumulation. They do not exercise a populated storm through the deadline.

## H05 control centre

| Aligned opening before lighting | Finished stair |
| --- | --- |
| ![Approach](validation/lift14/unlit-stair.jpg) | ![Route to monitoring and telemetry](validation/lift14/stair.jpg) |
| ![Return flight](validation/lift14/unlit-return.jpg) | ![Upper landing and guard](validation/lift14/return.jpg) |

[Upper floor](validation/lift14/upper.jpg) · [Night](validation/lift14/return-night.jpg)

The player walked from inside the west entrance to the upper corridor. This was a separate start from the 616 m D01–B3–E02 route. Both walks use movement input. The navigation bake includes the new guard and uses revision 14. Earlier failures and current results are in the [route checks](validation/lift14/tests.txt). Godot still reports navigation edge merges during synchronization. A headless run also reported a Jolt job queue warning.

The tests passed 106 shaft segments, 886 local routes, 60 surface routes and 5,797 clearance samples. The tile check compared 15 snaps against the full map and exercised four actor routes. Four lift trips and an occupied sill check passed. In a separate populated raid the player walked 360 m, searched the G02 inspection cabinet and extracted with the drive via Lower Mountain Road. That test issues nearby interactions directly. The 421-script compilation and 1,806 checks across Whiteout, map availability, Woodlands features, FIELD OS and DPM passed. The asset catalog reported zero errors and 11 warnings.

## Review limits

The [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md) applies to the photographed areas. Construction, route visibility, scale and cohesion passed the sampled views. Material variation remains limited on the shutter and large concrete surfaces. The disabled call point is dark at night, though its status text and lamp remain visible. Flashlight-only, post effects off, all transition angles, lower-end GPUs, extended play and release export remain unverified.

| Grounded realism | Silhouette | Material quality | Surface detail | Lighting compatibility | Scale | Cohesion | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 2 | 2 | 1 | 2 | 1 | 2 | 2 | 1 |
