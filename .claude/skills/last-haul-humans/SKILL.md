---
name: last-haul-humans
description: Creates and upgrades Last Haul human models (scavs, bosses, players) and their worn gear in the detailed textured PSX style set by the Collector - higher poly counts, painted textures, reference-matched silhouettes, verified in Godot. Use for any new or reworked human, scav, boss, mask, headgear, chest rig or backpack, for "update the scavs", and for prompts for these. Supersedes lowpoly-humans-godot; use instead of lowpoly-organics-godot for humans.
---

# Last Haul humans

The benchmark is the Collector: [build_collector.py](../../../tools/scavs/build_collector.py), [collector_gear.py](../../../tools/scavs/collector_gear.py), [collector_textures.py](../../../tools/scavs/collector_textures.py), renders in `tools/scavs/renders_collector/`. Read them before writing anything, and reuse their helpers instead of rewriting them.

If the user asks for a **prompt**, fill the template at the end and output it in one code block. If they ask for the **model**, change the builders in this repo, build, verify in Godot and iterate. Don't add features beyond the request; when a role is named without gear, pick it and say what you picked.

## The style

Still PSX-rooted: chunky proportions, readable silhouette, matte surfaces, grimy and desaturated. What changed:

| | Old | Now |
|---|---|---|
| Surface | vertex colour only | vertex colour, plus painted textures where detail reads |
| Gear | a few chamfered boxes | built from its real parts: flaps, buckles, webbing, stitched hems, bottles, tubing |
| Shading | flat everywhere | flat for cloth folds and hard boxes; smooth with sharp edges (48 deg) for shells, tubes, bags, rolls |
| Logos, camo, scratches, stitching | extra geometry or nothing | texture |
| Likeness | generic | measured off reference photos when there are any |

Spend triangles on silhouette and on what is seen close: head, headgear, chest, pack. Legs and arms stay simple. Anything flat (emblem, stitch, weave, patch art) is paint, not geometry.

Every human has **one signature feature** readable at 15 m (bosses: 30 m).

**Art transition.** The game is migrating to Stylized Low-Poly Realism (`Documentation/`). Humans migrate late (plan group 7). Until then this section is the look; when a human is reworked for the new look, keep the proportions (decision D2), budgets, rig contract and signature-feature rule here, and replace painted light and matte-only texturing with authored PBR maps (decision D3, `Documentation/ArtDirection/MATERIAL_STANDARDS.md`). Gear props that aren't worn (crates, cases, bags on the floor) go through `last-haul-props`.

## Budgets (triangles)

| What | Budget |
|---|---|
| Scav body + headgear | 3,500-6,000 |
| Scav chest rig or vest (wearable item) | 1,200-2,500 |
| Scav backpack (wearable item) | 1,500-3,500 |
| Player, all meshes | 6,000-10,000 |
| Boss, all meshes | 12,000-19,000 |
| Unique boss item, loose | up to 9,000 |

Ceilings, not targets. A dozen or more scavs can be alive on one map. Keep each mesh to 6 materials or fewer, since each is a draw call.

## Fixed for every human

- Height: scav 1.70-1.85 m, player 1.80 m, boss 1.95-2.15 m (scale the skeleton evenly; add width in the mesh only).
- Authored in fractions of height. Z up, front -Y, the character's right is -X (`.R`). `ScavModel` turns the model 180 degrees in Godot.
- Skeleton, proportions, leg warp and markers come from [build_scavs.py](../../../tools/scavs/build_scavs.py): `Hips, Spine, Chest, Neck, Head, Shoulder/UpperArm/LowerArm/Hand .L/.R, UpperLeg/LowerLeg/Foot .L/.R`, `Head_Point`, `Hand_R_Point`. Never rename or move them: weapon IK, hit zones and corpses depend on them.
- Meshes `Body`, `Headgear`, `Vest`, `Backpack`. Skin and clothing stay closed under removable gear.
- Weights assigned per part; hard gear 100% to one bone. No animations, no collision mesh.
- Seeded and repeatable: the same seed gives the same file.

## Textures

- Painted by a script (Pillow + numpy) into a folder under `tools/scavs/` with a `.gdignore`. Never sample reference photos or copy their brand marks.
- Material names start with `Tex_`. `InfectedModels._matte` keeps those unweathered with mipmaps, so paint the age in.
- Register them with `bs.MATERIALS`, `bs.TEXTURES` and, for tiling ones, `bs.TILES` (metres per repeat).
- **Scavs share one set**, painted by [scav_textures.py](../../../tools/scavs/scav_textures.py), and it must stay **tintable**: near-neutral and light (average sRGB about 205-230), so the vertex colour supplies each look's hue. It has `Tex_Cloth`, `Tex_Webbing`, `Tex_Leather`, `Tex_Camo` and a `Tex_Decal` atlas (regions in `scav_detail.DECALS`). A camouflage body swaps cloth or webbing for camo (`detail.remat`) to stay within six materials. The Collector's textures are already coloured, so don't reuse them for tinting.
- 512 px at most, 256 px for most. Godot extracts a copy of each texture beside every GLB that uses it.
- Tiling textures must wrap (filter noise in frequency space, as `collector_textures.noise` does).
- Bake local shading (eye rims, under flaps, grooves) into per-vertex `vcol` or the paint.

## Builder tools

- [scav_kit.py](../../../tools/scavs/scav_kit.py), shared by scavs and the Collector: `add(m, group, mat, verts, faces, weights, colour, uv=, vcol=, smooth=, face_mats=)` for parts with extras, and `Pack` (any group and space) with `loft`, `strap` (webbing with running UVs), `tube` (splined bent tube), `collar` and `clip` (side-release buckle). Plain `Model` calls still work and get box-projected UVs.
- [scav_detail.py](../../../tools/scavs/scav_detail.py) holds the detailed scav parts (torso, collar, arms, fingerless hands, legs, laced boots, head, cap, belt pouches, holster, chest rig, assault pack) and `pouch`, `frame`, `decal`, `Wearer`. It also holds the militia; [scav_looks.py](../../../tools/scavs/scav_looks.py) holds the other seven looks and what only they wear (hood, beanie, long coat, ghillie tatters, leather vest, bedroll, holdall, jerrycan, bottle). Keys of a look's dict `s` switch the shared parts (`quilt`, `shirt`, `rolled`, `patches`, `armband`, `kneepads`, `cargo`, `gloves`). `canteen`, `roll`, `buckle` and `screw` are still in collector_gear.py.
- Rigid gear on the body must be placed through `unwarp_z` (build_collector.py), or the longer-leg warp stretches it.

## Traps

- `Model.shell` takes a weight list **per row**. A shell that needs weights per vertex (a split coat skirt) must set them on the part afterwards.
- `build_scavs.build` drops `GEAR_GROUPS`: ordinary scavs export only `Body` and `Headgear`; their rigs, vest and packs are items made by [scav_gear.py](../../../tools/props/blender/scav_gear.py). Bosses that keep gear set `bs.GEAR_GROUPS = []`.
- `scav_gear.py` uses `bs.assemble`, so gear can be textured; raise an item's budget in `GEAR` when its look moves over. Its export must stay free of open edges. Shoulder straps of a detailed pack go through `bs.pack_straps`, which the loose item skips.
- [helmets.py](../../../tools/props/blender/helmets.py) still assembles meshes itself and **ignores textures, UVs and smoothing**. Switch it to `bs.assemble` before giving a helmet a `Tex_` material.
- Extras are keyed by `id()` of the part tuple. Replacing a tuple in `m.parts` loses them.
- `bs.V(x, y, z)` takes three numbers, not a tuple.
- Vertex colour multiplies in linear space and the game adds a grime pass: multipliers under about 0.6 on textured parts go black in game. Blender renders look brighter than the game.
- The face must not poke through a mask or shell: draw `bs.HEAD` in a little for that look.
- Keep `bs` changes harmless to other looks: rebuild into a scratch folder before and after and compare bytes.

## Reworking a scav look

All eight are in the detailed style. When reworking one, change **that look end to end**, rebuild all eight into a scratch folder and compare bytes so the others have not moved.

Keep each look's identity and colours:

| Look | Signature | Wearable items |
|---|---|---|
| outlaw | pointed hood, red armband, low second belt | rig_outlaw |
| trader | quilted jacket, beanie, red scarf, hip holdall, bedroll | rig_trader, bag_trader |
| hunter | camo ghillie tatters and hood | rig_hunter |
| militia | peaked cap, tan uniform, four mags, shoulder patches, radio, holster | rig_militia, bag_militia |
| bandit | balaclava, open leather vest, rolled sleeves, camo trousers | armor_leather |
| survivalist | long split coat, hood, bedroll, jerrycan, crowbar | rig_survivalist, bag_survivalist |
| scavenger | beanie, bottle and lamp oil on the belt | rig_scavenger, bag_scavenger |
| drunk | beard, red shirt, bottle through the belt | none |

Concepts: `docs/development/Scav art/scav_sheet.png`. Compare each result with the sheet, not only with the old model.

For each look:

1. Before editing, capture the old model with the `scav:<kind>[:front|back|side|head|far][:bare][:nohat]` views in [screenshot.gd](../../../tests/screenshot.gd).
2. Change the head and headgear, torso layer, hands and boots, then its gear.
3. Rebuild the body and, if its gear changed, the gear items (worn and loose) and helmets.
4. Import, re-bake icons for changed items, capture the same views, compare with before and the sheet.
5. Run the tests.

Git diffs on GLBs say nothing, so keep before and after shots.

## Build and verify

Blender headless (this machine has 5.3, which rebuilds the scavs and gear byte for byte). `--out` and `--preview` take absolute paths. `godot` is the console executable.

```
python tools/scavs/scav_textures.py          # or collector_textures.py
blender -b --factory-startup -P tools/scavs/build_scavs.py -- --kinds militia --preview <abs dir>
blender -b --factory-startup -P tools/props/blender/scav_gear.py -- --preview <abs dir>
godot --headless --path . --import
godot --path . --position -4000,-4000 res://tools/icons/bake_item_icons.tscn -- <item ids>
godot --headless --path . --import
godot --path . --position -4000,-4000 res://tests/screenshot.tscn -- <view> <abs png>
LH_SUITES=collector,helmets,scav_gear godot --headless --path . res://tests/test_runner.tscn
```

Run the whole test suite after changing anything in `scripts/` or `shaders/`.

Blender previews: looks in `bs.DETAILED` render in EEVEE (`bs.light`) so textures show, with Workbench for the silhouette. `build_collector.preview` still names the 4.x engine `BLENDER_EEVEE_NEXT`.

Look at every render and fix what you see before reporting:

- reads as that look from the silhouette alone; signature visible at distance
- no clipping, floating parts or tearing, at rest and in the bent pose
- eyes, straps and logos still read in the dim in-game shot
- logo or emblem lands on a flat, visible face, not over a curve
- hiding `Headgear`, or wearing a helmet or other gear, leaves no holes
- bone, marker and mesh names unchanged; triangle counts printed per mesh and within budget

Update `CREDITS.md` for any outside asset, and the matching doc when a pipeline changes. Report triangle counts before and after, and what you could not verify.

## Prompt template

```
Upgrade (or create) the Last Haul human <NAME> (<ROLE>), <HEIGHT> m, in the detailed textured PSX style.
Follow .claude/skills/last-haul-humans/SKILL.md; the Collector is the quality benchmark.
References: <image paths, or "none">
Signature feature: <one, readable at distance>
Silhouette: <3-5 features>
Gear, as its real parts: <list>
Colours and materials: <list>; textures: <what is painted>
Budgets: <from the table>
Keep: skeleton, markers, mesh names, this look's identity.
Deliver: builder changes, textures, GLBs, icons, in-game before and after shots, test results.
```
