---
name: last-haul-meshy
description: Generates Last Haul 3D models with Meshy (meshy.ai) that match the Cinematic Low-Poly Biopunk art style, then adapts and checks them in Blender and Godot. Use whenever a model is to be made, retextured, rigged or prompted with Meshy - props, furniture, machinery, infected, humans - including "write me a Meshy prompt" for use on the website, and when a generated model looks off-style.
---

# Last Haul Meshy generation

Authority: `Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md` (v4). Read its "Authoritative visual direction" section if the subject is not covered below.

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

Set `target_polycount` under the limit. Never generate high-poly and remesh down. Do not use PBR texturing: the game takes a colour texture and one roughness value.

Show the user the reference picture and get a yes before step 2.

## Prompt templates

Use these on the website too (Text to Image, then Image to 3D with the same models).

**Prop**

```
Single game prop, three-quarter view: <condition> <object>, <3-6 silhouette parts>, <width, height, depth in metres>, <1-2 base colours> <material> with <wear>, no readable text, no logos. Realistic proportions. Low-poly game model with clean simplified faceted forms and a pixelated painted texture. Flat even lighting, no cast shadows, plain light grey background, whole object visible, centered.
```

**Infected or human**

```
Full-body front view of <character> in a strict T-pose, arms straight out horizontally, legs slightly apart, hands open. <build>, <clothing>, <skin>, <the 2-3 features that identify it>. Grounded biological horror, not supernatural. Low-poly game model with clean simplified faceted forms and a pixelated painted texture. Flat even studio lighting, no cast shadows, plain light grey background, whole body visible, centered.
```

For humans who are not infected, drop the horror sentence and name faction clothing and equipment.

## Style rules for filling them in

- World: a believable near-future civilisation consumed by biological catastrophe. Oppressive, melancholic, beautiful.
- Ordinary things stay ordinary. No neon cyberpunk, magic, antigravity, voxel or cartoon proportions, or high-poly photorealism.
- Wear is broad and readable (rust patches, stains, cracks, faded paint), not fine noise. Not everything is equally ruined.
- Rich colour, not all grey-brown. References: forest #294B38, foliage #72934B, concrete #B7B1A0, steel #384C59, rust #A4512C, amber #E5B447, emergency red #C7453C, corporate cyan #4BB9C4, biological #B4CF58, medical cream #E8DFBE.
- Map accents: Everglades greens and warm sun; Eden warm concrete, botanical greens, bronze; Eidolon cold grey and sterile cyan; Terminal rust orange, industrial blue, safety yellow; bunker brick, amber, dark steel.
- Infection is engineered biology: veins, swelling, keratin plates, translucent sacs, membranes. Say what it is *not* when Meshy drifts ("not rock, not stone, not an orc or golem").
- Keep thin parts chunky. Wires, mesh grilles and thin rods break up at these budgets.

Proven prompts are in `assets/infected/*/LICENSE.txt` and `assets/third_party/meshy/*/LICENSE.txt`. Start from the closest one.

## Budgets

| Category | Triangles target / max | Texture px |
|---|---|---|
| Small loot | 50-200 / 400 | 64-128 |
| Common props | 100-600 / 1200 | 128-256 |
| Furniture | 200-1000 / 2000 | 256-512 |
| Machinery | 500-2000 / 4000 | 256-512 |
| Humans | 2000-5000 / 8000 | 512-1024 |
| Infected | 3000-6000 / 10000 | 512-1024 |

A limit set per kind in `tools/meshy/adapt.py` overrides this table.

## Judging the result

Reject and reroll, rather than repair, if any of these fail:

- The silhouette does not read as the object at a distance.
- Proportions look toy-like, or the surface is smooth and glossy or noisy and photographic.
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
