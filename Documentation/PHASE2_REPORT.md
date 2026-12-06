# Phase 2 completion report

> Written under version 2 of the art direction. Its phase numbers, budgets and decision list are superseded by the [transition plan](ART_DIRECTION_MIGRATION_PLAN.md); its results and measurements stand.

Material library and modular asset prototypes for Enhanced Stylized Realism. Completed 2026-12-05 on branch `art/enhanced-realism`. No existing map, asset, material key or setting was replaced.

![Laboratory test room](Phase2/lab.jpg)

## Summary

The material library, a prototype architecture kit, ten props and a scripted Blender to Godot workflow work in Godot. Four test rooms assemble from the kit at both storey heights. **Nothing is placed in a map yet**, nothing was measured on target hardware, and parts of the quality checklist are still open (see [Not done](#not-done-and-limitations)).

## Deliverables

| Deliverable | Result | Where |
|---|---|---|
| PBR material library | 10 families, 6 variants, tinted colours; world, object and UV projection | [Material standards, sections 10–11](ArtDirection/MATERIAL_STANDARDS.md#10-the-library-as-built-phase-2) |
| Modular kit | 98 modules, 12–1,004 triangles (average 200), at most 3 material slots | [Architecture kit, section 9](ModularSystems/ARCHITECTURE_KIT.md#9-the-prototype-kit-phase-2) |
| Test rooms | Laboratory, T corridor, office with windows, plant room (at 30°), each at 3.34 and 4.24 clear | `tools/realism/kit_rooms.gd` |
| Props | 10: four original, six adapted from Poly Haven (CC0) | Table below |
| Workflow | Download, adapt or model, export, import, validate, review | [Asset pipeline, commands](AssetProduction/ASSET_PIPELINE.md#commands-built-in-phase-2) |
| Catalog | Updated with acquisitions, compared alternatives and new candidates. 129 rows, 0 errors, 2 warnings that predate Phase 2 | [Catalog](AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) |
| Performance evaluation | Measured; one standards correction (reflection probe memory) | [Performance standards, section 8](ArtDirection/PERFORMANCE_STANDARDS.md#8-phase-2-measurements) |

## Props

![Props with a 1.75 m reference](Phase2/props.jpg)

| Prop | Source | Triangles | Slots | Reduced LOD levels Godot generated |
|---|---|---|---|---|
| Medical cabinet | Original | 1,984 | 5 | 1 |
| Filing cabinet | Original | 1,332 | 3 | 2 |
| Medical cart | Original | 2,500 | 3 | 3 |
| Industrial workstation | Original | 2,196 | 5 | 3 |
| Office desk | Poly Haven `metal_office_desk` | 6,898 | 1 | 4 |
| Metal shelving | Poly Haven `steel_frame_shelves_01` | 4,348 | 1 | 4 |
| Electrical panel | Poly Haven `power_box_01` | 4,800 | 1 | 3 |
| Industrial light fixture | Poly Haven `industrial_wall_lamp` | 1,500 | 2 | 1 |
| Storage container | Poly Haven `industrial_pastic_container` | 4,500 | 1 | 1 |
| Laboratory equipment (microscope) | Poly Haven `industrial_microscope` | 1,499 | 1 | 3 |

Four are original because no suitable asset with a CC0 licence and a direct download was found on Poly Haven. Five Sketchfab CC BY candidates are recorded as `Discovered`; they need an account to download and were not evaluated. BlenderKit and OpenGameArt were not searched.

The existing props with the same roles are unchanged. For comparison, the current filing cabinet is 140 triangles with 3 slots, and the current medical cart 1,220 with 12.

## Testing

| Check | Result |
|---|---|
| `test_kit` (new suite) | 1,596 checks, 0 failures: material keys, every model against `data/kit.json` and its budget, exact run lengths, options, closed walls, navmesh through every doorway of the four rooms at both heights, no visible coplanar faces |
| `check_compile.gd` | 242 scripts, 0 failures |
| Full suite, working tree | 74,701 checks, 23 failures |
| Full suite, clean copy of the last commit (`255a8f2`) | 73,095 checks, 28 failures |

All 23 failures in the working tree also occur on the clean commit, so Phase 2 introduced none. They are in raid and map spawn counts (13 scavengers, 10 expected), progression and traits, prop moving parts, the Galil's reliability and perk entries, and one brute AI check. The clean copy also failed five Shipping Terminal route checks that passed in the working tree; the cause was not investigated. The full suite ran before the final collision change to the desk and shelving; `test_kit` was rerun after it.

## Performance

RTX 4090 at 1920×1080. Full figures: [performance.csv](Phase2/performance.csv).

- A test room costs 16–56 draw calls merged, against 31–75 as loose pieces.
- The material library uses about 27 MB of video memory and the adapted props' own textures about 23 MB.
- **Reflection probes are the main finding.** Godot's default reflection atlas costs several hundred MB as soon as probes exist. Smaller atlas settings cut most of it.
- A clean import of the new asset folders alone takes about 6 s.
- New files add about 34 MB to the repository, 25 MB of it the adapted Poly Haven models.

## Standards changed after testing

| Change | Reason |
|---|---|
| New `pbr.gdshader` instead of extending `surface.gdshader` | Existing maps keep their look |
| Keys are `pbr_<family>_<colour>[@variant]` | Avoids existing keys |
| One shared wear mask; JPEG sources; reduced normal depth | Memory, size, and surfaces looked embossed |
| Trim pivots on the wall face; service pivots on the centreline | One trim fits both wall thicknesses |
| Imported GLB textures need `tools/kit/texture_imports.py` | Headless import left them uncompressed |

Geometry budgets for architecture, small, medium and large assets held without change.

## Not done and limitations

- **Hardware:** no test on the proposed minimum or recommended tiers. Frame times from an RTX 4090 say nothing about them.
- **Checklist:** dusk and fog captures and a comparison inside a real zone were not done. Rooms were reviewed under sun, overcast, interior and flashlight light with post-processing off. No map QA, since no map changed.
- **Kit gaps:** expansion joint, hanging ceiling tile, column base and capital, window sill and mullion variants, pipe flange, duct transition and hood, high bay lamp, decals.
- **Not built:** trim sheets and atlases; wood and ground families; the placer that dresses existing building shells from room data.
- **Gameplay hookup:** door leaves are not connected to `Door`; drawers and cabinet doors are separate parts but not interactive; no prop is a loot container yet.
- **Art quality:** the prototypes are clean and regular. Decals, clutter and lighting design will be needed before a space reads as lived in. The Poly Haven wall lamp, storage container and the original medical cabinet got only one reduced LOD level.

## Open decisions

The four blocking decisions in the [migration plan](ART_DIRECTION_MIGRATION_PLAN.md#open-decisions) (now D5–D8) are still unanswered. Phase 2 worked on these assumptions, all reversible:

| Decision | Assumption used |
|---|---|
| Target hardware | The proposed tiers, as budgets only |
| Repository and licences | Public: only CC0 downloads were added |
| AI-generated assets | None created |
| Rendering switch | Not made; test views disable the screen treatment in memory only |

## Next: Phase 3 (Eidolon pilot)

1. Answer the four decisions, and pick a minimum-spec machine to measure on.
2. Write the shell-dressing placer for one Eidolon laboratory, corridor, office and utility room.
3. Set the reflection atlas per graphics preset before adding probes.
4. Connect door leaves to `Door`, and capture before and after, including dusk and fog.
