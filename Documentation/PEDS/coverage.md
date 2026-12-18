# PEDS decision coverage

The 216 IDs follow the supplied planning baseline. The first 110 correspond to the two individually confirmed rounds. Each row points to implementation and evidence below. **Checked** describes the specific automated or capture checks in that group. **Implemented** indicates a code path without an isolated visual acceptance test. The limits column takes precedence over either status.

| Evidence | Implementation and repeatable check |
|---|---|
| Build | [Generation](../../tools/peds/generate.gd), [paired storage](../../addons/peds/bundle.gd), [Blender](../../tools/peds/fracture.py) and [PBR](../../tools/asset_pipeline/peds.py). Run the [build commands](README.md#unattended-use) and inspect the [zone manifests](../../addons/peds/published/). |
| Survey | [Compiler](../../addons/peds/compiler.gd) and [geometry](../../addons/peds/geometry.gd). [Fixture](../../tools/peds/verify.gd) checks room, door, terrain inputs, signs, connectivity, packed channels, cache changes and per-instance variation. See the classifications in the manifests. |
| Finish | [Shared shader](../../addons/peds/weather.gdshaderinc), [standard adapter](../../addons/peds/standard.gdshader) and [variant test](../../tools/peds/shaders.gd). Inspect [paired views](compare.html) and shader results. Compilation alone cannot verify a specific artistic treatment. |
| Placement | [Candidates](../../addons/peds/placement.gd), [corner fitting](../../addons/peds/corners.gd) and [library](../../tools/peds/library.gd). Run the fixture for clearance, depth, orientation, corner replacement and seat extents. Inspect physical counts in the manifests. |
| Context | [Profiles](../../addons/peds/profiles.gd) and [weights](../../addons/peds/library/profiles.json). The fixture checks combinations of four climates, seven conditions and nine usages, opt-in residue, upkeep and structural independence. See the four [capture sets](compare.html). |
| Editor | [Panel](../../addons/peds/plugin.gd) and [editor check](../../tools/peds/editor_check.gd). Repeat preview, serialization and undo checks using the editor command in the guide. The CLI lifecycle covers discovery, layer regeneration, validation, rollback and redo. |
| Draw | [Runtime](../../addons/peds/runtime.gd), [review scene](../../tools/peds/review.gd) and [regression driver](../../tools/peds/pipeline.py). Run capture and report. The fixture also checks thermal ticks, impact response and three sector cycles. See [measurements](results.md). |
| Raid | [Deployment](../../scripts/raid/raid.gd), [Whiteout sectors](../../scripts/world/whiteout/block.gd) and [impact notification](../../scripts/combat/ballistics.gd). Review compares protected state before and after installation and removal. See [gameplay checks](results.md). |

Automatic conversion skips skinned and blend-shape meshes, missing normals, non-triangle ArrayMesh surfaces and occupied custom channels. The Godot adapter assumes metre units, upright buildings, compatible material slots and static topology. Imported exceptions can use a tagged shell or a separate prepared visual copy.

| ID | Decision | Evidence | Result and limits |
|---|---|---|---|
| R1-01 | Generation timing | Build | Checked |
| R1-02 | System scope | Build | Tagged static roots are supported. Infrastructure-specific rules remain future work. |
| R1-03 | Existing building integration | Build | Checked |
| R1-04 | Generation granularity | Build | Checked |
| R1-05 | Generation consistency | Build | Checked |
| R1-06 | Original asset preservation | Build | Checked |
| R1-07 | Pipeline integration | Build | Checked |
| R1-08 | Automation level | Build | Checked |
| R1-09 | Visual realism | Finish | Implemented |
| R1-10 | Default deterioration | Finish | Implemented |
| R1-11 | Detail distribution | Finish | Implemented |
| R1-12 | Weathering scale | Finish | Implemented |
| R1-13 | Material differentiation | Finish | Implemented |
| R1-14 | Texture repetition | Finish | Implemented |
| R1-15 | Color variation | Finish | Implemented |
| R1-16 | Visual consistency | Finish | Implemented |
| R1-17 | Chipped corners | Finish | Implemented |
| R1-18 | Crack generation | Finish | Cracks have normal and height response. Geometry is limited to localized chipped returns and physical spalls. |
| R1-19 | Exposed underlying materials | Finish | Implemented |
| R1-20 | Structural damage | Finish | Implemented |
| R1-21 | Geometry analysis | Survey | Checked |
| R1-22 | Collision handling | Survey | Checked |
| R1-23 | Geometry processing | Survey | Checked |
| R1-24 | Mesh variation | Build | Checked |
| R1-25 | Biome profiles | Build | Checked |
| R1-26 | Organic growth | Context | Checked |
| R1-27 | Water damage | Context | Checked |
| R1-28 | Sun exposure | Context | Checked |
| R1-29 | Ground-level weathering | Context | Checked |
| R1-30 | Snow and frost | Context | Checked |
| R1-31 | Dust and sand | Context | Checked |
| R1-32 | Vegetation interaction | Context | Checked |
| R1-33 | Interior detailing | Context | Checked |
| R1-34 | Building condition | Context | Checked |
| R1-35 | Room awareness | Context | Checked |
| R1-36 | Faction occupation | Context | Checked |
| R1-37 | Historical damage | Context | Checked |
| R1-38 | HELIX contamination | Context | Checked |
| R1-39 | Human contact wear | Context | Checked |
| R1-40 | Repairs | Context | Checked |
| R1-41 | Rendering architecture | Draw | Checked |
| R1-42 | Detail mesh batching | Draw | Checked |
| R1-43 | Detail LOD | Draw | Checked |
| R1-44 | World streaming | Draw | Checked |
| R1-45 | Performance budgets | Draw | Local budgets exist. Some close views exceed them on Iris Xe. |
| R1-46 | Editor interface | Editor | Implemented |
| R1-47 | Regeneration | Editor | Implemented |
| R1-48 | Batch processing | Editor | Implemented |
| R1-49 | Quality validation | Editor | Implemented |
| R1-50 | Gameplay integration | Raid | Checked |
| R2-01 | Geometry analysis backend | Survey | Checked |
| R2-02 | Geometry input compatibility | Survey | Only static triangle shells with compatible vertex layouts. See the exclusion list below. |
| R2-03 | Surface classification | Survey | Checked |
| R2-04 | Curvature detection | Survey | Checked |
| R2-05 | Edge detection | Survey | Checked |
| R2-06 | Surface adjacency | Survey | Checked |
| R2-07 | Opening detection | Survey | Uses authored and inferred opening cues. Untagged voids without frames require manual protection. |
| R2-08 | Interior detection | Survey | Checked |
| R2-09 | Terrain proximity | Survey | Checked |
| R2-10 | Geometry analysis caching | Survey | Checked |
| R2-11 | Mask generation timing | Survey | Checked |
| R2-12 | Mask coordinate system | Survey | Checked |
| R2-13 | Mask storage | Survey | Checked |
| R2-14 | Mask resolution | Survey | Vertex density and analytic boxes follow the model. The two detail textures are fixed at 512 px. |
| R2-15 | Curvature masks | Survey | Checked |
| R2-16 | Ambient occlusion masks | Survey | Checked |
| R2-17 | Exposure masks | Survey | Checked |
| R2-18 | Moisture masks | Survey | Checked |
| R2-19 | Contact wear masks | Survey | Checked |
| R2-20 | Mask combination | Survey | Checked |
| R2-21 | Shader organization | Finish | Implemented |
| R2-22 | Material layering | Finish | Implemented |
| R2-23 | Layer blending | Finish | Implemented |
| R2-24 | PBR channel integration | Finish | Implemented |
| R2-25 | Normal map blending | Finish | Implemented |
| R2-26 | Texture projection | Finish | The StandardMaterial adapter uses dominant-axis projection. Full triplanar is inherited from supported custom materials. |
| R2-27 | Texture anti-tiling | Finish | Implemented |
| R2-28 | Detail texture scale | Finish | Implemented |
| R2-29 | Material instance variation | Finish | Implemented |
| R2-30 | Shader complexity management | Finish | Implemented |
| R2-31 | Material degradation model | Finish | Implemented |
| R2-32 | Paint deterioration | Finish | Implemented |
| R2-33 | Concrete deterioration | Finish | Implemented |
| R2-34 | Brick deterioration | Finish | Implemented |
| R2-35 | Metal deterioration | Finish | Implemented |
| R2-36 | Wood deterioration | Finish | Implemented |
| R2-37 | Plaster deterioration | Finish | Implemented |
| R2-38 | Damage depth | Finish | Implemented |
| R2-39 | Displacement effects | Finish | Implemented |
| R2-40 | Damage boundary quality | Finish | Implemented |
| R2-41 | Noise architecture | Finish | Implemented |
| R2-42 | Weathering distribution | Finish | Implemented |
| R2-43 | Building-wide coherence | Finish | Implemented |
| R2-44 | Modular seam handling | Finish | Shared world space and welded supporting edges. Unmatched topology still needs inspection. |
| R2-45 | Color variation | Finish | Implemented |
| R2-46 | Weathering scale separation | Finish | Implemented |
| R2-47 | Gravity direction | Finish | Implemented |
| R2-48 | Repeated asset variation | Finish | Implemented |
| R2-49 | Weathering effect priority | Finish | Implemented |
| R2-50 | Artistic constraints | Finish | Implemented |
| R2-51 | Dynamic wetness | Draw | Checked |
| R2-52 | Dynamic frost and snow | Draw | Checked |
| R2-53 | Drying behavior | Draw | Checked |
| R2-54 | Runtime deterioration | Draw | Checked |
| R2-55 | Runtime shader inputs | Draw | Checked |
| R2-56 | Rendering compatibility | Draw | Custom shader composition is restricted to the tested project list. |
| R2-57 | Mask debugging | Editor | Implemented |
| R2-58 | Material validation | Finish | Implemented |
| R2-59 | Performance validation | Draw | Timing is recorded on one integrated GPU only. |
| R2-60 | Generation reproducibility | Build | Checked |
| R3-01 | Chipped corners | Finish | Implemented |
| R3-02 | Peeling paint | Finish | Implemented |
| R3-03 | Hairline cracks | Finish | Implemented |
| R3-04 | Large fractures | Finish | Large cracks share a procedural network with localized spalls and chipped variants. No topology split along an arbitrary crack. |
| R3-05 | Concrete spalling | Finish | Implemented |
| R3-06 | Exposed reinforcement | Placement | Synthetic reinforcement pocket and geometry checks. No exposed steel in the recent-abandonment pilot captures. |
| R3-07 | Brick deterioration | Finish | Implemented |
| R3-08 | Rust | Finish | Implemented |
| R3-09 | Rust runoff | Finish | Implemented |
| R3-10 | Water streaks | Finish | Implemented |
| R3-11 | Efflorescence | Finish | Implemented |
| R3-12 | Moss | Finish | Implemented |
| R3-13 | Lichen | Finish | Implemented |
| R3-14 | Mildew | Finish | Implemented |
| R3-15 | Algae | Finish | Implemented |
| R3-16 | Vines | Placement | Implemented |
| R3-17 | Roots | Placement | Requires nearby vegetation and crack intensity. Inspect exact root-to-fracture alignment. |
| R3-18 | Wood rot | Finish | Implemented |
| R3-19 | Dust | Finish | Implemented |
| R3-20 | Sand | Finish | Implemented |
| R3-21 | Rubble | Placement | Implemented |
| R3-22 | Paint fragments | Placement | Implemented |
| R3-23 | Broken glass | Placement | Near glazing with a damage weight. No inference about whether a live breakable pane has broken this raid. |
| R3-24 | Soot | Finish | Implemented |
| R3-25 | Contact wear | Finish | Implemented |
| R3-26 | Historical repairs | Finish | Implemented |
| R3-27 | Faded markings | Finish | Implemented |
| R3-28 | Frost | Finish | Implemented |
| R3-29 | Snow | Finish | Implemented |
| R3-30 | HELIX residue | Finish | Implemented |
| R3-31 | Causal effect relationships | Placement | Implemented |
| R3-32 | Compatibility, density, scale and placement constraints | Placement | Implemented |
| R3-33 | Surface contact | Placement | Checked samples and library bounds. Manual inspection still needed at thin obstacles. |
| R3-34 | Shared masks and damage origins | Placement | Spatial and condition masks correlate effects. A specific debris piece is not linked to an exact chip. |
| R3-35 | Door, window, loot and traversal clearance | Placement | Implemented |
| R3-36 | Extreme wear requires condition or authored zone | Placement | Implemented |
| R4-01 | Combined climate, condition, usage and historical profiles | Context | Implemented |
| R4-02 | Woodlands — Temperate | Context | Implemented |
| R4-03 | Everglades — Subtropical | Context | Implemented |
| R4-04 | Whiteout — Alpine | Context | Implemented |
| R4-05 | Western airbase — Arid | Context | Tested on Warehouse A, a substitute for the western airbase. |
| R4-06 | Seven condition presets | Context | Implemented |
| R4-07 | JCC occupied | Context | Implemented |
| R4-08 | Redline occupied | Context | Implemented |
| R4-09 | Eidolon research | Context | Implemented |
| R4-10 | Residential | Context | Implemented |
| R4-11 | Industrial | Context | Implemented |
| R4-12 | Medical | Context | Implemented |
| R4-13 | Military | Context | Implemented |
| R4-14 | Flooded | Context | Implemented |
| R4-15 | Fire-damaged | Context | Implemented |
| R4-16 | HELIX contaminated | Context | Implemented |
| R4-17 | Occupation does not automatically change structural condition | Context | Implemented |
| R4-18 | Commercial semantic profile from implementation goal | Context | Implemented |
| R5-01 | Building discovery | Survey | Checked |
| R5-02 | Material detection | Survey | Checked |
| R5-03 | Profile assignment | Survey | Checked |
| R5-04 | Room detection | Survey | Checked |
| R5-05 | Generation preview | Editor | Implemented |
| R5-06 | Layer controls | Editor | Implemented |
| R5-07 | Manual painting | Editor | Viewport brushes on authored geometry. Use JSON volumes on runtime-built shells. |
| R5-08 | Exclusion volumes | Editor | Implemented |
| R5-09 | Seed controls | Editor | Implemented |
| R5-10 | Batch generation | Editor | Map wildcard and multi-cabin batch exercised. No claim of full-map visual sign-off. |
| R5-11 | Undo/redo | Editor | Implemented |
| R5-12 | Asset generation | Build | Checked |
| R5-13 | Texture generation | Build | Checked |
| R5-14 | Asset caching | Build | Checked |
| R5-15 | Quality reports | Build | Checked |
| R5-16 | Generation manifests | Build | Checked |
| R5-17 | Rollback | Editor | Implemented |
| R5-18 | CLI automation | Build | Checked |
| R6-01 | Multi-tier LOD | Draw | Numerical thresholds tuned for the pilots. Moving-camera transitions need target-hardware review. |
| R6-02 | Chunked MultiMesh batching for compatible detail geometry | Draw | Checked |
| R6-03 | Shared PBR textures, atlases and material resources | Draw | Checked |
| R6-04 | Adaptive decal budgets based on building size and importance | Draw | Checked |
| R6-05 | Distance-based shader simplification | Draw | Checked |
| R6-06 | Selective triplanar and parallax sampling | Draw | Checked |
| R6-07 | Existing map streaming integration | Draw | Checked |
| R6-08 | No continuous per-building processing during raids | Draw | Checked |
| R6-09 | No collision for purely cosmetic details | Draw | Checked |
| R6-10 | Cached geometry analysis and incremental regeneration | Build | Checked |
| R6-11 | Deterministic multiplayer-compatible visual generation | Raid | Deterministic bake and local visual-only application. No two-client visual comparison. |
| R6-12 | Configurable environmental detail quality settings | Raid | Checked |
| R6-13 | Automated CPU, GPU, VRAM and draw-call regression testing | Draw | Checked |
| G-01 | Audit and baseline visual/performance measurements | Build | Checked |
| G-02 | Projected decals and reusable offline geometry physically validated | Placement | Implemented |
| G-03 | No expensive destructive mesh operations during gameplay | Draw | Checked |
| G-04 | Runtime integration with existing weather and temperature systems | Draw | Checked |
| G-05 | Visual HELIX effects introduce no independent hazards | Raid | Checked |
| G-06 | Collision, navigation, AI pathfinding and behavior preserved | Raid | Checked |
| G-07 | Loot placement and interactions preserved | Raid | Checked |
| G-08 | Doors, windows, traversal and quest locations preserved | Raid | Checked |
| G-09 | Vehicle and helicopter access and extraction preserved | Raid | Automated vehicle and aircraft suites only. No manual fly-through of each site. |
| G-10 | Faction behavior, multiplayer, map streaming and persistence preserved | Raid | No full live multiplayer run. See co-op results. |
| G-11 | No unauthorized gameplay-affecting structural changes | Raid | Checked |
| G-12 | Adaptive measurable performance budgets before rollout | Draw | Incremental overruns are recorded. Keep rollout limited. |
| G-13 | Existing building automatic generation and distinct coherent instances | Build | Checked |
| G-14 | Geometry/material/context fidelity, physical depth and seamless modules | Finish | Representative images and synthetic checks. Review unmatched joints individually. |
| G-15 | All supported climates validated | Context | All four climates are represented. The arid test uses a substitute site. |
| G-16 | Deterministic, reversible and incremental pipeline | Build | Checked |
| G-17 | Automated validation without unresolved critical errors | Build | See the complete results and unresolved conditions. |
| G-18 | Production pipeline and pilot delivery | Build | Checked |
| G-19 | Approved requirements and documented autonomous decisions | Build | Checked |
| G-20 | Visibility culling, existing LOD and world streaming integration | Draw | Sector lifecycle exercised. No long-distance traversal capture. |
| G-21 | No unnecessary physics processing | Draw | Checked |
