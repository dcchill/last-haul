> Supersession (2026-12-07): [Cinematic Low-Poly Biopunk v4](LAST_HAUL_ART_BIBLE.md) overrides conflicting numbers, texture filtering, proportions and visual guidance below. This text records the legacy production system; frozen maps retain it. New adoption is opt-in through the Eden benchmark.

# Performance and technical standards

Part of the [art bible](LAST_HAUL_ART_BIBLE.md). The game must scale across gaming hardware; don't tune only for the development PC. Low-poly savings are spent on materials and light.

## 1. Target hardware (DECIDED, D5, 2026-12-06)

The owner set the minimum at a GTX 1660 build, and High to Ultra at an RTX 4080 or 4090. The recommended tier between them stays as proposed.

| Tier | Class of GPU | Target | Preset |
|---|---|---|---|
| Minimum (DECIDED) | GTX 1660 / RX 5600, 6 GB; 6-core CPU; 16 GB RAM | 1080p, 60 fps with upscaling | Low |
| Recommended | RTX 3060 / RX 6700, 8–12 GB | 1080p–1440p, 60 fps | High |
| High to Ultra (DECIDED) | RTX 4080 / 4090 | 1440p+, high refresh | High, Ultra |

## 2. Frame budgets

At 60 fps there are 16.6 ms. Limits for ground-level gameplay views on the recommended tier:

| Measure | Limit (PROPOSED) |
|---|---|
| Draw calls | 2,500 |
| Primitives in frame, shadow passes included | 3.5 million |
| Texture memory per zone | 1.0 GB on High, 700 MB on Low |
| Total video memory | under 4.5 GB, to fit a 6 GB card |
| Zone load, cold navmesh | no worse than today plus 20 % |
| Script and physics CPU time | not increased by art changes |

## 3. Baseline at the start of Phase 1

Captured with `tests/screenshot.tscn`, `raid:` views with the `p` flag, 1280×720 window, the machine's saved settings. **Machine: RTX 4090 / i7-14700K, far above the target tiers, so frame rates say nothing about minimum hardware.** Draw calls and primitives carry over. These are single samples.

| Zone | View (`raid:` args) | Draw calls | Primitives | fps | Nodes | Infected |
|---|---|---|---|---|---|---|
| perimeter | `0,1.6,0,0,0,p` | 1,334 | 1.79 M | 158 | 32,083 | 57 |
| perimeter | `0,45,0,45,-25,Fp` | 1,611 | 1.73 M | 189 | 32,083 | 57 |
| everglades | `0,1.6,0,0,0,p` | 1,979 | 1.35 M | 180 | 9,962 | 22 |
| everglades | `0,45,0,45,-25,Fp` | 1,737 | 1.50 M | 61 | 9,959 | 22 |
| terminal | `0,1.6,0,0,0,p` | 935 | 2.29 M | 145 | 7,610 | 17 |
| terminal | `0,45,0,45,-25,Fp` | 1,071 | **34.0 M** | 130 | 7,608 | 17 |
| eidolon | `0,1.6,0,0,0,p` | 306 | 0.81 M | 117 | 18,770 | 19 |
| eidolon | `180,45,300,45,-25,Fp` | 926 | 1.46 M | 151 | 18,770 | 19 |
| eidolon | `226.2,0.1,305.4,0,-10,Ffp` (interior, flashlight) | 1,460 | 1.77 M | 127 | 18,770 | 19 |

To investigate before adding geometry: the terminal aerial view's 34 million primitives, and the everglades aerial view's low frame rate. Aerial views aren't gameplay views, but both may point at missing visibility ranges.

Not yet measured: texture memory, video memory, load time, CPU frame time, and anything on minimum hardware. Phase 2 adds these.

## 4. Rendering strategy

| Technique | Rule | Today |
|---|---|---|
| Forward+ | Stays. The Mobile override in `project.godot` doesn't affect desktop | In use |
| Static and dynamic lighting | Dynamic with tight budgets; no lightmaps yet ([lighting](LIGHTING_STANDARDS.md)) | Dynamic |
| Shadows | Few shadowed lamps; small clutter, rooms inside shells and doors cast none; ranges from `Graphics` presets | Partly done |
| Reflection probes | Indoor, update once, generated from rooms. Measure capture time | None |
| Occlusion culling | Keep. Building shells carry an `OccluderInstance3D` (58 of 62 building scenes; `shells.gd` generates them). Kit geometry doesn't need its own. **Measure the gain** with it on and off, and cover large exterior walls and terrain that lack occluders | In use on buildings |
| LOD | Automatic mesh LOD on imports; manual far meshes for mass instances | Trees only |
| Visibility ranges | Every instance. Reuse `PropBatch.vis_range`, `INDOOR_RANGE`, `INTERIOR_RANGE`. Alpha fade only | In use |
| MultiMesh | Repeated static props and kit pieces. Batch by area so culling still works: one map-wide batch is never culled | `PropBatch` |
| Texture memory | VRAM compression and mipmaps on everything 3D; sizes from [material standards](MATERIAL_STANDARDS.md) | 512 px set |
| Material reuse | One material instance per family and variant; no per-asset duplicates | `Mats` cache |
| Draw calls | Slots per asset within budget; trim sheets and atlases; merge static kit pieces per room | Folding in modular props |
| Shader variants | Few shaders with parameters. New variants cause pipeline compile stutter | Small set |
| Transparency | Alpha scissor over alpha blend for foliage and grates | Mixed |

## 5. Rules for adding expensive features

A feature (SDFGI by default, SSR, lightmaps, subsurface scattering, MSAA, higher shadow quality) is adopted only with:

1. The same view captured with and without it.
2. Frame time and video memory for both.
3. A visible improvement at gameplay distance.
4. A preset or setting that turns it off.

### Scalability (PROPOSED)

| Setting | Low | High | Ultra |
|---|---|---|---|
| Render scale | 0.67–0.77 with FSR | 1.0 | 1.0 |
| Texture memory per zone | 700 MB | 1.0 GB | 1.0 GB or more |
| Shadowed practicals besides flashlight | 2 | 4 | 4 |
| Reflection atlas | 16 probes at 128 | 16 at 256 | measured |
| SSAO | low | on | high |
| Volumetric fog | off | on | on |
| SSR, SDFGI | off | SSR optional | optional |
| LOD and visibility ranges | shorter | standard | longer |

Presets never remove gameplay information: cover, threats and routes look the same on all of them.

### Cost rules

| Area | Rule |
|---|---|
| Polygons | Per [geometry budgets](GEOMETRY_STANDARDS.md#1-budgets) and the frame primitive limit |
| Lights | Cost rises with overlap; keep ranges tight and fade distances set |
| Shadows | Each shadowed light redraws geometry. Spot before omni. Small clutter casts none |
| Transparency | Alpha scissor for foliage, grates and chain-link. Blended glass and particles in few layers; watch overdraw |
| GPU | Watch shading, shadows, volumetrics, overdraw and resolution; check with render scale lowered to tell GPU from CPU limits |
| CPU | Watch draw calls, node count, particles and build time. Art changes don't add per-frame scripts |
| Texture memory | Shared families, sizes from the material standards, VRAM compression everywhere in 3D |

## 6. Measuring

```powershell
$env:LH_ZONE='eidolon'
godot --path . --position -4000,-4000 res://tests/screenshot.tscn -- "raid:226.2,0.1,305.4,0,-10,Ffp" out.png
```

Prints draw calls, primitives, fps and node count. **PROPOSED for Phase 2:** extend the harness to also print video and texture memory and frame time, run a fixed view list per zone, and append to a CSV.

## 7. Networking note

No netcode exists. Art changes must keep presentation separate from simulation, as the thermal system does: no gameplay state in meshes, materials or particles, and deterministic dressing from the raid seed. See [docs/networking.md](../../docs/networking.md), which is partly stale.

## 8. Phase 2 measurements

`tools/realism/review.tscn -- perf <out.csv>`, 1920×1080, **RTX 4090**, screen treatment off. Single runs. Full table: [performance.csv](../Phase2/performance.csv). Rows share one process, so texture and video memory accumulate down the table.

| Scene | Draw calls | Primitives | GPU ms | CPU render ms | Video MB |
|---|---|---|---|---|---|
| Empty | 0 | 0 | 0.27 | 0.17 | 367 |
| Material board (60 panels) | 371 | 737,000 | 0.71 | 0.28 | 421 |
| Ten props | 141 | 126,000 | 0.64 | 0.26 | 442 |
| Laboratory, merged, no probe | 56 | 25,000 | 0.75 | 0.22 | 481 |
| All test rooms, with probes | 314 | 234,000 | 0.95 | 0.30 | 1,005 |
| 24 rooms, merged | 718 | 767,000 | 0.61 | 0.51 | 1,041 |
| 24 rooms, loose pieces | 696 | 690,000 | 0.60 | 0.75 | 1,023 |

| Room | Draw calls merged / loose | Objects merged / loose | Build ms merged / loose |
|---|---|---|---|
| Laboratory | 56 / 75 | 56 / 120 | 22 / 2 |
| Corridor | 16 / 31 | 16 / 90 | 22 / 2 |
| Office | 29 / 48 | 30 / 109 | 26 / 3 |
| Plant room | 22 / 48 | 22 / 143 | 31 / 4 |

**Findings**

- **Merge per room.** In a single room it cuts draw calls by 25–54 % and objects by more. Over many rooms Godot's automatic instancing closes the draw call gap, but loose pieces still cost more CPU. Merging costs build time (about 0.6 s for 24 rooms against 0.06 s), which counts against zone load.
- **Reflection atlas.** With Godot's default atlas (64 probes at 256) the all-rooms scene used 1,005 MB of video memory; with 16 probes at 256 it used 654 MB, and with 16 at 128, 584 MB. **PROPOSED:** set atlas size and count per graphics preset before adopting probes. The project setting is unchanged.
- **Texture memory.** Material library about 27 MB, adapted props' own textures about 23 MB. Imported GLB textures must be VRAM compressed (`tools/kit/texture_imports.py`).
- **Geometry** is not the constraint: modules average 200 triangles.
- **Import:** about 6 s for the new asset folders in an empty project.

Not measured: anything on the target tiers, a zone using the new assets, occlusion culling gain.
