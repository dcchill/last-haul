# Woodlands • field record

Working branch visual/woodlands-showcase from 5e2a4eee. Only the Woodlands scene uses DemTerrain. The site is the north road climb at spline 31, sample 87, where the road is level enough for a small field office.

## Evidence before production

* [Godot port 1](https://www.patreon.com/roadtovostok/posts/godot-port-1-90611929) discusses composition, external assets and the author's concerns about AO cost. [Port 2](https://www.patreon.com/roadtovostok/posts/godot-port-2-90960806) discusses terrain shader work. [Port 4](https://www.patreon.com/roadtovostok/posts/godot-port-4-91952707) identifies compilation stutter. Warm shaders before measuring steady state and time loading separately.
* [Port 10](https://www.patreon.com/roadtovostok/posts/godot-port-10-94873896) explicitly describes distance hiding, channel packing, grass tiles with distance fading and billboard lighting. Keep the spatial batches and use cheaper distant silhouettes. These are historical port notes, no assertion about current shipping code.
* [Reconstructions](https://www.youtube.com/watch?v=Qttzyo3s1gQ) describes rebuilding maps and updating assets. Only indexed video descriptions were available for this devlog. The second supplied YouTube link could not be verified. Visual observations come from the [official Steam screenshots and trailer footage](https://store.steampowered.com/app/1963610/Road_to_Vostok/) and the six supplied stills. Power lines link landmarks, crowns break the skyline, warm practicals isolate work surfaces, wet ground catches sky light and distant trees become lighter than the foreground. Keep sunny gaps in the forest. Use images 1 and 4 for grass height, oblique light and checkpoint sightlines.
* Test independently here how to blend banks and shoulder gravel, distribute saplings, shade leaf cards and balance directional shadows against sky fill. Exact Vostok splat weights, GI, shadow cascades, fog model, BRDF and grading are unknown.

## Baseline audit

The 10 × 16.2 km USGS DEM has a 4 m grid, threaded quadtree with skirts, heightmap colliders and a signed road and water mask. RoadNetwork supplies lifted tagged collision ribbons. Wading streams have no collision. A deterministic 8 m scatter grid drives both trunk colliders and two-level fir MultiMeshes. Grass tiles use one tuft. ZoneOutdoor supplies Forward+, AgX, sky, district grading, day cycle and weather. Graphics and ScreenFx own quality settings.

Woodlands is active in Raid. It has four pinned insertions and no authored structures, props, containers, enemies, navigation bake or exits. Raid explicitly skips its navigation and rolls no population. Keep those semantics. Existing infrastructure for the showcase is the road.

## Showcase decision

Proceed. At the matching road camera the previous smooth dark strip is now a graded shoulder with broken paint, granular asphalt, cast branch shadows, a cable run and an identifiable checkpoint. The first revision reduced forward scatter, introduced wear, field dispatch sheets, hand props and fence detail. The office reads from both approaches and is less elaborate than the supplied interior references. The 4K stationary gate result is in gate.txt. The baseline runner initially allowed 85 warm-up frames at large jumps. With smaller tree tiles this was extended to 190 to finish streaming before sampling. The 150 measured frames are unchanged.

## Delivery state

Completed and checked on visual/woodlands-showcase. The only new built site is the checkpoint, supported by field markers at the four insertions. The map-wide pass curved the fronds, varied branches and ground cover, reduced the cost of saplings, and corrected dusk visibility. The final control rerun used the same 190-frame warm-up as the revised map. See [the report](README.md) for results, constraints and reproduction.

| Responsibility | Project location |
| --- | --- |
| Entry and lighting | scenes/maps/woodlands/woodlands.tscn and scripts/world/zone_woodlands.gd |
| Height field, water, collisions and scatter | scripts/world/terrain/dem_terrain.gd |
| Shared plant library and placed architecture | scripts/world/terrain/cove_plants.gd and cove_station.gd |
| Materials | shaders/dem_terrain.gdshader, cove_foliage.gdshader, cove_water.gdshader and assets/terrain/cove |
| Regeneration and QA | tools/maps/woodlands/canopy.py, review.tscn, review.gd and tests/test_woodlands_features.gd |

No open implementation step in this mission. The next useful independent check is a release build on a midrange GPU during extended traversal.
