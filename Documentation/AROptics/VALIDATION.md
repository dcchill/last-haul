# AR optics validation record

2026-12-23 · Godot 4.7.2 stable, Linux, Forward+ Vulkan, GeForce RTX 4090, Intel Core i7-14700K. The test profiles used separate user directories. Native AI was built locally from project sources. On Linux, follow the [native build instructions](../../native/SConstruct) to provide the editor library before running raids. The temporary Linux test library is outside the deliverables. The optional Windows latency and upscaling extension has no Linux build here. Upscaling was off for the regional runs.

## Art, fit and function

The Windows export preset includes the attribution ledger alongside the main menu credit. Windows packaging has not been exercised. The acquisition catalog check returned no errors and 16 warnings on older assets. See [license and change history](../../assets/weapons/attachments/optics/CREDITS.md). Inspected the source in Blender MCP and first evaluated the compact assembly in Godot. A surviving real product mark was removed before the second assembly. The first material pass failed checks for packed surfaces. Both final units use aligned 1,024 px base color, normal and packed material maps with mipmaps. The rerun passed all 4,118 weapon checks.

| Check | Result |
| --- | --- |
| Export from packed sources | One mesh and five surfaces per unit. Matching marker sidecars, triangle counts and six embedded map hashes per unit after an isolated Blender rebake. The four smaller renders were pixel-identical. The 320 px renders differed by at most one 8-bit channel value. |
| Handling and fit | Common rail origin and 45.4 mm optical axis, no per-weapon scale. The final [MCX](Views/mcx_sentinel.jpg) and [B-13 mounted AK](Views/ak47_spectre.jpg) illustrate the two housings. Retested the P and M reach against the larger side cover. |
| Catalog | Regeneration into a temporary file matched all 84 attachment definitions. Preserved existing AK-105 compatibility and stock restrictions in the generator. The independent compatibility fixture covers 24 weapon definitions, including the unsupported hosts. |
| Assembly | 23,858 assemblies and 40,640 refits matched. The 3,964 additional assembly rows and 6,680 additional refits all contain an AR sight. Existing assembly keys and refits stayed intact. Four unrelated floating point dimensions changed by less than 1e-14 m in the Linux ledger. No reference thresholds changed. |
| Direct rail | 560 captured positions across 19 compatible weapons, zero measured gap at either AR foot, zero geometry warnings. Partner measurements stayed at or below 0.5 mm. Manual review sampled views from each host. Unreviewed individual image decisions remain open in the shared scale ledger. |
| First person | 2,324 rendered ADS checks, 1,162 per sight, no flags. Includes 1,016 direct views and 1,308 paired views across the three supported magnifiers, alternate hosts, risers and legal stops. |
| Third person | 314 automatic first-person handoffs and releases, no flags. The test asserts camera ownership, display shutdown and viewport suspension on release. |
| Functional | 933 checks across display, sensing, equipment and economy passed. Also exercised the [two-player settlement](Equipment/README.md), [scarcity simulation](ECONOMY.md), [surface probes and moving infected](SENSING.md) separately. Counts overlap. |

The [per-weapon matrix](compatibility.csv) records both optics, each partner, measured gaps and center sampling. The maximum 10.41 px offset is the physical aperture center during sway. It does not measure where a round lands. The test also checked for visible reticle pixels within a 29 × 29 center region at 1024 × 576. [Projection tests](../../tests/test_ar_display.gd) compare the direct reticle ray and paired camera axis to the weapon's actual aim vector after a slew.

## Gameplay evidence

The [raid harness](../../tools/weapons/ar_review.gd) produced 186 full-resolution frames over four passes. A temporary SD-4 and an upright door provided a repeatable sight line. The [crowd harness](../../tools/weapons/ar_crowd_review.gd) added two six-frame sequences with 32 infected rigs and a scavenger. These fixtures do not change production populations or placements. The captures below are native frames. The compass, health and light notices are ordinary game HUD elements.

| Test | Matched views |
| --- | --- |
| Same targets, Woodlands | [Visible human and runner](Crowd/sentinel_crowd_visible.jpg) · [Sentinel blocked](Crowd/sentinel_crowd_blocked.jpg) · [Spectre blocked](Crowd/spectre_crowd_blocked.jpg) · [Scan](Crowd/spectre_crowd_scan.jpg) · [Pulse gap](Crowd/spectre_crowd_quiet.jpg) |
| Vegetation, rain and fog | [Leaves masking the human](Crowd/sentinel_forest.jpg) · [Machine](Views/sentinel_visible.jpg) · [Uncertain return](Views/spectre_scan.jpg) · [Darkness](Views/sentinel_night.jpg) · [Torch](Views/sentinel_torch.jpg) |
| Whiteout and artificial light | [Snow at 3×](Views/sentinel_zoom.jpg) · [B2 Research](Views/sentinel_interior.jpg) · [Lamp](Views/spectre_lamp.jpg) · [Moving and turning](Views/spectre_stride.jpg) · [Recoil response](Views/spectre_recoil.jpg) |
| Badlands dust front | [Daylight](Views/sentinel_day.jpg) · [Hip](Views/spectre_hip.jpg) · [Paired glass](Views/spectre_zoom.jpg) · [Night](Views/spectre_night.jpg) |
| Power | [Press](Views/spectre_press.jpg) · [Northline](Views/sentinel_boot.jpg) · [Eidolon](Views/spectre_boot.jpg) · [Low](Views/sentinel_low.jpg) · [Off](Views/sentinel_off.jpg) · [Depleted](Views/sentinel_flat.jpg) |
| Scope and camera | [Magnified scan](Views/spectre_zoom_scan.jpg) · [Basic mode](Views/spectre_zoom_basic.jpg) · [Third person](Views/spectre_chase.jpg) · [Raising](Views/spectre_raising.jpg) · [First-person handoff](Views/spectre_handoff.jpg) · [Released](Views/spectre_back.jpg) |

The first close scan cut off UNVERIFIED and crossed the battery strip. Capping the signature footprint, reserving the strip and shifting the text kept both visible. Bright snow washed out the magnified labels. A narrow attenuating edge around the strokes improved contrast without obscuring the scene. The grid framing was widened after the taller scanner touched the tile edge. Inspect now uses a dedicated Cycles render.

## Measured cost

[Raw frame samples by pass](performance.csv) summarize 15 batches of 150 drawn frames on the same Woodlands road. The scene held 33 staged bodies still for matched visible geometry at 1920 × 1080, High, VSync off. Each batch warmed for 80 frames after equipping. Three passes alternated conventional, Sentinel, Spectre in scan, Sentinel and conventional. No additional magnifier viewport was running. The p95 column averages the batch percentiles.

| Sight | Batches | Mean frame ms | Mean p95 ms | Render CPU ms | GPU ms | Draw calls |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Compact holographic | 6 | 5.51 | 6.40 | 1.46 | 5.39 | 2,211 |
| Sentinel | 6 | 5.70 | 7.13 | 1.53 | 5.44 | 2,214 |
| Spectre scan | 3 | 5.61 | 6.99 | 1.47 | 5.47 | 2,214 |

Mean frame time rose about 0.19 ms and 0.10 ms respectively. All 2,250 measured frames were under 16.67 ms. The initial forest run saw total texture use rise from 929 to 1,002 MiB as both sights and surrounding resources were cached. It stayed level between warmed crowd passes. Other tasks were active on the machine, so the differences include scheduling and scene variance. A separate [256-body CPU run](SENSING.md) exercised moving infected and eligible barriers. Neither test predicts performance on lower-spec GPUs.

## Repeat and investigate

Use isolated user data, the project's native AI library and an imported project. Use a separate output directory for each invocation. The following examples use a shell from the repository root.

```sh
job="$(mktemp -d)"
export XDG_DATA_HOME="$job/profile"
python tools/assets/check_catalog.py
python tools/weapons/audit_art.py
python tools/architecture/verify.py --phase2-from 0cb14b49
LH_SUITES=ar_display,ar_sensor,ar_equipment,ar_economy godot --headless --path . res://tests/test_runner.tscn
mkdir "$job/scale"
godot --headless --path . res://tools/weapons/scale/studio.tscn -- "$job/scale"
godot --headless --path . res://tools/weapons/attachments/fit_review.tscn -- "$job/scale" --scale --stops --finishes --cycles
python tools/weapons/scale/verify.py --job "$job/scale" --full
godot --path . res://tools/weapons/attachments/fit_review.tscn -- "$job/fit" --scale --cycles --capture --stops --only part_ar_sentinel part_ar_spectre
export LH_ADS_OPTICS=part_ar_sentinel,part_ar_spectre
LH_ADS_STOPS=all godot --path . res://tools/weapons/attachments/ads_review.tscn -- "$job/first" rifle_mcx studio motion
LH_ADS_CHASE=1 godot --path . res://tools/weapons/attachments/ads_review.tscn -- "$job/chase" rifle_mcx studio motion
godot --path . res://tools/weapons/ar_review.tscn -- "$job/walk" woodlands chase
godot --path . res://tools/weapons/ar_review.tscn -- "$job/storm" woodlands rain
godot --path . res://tools/weapons/ar_review.tscn -- "$job/snow" whiteout
godot --path . res://tools/weapons/ar_review.tscn -- "$job/dust" badlands
godot --path . res://tools/weapons/ar_crowd_review.tscn -- "$job/crowd" woodlands bench
```

### Remaining limits

- The broad run had 12 failures in 97,936 checks. All were missing existing weapon reliability profiles. The material review had seven failures in 26,325 checks on Redline cap, wrap, gloves and Rook ammunition. Isolated tests using scripts and data from `44f92dde` with the same imported assets reproduced both exact failure lists. The AR changes leave those unrelated data sets alone.
- The plain architecture command is missing archived Phase 2 files. The supported Git fallback passed 528 rows with live files taking precedence. The separate historical attachment audit cannot load `Documentation/AssetProduction/Equipment/Attachments/before.csv`. The matching scale check, regenerated catalog and gameplay captures are independent of this missing archive.
- Off-screen runs occasionally reported a mouse grab warning. Some broad suites and map shutdowns reported resource or navigation warnings. A verbose Badlands retest identified open field wind still fading when the capture process exited. Stopping ambience on harness shutdown cleared that warning in a repeat of all 42 Badlands frames. Dedicated AR checks had no script errors. Listen to the cues on physical audio equipment and test high-latency guest play, particle smoke, near-black backgrounds and lower-spec hardware before release.
- Scarcity is a starting balance based on simulated opportunities. Real extraction rates, spending, repair demand and the subjective value of carrying either sight require longer campaign play.
