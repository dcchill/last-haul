# World prop review

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

13 December 2026. Open the [local gallery](index.html) in a browser. Search by kind or condition, for example `desk open`, `mod_cab`, `kit/` or `rust`. Select a tile for the full contact sheet. The [capture index](Review/views.csv) identifies each tile by its zero-based position, left to right and top to bottom.

## Construction and materials

The [revised Station 07 office](../Woodlands/station07/README.md) sets the standard. The shared desk has a wood top over a recessed metal support, flanged pulls on moving drawers and a clipped work slip. The locker has hinge barrels and a label surround. Chair casters have twin wheels. The revised workstation has individual keycaps. Vehicle tires have separate shoulders, tread grooves and turned normals. All use project-authored geometry and existing project materials. No new third-party assets were acquired.

The Blender rebuild covered all 237 indexed hard props. Triangle counts changed on 191. The kit build checked 198 project-authored props and changed triangle counts on 76. Eleven kept the compact construction to pass the existing geometry checks. Six other kit props use existing imports. The kit collision boxes, material names, surface metadata and moving part definitions match the previous indices. The 109 modular props reuse their original families, with revised hardware and finishes. High-density cabinets and cupboard benches use compact pulls.

The prop material table maps conventional surface names onto existing shared physical materials after variant construction. Separate objects use object projection. Merged furniture uses building-space placement with world projection. Screens, graphics and other unmapped surfaces keep their own shaders. The five UV imports retain authored maps and use filtered mipmaps. Damage that requires cutting geometry uses the drawn or Blender mesh with the shared finishes.

## Godot evidence

The gallery contains 1,661 unique views, including all 656 registry entries, indexed hard props, available opening poses, modular conditions and 204 kit props. The gallery also includes seven before and after pairs. The original and revised studio shots use the same camera rule and lighting at different output resolutions. Dusk, flashlight and five-metre fog shots are synthetic studio checks. The [approach](approach.jpg) and [entry](entered.jpg) are from a live Woodlands run. The player entered and stayed on the floor. The Everglades tool photographed 44 groups, including the [marina](gear.png) and [workshop](workshop.png). It logged navigation edge warnings and seven leaked texture RIDs on exit.

Godot 4.7.2, Vulkan Forward+, RTX 4090, 1920 by 1080 High, native render scale, VSync off. The Woodlands runner warmed each fixed view for 190 frames and timed 150 frames. These measurements were taken during the overhaul alongside other checks, before the last normal and street detail changes. They are not an isolated benchmark of the new props.

| View | Mean ms | p95 | p99 | Worst | CPU / GPU ms | Calls | Primitives | Video / texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Road | 4.38 | 6.27 | 8.05 | 11.64 | 2.07 / 1.47 | 1,507 | 2,475,268 | 498 / 353 |
| Office | 4.04 | 5.51 | 6.68 | 8.16 | 1.94 / 1.57 | 1,417 | 2,371,908 | 498 / 353 |
| Forest | 2.61 | 3.75 | 5.74 | 7.16 | 1.11 / 1.40 | 975 | 1,657,028 | 498 / 354 |

Startup took 7,943 ms in the fixed run and 3,782 ms in the live run. Cache state varied. Total source triangles rose from 213,001 to 341,791 for the hard prop library and from 130,983 to 141,415 for kit props. Actual frame cost depends on visible instances. The contact sheet counters include the studio, ground and shadows.

## Reproduction

The hard prop builder defaults to the active model index. Use an explicit selection to check a proposed addition before promotion. The kit command below selects only authored props and leaves building modules out. Run from the project root with Blender and Godot on the path.

```powershell
blender -b --factory-startup -P tools/props/blender/build_props.py -- --no-render
$kit = (Get-Content -Raw data/kit.json | ConvertFrom-Json).PSObject.Properties
$names = ($kit | Where-Object { $_.Value.path -like 'res://assets/realism_props/*' }).Name -join ','
blender -b --factory-startup -P tools/kit/blender/build.py -- --only $names
godot --headless --path . --import
godot --path . res://tools/props/review.tscn -- "$PWD/Documentation/Props/Review" all
godot --path . res://tools/props/review.tscn -- "$env:TEMP/props" --torch desk locker
godot --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES = 'props,modular_props,woodlands_features,distance_fade'
godot --headless --path . res://tests/test_runner.tscn
```

## Verification

All 369 scripts compiled. The final props, modular props, Woodlands features and distance fade run passed 52,858 checks. The previous tests inferred motion from an expanding bounding box. The updated checks also verify the translation of each sliding panel and the stationary vertices of its frame. No opening transforms changed.

The wider run before that test correction reported 57 failures in 69,611 checks. The baseline also had 57 failures in 69,407 checks. Four were the sliding-panel assertions. The other 53 concerned room layouts, map configuration, terrain overlap and two unrelated kit adaptations. Both runs logged a null transform in loot reachability. The wider group was not rerun after the final shading and test edits. The acquisition catalog check reported zero errors and ten warnings.

## Outstanding review

The [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md) remains open. Automated captures establish coverage. Individual visual approval, every map-specific placement, authored trim and decal atlases, every lighting and LOD transition, matched before and after GPU measurements, lower-end hardware and full raids remain unverified. Preserve existing map settings while reviewing these areas.
