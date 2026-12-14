---
name: last-haul-meshy
description: Generates Last Haul 3D models with Meshy (meshy.ai) that match the approved Woodlands standard for grounded survival realism, then adapts and checks them in Blender and Godot. Use whenever a model is to be made, retextured, rigged or prompted with Meshy - props, furniture, machinery, infected, humans - including "write me a Meshy prompt" for use on the website, and when a generated model looks off-style.
---

**Visual standard** · Follow [the Last Haul art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and [approved Woodlands captures](../../../Documentation/Woodlands/README.md) for every new or revised implementation. For built assets and props, match the construction, material response and signs of use in the revised [Station 07 views](../../../Documentation/Woodlands/station07/README.md). Verify grounded survival realism at gameplay distance with the [quality checklist](../../../Documentation/AssetProduction/QUALITY_CHECKLIST.md).

# Last Haul Meshy generation

For hard-surface game art, follow the [native Blender workflow](../../../Documentation/AssetProduction/ASSET_PIPELINE.md#native-hard-surfaces) with scenario-blender-expert and scenario-blender-hard-surface. Preserve the project references and importer contracts below. Use local Blender for modeling and inspection. Keep generative services opt-in. Review the single candidate before batch work.


Use the asset and licensing scope below. The current art bible governs all new prompts and acceptance.

## Before spending credits

1. Look for an existing or free asset: `python tools/assets/find_asset.py <words>`.
2. Check `get_balance`, state the expected cost and get the user's go-ahead. Downloads may be limited too.
3. Know the scope. The owner approved generated models for the infected and the props in `data/textured_models.json` only. Anything beyond that needs approval before it ships (see `Documentation/AssetProduction/AI_USAGE.md`, D7).
4. Get the real size. For a replacement, use its bounds in `tools/props/baseline.json`.

## Pipeline

Always picture first, then model. The picture sets the style, and it is cheap to reroll.

| Step | Prop | Character |
|---|---|---|
| 1. `text_to_image` | template below | T-pose template below |
| 2. `image_to_3d` | `meshy-t2`, texture `meshy-n1` | `meshy-t2.5`, texture `meshy-n1`, `pose_mode: t-pose` |
| 3. `rig_model` | - | `check_rigging`, then `skeleton_template: mixamo` |

Choose target_polycount for projected size, deformation and instance count. Check the chosen adapter. Where it only consumes color and a roughness scalar, document the limitation and use a compatible material path for assets that require richer PBR response.

Show the user the reference picture and get a yes before step 2.

## Prompt templates

Use these on the website too (Text to Image, then Image to 3D with the same models).

**Prop**

```
Single game prop, three-quarter view. <condition> <object>, <silhouette and construction>, <dimensions in metres>, <surface materials>, <wear with a cause>. Real proportions, plausible joins and thickness, grounded survival realism. No logos, baked shadows or generated text. Even neutral lighting, light gray background, entire object centered.
```

**Infected or human**

```
Full-body front view of <character> in a strict T-pose, arms straight out, legs slightly apart, hands open. <build>, <clothes>, <identifying features>. Believable anatomy, fabric thickness, material separation and grounded biological horror. Even neutral studio lighting, no cast shadows, plain light gray background, whole body centered.
```

For humans who are not infected, drop the horror sentence and name faction clothing and equipment.

## Style rules for filling them in

- World: a believable near-future civilisation consumed by biological catastrophe. Oppressive, melancholic, beautiful.
- Use ordinary construction and realistic proportions. Preserve the industrial setting and avoid fantasy styling.
- Keep weathering specific to contact, exposure and material. Check fine detail for noise at play distance.
- Derive colors from actual materials and the location. Reserve accents for recognizable functions.
- Map accents: Everglades greens and warm sun; Eden warm concrete, botanical greens, bronze; Eidolon cold grey and sterile cyan; Terminal rust orange, industrial blue, safety yellow; bunker brick, amber, dark steel.
- Infection is engineered biology: veins, swelling, keratin plates, translucent sacs, membranes. Say what it is *not* when Meshy drifts ("not rock, not stone, not an orc or golem").
- Preserve thin features at real scale. Check their stability across LODs and viewing distance.

Prior license records document historical inputs. Use the current templates for new generations.

## Cost and integration

Select detail from the current geometry and material standards, the asset's closest view, expected repetition and measured performance. Check `tools/meshy/adapt.py` for adapter limits specific to each kind. Never carry a historical prompt's polygon or texture limit over to unrelated assets.

## Judging the result

Reject and reroll, rather than repair, if any of these fail:

- The silhouette does not read as the object at a distance.
- Proportions look toy-like, roughness is implausible or detail shimmers at gameplay distance.
- Light or shadow is painted into the texture.
- There is garbled text, a logo, melted parts, holes or floating pieces.
- A character has arms or legs fused to the body.

## Into the game

1. Download the GLB (ask first) into an empty folder outside the repo.
2. `adapt.py` only accepts kinds listed in its `PROPS` or `INFECTED` tables. For a new prop, add a row; it also needs a `tools/props/baseline.json` entry. A wholly new object needs its prop definition first.
3. Run, then open the renders:

```powershell
blender -b --factory-startup --disable-autoexec -P tools/meshy/adapt.py -- <kind> <src.glb> --renders <dir>
godot --headless --path . --import
python tools/kit/texture_imports.py
godot --headless --path . --import
```

Use `--square` for a prop that came out at an angle and `--yaw <degrees>` if it faces the wrong way. If it fails on stretch, regenerate with better dimensions instead of using `--force-stretch`.

4. Write `LICENSE.txt` beside the model (copy the format of an existing one: date, plan, models, task ids, licence terms, changes made, full reference prompt) and add the line to `assets/third_party/CREDITS.md`.
5. Check it in the engine next to existing assets with `tests/screenshot.tscn` (infected views are in `assets/infected/README.md`).

## Known quirks

- `meshy-n1` paints what the picture cannot see (such as the top of the head) in the background grey. Check the back and top; see `HAIR` in `adapt.py`.
- Generated textured props have UVs: they are drawn as instances and never merged through `MeshKit`.
- The brute's weak-point hitboxes follow the growth on its back (`Brute._build_hitboxes`).
