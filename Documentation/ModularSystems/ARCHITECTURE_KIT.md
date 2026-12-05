# Architecture kit

How facilities get built from reusable parts. Part of the [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md). **PROPOSED**; Phase 2 builds the first modules.

## 1. Approach: dress the shells, don't replace them

Buildings are currently produced three ways:

| Map | Source of truth |
|---|---|
| Outbreak Perimeter | Edited scenes; shell meshes baked |
| Everglades, Shipping Terminal, Eidolon | Generators in `tools/maps/`, which **overwrite** their scenes. The terminal and Eidolon reuse the Everglades shell builder |

The generators already give walls, openings, floors, collision and navigation that work, at arbitrary dimensions. So the kit is a **second layer driven by the same room and opening data**:

```
room/opening data ──> shell builder (structure, collision, navmesh)   unchanged behaviour
                 └──> kit placer   (frames, trim, ceilings, services, damage)   new, no gameplay collision
```

This keeps floor plans, cover and navigation intact, works on existing maps, and never needs a room redrawn to fit a grid. Extend shared builders through subclassing or hooks (Eidolon's `fixtures` callables), because edits to the Everglades shell builder affect three maps.

Hand-built Perimeter buildings get the same modules placed as scene nodes.

## 2. Grid, pivots and snapping

**Grid**

| Step | Use |
|---|---|
| 1.2 m | Planning module for new construction: bays, window rhythm, columns |
| 0.6 m | Half bay; ceiling tiles; panels |
| 0.3 m | Narrow pieces; wall thickness |
| 0.1 m | Placement snap for everything else |
| 90° | Default rotation; 45° for ducts and pipes. Whole buildings may sit at any angle |

Existing rooms use arbitrary dimensions. A **span filler** covers any length: as many 2.4 m or 1.2 m modules as fit, then one stretch piece for the remainder. World-space triplanar materials make stretching invisible; trim sheets tile along their length. Pieces with UVs-dependent features (a socket, a louvre) are never stretched.

**Heights** (matching the current generators)

| Level | Floor to floor | Clear |
|---|---|---|
| Institutional ground | 4.5 | 4.24 |
| Standard upper | 3.6 | 3.34 |
| Tall hall | per map | 6.2 in Eidolon cooling |
| Floor finish build-up | | 0.06 above ground |
| Suspended ceiling | | at 2.8–3.0, services above |

**Pivots**

| Module type | Origin | Axes |
|---|---|---|
| Wall, trim, pipe, duct, tray runs | Start of run, floor level, on the wall centreline | Runs along +X; thickness centred on Z |
| Face-mounted fixtures and panels | Back face, bottom edge | Back at z = 0, front +Z (existing prop rule) |
| Door and window modules | Centre of the opening, floor level | Wall runs along X |
| Floor and ceiling tiles | Minimum corner | +X, +Z |
| Columns | Centre of base | |

**Names:** `kit_<set>_<type>_<variant>_<width>`, for example `kit_inst_wallpanel_clean_120`. Sets: `inst` (institutional and corporate), `ind` (industrial), `med` (MedTac clinical), `res` (residential).

## 3. Connection standards

- Runs connect end to end at the pivot; no overlap, no gap.
- Corners are their own pieces (inside and outside). Don't mitre by intersecting two runs.
- Different materials keep at least 2 mm apart. Trim stands at least 5 mm proud of its wall.
- Pipes and ducts use standard connectors: pipe diameters 0.05, 0.10 and 0.20 m; duct sections 0.4 × 0.3 and 0.8 × 0.5 m. Every run ends in a fitting, a wall sleeve or a visible break.
- Pipe and duct centrelines sit at fixed offsets from wall and ceiling (0.15 m) so separate runs meet.
- A module declares what it covers, so the placer doesn't put a switch behind a door.

## 4. Gameplay rules

| Rule | Value |
|---|---|
| Kit collision | None for trim, frames and thin services. Columns, partitions and machinery get box collision and a map QA run |
| Doorway clear width | 1.55 m default (navmesh-safe at any building angle); 2.4 double; 1.2 only on axis-aligned buildings, verified |
| Door height | 2.12; tall framed openings 4.2 |
| Wall projection into corridors | 0.25 m or less between 0.1 and 2.1 m high |
| Overhead clearance | 2.3 m minimum under any service run |
| Cover | A module that looks like cover stops bullets as it looks; one that doesn't look solid doesn't block |
| Geometry change | Bump `Zone.GEOMETRY_VERSION` |
| Map pieces | Removed after building; gameplay keeps no references |

## 5. Module catalogue

Priority 1 modules are the Phase 2 prototype set.

### Structure

| Group | Modules | Priority |
|---|---|---|
| Walls | Plain bay 1.2 and 2.4, stretch filler, wainscot, tiled lower, panelled, glazed partition, exterior cladding bay | 1 |
| Corners and ends | Inside, outside, T junction, end cap, corner guard | 1 |
| Floors | Slab finish (tile, vinyl, concrete, raised access, grating), threshold strip, floor drain, expansion joint | 1 |
| Ceilings | 0.6 grid with tile, missing tile and hanging tile; exposed slab with beams; bulkhead | 1 |
| Columns and beams | Concrete square 0.4, steel I section, base plate, capital, beam run, bracket | 1 |
| Stairs and rails | Stringer, nosing, handrail, guard rail, landing edge | 2 |

### Openings

| Group | Modules | Priority |
|---|---|---|
| Door frames | Steel frame 1.55 and 2.4, architrave, threshold | 1 |
| Door leaves | Solid, glazed vision panel, security, airlock; closer, handle, push plate. Leaves stay `Door` nodes | 1 |
| Windows | 1.2 × 1.4 frame, mullions, sill, intact, cracked, broken, boarded | 1 |
| Special | Roller shutter, observation window, service hatch | 2 |

### Trim

Skirting, chair rail, crash rail, cornice or ceiling edge, kick plate. All from `trim_institutional` ([material standards](../ArtDirection/MATERIAL_STANDARDS.md#7-trim-sheets-atlases-and-decals)). Priority 1.

### Services

| Group | Modules | Priority | Reuse |
|---|---|---|---|
| Pipes | Straight, elbow, tee, valve, flange, hanger, wall sleeve | 1 | Compare Poly Haven modular pipe sets |
| Ventilation | Straight, elbow, transition, diffuser, grille, hood | 1 | Modular props vents; Poly Haven air ducts |
| Electrical | Conduit, junction box, panel, switch, socket | 1 | `mod_encl_*`, `mod_tray_*` |
| Lighting fixtures | Panel, batten, caged lamp, high bay, emergency, exit sign | 1 | `light_ceiling*`, `mod_sign_exit`; each fixture carries its light |
| Safety | Extinguisher, hose reel, call point, eyewash, signs | 2 | `mod_fire_*`, `mod_wall_eyewash`, `mod_sign_*` |
| Industrial plant | Platform, ladder, catwalk, tank saddle, machine plinth | 2 | |

### Partitions and detail

| Group | Modules | Priority |
|---|---|---|
| Partitions | Stud wall, half-glazed screen, mesh cage, privacy curtain track, cubicle panel | 2 |
| Damage | Broken drywall with studs, spalled concrete with rebar, collapsed ceiling section, fallen duct, rubble apron, barricade | 2 |
| Biological | Growth on junctions, breached containment panel, sealed plastic sheeting | 3 |
| Decals | Leaks, cracks, scuffs, signage, blood (existing system) | 1 |

## 6. Material reuse

- Each set uses at most 6 tiling families plus its trim sheet.
- A module uses 1–3 slots.
- Colour changes are tint parameters, not new modules or textures.
- Department identity comes from tint, signage and fixtures over the same modules.

## 7. Avoiding repetition

- At least 3 variants of any module used in long runs, chosen deterministically from position.
- Break rhythm deliberately: a missing panel, a replaced tile, an open access hatch.
- No identical dressing in adjacent rooms.
- Review a 20 m corridor from one end; if the repeat is countable, add variation.

## 8. Building the kit

- Author in Blender with a script per set, following `tools/props/blender/propkit.py` (metres, `Mats` names as material names, automatic checks).
- Import third-party modular sets only when their dimensions fit or can be cut to fit.
- Merge a room's static kit pieces per material, or batch by room, so draw calls stay in budget.
- **Acceptance:** build four test rooms (laboratory, corridor with corner and junction, office with windows, plant room) at both storey heights, one at 30° to the axes. Check seams, coplanar faces, navmesh through every door, and the frame budget.
