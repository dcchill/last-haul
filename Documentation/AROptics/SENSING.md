# Sentinel and Spectre sensing

[ARSensor](../../scripts/combat/ar_sensor.gd) serves the equipped [AR display](../../scripts/player/ar_display.gd). The display supplies the active camera, its projected aperture and the actual sight attachment. The sensor only runs while the sight is raised. It borrows the existing magnifier viewport when raised and creates no camera, AI service, background update or HUD of its own.

## Recognition rules

- Refresh the ten nearest candidates in and around the aperture at up to 10 Hz. Recheck visibility, projection, range and line of sight on every displayed frame. Discard previous contacts immediately on a camera change, death, weapon change, mode loss, power loss or release of aim.
- Use visible, instantiated player, scavenger and infected bodies, plus the SD-4, Rover, Turret and DeCay courier. A guest can use the host's existing presentation replicas. No new networking or NPC memory, hidden population, faction, health, loadout or threat feeds drive the sight.
- Test an animated torso or machine center. A visible hand alone cannot reveal a hidden body. Test world and door collision, then intervening ballistic hitboxes. The [lens shader](../../scripts/player/ar_lens.gdshader) also samples scene depth to reject nearer opaque dressing. Keep at most three contacts in the glass.
- Range is limited by the camera far plane, 90 m and the active fog density. Full outdoor night caps range at 20 m. The player's low-light state caps it at 18 m. Below 2.2% of the active viewport height, detail is insufficient for classification and the sight reports `UNKNOWN`. Below 0.9%, it drops the contact.
- Spectre requires a manual scan selection and a working scanner. Behind an eligible surface the additional limit is 32 m. A 640 ms pulse in each 820 ms period returns a coarse, drifting `UNVERIFIED` signature. Its displayed size and center are quantized. Its depth probe refers to the barrier. A directly visible target continues to use ordinary recognition.

## Barrier policy

A scan must cross exactly one eligible vertical box. The projected path through that box may be at most 170 mm. Reject terrain, thick geometry, missing material data, unsupported shapes, reinforced or protected assemblies, locked or keyed doors and any ancestry marked `ar_scan_protected`. Never advance the ray origin past the first obstruction. Recast the entire segment excluding that body and check sibling volumes separately when it shares its physics identifier.

| Game surface | Maximum declared thickness | Maximum narrow dimension | Maximum existing resistance |
| --- | ---: | ---: | ---: |
| Wood | 110 mm | 141 mm | 16 |
| Glass | 50 mm | 51 mm | 6 |
| Light metal | 40 mm | 61 mm | 15 |

Existing ballistic metadata is read only. A designated `ar_scan_panel` body or `ar_scan_material` shape can supply its measured thickness when ballistic values are absent. Tagged wood can declare up to 141 mm. A compound body must have an explicit designation, at most 128 shapes and one box per shape owner. All sibling volumes must miss the sight ray. Cache their local transforms for one sample only. Mark the individual pane on a mixed-material collider. Keep the original surface, bullet resistance, locks, dimensions and collision layers intact.

The first survey found no eligible paths in Woodlands, Whiteout or Badlands. The corrected sources tag [stall dividers](../../scripts/world/terrain/cove_grange.gd), [veranda screens](../../scripts/world/terrain/cove_residence.gd), [replaceable Whiteout glazing](../../scripts/world/whiteout/glazing.gd) and [River Bend residential and shop windows](../../scripts/world/badlands/bend_building.gd). The General Store and legacy Badlands districts were left unchanged. These tags make no change to appearance or placement.

## Reproduce the checks

Run from the imported project root with Godot 4.7.2 and the matching native AI library installed. The scenes use temporary profile names.

```sh
LH_SUITES=ar_sensor godot --headless --path . --audio-driver Dummy res://tests/test_runner.tscn
godot --headless --path . --audio-driver Dummy res://tools/weapons/ar_surface_audit.tscn
godot --headless --path . --audio-driver Dummy --fixed-fps 60 res://tools/weapons/ar_sensor_profile.tscn
```

The [sensor suite](../../tests/test_ar_sensor.gd) passed 139 checks. Tests cover real actors, foreground actors, hidden and destroyed units, fog and night, field of view, culling, ADS transition and release, loss of the fitted sight, power, mode changes, range, pulse gaps, projection, drift, mismatched surface metadata and overlapping barriers on both shared and separate colliders.

The [surface audit](../../tools/weapons/ar_surface_audit.gd) builds each registered map using the first raid roll. It casts a 2.8 m ray perpendicular to each candidate panel through its center. The counts below are unobstructed single-panel paths. The audit also runs a camera and Rover probe at one isolated example per available material and one blocked example per map. Each positive example must hide the Rover from Sentinel and return one uncertain Spectre contact. Both optics must reject the blocked example. The tool emits example positions and scene paths as JSON.

| Map | Seed | Wood | Glass | Positive example | Blocked example |
| --- | ---: | ---: | ---: | --- | --- |
| Perimeter | 3102334187 | 584 | 24 | Hospital wing and main building | Campus wall |
| Everglades | 2116878456 | 128 | 0 | Family cabin | Terrain bounds |
| Terminal | 2985368341 | 19 | 0 | Warehouse A | Quay |
| Eidolon | 1737729044 | 91 | 0 | Headquarters | Forest barrier |
| Woodlands | 1647517155 | 9 | 0 | Hay barn | Farmhouse fixture |
| Whiteout | 1038172208 | 0 | 595 | A01 glazing | A01 metal door |
| Badlands | 145389254 | 0 | 1227 | River Bend block 107 | Terrain wash |

All 15 paired probes passed. The survey measures geometry in the loaded scenes. It does not prove a player can reach every sampled eye position. An earlier near-range probe exposed excessive quantization in small apertures. Anchoring the grid to the aperture center and bounding its step to 12% of aperture height fixed the 20-pixel probe.

## Rendered crowd

The [crowd review](../../tools/weapons/ar_crowd_review.gd) stages one scavenger, 21 Runners and 11 Stalkers in a Woodlands raid. A scavenger and Runner stand 19 m ahead. The other 31 rigs flank them outside the aperture. Physics is paused on those bodies for matched comparisons. The pursuit benchmark below exercises moving enemies separately. The review uses a temporary wooden door as a test fixture and does not change a map or its population rules.

```sh
godot --path . --disable-vsync --audio-driver Dummy res://tools/weapons/ar_crowd_review.tscn -- /tmp/ar-road woodlands
godot --path . --disable-vsync --audio-driver Dummy res://tools/weapons/ar_crowd_review.tscn -- /tmp/ar-forest woodlands forest
```

Godot Forward+ rendered the following 1920 × 1080 views on an NVIDIA GeForce RTX 4090. The checkpoint and forest runs check the submitted contacts and count warm pixels in two upper label regions after drawing. The pixel check detects missing or persistent indicators. Reading the text and checking its placement requires looking at the frames.

| Sight | Checkpoint, clear | Checkpoint, covered | Forest, foliage in foreground |
| --- | --- | --- | --- |
| Sentinel | [Human and infected](Crowd/sentinel_crowd_visible.jpg) | [No marks](Crowd/sentinel_crowd_blocked.jpg) | [Runner only](Crowd/sentinel_forest.jpg) |
| Spectre, visible | [Human and infected](Crowd/spectre_crowd_visible.jpg) | [No marks](Crowd/spectre_crowd_blocked.jpg) | [Runner only](Crowd/spectre_forest.jpg) |

Spectre produced [two unverified signatures behind the door](Crowd/spectre_crowd_scan.jpg). The same view [cleared during the quiet interval](Crowd/spectre_crowd_quiet.jpg).

At the checkpoint both optics bracketed the two exposed actors. No indicators appeared over the flanking crowd. In the forest, both collision queries reached the scavenger, but nearer rendered foliage masked the left return. The right-hand Runner remained visible. The first forest fixture followed the camera down a steep slope, putting the door outside the vertical-panel rule. Setting the test door upright restored the expected scan without weakening the rule. Both six-frame checks then passed.

## Sensor CPU timing

The [profile scene](../../tools/weapons/ar_sensor_profile.gd) uses a Perimeter raid, the live Drifter manager, the pursuit benchmark platform, an equipped first-person sight and a moving group beginning 10 m away. Each trial records 240 calls after 60 warm-up ticks at a fixed 60 Hz. The last trial is a synthetic stress case with a pane and 95 sibling volumes sharing one static body. Each trial checks population conservation and requires actual returns.

Godot 4.7.2 stable Flathub on Linux, Intel Core i7-14700K. Values in microseconds per sensor call include candidate refreshes. Frames count samples with at least one return of the expected kind.

| Peak bodies | Sight and scene | Frames | Mean | Median | p95 | p99 | Maximum |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 32 | Sentinel, open | 210 | 101 | 80 | 185 | 296 | 2070 |
| 32 | Spectre, wood door | 186 | 133 | 120 | 231 | 310 | 569 |
| 256 | Sentinel, open | 177 | 146 | 102 | 394 | 678 | 796 |
| 256 | Spectre, wood door | 181 | 193 | 142 | 538 | 714 | 847 |
| 256 | Spectre, shared glass | 186 | 269 | 265 | 486 | 664 | 908 |

The 10 Hz candidate refresh keeps next-frame removal while bounding repeated group walks in a crowd. The shared-glass trial initially repeated every shape lookup per target. Reusing transforms within the current sample brought the median from 406 to 265 µs in these runs. Timing varies with scheduling and the exact moving bodies in the aperture. Other game builds were active on the host. These measurements cover the sensor CPU path only. They exclude lens drawing, GPU cost and end-to-end frame pacing.

## Open verification

The rendered foliage check covers one opaque depth sample. Particle smoke, transparent surfaces and whether a dark target is perceptible against a specific background remain dependent on lighting and depth behavior. This crowd harness covers direct ADS. It does not exercise live guest replication or magnified crowd views. The environment survey does not qualify any visual source family.

Linux startup reported the existing unsupported latency-upscaling extension. Everglades resolved two legacy scene UIDs by path. The pursuit benchmark reported existing navigation voxel and edge-merge warnings. The architecture checker could not find `Documentation/Architecture/phase2/before/perimeter.json`. On final retest, `python tools/architecture/verify.py --phase2-from 0cb14b49` supplied the missing historical evidence from Git in a temporary directory and passed all 528 coverage rows. This source check leaves regional visual acceptance with the environment review.
