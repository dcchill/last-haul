# Blackwater Everglades visual review

See the [23 December regional pass](../Environment/Photoreal/Everglades/Pass/README.md) for current buildings, terrain, comparisons and verification. The earlier review follows.

The [waterfront follow-up](marine/README.md) covers the replacement boats, fishing gear, shore vegetation, palm trunks and beach edges. Its [interactive gallery](marine/index.html) and [frame data](marine/frames.csv) supersede the earlier results below for those assets.

13 December 2026 · Godot 4.7.2 · [Art direction](../ArtDirection/LAST_HAUL_ART_BIBLE.md) · [Woodlands](../Woodlands/README.md) · [Station 07](../Woodlands/station07/README.md)

Both sets of captures include the [shared prop overhaul](../AssetProduction/PROP_REVAMP_HANDOFF.md). The comparison isolates the changes to Everglades. The review raid used **81 of the 99 finished prop types across 726 placements**, counting the baked materials on both individual meshes and MultiMeshes. The other 18 types remain available through the same loader. Existing furniture and loot positions determine which types appear.

## Player-height comparisons

Use the [interactive comparison](compare.html) to slide between versions or open any frame for the 1920 × 1080 capture. Cameras are 1.65 m above the local origin with a 65° field of view.

| Location | Earlier map | Revised map | Check |
|---|---|---|---|
| Southwest grove | [Before](before/grove.jpg) | [After](after/grove.jpg) | Frond silhouettes, bark and broken shade |
| Highway | [Before](before/highway.jpg) | [After](after/highway.jpg) | Verge transition and long sightlines |
| Footbridge | [Before](before/bridge.jpg) | [After](after/bridge.jpg) | Bank, ripples and approach |
| Railing | [Before](before/rail.jpg) | [After](after/rail.jpg) | Ring joins, line and timber |
| Airboat landing | [Before](before/landing.jpg) | [After](after/landing.jpg) | Dock hardware and clear extraction markings |
| Marina | [Before](before/marina.jpg) | [After](after/marina.jpg) | Porch entrance and weathered boards |
| Harbor notices | [Before](before/notices.jpg) | [After](after/notices.jpg) | Paper, fixtures and lettering |
| Ranger station | [Before](before/ranger.jpg) | [After](after/ranger.jpg) | HELIX aid point and approach |
| Store | [Before](before/store.jpg) | [After](after/store.jpg) | Aisles and stock |
| Marina office | [Before](before/office.jpg) | [After](after/office.jpg) | Work area and light falloff |
| Dispatch desk | [Before](before/desk.jpg) | [After](after/desk.jpg) | Radio, lead, log, lamp and mug |

Additional checks cover [the bridge at dusk](conditions/dusk.jpg), [the desk at night](conditions/night.jpg), [the grove in rain on Low](conditions/low-rain.jpg) and [the marina in fog with post effects off](conditions/fog.jpg).

## Implementation

The [zone](../../scripts/world/zone_everglades.gd) owns the daylight, twilight and haze changes. The [terrain layer](../../scripts/world/terrain/blackwater.gd) combines mapped earth, leaf litter and grass, damp edges, water ripples and weathered road and deck surfaces. The [canopy](../../scripts/world/terrain/blackwater_trees.gd) adds palm fronds and wetland foliage to existing trees. Distant silhouettes are retained. Ground cover uses 266,772 placements across 1,432 tile and mesh combinations. Visibility distance scales with the shadow setting at deployment.

[Room and waterfront details](../../scripts/world/terrain/blackwater_rooms.gd) use furniture and structure anchors. Separate tabletop meshes keep the radio and paperwork in place when a searchable desk opens. The marina tracks berths and the aid post tracks patient transfers. New dressing has no colliders. No changes were made to the routes, encounters, loot tables or navigation bake. Materials reuse the [terrain library](../../assets/terrain/cove/CREDITS.md) and [existing material families](../../assets/materials/CREDITS.md).

## Performance

[Frame data for all 11 pairs](frames.csv) includes wall-clock median, p95, p99 and worst frame times, mean viewport GPU and CPU times, frame counters and reported graphics memory. Each view warmed for 70 frames and measured 100. Tests used Vulkan Forward+, RTX 4090, native 1080p, High, post effects on, retro filters off, no frame cap or VSync, seed 3, southwest grove insertion, airboat available, clear at 09:30.

| View | Draws before → after | Primitives before → after | p95 ms before → after |
|---|---:|---:|---:|
| Grove | 2,036 → 2,205 | 3,507,787 → 4,342,163 | 24.84 → 15.81 |
| Bridge | 1,307 → 1,456 | 1,674,684 → 2,016,400 | 15.44 → 17.34 |
| Office | 1,064 → 1,164 | 985,816 → 1,050,416 | 7.11 → 5.54 |

Raid startup took 10.67 s before and 11.14 s after in this pair. Peak sampled graphics memory rose by 33.5 MiB. Revised medians ranged from 3.47 to 13.73 ms. The highway (29.35 ms) and bridge (17.34 ms) exceeded the 16.67 ms frame budget at p95. Startup and frame timings vary with asynchronous work. These short, fixed-camera runs do not establish a speedup or sustained 60 FPS.

## Verification and limits

The [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md) review covered the pictured approaches and close views. Import and compilation passed for 374 scripts. The catalog check returned zero errors and ten existing review warnings. The [Everglades suite](../../tests/test_everglades.gd) checks the ground cover, collision exclusion, marina chair and searchable desk alongside the existing gameplay checks. One run passed all 464 checks before the final ring and dusk adjustments. Repeat runs intermittently stalled or reported incomplete navigation at spawn, crossings and exits. The earlier map reproduced those navigation failures. Navigation remains an open verification issue.

| Grounded realism | Silhouette | Materials | Surface detail | Lighting | Scale | Cohesion | Performance |
|---|---|---|---|---|---|---|---|
| 2 | 2 | 2 | 1 | 2 | 2 | 2 | 1 |

The score applies to the sampled views. Other interiors and long-range foliage still need close inspection during traversal. Full HUD and combat playthroughs, every weather combination, packaged builds, 4K and the lower [target hardware tiers](../ArtDirection/PERFORMANCE_STANDARDS.md#targets) remain unverified.

## Reproduce

Run the [review scene](../../tools/maps/everglades/review.gd) with a rendering device and a fresh absolute output directory. Append `quick` for four views, one of `rain`, `fog`, `dusk` or `night` for conditions, and optionally `low` or `no_fx`. The supplied before images preserve the earlier map.

```powershell
godot --path . res://tools/maps/everglades/review.tscn -- "$env:TEMP/blackwater-day"
godot --path . res://tools/maps/everglades/review.tscn -- "$env:TEMP/blackwater-rain" quick rain low
```

After changing roads, building footprints or channels, regenerate [cover.res](../../scenes/maps/everglades/meshes/cover.res) with the [cover baker](../../tools/maps/everglades/bake_cover.gd) and inspect the road margins, entrances and landing again.

```powershell
godot --headless --path . res://tools/maps/everglades/bake_cover.tscn
```
