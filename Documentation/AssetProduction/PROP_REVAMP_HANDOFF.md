# Prop overhaul handoff · 13 December 2026

Claude stopped during container review when the session hit its usage limit. The sample models had been approved and the request was to continue through the remaining props.

**99 of 262 baseline props are integrated (38%).** The [build results](../../tools/revamp/results.json), [generated props](../../assets/revamp/props/) and [runtime list](../../data/revamp_props.json) cover the same 99 names from the [baseline](../../tools/props/baseline.json). That leaves 163 without a revamp GLB, including the failed and unbuilt models below.

The revamp files were untracked at this checkpoint. Keep the local files when resuming. The existing edits to the bathroom cabinet, sink and bathtub under `assets/props/` use the older pipeline and are separate from this count.

## Integration and verification

[Props.entry](../../scripts/art/props.gd) selects [baked models](../../scripts/art/revamp_props.gd) for the listed kinds, including size variants and authored open poses. Damage and other procedural variants still use their previous geometry. The original collision boxes, surface metadata and movement definitions remain in use. The garbage pile, gurney, oxygen rack and wheelchair have visual transforms in the runtime list to fit their recorded bounds. Recheck these transforms after rebuilding. Add future models to the runtime list only after checking their generated files and poses.

Godot 4.7.2 rendered [all 99 base props](prop-revamp/grid.jpg). The [Woodlands test layout](../../tools/revamp/layouts/placed.json) places an open desk, locker and chair through the gameplay loader for review only. No map scenes changed. The following measurements are whole-frame counters at 1920 × 1080, Forward+, High on an RTX 4090.

| View | Original | Integrated | Draw calls | Rendered primitives |
| --- | --- | --- | --- | --- |
| Approach | [Before](prop-revamp/before-approach.jpg) | [After](prop-revamp/after-approach.jpg) | 1,419 → 1,392 | 2,302,742 → 2,358,341 |
| Close | [Before](prop-revamp/before-near.jpg) | [After](prop-revamp/after-near.jpg) | 1,464 → 1,437 | 2,405,096 → 2,460,695 |

The prop suite passed 38,401 checks, including UV channels, material bindings, bounds, collision, instancing and loot swaps. The wider layout, map scene and build run reproduced the same 14 room layout and 37 map scene failures with the revamp disabled. Both runs also hit a null access in the loot reachability test. Full loot reachability, frame times, low settings, packaged builds and individual placements across maps remain unverified. Combined moving meshes and resized copies lack the single-body imports' automatic LODs.

## Resume here

1. Finish reviewing the container sheets. Claude opened sheets 1–3 of 5. Check lettering, bag closures, dumpster corners and fit against the baseline. The local sheets and logs are in `%LOCALAPPDATA%\LastHaulRevamp\work` under `containers_*.jpg`, `medical_*.jpg`, `containers.log` and `medical.log`.
2. Fix the four failed [medical builds](../../tools/revamp/assets/medical.py). The other 13 of 17 produced GLBs. Check the log even if the background task reports success.
   - `patient_monitor`, `xray_unit` and `lab_bench` all fail in [dial_knob](../../tools/revamp/forge/parts.py#L124) when adding a tuple to a Blender Vector.
   - `decon_shower` passes `wear` through the [label helper](../../tools/revamp/forge/asset.py#L118) to `Asset.add()`, which rejects that keyword.
3. Retry those four, then build [workshop](../../tools/revamp/assets/workshop.py) (11 written, 0 generated) and [plant](../../tools/revamp/assets/plant.py) (15 written, 0 generated). Run these from the repo root in PowerShell, reviewing each batch before starting the next.

```powershell
py tools/revamp/make.py patient_monitor xray_unit lab_bench decon_shower --out medical_retry
py tools/revamp/make.py '@workshop' --out workshop
py tools/revamp/make.py '@plant' --out plant
```

4. Review size warnings in `dev_pct` and `spill_mm`. The privacy curtain is 14.5% short on the logged Y axis and the wheelchair extends 66 mm outside its recorded bounds. Compare the updated results against the baseline to identify remaining families.
5. Follow the [production standards](../README.md) and [revised Station 07 references](../Woodlands/station07/README.md). Verify placement, moving parts, collision and materials in Godot from the approach and closest playable view. Record captures and performance using the [quality checklist](QUALITY_CHECKLIST.md) before marking props complete.
