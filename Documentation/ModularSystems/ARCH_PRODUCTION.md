# Architectural block system: production pass

Scope: what changed from the proof of concept, what the catalog now holds, how variation and assembly work, the MedTac
facility, and performance and limits. Background and rules: [ARCH_BLOCK_SYSTEM.md](ARCH_BLOCK_SYSTEM.md). Adding
components: [ARCH_AUTHORING.md](ARCH_AUTHORING.md).

Out of scope, on purpose: furniture and props, layout generation, map generation, any AI or autonomous building, and
rebuilding existing maps. Nothing here touches a zone or a raid.

## 1. Review of the proof of concept, and what changed

The proof of concept worked and its 1690 checks still pass unchanged apart from three edits (listed below). It was
stabilised rather than rewritten.

| Weakness found | Change |
|---|---|
| Socket compatibility was a constant (`ArchRules.PAIRS`) | Socket kinds are data: `socket_kinds` in the catalog, with pair, layer, match mode, tolerance, check, level rule. A new kind needs no code. |
| Walls, slabs and generators were one large `ArchGeom` | `ArchWall`, `ArchWallDetail`, `ArchSlab` and `scripts/arch/gen/*` generators; `ArchGeom` dispatches through a registry, so a generator is a script named in the catalog. |
| Components were edited in one Python file | `tools/arch/fam_*.py` per family; plus drop-in JSON in `data/arch/authored/` with no Python or engine change. |
| T-junctions needed a 0.3 m post | Real wall tees; per-node thickness; thickness-transition pieces. |
| Ceilings could not hang below wall heads | `ceiling_hang` socket kind and `inset`; suspended and industrial ceilings. |
| Intersection test was quadratic | 4 m grid broad phase. |
| Range ends could be invalid (a window wider than its wall) | The build script narrows ranges to what a wall's openings and profile allow; `tools/arch/validate_authored.tscn` and `test_arch_pro` build every component at every range end. |
| A seed-less mesh cache | Parts with a finish or damage are "seeded" and the cache key includes the seed. |

Edits to the old tests: `ArchRules.PAIRS` became `ArchRules.has_kind`, edge and facing lookups skip decorative sockets,
and the corridor test accepts a wall tee or a post at a junction. Component resources are exported only for
non-authored components.

Bug found while doing this: `ArchPart._pick` could index negatively for a hash of `INT64_MIN`; it now uses `posmod`.

## 2. The catalog

82 components in seven groups, 62 procedural, 16 handcrafted and 3 hybrid (+1 drop-in example), five prefabs
("assemblies"), 18 socket kinds in three layers, four finish sets, four kits.

| Group | Count | Examples |
|---|---|---|
| structural | 14 | foundation, corners, tee, junction post, concrete and steel columns, beams, piers, brackets, ceiling struts |
| wall | 20 | concrete, damaged, tapered, stepped, reinforced, industrial metal, lab panel, curtain glass, recess, tee, corners, thickness transition |
| opening | 10 | interior, double, security, containment, sliding, industrial and roller doors; observation window, glass partition |
| floor_ceiling | 9 | concrete, industrial plate and grating, raised access, foundation, ramp transition, landing; suspended, industrial and concrete ceilings |
| stair | 8 | standard, concrete, industrial and metal stairs, a landing slab, railings (standard, glass) and an industrial guardrail |
| detail | 10 | skirting, cornice, crash rail, sill, panels, corner trim |
| infrastructure | 10 | duct, cable tray, conduit, pipe support, HVAC housing, vent, light panel |

Kits: `shared` (every kit includes it), `medtac` (65 components), `corporate` (43), `industrial` (53). A component lists
the kits that offer it; `ArchCatalog.by_kit` returns them.

The count excludes trivial variants: a door's swing, double, security, containment, sliding and roller leaves are
different mechanisms; colour, ageing, damage and finish are parameters, not components.

## 3. Variation

Geometry and surface are separate. A finish never changes size, sockets or collision (`test_arch_pro` asserts this).

* **Geometry**: parameters inside `ranges`: length, height, thickness, openings, style (`plain`, `panelled`, `ribbed`,
  `pilastered`, `plated`), panel pitch, joint spacing, top profile, thickness and height at the far end.
* **Material**: `colour` and `variant` choose a PBR family and wear level; `materials` overrides a slot.
* **Surface overlays**: a finish row (`concrete`: clean, painted, aggregate, water_damaged, cracked, repaired,
  contaminated; `metal`, `drywall` and `floor` sets) adds flat stain, crack, patch and streak patches 3 mm proud of the face.
* **Damage**: `damage` 0 to 1 breaks the wall's top edge with a seeded jagged profile. A wall with damage, a slope or a
  changing thickness cannot carry openings; the validator says so.
* **Panel configuration**: the wall styles above and `pitch`.
* **Determinism**: `finish: "auto"` picks a row from the set by the part's `seed` (a hash of the assembly seed, the layout
  label and the piece index in layouts); the same seed gives the same mesh byte for byte. `ArchLayout.build(seed)` varies a
  whole building by one number.

## 4. Assembly

Sockets carry a kind, a layer (structural, architectural, decorative), a normal, a position, a width and a height. A
component can have several kinds at once: a wall has `wall_end`, `wall_base`, `wall_top` and mount faces.

* `solve_snap` is a dry run: it returns the transform or the reason. `snap`, `find_snaps` (the editor's snap tool),
  `connect_existing`, `remove`, `replace`, `move` and `add_prefab` build on it. `replace` and `move` keep every
  connection that still holds and return the rest.
* Match modes: `point`, `line`, `mount` (a face, with `up` for height and `slide` along it) and `face`.
* Layout: a graph of nodes and edges with fill lists of components, transition pieces and per-node thickness; three-way
  nodes become tees and corners follow the angle (135 degrees included); `base_y` stands a layout on a raised floor; several
  layouts can share one assembly.
* Levels: slabs have an elevation, ramps (`rise`) and an `inset`; ceilings have heights; landings and stair flights
  take a rise; railings seat on slab edges (`rail_seat`).
* Prefabs: parts with `at` or `snap`, string parameters starting `=` are expressions, `connect` closes rings (the
  containment airlock is a closed ring of two doors, four corners and two walls).
* Persistence: `to_dict`, `from_dict`, `to_json`, `from_json`; the round trip is exact.

## 5. The MedTac facility

`ArchFacility` builds a 40 x 17 m two-storey facility (centreline dimensions) from the catalog, the layout engine and the
assembly engine only. No furniture and no props.

* Ground floor: laboratory, a 0.3 m containment block with a closed airlock, a plant room with an industrial deck,
  office, reception, server room and a stair hall around a foundation slab; a 2.4 m corridor with one door of every kind;
  observation windows and glass partitions between the labs and the corridor.
* Level 1 (y = 3.54): a laboratory 4.24 m high under a concrete ceiling with a glazed cell, offices with thin 0.1 m
  partitions, a conference room with a chamfered corner on a raised floor, a long corridor and a railed void over a
  concrete stair that climbs 3.54 m.
* Ceiling heights 2.7, 3.2, 3.34 and 4.24 m; wall thicknesses 0.1, 0.15 and 0.3 m with transitions; 43 distinct components.
* Variation: `finish: auto` on every wall, slab and ceiling, so concrete is clean, painted, aggregate, water-damaged,
  cracked or repaired by seed.
* Trim and services mounted on wall faces through the same socket rules: skirting, cornice, vents, trays, conduit, pipe
  supports, panels, sills and HVAC housings.

It validates with 0 errors (10 informational open ends, sockets left open deliberately) and builds deterministically.

Views (`LH_ARCH_VIEW=fac_top` and so on through `tests/screenshot.tscn -- scene:res://scripts/arch/arch_view.gd`): in
[arch_screens/](arch_screens/): `fac_top`, `fac_ground`, `fac_south`, `fac_corridor`, `fac_stairs`, `fac_lab`,
`fac_airlock`, `fac_upper_hall`, `fac_conference`.

## 6. Performance

Measured by `tools/arch/facility_probe.tscn` on the development machine (headless, one run, Windows):

| What | Value |
|---|---|
| Placements | 225 (166 before trim and services) |
| Layout and assembly | about 200 ms, mostly seat connections (42 ms) and the stair (15 ms) |
| `validate()` including intersections | 13 ms |
| Node build | about 160 ms |
| Generated triangles | 21,400, of which 12,300 are detail (overlays, trim, mullions) |
| Surfaces / collision shapes / top-level nodes | 56 / 353 / 7 without chunking, 47 with `chunk: 16` |

What is done:

* **Batching.** One mesh per material per group; simple geometry is never a node of its own. A building is a handful of nodes.
* **Shared materials.** One material per key; variation is in the key, not in copies. No per-frame material parameters.
* **Mesh cache.** Per definition and parameters (and seed when seeded), so a hundred identical walls cost one mesh.
* **Detail LOD.** Slots named `detail` and `overlay_*` go to separate groups with `visibility_range_end` (`detail_range`
  option, default 40 m), which drops 57 percent of the triangles beyond that distance.
* **Chunking.** `chunk` splits groups by a grid cell and storey so frustum culling and visibility ranges work per region.
* **Occlusion.** `occluders: true` builds one `ArrayOccluder3D` from the structural prisms.
* **Collision simplification.** Collision is convex prisms from the part (a few per part, boxes where possible), merged into
  one `StaticBody3D`; ramps use 4 slices (ceilings) or 8 (floors); decorative and detail slots carry none.
* **MultiMesh.** Not used. Repeated pieces are already one surface through the mesh cache and batching; MultiMesh helps
  for hundreds of identical instances (a fence line), which this kit does not produce. Kit GLB modules are the only
  instanced items.
* **Profiling.** `facility_probe.tscn` prints step timings with `LH_ARCH_TRACE=1`.

Limits (documented, not enforced): about 500 placements per assembly before `validate()` should move off the main
thread; a wall piece is at most 12 m; a chunk should hold under about 20,000 triangles; keep the number of `StaticBody3D`
shapes under about 2,000 per building.

## 7. Known limitations

* The facility is a fixed plan; it is a demonstration, not a generator. There is no automatic room or layout generation.
* Overlays are flat patches, not a texture blend, so a heavily damaged surface looks patchy at close range.
* Walls with damage, slope or a thickness change cannot carry openings (the geometry would have to be cut twice).
* Free-standing partitions that cross a suspended ceiling intersect it by the ceiling's thickness; the facility puts the
  glazed cell where the ceiling is high instead. A component with no sockets (`ceiling_strut`) can only be placed freely.
* `wall_window_opening` and the other opening walls have a fixed opening width per component; resizing a wall does not
  resize its opening. Use `openings` in the fill, or a differently sized component.
* LOD is by visibility range on detail only, not by generated lower-resolution meshes.
* The editor is a minimal tool: it places, snaps and edits, but has no gizmo and no multi-view.
* Nothing is wired into a map, a raid, navigation or lighting bake.
