# Last Haul · Regional field review

The [Phase 1 General Store comparison](../Market/index.html) supersedes the store images below for current review. The owner approved the [benchmark](../Market/README.md). Earlier reviews remain historical evidence.

**The owner rejected [Woodlands Phase 2](Woodlands/Phase2/README.md). The owner accepted the [local corrective trial](Woodlands/Recovery/README.md) for Woodlands. The owner approved the [Woodlands pass](Woodlands/Pass/README.md) as the regional standard and authorized Badlands.** Earlier photographic acceptance and the other regions remain open. Start with the [offline comparison viewer](index.html), [deployments and walks](routes.html), [iteration notes](REVIEW.md) and [120 gate decisions](compliance.csv). The viewer opens each original image directly. If the photograph is absent, select the extracted Last_Haul_Photorealistic_Map_Art_Direction folder. No photographs were imported into the game.

The [Woodlands fidelity review](Woodlands/Fidelity/index.html) contains the current redeveloped map’s 445 native views, including 197 matched comparisons, the property and regional-road surveys, and the [validation record](Woodlands/Fidelity/validation.md). The new direction is open for owner review.

Review the current [River Bend comparison](Badlands/Pass/index.html) and [field record](Badlands/Pass/README.md) for Badlands. Owner review is open.

Open the [Everglades and Whiteout comparison](Passes/index.html) for 28 matched cameras and the [verification record](Passes/README.md) for remaining checks. The [Blackwater](Everglades/Pass/README.md) and [Borealis](Whiteout/Pass/README.md) records cover buildings, grounds, interiors, controls and open checks. The [seating and tables](Furniture.md) have a separate installation record. Owner review remains open.

## Earlier property results

| Area | Building work and second installation | Props and second installation | Test and remaining risk |
| --- | --- | --- | --- |
| [Badlands](Badlands/README.md) | [Mercy](index.html#badlands/property/150_front) and [Haven](index.html#badlands/property/214_side) ([street](index.html#badlands/property/214_front)) received suspended shades, framed openings and revised service areas. The residential and commercial pass corrected court shade, landings and business signs. | [Pass seating](index.html#badlands/property/150_pass), [second dining room](index.html#badlands/property/214_dining), gas meters and the sink divider. | [Walk and transfers](Badlands/checks.txt). V8 remains open at road edges and repeated storefronts. V9 remains open for retail stock, shared patterns and wear. |
| [Woodlands](Woodlands/README.md) | [Ridge](index.html#woodlands/property/ridge_cabin_front) and [Hollow](index.html#woodlands/property/hollow_cabin_rear) gained porch, gable and service work. Five homes and three town properties changed. | [Ridge preparation](index.html#woodlands/property/ridge_cabin_work), [Hollow wash station](index.html#woodlands/property/hollow_cabin_work), dry fuel, hearths and shop work. | [Meadow walk](Woodlands/checks/meadow_walk.txt). V8 remains open for repeated roof repairs and the wider town. V9 remains open for wear, spare bedrooms and shop stock. |
| [Whiteout](Whiteout/README.md) | [C04](index.html#whiteout/property/C04_street) and [F06](index.html#whiteout/property/F06_street) received sheltered returns and wet-service changes. | [Scrub bench](index.html#whiteout/property/C04_mix), [laundry service](index.html#whiteout/property/F06_sink) and 32 shared showers. | [Walk and extraction](Whiteout/haul.txt). V8 remains open for contact snow, rime and wider facility review. V9 remains open for repeated finishes and service equipment. |

The [rollout](rollout.csv) maps 102 changed properties to individual proof, including 86 in River Bend, eight in the Cove and eight in Borealis. The [528-entry deployment ledger](../../Architecture/coverage.csv) preserves earlier work and includes six additional daylight comparisons. See [all 560 survey sectors](sectors.csv) and [their coverage limits](SECTORS.md). Camera origins occupy 44 sectors in the main set. These counts measure different things. They cannot certify complete visual coverage.

## Audit and inputs

Baseline **bdd54b433b5373115221bba5dce3bdf185a764fe** on 22 December 2026. A separate copy retained the original production files and imported resources. The comparison harness was applied to both copies. The original project settings and player shader UID changes present at intake belong to the working checkout. The deployment owner is [Raid](../../../scripts/raid/raid.gd). The permanent [regional instructions](../STANDARD.md) complement the project standards.

* [River Bend](../../../scripts/world/badlands/river_raid.gd) is a raid. The street plan, navigation, bridges, vehicle routes and road grades remain in place. [Wash production](../../../tools/maps/badlands/washes.py) uses additional seed 84891. The [decode check](checks/decode.txt) confirms identical manifest, trail mask and collision mesh blocks. Visual instances grew from 20,593 to 202,978 including 46,889 stones. The bake grew by 5,395,166 bytes compressed. [Clearances and recomputation](checks/washes.txt) include road, lots, insertion, return, trail and power line checks.
* [Woodlands](../../../scripts/world/zone_woodlands.gd) remains exploration only. Its four starts, absence of active loot and lack of exits are intentional. [DEM streaming](../../../scripts/world/terrain/dem_terrain.gd) now uses [Woodlands foliage](../../../scripts/world/terrain/cove_woodlot.gd). The earlier plant library remains available for protected dependencies. [Meadow weathering](../../../addons/peds/published/woodlands.res.json) uses the existing recipe and a new receiver bake.
* [Whiteout](../../../scripts/world/zone_whiteout.gd) remains a timed raid. Local shading samples the current thermal front and snow distribution. The large outcrop and tree placement stream retains its own seed. New loose debris and shoots use a separate per-tile seed. No change to thermal, traction, weather probability, credentials, security or lift logic.
* [Regional light](../../../scripts/world/regional_atmosphere.gd) is selected only by River Bend and the Cove. Clear exterior fill moved from 0.405 to 0.46 and 0.89 to 1.03 respectively. Cove key moved from 3.28 to 3.24. The regional sky reduces the regular cirrus pattern. The clear Borealis look opens the cloud gaps and changes solar energy with live cover. No global graphics preset was edited.
* The [input register](references.csv) lists every one of the 149 supplied files with SHA-256, plus four manifest-only references. There are 33 primary photographs and 79 earlier images. Earlier game captures establish questions to retest. Material previews identify surface types. The two illustrated guides, controlling goal, PEDS and atmosphere specifications, older appendices, templates and skill files informed this review. The original video and external articles were not used as visual proof. The [material register](textures.csv) and [assembly notes](REVIEW.md) record the local bindings.

## Repeat the checks

Use Godot 4.7.2 with a separate test profile. Run one renderer at a time. Start from the repository root. The scene writes to the directory passed after the argument separator. Use an empty output folder for each series.

```bash
out="$(mktemp -d)"
export XDG_DATA_HOME="$out/profile"
scene=res://tools/environment/regional.tscn
for region in badlands woodlands whiteout
do
  godot --path "$PWD" --resolution 1920x1080 --disable-vsync --audio-driver Dummy "$scene" -- "$out/after/$region" "$region" states diagnostic
  godot --path "$PWD" --resolution 1920x1080 --disable-vsync --audio-driver Dummy --fixed-fps 60 "$scene" -- "$out/walk/$region" "$region" high walk
  godot --path "$PWD" --resolution 1920x1080 --disable-vsync "$scene" -- "$out/loading/$region" "$region" high walk loading
  godot --path "$PWD" --resolution 1920x1080 --disable-vsync "$scene" -- "$out/live/$region" "$region" loading live
done
godot --path "$PWD" --resolution 1920x1080 --disable-vsync "$scene" -- "$out/support/woodlands" woodlands select support diagnostic vault forest road office
godot --path "$PWD" --resolution 1920x1080 --disable-vsync "$scene" -- "$out/support/badlands" badlands select support diagnostic command channel highway lounge
godot --path "$PWD" --resolution 1920x1080 --disable-vsync "$scene" -- "$out/support/whiteout" whiteout select support diagnostic valley staff mess ice icebank north south east
godot --path "$PWD" --resolution 1920x1080 --disable-vsync "$scene" -- "$out/profile/whiteout" whiteout
godot --path "$PWD" --headless res://tools/environment/rock_review.tscn
python tools/environment/regional_audit.py --sources "$HOME/Downloads/Last_Haul_Photorealistic_Map_Art_Direction"
python tools/environment/regional_coverage.py --check
python tools/maps/badlands/washes.py --verify
python tools/architecture/verify.py --phase2-from 0cb14b49
```

The [capture script](../../../tools/environment/regional.gd) uses the actual deployed Raid and a fixed comparison camera. For a baseline copy the review scene and script into the original checkout and omit `diagnostic` on the main series only. Use the support commands unchanged. Keep the old folder as `before` or `before_support`. The audit's optional `--write` regenerates the CSVs and viewer data after replacing reviewed evidence. Only supply `--sources` when the study folder is available.

The [comparison index](comparison.csv) joins 15 fixed stations, eight sampled stations with side views and three additional weather/time sets per map. Four strata draw two unique stations each, using Godot RNG seed 714023. The pool and original selections are preserved in each manifest. No difficult side view was removed. [Sample findings](holdouts.csv) distinguish the original failed draws from corrective retests. The samples draw from the existing station pool. They are not a uniform random survey of traversable positions.

The [test record](CHECKS.md) covers graphics, protected zones, failures, timing and capture limits. For rollback restore the changed zone sources, shaders and associated tests from the recorded baseline as a unit. Keep the River Bend wash generator and its gzip paired. Keep Meadow's geometry, weathering resource and JSON together. Detach the new local helpers only once those call sites are restored. No save migration, external service or new third-party asset is required.
