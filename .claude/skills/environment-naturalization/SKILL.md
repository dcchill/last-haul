---
name: environment-naturalization
description: Turns flat, artificial or disconnected Last Haul maps into believable, geographically coherent places - terrain relief, rivers and shorelines, roads and paths, POI siting, ecological vegetation, distant terrain and building silhouettes, composition and environmental storytelling. Use when creating a map or outdoor area, improving an existing or half-finished one, naturalizing terrain, adding background or distant scenery, fixing vegetation or procedural scatter, or improving world composition or outdoor atmosphere. Also use when the user says a map looks flat, empty, fake, like a slab or floating island, boxed in, repetitive, grid-like or randomly placed, that the world just ends, or that places feel unconnected - even if they never say "environment". Use it together with last-haul-maps, which owns art-direction rules, buildings, interiors, props and the QA tool.
---

**Visual standard** · Follow [the Last Haul art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md) and [approved Woodlands captures](../../../Documentation/Woodlands/README.md) for every new or revised implementation. For built assets and props, match the construction, material response and signs of use in the revised [Station 07 views](../../../Documentation/Woodlands/station07/README.md). Verify grounded survival realism at gameplay distance with the [quality checklist](../../../Documentation/AssetProduction/QUALITY_CHECKLIST.md).

# Environment naturalization

Make a Last Haul map read as one piece of a larger world that existed before the player arrived. Work as an open-world level designer, terrain and environment artist, procedural-environment designer and world builder at once: every hill, road, building and plant should have a reason a player could guess.

**The core idea: geography decides composition.** Water settles in low ground. Roads avoid water and steep slopes and go somewhere. People build on dry, reachable ground near what they needed. Plants follow water, soil and disturbance. What happened here then left marks on all of it. Work in that order. A map that gets this wrong cannot be repaired by adding props; usually the extra props make the missing structure more obvious.

## Division of labour with last-haul-maps

| This skill | `last-haul-maps` |
|---|---|
| Landform, water, shorelines, routes, where things sit | Building shells, interiors, rooms, loot, lights, new props |
| Vegetation ecology, background world, composition, outdoor story | Palette, materials, decal and light settings |
| Environment review (`references/qa_checklist.md`) | Map QA tool, look checker and its pass requirement |

Read `.claude/skills/last-haul-maps/SKILL.md` before editing any map. Its look rules and QA loop apply to this work. For a whole new map, also follow its `references/new_map.md`, with this skill shaping the geography. Where that file says maps are flat at y = 0, it is out of date: `MapRiverTerrain` supports relief (`references/terrain_geography.md`).

**Visual direction.** Carry Woodlands quality across biomes. Tie sediment, leaf litter, rock, soil and wear to slope, water and traffic. Use irregular tree spacing, age groups, understory, debris and clearings. Validate silhouettes and shadows at tile changes.

## What this project really has

Checked 2026-12-01 on Godot 4.7.2, Forward+, Jolt. Code and scenes win over these notes; if they differ, say so.

- **Terrain** varies by map. Woodlands uses `DemTerrain`, a surveyed height field, world-projected PBR blends, road ribbons and water. Older `MapRiverTerrain` areas use `RiverChannel` splines with ground, shore and bed materials. Inspect the actual target before applying a recipe.
- **Vegetation** in Woodlands uses deterministic vegetation tiles with shared trunk positions for rendering and collision. Other areas use MapScatter and MapProp through PropBatch.
- **Proton Scatter 4.0** is enabled, but no map, script or tool uses it. `zylann.voxel` is also unused. Don't adopt either as a side effect of environment work; see `references/godot_implementation.md`.
- **Background world:** no backdrop system, impostors or horizon meshes. Trees are the only props with a distance LOD. Both maps give the terrain roughly 50 m beyond the play bounds and then stop, so from inside the edge the ground can read as a flat line against the sky.
- **Atmosphere** (sky, fog, sun, grade) belongs to `ZoneOutdoor` and `ZoneGrade`, not to map scenes.

Verify before relying on any of this. A quick search is cheaper than building on a stale assumption.

## References

Read what the task touches. Read `godot_implementation.md` before any edit and `qa_checklist.md` before the first baseline.

| File | Read it for |
|---|---|
| `references/design_principles.md` | Composition, visual hierarchy, intentional versus bad flatness, good and bad examples |
| `references/terrain_geography.md` | Relief, water, shorelines, roads, POI siting, and how to build each |
| `references/background_world.md` | Edges, distance bands, silhouettes, backdrop construction and cost |
| `references/vegetation.md` | Habitat zones, clustering, available species, scatter authoring |
| `references/storytelling.md` | Site history, evidence chains, landmarks |
| `references/godot_implementation.md` | Nodes, rendering, performance, tools, project traps |
| `references/qa_checklist.md` | Baseline, commands, pass criteria |

## Workflow

Five phases, in order. Match the depth to the request: "make this riverbank less straight" needs a short pass through each, a whole map needs all of it. If the user asked only for a review or a plan, stop after phase 2.

### Phase 1: Inspect

1. Check `git status`. Uncommitted work may be in progress, possibly from another session. Don't revert, reformat or overwrite changes that aren't yours, and mention overlaps.
2. Read the map's brief and docs (`Documentation/development/*/brief.md`, `Documentation/map_editing.md`), its zone class, district scenes and any generator. `tools/maps/everglades` **overwrites** `scenes/maps/everglades` when run, so find out whether the generator data or the scenes are the source of truth.
3. See it. Make a top-down plan, then ground-level renders: from each insertion, at important POIs, along main routes, and looking outward from each of the four edges. Judge from player eye height. Aerial views hide what is wrong with the horizon and show things no player sees.
4. Record the baseline in `references/qa_checklist.md`: QA findings, relief check, tests, draw calls.
5. Audit against these, noting the place (coordinates) and evidence for each finding:
   - flat or artificial terrain (apply the flatness test; some flat is right)
   - empty areas with no purpose
   - poor geographic composition: water, land and routes that don't explain each other
   - visible map boundaries and invisible walls with no visible reason
   - missing or thin background scenery, by compass direction
   - repetitive or uniform vegetation and building placement
   - disconnected points of interest
   - arbitrary, straight or dead-end roads
   - missing or incoherent environmental storytelling

### Phase 2: Plan

First write the **geography statement**, three to six sentences: where water comes from and goes, which ground is high and dry, why people came, how they got in, what happened. Every later change should agree with it.

Then give a prioritized list. For each item: the problem, the change, where, and the cost or risk. State:

- what changes and **what stays** (name the things that already work)
- which existing assets get reused
- what new geometry or new assets are needed, including anything the project can't do yet
- what is generated procedurally and what is placed by hand

Priority order, since each layer constrains the ones after it:

1. Landform and water
2. Routes and crossings
3. POI siting and building groups
4. Edges and background massing
5. Large vegetation masses and clearings
6. Landmarks and story sites
7. Understory, transitions and small dressing

Moving an existing building, road, extract or insertion changes gameplay, so propose it instead of doing it. Show the plan and wait for approval when the work is large, moves gameplay locations, needs new systems or assets, or touches shared files (`zone_outdoor.gd`, `zone_grade.gd`, `mats.gd`, shaders, `prop_batch.gd`, terrain scripts). Those affect every map.

### Phase 3: Implement

Work in plan order, one area or layer at a time, and check after each: terrain edits get `relief_check` and draping, route edits get the nav check, then look at a render. Prefer hand-editable map nodes. Put repeatable generation in a seeded tool script that writes ordinary nodes into scenes, so results are stable and editable. Keep gameplay intact: collision, navigation, insertions, extracts, spawns, loot, landmarks used by tests (`ai_field`, `ai_door`) and the raid map.

### Phase 4: Validate

Run `references/qa_checklist.md`. Passing tools show nothing broke; they say nothing about whether it looks like a place. Re-render the baseline views from the same cameras, compare them side by side and open every image. Fix and repeat.

### Phase 5: Report

Use these headings:

- **Changes:** what changed and the geographic reason
- **Files:** scenes, scripts and meshes modified or created
- **New assets or systems**
- **Verification:** each check with its result, before and after renders, anything skipped
- **Performance:** draw calls, primitives and load or navmesh effects against the baseline
- **Remaining:** unfixed problems, asset gaps, things that need a playtest

## Design rules

1. More props don't make a better map. Fix structure first, and count removing things as an improvement.
2. Geography determines composition. If you can't say why something is there, it doesn't belong there yet.
3. Background scenery gets the same design care as playable ground, with a far smaller polygon budget.
4. No flat plane or hard terrain transition without a cause.
5. Vegetation is never uniform: vary density, species, spacing and age by habitat.
6. Buildings are never repeated in a pattern a player can spot.
7. The boundary never looks like a boundary: no ring of trees, even wall or square of fog.
8. Existing gameplay keeps working.
9. Extend the existing systems before proposing replacements.
10. Verify believable scale, lighting, atmospheric depth and environmental transitions in a moving Godot view. Keep the scene readable in shade and at dusk.
11. Keep a visual hierarchy. Most of the map should be quiet so a few things can stand out.
12. Optimize the background separately: it needs silhouette, not collision, shadows or close-up detail.

## Biomes

Nothing here is tied to one biome. For any biome, answer first: what shapes the land, where does water go, what grows in each wet-to-dry and shaded-to-open band, what do people build and from what, and what is visible on the horizon. Cypress swamp, mangrove coast, marsh, flooded roads, rural settlement and abandoned research infrastructure are useful Everglades examples, not a template. Check asset availability before promising a species or structure.
