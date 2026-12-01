# Quality assurance checklist

Run from the repo root. `<godot>` is the Godot 4.7.2 **console** executable; ask the user if you can't find it. Put reports and renders **outside the repo**. `<qa>` is `res://.claude/skills/last-haul-maps/scripts/map_qa.tscn`. Its full options and findings are explained in `.claude/skills/last-haul-maps/SKILL.md`. Map ids here are `perimeter` and `everglades`; check `Raid.make_zone()` for others, since the tools may need extending for a new map.

## Baseline (before editing)

- [ ] `git status` noted, so your changes can be told from others'
- [ ] QA report for the scope
- [ ] Relief check output and its top-down picture
- [ ] Look checker and test results (existing failures recorded)
- [ ] Renders from fixed cameras, with coordinates written down for reuse
- [ ] Draw calls and primitives at two or three representative views

## Commands

```
<godot> --headless --path . <qa> -- --zone <id> --out <dir> [--area x0,z0,x1,z1] [--baseline <before>/report.json]
<godot> --headless --path . res://tools/maps/relief_check.tscn -- --zone <id> --png <dir>/relief.png
python .claude/skills/last-haul-maps/scripts/check_look.py
$env:LH_SUITES='map_scene,layouts,raid,water,everglades'; <godot> --headless --path . res://tests/test_runner.tscn
```

The last line is PowerShell. Renders (use `$env:LH_ZONE='everglades'` for that map):

```
<godot> --path . --position -4000,-4000 res://tests/screenshot.tscn -- raid:x,y,z,yaw,pitch,FLAGS <out.png>
<godot> --path . --position -4000,-4000 res://tests/screenshot.tscn -- plans:name:center_x:center_z:width_m:floor_y <out.png>
```

Position is in metres (x east, negative z north), yaw 0 north, -90 east, 90 west. `F` freezes the camera (needed for any view off the ground; it also extends the far plane from 600 to 900 m). `D` dusk, `O` fog, `X` post effects off, `N` navmesh overlay, `p` performance, `B` draw-call breakdown. Eye height is about 1.7 m above ground.

Open every image. A `SCRIPT ERROR`, missing output or exit code 2 means the run didn't work: read the log, and check whether the failing file is one you changed.

## Shot list

- [ ] Plan or high view of the whole changed area (for design, not for judging the horizon)
- [ ] Every affected insertion, looking along the likely first route
- [ ] Each affected POI from every approach
- [ ] Main routes at intervals, in both directions
- [ ] Every affected crossing and shoreline
- [ ] Outward in all four directions from the edges, and from high viewpoints
- [ ] Key views again with `D`, `O` and `X`

## Checks

**Terrain continuity**
- [ ] No seams, holes, spikes, floating or buried objects; relief check clean
- [ ] Slopes walkable where they should be; water can be exited
- [ ] No unwanted flooding, water showing through floors or dry cuts into water
- [ ] Remaining flat ground has a named cause

**Geographic coherence**
- [ ] Water has a source, path and outlet; low ground is where water is
- [ ] Shores and banks irregular, with varied profiles
- [ ] Every road and path goes somewhere; hierarchy reads
- [ ] No straight, uncaused transitions between ground types

**Background coverage**
- [ ] No view shows the ground ending or the map as a slab
- [ ] Each direction is designed and distinct; closed and open stretches alternate
- [ ] Roads, water and power lines continue past the boundary
- [ ] No even ring of anything; no repeated silhouette
- [ ] Every boundary stop has a visible cause
- [ ] Holds up at dusk and in fog; no popping or card-like flatness

**Building placement**
- [ ] Each passes the siting tests (ground, access, infrastructure, orientation, story)
- [ ] No pattern of identical spacing, rotation or model
- [ ] POIs visibly connected

**Vegetation**
- [ ] Habitats readable; species fit moisture and depth
- [ ] Masses, clusters, singles and clearings all present
- [ ] No grid, ring or stamp visible in plan or at eye height
- [ ] Nothing growing through structures or blocking doors, routes, markers
- [ ] No floating or sunk scatter (check by eye; QA doesn't)
- [ ] Missing species reported, not silently faked

**Composition and story**
- [ ] Key views have foreground, midground, background and one primary read
- [ ] Landmarks read in silhouette and help orientation
- [ ] Each story site has a cause the player can infer; props earn their place
- [ ] Quiet areas remain
- [ ] Consistent with the art direction, with and without post effects

**Gameplay compatibility**
- [ ] QA: no new errors; each new warning fixed or explained
- [ ] Insertions reach extracts; nav check passes
- [ ] Combat spaces keep at least two approaches
- [ ] Spawns, patrols, loot, landmarks and `ai_field` / `ai_door` still work
- [ ] Raid map matches the world
- [ ] Tests introduce no new failures; look checker no new errors
- [ ] `Zone.GEOMETRY_VERSION` bumped if navigable geometry changed

**Performance**
- [ ] Draw calls and primitives compared at the baseline views, with the difference explained
- [ ] Background has no collision, shadows, scripts or navigation
- [ ] Checked on Low and High presets if the change is large
- [ ] No unexpected rise in load or navmesh bake time

## Before and after

Compare identical cameras side by side. Ask: is the structure better, or is there just more stuff? Does any view look worse or less readable? If the improvement only shows from the air, it isn't done.

## Honest limits

Renders and tools can't judge movement feel, AI behaviour on slopes, long-pursuit pathing, pacing or fear. List what needs a playtest. Don't reach a pass by narrowing scope, baselining your own findings, waiving without a reason or editing checks. If the same problem survives two different fixes, or meeting the goal needs a shared-system change, stop and ask.
