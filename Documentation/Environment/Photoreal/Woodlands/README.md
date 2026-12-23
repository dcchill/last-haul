# Woodlands • cabins, cottages and town

Review the [new gameplay comparisons](Pass/index.html) and [regional work and limits](Pass/README.md). The owner accepted the [corrective trial](Recovery/README.md) for Woodlands. Expansion to other maps awaits a separate decision. For the rejected rollout, see the [Phase 2 comparison](Phase2/index.html), [source changes, tests and limits](Phase2/README.md) and [owner-approved benchmark](../../../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md#approved-visual-standard). The studies below record previous builds.

Study on bdd54b433b5373115221bba5dce3bdf185a764fe, 22 December 2026. Project architecture skill SHA-256 `8138e4f178604b2be2465cc20629e2a5d979253af31bb9a4e6af30d9d4595b0b`. Woodlands remains a deployable exploration area with four starts, no raid supplies and no extractions. The [zone](../../../../scripts/world/zone_woodlands.gd) constructs the [settlements](../../../../scripts/world/terrain/cove_settlements.gd). Each [lot](../../../../scripts/world/terrain/cove_building.gd) uses its title hash for dressing. Keep the standing structure and footprint in FIELD OS and its dormant table support. No new searches, items, maps or markers.

## Site brief

| Scene path under Settlements | Survey | Repair program |
| --- | --- | --- |
| Ridge Cabin | Floor at (−2640, 383.06, −2102), faces +Z. A 7 × 6 m cabin under conifers. Shrub over entry run, timber porch slab unsupported at edges, paper board behind table, featureless firebox. | Pack and dry gear by the entry. Make a compact heating and washing corner across the rear with natural task light. Support the deck on sloping ground and leave a worn gap through the ferns. |
| Hollow Cabin | Floor at (3318, 260.32, −656), faces −Z. An 8 × 6 m fishing cabin on open grassland. Same paper board, blank rear wall, bed isolated, tackle on the floor. | Retain wider dining window and separate fishing gear bench. Fit the wash station and a partly depleted stack of dry wood under the back eave. Keep the grassland open. |
| General Store, Cove Diner, Pharmacy, Sheriff | [Shelf label](before/general_store_stock.jpg), [empty menu](before/cove_diner_stock.jpg), [prescription counter](before/pharmacy_stock.jpg), [duplicate sheriff lettering](before/sheriff_sign.jpg), [feed advertisement](before/general_store_sign.jpg) | Replace category labels and repeated notices where stock or seating explains the use. Keep the pharmacy routing, evacuation notices, business names and faded agricultural advertisement. |

A 1.6 × 2.48 m rough opening accepts the existing open entry and ramp. One room, 2.85 m to the eave. Leave the centre route clear between the table and bed. A separate enclosed kitchen would cut the route and require a different room schedule. Instead cut the rear sash over a basin between the firebox and bed. Store firewood outside in a covered, ventilated rack clear of the meter. Keep the structural ridge along the original bearing walls. Ground and foliage use the existing DEM and plot reservations. Retain the separate Meadow Cabin weathering option, garages, gates, JCC positions and survey stations.

## Study material

Use the download’s `ARCHITECTURE_AND_PROPS.html` Ridge hearth and store questions as checks on [current play](before/), with `PHOTOGRAPHIC_REFERENCES.html` and its source CSV as photo studies. The earlier gallery and source manifest supply the cabin and siding studies below. No photograph is shipped.

| Reference in package or project | Observation to check |
| --- | --- |
| `prior_environment/references/photos/woodland_cabin.jpg`, `prior_environment/references/photos/dan_lawson_place.jpg` | Layered gable cladding, deep shade under the lower roof, separate fire flue, porch timber supported above damp ground. |
| `prior_environment/references/materials/WoodSiding008.jpg`, `photographs/woodlands/fort_ord_barracks.jpg` | Board edge catches sunlight. Narrow fasteners, overlap, returns and setbacks at openings separate similar tones. |
| `prior_environment/references/photos/home_kitchen.jpg`, `photographs/props/california_kitchen.jpg` and `photographs/props/manufactured_home_interior.jpg` | Light from the working window, handles forward of panels, food and dishes on supported surfaces, free aisle. |
| `photographs/props/bodie_store.jpg`, [Station 07](../../../Woodlands/station07/after-desk.jpg), [handled finishes](../../../Loot/wear/near-pair.jpg) | Cluster stock by use, preserve standing clearance, distinguish clean handholds, worn boards, dull paint and exposed hardware. |

## Valley extension

[Potter House](cottages_before/potter_house_room.jpg) at (3066, −577) and [Orchard Cottage](cottages_before/orchard_cottage_room.jpg) at (3125, −537) repeat the same board, closed hearth and unoccupied space. Use a side gable with sage or cream courses. Preserve the partition, bench and metal storage at Potter, separate the seedling table and bed at Orchard. Use the sheltered rear for garden stock at Orchard and a lower stack of fuel at Potter. The reference kitchen's window and covered work surfaces transfer to both. Keep the town path, existing trellis and pantry clear.

## Architecture • open

The four development properties are live. Their [frontage](../../../../scripts/world/terrain/cove_frontage.gd) cuts a glazed rear opening and routes to [the new construction](../../../../scripts/world/terrain/cove_cabin.gd). The earlier arbitrary paperwork disappears. Ceiling beams and the footprint stay in place. The porch opening remains usable. Rafters carry a standing seam canopy above the porch. Four braced uprights bear on post shoes and stone feet. Overlapping siding follows the rake cuts on each gable. A smaller roof at the back protects dry storage. The chimney now continues through its flashing from a recessed firebox up to a rain cap.

| Site | Before | Corrected | Check |
| --- | --- | --- | --- |
| Ridge | [entry](before/ridge_cabin_front.jpg) · [back](before/ridge_cabin_rear.jpg) · [room](before/ridge_cabin_room.jpg) | [entry](after/ridge_cabin_front.jpg) · [back](after/ridge_cabin_rear.jpg) · [room](after/ridge_cabin_room.jpg) | Cleared shrub, retained canopy shade. [Gable](after/ridge_cabin_oblique_clay.jpg) and [room](after/ridge_cabin_room_clay.jpg) stay legible in grey. |
| Hollow | [eave](before/hollow_cabin_oblique.jpg) · [back](before/hollow_cabin_rear.jpg) · [room](before/hollow_cabin_room.jpg) | [eave](after/hollow_cabin_oblique.jpg) · [back](after/hollow_cabin_rear.jpg) · [room](after/hollow_cabin_room.jpg) | Wider sash and partial stock. [Dusk](after/hollow_cabin_front_18.jpg) and [night](after/hollow_cabin_front_22.jpg) keep the entrance visible. |
| Potter | [side](cottages_before/potter_house_side.jpg) · [room](cottages_before/potter_house_room.jpg) | [side](cottages_after/potter_house_side.jpg) · [room](cottages_after/potter_house_room.jpg) | Trim, flue and courses follow the transposed gable. [Older shelving](cottages_after/potter_house_hearth.jpg) stays clear of the hearth. |
| Orchard | [back](cottages_before/orchard_cottage_rear.jpg) · [room](cottages_before/orchard_cottage_room.jpg) | [back](cottages_after/orchard_cottage_rear.jpg) · [room](cottages_after/orchard_cottage_room.jpg) | Rear potting bench, bedding turned across the wall, original trellis. [Clay](cottages_after/orchard_cottage_rear_clay.jpg) shows the work surface and shelf supports. |

The Ridge porch and sheltered storage now show plausible construction from the path. The close walls have cleaner lower courses and more regular corners than the cabin photographs. The roof repair panel, interior ceilings, uncurtained side windows and shared furniture remain repetitive across several homes. Bed alcoves at Potter and Orchard remain sparse. Additional material and placement work is needed for photographic parity. The sampled homes do not establish a pass for the rest of the settlement.

## Props and placemaking • open

| Design | Before | Corrected | Result and limits |
| --- | --- | --- | --- |
| Hearth | [Ridge](before/ridge_cabin_hearth.jpg) · [Hollow](before/hollow_cabin_hearth.jpg) | [Ridge](after/ridge_cabin_hearth.jpg) · [Hollow](after/hollow_cabin_hearth.jpg) | Raised split flags, blackened chamber, andirons, rounds, separate lintel bricks, mantel brackets and radio. More uniform masonry and weaker soot transitions than the photo study. |
| Wash station | [Ridge](before/ridge_cabin_work.jpg) · [Hollow](before/hollow_cabin_work.jpg) | [Ridge](after/ridge_cabin_work.jpg) · [Hollow](after/hollow_cabin_work.jpg) | Pressed rim, open bowl, strainer, bent trap, cross taps, drawer, dry shelves and rolled lids. The striped fabric hangs from rings. The corrected glass keeps exterior detail visible. Hand grips still show less wear than the kitchen studies. |
| Work variants | [Potter](cottages_before/potter_house_work.jpg) · [Orchard](cottages_before/orchard_cottage_work.jpg) | [Potter](cottages_after/potter_house_work.jpg) · [Orchard](cottages_after/orchard_cottage_work.jpg) | Pot stacks and mug at Potter. Trays, bottles and [covered storage](cottages_after/orchard_cottage_stock.jpg) at Orchard. The common sink still gives the two houses similar silhouettes indoors. |
| Retail | [store](before/general_store_stock.jpg) · [diner](before/cove_diner_stock.jpg) | [store](after/general_store_stock.jpg) · [diner](after/cove_diner_stock.jpg) | Bracketed stock and returned crates replace DRY GOODS. Curved coat hooks, a bag and repaired wainscot replace DAILY SPECIALS. The old lower retail shelves still have uniform cartons. |
| Lettering | [sheriff](before/sheriff_sign.jpg) · [pharmacy](before/pharmacy_stock.jpg) | [sheriff](after/sheriff_sign.jpg) · [pharmacy](after/pharmacy_stock.jpg) | Removed the duplicate sheriff mural. Kept the prescription counter and [local feed advertisement](after/general_store_sign.jpg). Exterior business names and existing HELIX narrative remain. |

The pieces are static world fittings. No inventory version, usable tap, working fire or new spawn is implied. Collision covers the counter, grate area, bunk panel, porch, glazing and rack. Small utensils remain decorative. The unchanged game stores a single dormant table fixture in each of these dwellings.

### Failed checks and repeat visits

* [The populated run](rejected/populated.jpg) interrupted the stationary survey. The comparison harness uses the existing population override for a repeatable art pass. Gameplay defaults stay intact. A full populated traversal under combat conditions remains open.
* [Early room](rejected/ridge_cabin_room.jpg) and [worktop](rejected/ridge_cabin_work.jpg) exposed bare glazing and repeated cookware. Added rings, folded cloth, a towel rail and localized belongings. [Retest](after/ridge_cabin_inside.jpg) shows their spacing from the controller.
* [Foliage crossed the bed](rejected/hollow_cabin_bed.jpg). Extended plot clearance and kept low growth beside the approach. [Repeat](after/hollow_cabin_bed.jpg) shows the exposed floor and a supported lantern.
* [Log ends](rejected/hollow_cabin_stock.jpg) carried side grain across their cuts. Rotated the existing valley mill end grain on separate UV discs. [Repeat](after/hollow_cabin_stock.jpg) shows the corrected crosscuts. Diameters still look too regular.
* [First diner](rejected/cove_diner_stock.jpg) left a bare wall behind a small bench. Added the dado, service light and bag. [Repeat](after/cove_diner_stock.jpg) still has plain stretches of plaster.

## Meadow Cabin • holdout correction

The independently selected [dining corner](rejected/meadow_cabin_inside_clear.jpg) and [reverse](rejected/meadow_cabin_inside_side.jpg) at (−2695.81, 224.70, 630.47) prompted a fifth repair. The ceiling light cast a sharp, oversize disc. An office chair squeezed past the four seats already at the table. The [old threshold](rejected/meadow_original_near.jpg) and [sleeping corner](rejected/meadow_original_interior.jpg) also exposed the one-room family's repeated notice board. The home kitchen photo and Station 07 work surface informed this return.

The 8 × 7 m sage cabin at (−2696, 628) now has an open firebox, rear wash station, small coffee maker, bed screen and an equipment bench for unpacking. Kept the folding chair at the workbench and removed the misplaced office chair. A softer pendant shadow and four short, inward-facing light cones approximate light through the existing door and three glazed openings. [The zone clock](../../../../scripts/world/zone_woodlands.gd) dims these with rain, dusk and darkness. This approximation uses direct lights and does not simulate multiple bounces. No scene-wide exposure change.

Meadow uses the opt-in Building weathering pilot. Preserve its sage and oak surface bindings. The changed shell required a [new bake](checks/peds_build.txt) with the original abandoned profile, seed 3117. The generated and published resources passed [render equivalence](checks/peds_identical.txt) and [1,224 PEDS checks](checks/peds_verify.txt). Reproduction uses the [PEDS workflow](../../../PEDS/README.md) with `res://tools/peds/generate.tscn -- woodlands`. Verify the generated pair before updating the publication. A rollback must restore both the previous shell and its paired resource and manifest, along with their original weathering captures and receipts.

The repeated [dining view](meadow/meadow_cabin_inside_clear.jpg) and [reverse](meadow/meadow_cabin_inside_side.jpg) show the table, hearth, threshold and window trim clearly. The opaque circle on the ceiling is gone. Eye, hour and field of view matched. One printed basis component differed by 0.000001 in each [measurement](checks/meadow_holdout.json). This short run used the same regional harness restricted to the Meadow station. Draws rose from 1,560 to 1,720 in the dining view and GPU time went from 2.74 to 3.09 ms. Wall time rose from 2.73 to 7.11 ms. Different streaming history limits those measurements.

[The first live walk](checks/reflection.txt) reached local z −1.22 m grounded, with four starts, zero exits and zero containers. It exposed a [strong pendant reflection](rejected/meadow_reflection.jpg) and the shared foot solver warning at the [controller arrival](rejected/meadow_cabin_inside.jpg). Removed specular contribution from those two local lamps. The repeat shows the view through the glass from the [worktop](meadow/meadow_cabin_work.jpg), [door](meadow/meadow_cabin_door.jpg) and [room](meadow/meadow_cabin_room.jpg). See also the [approach](meadow/meadow_cabin_approach.jpg), [grate](meadow/meadow_cabin_hearth.jpg), [return](meadow/meadow_cabin_reverse.jpg), [night](meadow/meadow_cabin_room_22.jpg) and [neutral geometry](meadow/meadow_cabin_room_clay.jpg). The final live comparison was stopped after the threshold frame to limit overlap with the regional run. The completed controller arrival above predates the specular adjustment.

[Weathering off](../../../PEDS/captures/woodlands/before_interior.jpg), [Low](../../../PEDS/captures/woodlands/low_interior.jpg) and [High](../../../PEDS/captures/woodlands/high_interior.jpg) use the exact published file, identical camera transforms, 10:00, 63° and High graphics. Both tiers installed 14 material bindings without warnings, and [rollback preserved gameplay state](checks/peds_capture.txt). The [publication audit](checks/peds_audit.txt) passed. The [strict performance gate](../../../PEDS/captures/regression.json) remains open for four of six Meadow comparisons. Low added 5.833 MiB of textures against a 5 MiB allowance across all three views. Approach draws rose by 18 on Low and 31 on High against allowances of 12 and 24. Two Low approach frames exceeded 16.67 ms. The final reflection checks shared the GPU with other map captures. The [earlier exclusive run](checks/peds_initial.txt) also exceeded these texture and draw allowances. Keep weathering opt-in.

## Pendant reflections • repeat at four homes

Native resolution review identified the same pair of bright reflections over all four other sinks. Extended the frosted shade treatment to the five houses with wash stations. The pendants still illuminate the surfaces and cast soft overhead shadows. Their direct specular contribution is disabled, reducing reflections on neighbouring hardware too. Window bounce remains confined to Meadow. Geometry, the weathering bundle and light settings in other buildings are unchanged.

| Site | Failed | Final | Evening | Night |
| --- | --- | --- | --- | --- |
| Ridge | [glass](rejected/ridge_cabin_work_glare.jpg) · [walk](rejected/ridge_cabin_inside_glare.jpg) | [glass](after/ridge_cabin_work.jpg) · [walk](after/ridge_cabin_inside.jpg) | [18:00](after/ridge_cabin_work_18.jpg) | [22:00](after/ridge_cabin_work_22.jpg) |
| Hollow | [glass](rejected/hollow_cabin_work_glare.jpg) · [walk](rejected/hollow_cabin_inside_glare.jpg) | [glass](after/hollow_cabin_work.jpg) · [walk](after/hollow_cabin_inside.jpg) | [18:00](after/hollow_cabin_work_18.jpg) | [22:00](after/hollow_cabin_work_22.jpg) |
| Potter | [glass](rejected/potter_house_work_glare.jpg) | [glass](cottages_after/potter_house_work.jpg) | [18:00](cottages_after/potter_house_work_18.jpg) | [22:00](cottages_after/potter_house_work_22.jpg) |
| Orchard | [glass](rejected/orchard_cottage_work_glare.jpg) | [glass](cottages_after/orchard_cottage_work.jpg) | [18:00](cottages_after/orchard_cottage_work_18.jpg) | [22:00](cottages_after/orchard_cottage_work_22.jpg) |

The paired glare spots disappeared at all four sites. As a check on visual inspection, the upper pane rectangle x = 799–1020, y = 99–300 contained [103 to 243 pixels](checks/glare.csv) with all three channels at least 224 in each failed morning image. It contained zero such pixels after correction. The [cabins](checks/lamps.txt) and [cottages](checks/cottage_lamps.txt) repeated all 61 fixed poses. The controller reached each worktop, stayed grounded and reported four starts, no extractions and no containers. The [targeted route tests](checks/lamp_checks.txt) passed 244 checks. At shutdown the final cottage process reported four leaked ObjectDB instances and two resources in use. That diagnostic remains unresolved. Earlier cottage runs exited without it.

## Reproduction and function

[Capture index](captures.csv) includes the original in-engine JPEGs and hashes. The 33 fixed poses at Ridge, Hollow and town and 28 valley poses matched exactly at the precision in the logs. Roof views are elevated diagnostics. The neutral grey override applies to the lot’s immediate geometry children. It leaves landscape, effects and lighting active. Hour suffixes 18 and 22 record alternate sun and lighting states. Cabin baselines use morning plus a separate [grey pass](checks/clay_before.txt). The two valley baselines include both alternate hours, after the first two cabins had already changed. These are incremental local comparisons. Shared environment work progressed concurrently.

The [harness](../../../../tools/maps/woodlands/review.gd) places the real player in the loaded exploration zone, uses 1.63 m comparison cameras at 80° and switches back to player view for the following ordered walks. The final two stations in each row are posed detail and return views. Each is a separate visit to the same lot.

| Property | Approach | Threshold | Controller inside | Detail | Exit direction |
| --- | --- | --- | --- | --- | --- |
| Ridge Cabin | [approach](after/ridge_cabin_approach.jpg) | [door](after/ridge_cabin_door.jpg) | [inside](after/ridge_cabin_inside.jpg) | [work](after/ridge_cabin_work.jpg) | [reverse](after/ridge_cabin_reverse.jpg) |
| Hollow Cabin | [approach](after/hollow_cabin_approach.jpg) | [door](after/hollow_cabin_door.jpg) | [inside](after/hollow_cabin_inside.jpg) | [work](after/hollow_cabin_work.jpg) | [reverse](after/hollow_cabin_reverse.jpg) |
| Potter House | [approach](cottages_after/potter_house_approach.jpg) | [door](cottages_after/potter_house_door.jpg) | [inside](cottages_after/potter_house_inside.jpg) | [work](cottages_after/potter_house_work.jpg) | [reverse](cottages_after/potter_house_reverse.jpg) |
| Orchard Cottage | [approach](cottages_after/orchard_cottage_approach.jpg) | [door](cottages_after/orchard_cottage_door.jpg) | [inside](cottages_after/orchard_cottage_inside.jpg) | [work](cottages_after/orchard_cottage_work.jpg) | [reverse](cottages_after/orchard_cottage_reverse.jpg) |

Run from the project root. A distinct save directory keeps this review separate from user saves.

```bash
mkdir -p "$PWD/.godot/woodlands-review"
for group in cabins cottages meadow
do
    extra=()
    if [ "$group" != cabins ]
    then
        extra=("$group")
    fi
    flatpak run --env=XDG_DATA_HOME="$PWD/.godot/woodlands-review/$group" \
        org.godotengine.Godot --path "$PWD" --display-driver x11 --position=-5000,-5000 \
        res://tools/maps/woodlands/review.tscn -- "$PWD/.godot/woodlands-review/$group" \
        1920x1080 live cabins static clay "${extra[@]}"
done
flatpak run --env=XDG_DATA_HOME="$PWD/.godot/woodlands-review/tests" \
    --env=LH_SUITES=woodlands_features --env=LH_TEST_TRACE=1 org.godotengine.Godot \
    --path "$PWD" --headless --fixed-fps 60 res://tests/test_runner.tscn
python tools/architecture/verify.py --phase2-from 0cb14b49
```

[Baseline](checks/basetest.txt) passed 413 checks. [Four homes](checks/final.txt) passed 450 checks. [Including Meadow](checks/meadow_tests.txt) passed 467 checks with zero assertion failures. These include a count of the daylight sources and a switch from 22:00 to 10:00. The [Woodlands suite](../../../../tests/test_woodlands_features.gd) exercises settlement routes, chart, station, school, backcountry, water, foliage and the PEDS pilot. The new checks cover glass, counter, masonry, storage collision, dormant table identity, inward and return travel at all five houses. The original four live arrivals were grounded and every run reported four starts, zero extractions and zero containers.

The Linux build lacked the latency upscaling and native scavenger libraries in both passes. The final headless run also logged a stale PID check in profile locking. The [trial](checks/trial.txt) and Ridge repeat produced a non-unit axis diagnostic at the shared player foot solver, `terrain_feet.gd:49`. It remains unresolved despite successful walking. The architecture verifier stopped on the missing `Documentation/Architecture/phase2/before/perimeter.json` at this review. The [central retest](../checks/architecture-retest.txt) passed with historical fixtures from Git.

## Cost and limits

Godot 4.7.2 Flathub, Vulkan Forward+, RTX 4090, 1920 × 1080, High, native scale, uncapped, seed 1 clear, 09:30. Each fixed view settled for 48 frames before 150 samples. Frame values below are milliseconds. Draw counts are the final sampled frame including world and HUD. The table compares the baselines with the final [cabin](checks/lamps.txt) and [cottage](checks/cottage_lamps.txt) lighting runs. Logs also include average FPS, CPU/GPU, p99, worst frame, primitives, video and texture monitors.

| View | Mean before → after | p95 before → after | Draws before → after | GPU before → after |
| --- | --- | --- | --- | --- |
| Ridge approach | 2.26 → 4.89 | 3.20 → 12.11 | 1787 → 1974 | 1.32 → 1.51 |
| Ridge room | 2.27 → 5.39 | 3.10 → 14.10 | 2255 → 2519 | 1.40 → 1.76 |
| Hollow approach | 2.58 → 2.64 | 3.68 → 3.88 | 1277 → 1370 | 0.93 → 1.13 |
| Hollow room | 2.22 → 2.57 | 3.18 → 3.43 | 1122 → 1189 | 0.97 → 1.24 |
| Potter approach | 3.09 → 3.08 | 4.28 → 4.23 | 1834 → 1925 | 0.92 → 1.02 |
| Potter room | 2.79 → 2.54 | 3.62 → 3.63 | 2031 → 2151 | 0.94 → 1.18 |
| Orchard approach | 2.68 → 2.41 | 3.88 → 3.53 | 1200 → 1313 | 0.92 → 1.04 |
| Orchard room | 2.01 → 2.07 | 2.73 → 2.85 | 1040 → 1146 | 0.95 → 1.21 |

The final lighting runs held the render lock, with headless tests active during part of the measurements. Load times were 4,847 and 6,817 ms. Video allocation reached 736 and 740 MiB. One Ridge room sample reached 17.823 ms. Other final dwelling samples stayed below 16.67 ms. The higher Ridge wall times warrant another run on idle hardware.

[Cabins before](checks/before.txt) and [before the reflection fix](checks/after.txt) loaded in 5363 and 6121 ms. The largest reported video allocation moved from 727 to 732 MiB. [Cottages before](checks/cottages_before.txt) and [before the reflection fix](checks/cottages_after.txt) loaded in 5374 and 7386 ms. Allocation moved from 736 to 739 MiB. Measured values include concurrent terrain and vegetation changes. Other Godot workloads ran during these tests. Potter’s exterior had 25 frames over 16.67 ms and a 47.516 ms maximum. A causal attribution to the new assets would require an isolated comparison. True peak host and GPU memory were unmeasured.

A [repeat with exclusive render access](checks/retest.txt) at identical fixed valley poses recorded Potter exterior mean 2.72 ms, p95 3.58 ms and maximum 4.199 ms. Potter room mean was 2.99 ms and p95 4.06 ms. Orchard exterior mean was 2.61 ms and p95 3.53 ms. Orchard room mean was 2.56 ms and p95 4.40 ms. All four property samples stayed below 16.67 ms. The deployment sample had a single 16.824 ms frame. The Potter hitch did not recur in that repeat.

## Source and reversibility

No imported photographs or new third-party assets. Existing regional boards, local triplanar finishes, valley end grain and the project’s realism props feed the same batched meshes, distance gates and collision system. New construction is original GDScript. The independent variation seed is the stable site title hash. Each launch reconstructs the five lots from their existing site IDs. To undo this package restore the local daylight hook in the Woodlands zone and the cabin, signage and conduit changes in [building](../../../../scripts/world/terrain/cove_building.gd), [frontage](../../../../scripts/world/terrain/cove_frontage.gd) and [yard](../../../../scripts/world/terrain/cove_yard.gd) to the revision above. Then remove the new cabin helper and UID, its fixture tests and the optional review branch. No saved-game migration is required.
