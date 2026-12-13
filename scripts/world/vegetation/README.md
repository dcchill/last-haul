# Terrain-aware vegetation

> Use Woodlands as the quality reference for habitat, silhouette, canopy depth and transitions. Its DEM streamer has its own implementation in scripts/world/terrain. See the [current art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md).

The project owns the implementations in this directory. Three small scripts in
`addons/proton_scatter/src/modifiers/lh_*.gd` make them visible in Proton Scatter
4.0's Add Modifier menu; Proton discovers scripts only in its own directory.

Use Create, then Boundary Density Falloff and Organic Density Noise, then Terrain
Material Filter and projection. All three filters remove candidates. The boundary
filter samples the union of positive shapes and existing negative shapes in 16
horizontal directions. Its distance is approximate, quantized to one eighth of
the falloff distance; thin features between directions can be missed. World-space
noise is shared by regions with the same noise seed and parameters. Modifier
random selection uses the scatter seed and remains stable for the same inputs.

The terrain filter raycasts through Proton's physics helper. By default it requires
the `terrain_ground` group, reads the collider's `surface` metadata, rejects
unknown surfaces and non-terrain colliders, and applies the configured surface
probability. Disable the group requirement only for other terrain implementations
whose colliders carry appropriate surface IDs. `respect_water_bodies` is enabled
by default: it rejects ground under project WaterBody nodes, respecting their
bounds, height and optional cell masks. It snapshots water at rebuild time, so
rebuild after changing water. `reject_below_water` is an optional global flat-water
fallback for other implementations. A missing terrain hit is rejected.
MapRiverTerrain assigns a single material to each triangle and does not have
texture-blend weights. In Everglades some sand is a separate visual mesh with no
collider, so this modifier alone cannot see it: add negative shapes or a mask.
Building footprints, extraction zones and path clearances likewise need explicit
negative shapes. Check negative shapes after projection if heights differ.

The seven resources in `profiles/` contain suggested densities, noise, item weights
and distances. `VegetationProfile.apply_to()` applies these values to existing
modifier resources and ScatterItem nodes; candidate creation density and the
ScatterItem sources still need to be configured by the author. Overgrown
infrastructure needs an authored edge-shaped domain; the preset does not discover
infrastructure. Use several ScatterItems for weighted mesh selection. The profile
helper disables their shadows and sets their visibility range.

## Everglades demonstration

`districts/coastal_grass_poc.tscn` is a baked MapScatter patch near (75.8, -20.84).
It replaces the visible output of the existing ProtonScatter node, which is retained
but disabled. The bake generates candidates inside a Proton sphere, runs the
boundary and noise modifiers, excludes the existing sand, road and yard triangles,
rejects cut terrain and clears mapped paths and building footprints, then writes
ordinary grass_tuft transforms. MapScatter routes those through PropBatch at raid
build, so the existing spatial batching, visibility range and no-shadow material
policy apply. It does not create one node per plant or resample at runtime.

Rebuild the proof of concept with Godot 4.7.2 from the repository root:

```
./Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tools/maps/vegetation/bake_everglades_poc.tscn
```

The tool overwrites only `coastal_grass_poc.tscn`. Its region, seed, clearance,
asset and candidate count are currently constants in the tool. The scene must not
be open in the editor while regenerating it. This demonstration is not a general
map baker: it checks the named Everglades ground meshes and MapPath/MapBuilding
nodes, not arbitrary overlaid geometry, all water, extractions or route markers.
Review and add masks before using this technique elsewhere.

## Validation and measurements

On the original coastal area, scoped map QA reported zero new errors and warnings;
nav polygons remained 25,789. The original and baked fixed-camera runs reported:

| View | Draw calls before / after | Primitives before / after |
| --- | --- | --- |
| Elevated | 1,321 / 1,263 | 864,279 / 879,235 |
| First person | 1,382 / 1,327 | 904,265 / 923,089 |

These are whole-scene, single-frame snapshots, not a controlled frame-time
benchmark; animated entities and camera visibility can vary. The bake initially
produced 698 tufts in 26.9 seconds, including loading and inspecting the map. The
screenshot harness emitted resource-leak warnings on exit both before and after.
The repository-wide look checker already reported two errors before this change.

Run the deterministic modifier smoke check:

```
./Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tests/test_vegetation_modifiers_standalone.gd
./Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tests/test_vegetation_water.tscn
```

Known limits: the reusable terrain filter has no texture-blend provider or automatic
sand-mesh sampling; there is no generalized authoring UI for masks or bake controls;
and adjacency, extraction-area protection, and a real gameplay performance benchmark
still need validation before extending this beyond the proof of concept.
