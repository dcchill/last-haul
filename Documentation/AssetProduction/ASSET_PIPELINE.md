# Asset pipeline

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

Apply the [current art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) to every new or replacement asset. Select comparable [Woodlands views](../Woodlands/README.md) and use the [quality checklist](QUALITY_CHECKLIST.md) before integration.

**Rule: search before you make. No licence record, no download.** A freely downloadable asset doesn't permit commercial use unless its licence says so. Don't take an inconsistent asset to save modeling time.

## The twelve steps

| # | Step | Do | Done when |
|---|---|---|---|
| 1 | Identify the requirement | Name, class, dimensions, where it's used, gameplay role (cover, container, decoration), what it replaces | A catalog row or research-gap row exists |
| 2 | Search the project | Use `python tools/assets/find_asset.py <words>`, the [registry](../props.md), [modular guide](../modular_props.md), [audit](EXISTING_ASSET_AUDIT.csv) and catalog. Check the closest deployed assets. | Reuse, upgrade or document the gap |
| 3 | Search free libraries | Sources below, in order | Candidates added as `Discovered` |
| 4 | Verify the licence | On the asset's own page, today. Record licence, creator, URL, attribution text, check date | Passes the table below, or `Rejected` with reason |
| 5 | Evaluate | Score the criteria below | `Approved`, `Adaptation Required` or `Rejected` |
| 6 | Adapt | Stage, clean, scale, repivot and preserve the silhouette. Retopologize, rebake and pack maps where the measured use warrants it. | Changes listed in the catalog |
| 7 | Create where needed | Use suitable authored, scripted Blender or procedural Godot geometry. Preserve reproducible sources. | Record the reason and source |
| 8 | Apply material standards | Use shared physical families, compatible authored PBR maps or purpose-built shaders. Match [prop and item wear](../ArtDirection/MATERIAL_STANDARDS.md#prop-and-item-wear) on every variant. | Detail and memory fit the intended view |
| 9 | Validate geometry and scale | Dimensions against real ones and a 1.8 m reference; budgets; checks | Checklist sections A–C pass |
| 10 | Integrate into Godot | Place files, import, register, collide, credit | Spawns by key; tests pass |
| 11 | Validate performance and look | In a zone, under the lighting test conditions, with measurements | Checklist sections D–F pass |
| 12 | Update the catalog | Status `Integrated`, local path, date, changes; run `check_catalog.py` | Checker passes |

## Sources, in search order

| Source | Licence position (checked 2026-12-05) | Good for | Watch for |
|---|---|---|---|
| [Poly Haven](https://polyhaven.com/license) | All assets CC0 | PBR materials, HDRIs, realistic props | 8K sources and high triangle counts on scans; downscale and decimate |
| [ambientCG](https://docs.ambientcg.com/license/) | All assets CC0 | Materials, decals, surface imperfections | Many are procedural; check at 1 m |
| [Sketchfab](https://sketchfab.com) | **Per model.** Accept CC0 and CC BY | Specific props, gear, vehicles | Stolen or franchise rips under free licences; verify the uploader made it. Store moved to Fab |
| [Kenney](https://kenney.nl/support) | Asset pages CC0 | Audio, UI, greybox, simple base shapes | 3D packs are flat-colour and toy-proportioned: need rematerial and reshaping |
| [OpenGameArt](https://opengameart.org/content/faq) | **Per submission** | Audio, some textures | Mixed quality; GPL and SA entries |
| [BlenderKit](https://www.blenderkit.com/docs/licenses/) | Royalty Free or CC0 per asset. Royalty Free forbids reselling the model | Materials, furniture | See the public repository rule |
| [Quaternius](https://quaternius.com) | CC0 on packs checked | Animation library, rigs, simple base shapes | Cartoon proportions and flat colour: judge each model |
| [MPFB / MakeHuman](https://github.com/makehumancommunity/mpfb2/blob/master/LICENSE.md) | Bundled assets CC0; no claim on output | Human base meshes and rigs | Community add-on packs carry their own licences |
| [Mixamo](https://helpx.adobe.com/creative-cloud/faq/mixamo-faq.html) | **Not verified**: the licence page refused automated reading | Animations | Reported ban on redistributing raw files. Read the terms yourself before use |

Other sources are fine if they pass step 4.

## Licensing

| Licence | Verdict |
|---|---|
| CC0, public domain | Accept. Record provenance anyway |
| CC BY 4.0 / 3.0 | Accept. Credit title, creator, link, licence and changes, in `CREDITS.md` **and** the in-game Credits window |
| MIT, Apache-2.0, BSD, Zlib | Accept. Keep the licence file |
| OFL (fonts) | Accept. Keep the licence file |
| CC BY-SA, GPL | Reject by default (share-alike obligations) |
| Any NC or ND | Reject |
| Marketplace "royalty free" or "standard" (BlenderKit RF, Fab, Sketchfab Standard, Mixamo, store assets) | Commercial use in a game is usually allowed, **committing the raw file to a public repository usually isn't**. Hold as `Under Review` until the owner decides |
| Editorial, "free for personal use", no licence, unclear | Reject |
| AI-generated | Record model, model licence, prompt or input image and its origin. Hold as `Under Review` if any term is unclear |

**Public repository rule.** The project's GitHub repository answered an unauthenticated request at Phase 1, so treat it as public. Commit only files whose licence permits redistributing the file itself.

Also reject, whatever the stated licence: ripped game or film content, real brand logos, scans of identifiable people without releases.

## Evaluation criteria

Score 0 (fails), 1 (needs work), 2 (good). Any 0 on licence, style or scale-fix feasibility rejects. Total 12 or more with no other 0: `Approved`. Otherwise `Adaptation Required`, or `Rejected` if adaptation costs more than making it.

| Criterion | Question |
|---|---|
| Style fit | Does the asset match Woodlands in believable scale, material response, construction and atmosphere? |
| Geometry and topology | Does the silhouette hold at play distance, including animation and LOD changes? |
| Scale and proportions | Real dimensions, or fixable by uniform scale? |
| Materials | PBR set, separable, mappable to our families? |
| Texture resolution | Does detail match adjacent surfaces at the closest view without shimmer in motion? |
| Godot compatibility | glTF or convertible; no unsupported shader tricks? |
| Performance | Do instances, draw calls, shadows, texture memory and overdraw fit the measured scene? |
| Modification effort | Under half the effort of making it? |

## Catalog use

Required record, and where it lives in the workbook:

| Record | Column |
|---|---|
| Asset name | `Asset name` |
| Source URL | `Original URL` (and `Source`) |
| Creator | `Creator` |
| Licence | `License`, `Licence checked` |
| Attribution requirements | `Attribution requirements` |
| Date acquired | `Download date` |
| Intended use | `Intended use`, `Replacement target` |
| Modification status | `Modification requirements` (planned and made), `Integration status`; changes also in the asset's `LICENSE.txt` |

- One row per asset. IDs: `PH-` Poly Haven, `ACG-` ambientCG, `SF-` Sketchfab, `KN-`, `OGA-`, `BK-`, `OTH-`.
- **Evaluation status:** `Discovered` → `Under Review` → `Approved` or `Adaptation Required` → `Integrated`; `Rejected` at any point. Keep rejected rows so nobody researches them twice.
- **Integration status:** `Not downloaded`, `Staged`, `In game`, `Blocked`.
- The 'Discovered' rows added in Phase 1 were checked **by metadata only** (name, creator, licence, size, triangle count). None has been viewed in engine or downloaded.
- The workbook is edited by hand. `check_catalog.py` reads it and reports rule breaks.

## Downloads and staging

- Download outside the repository, each archive into its own new folder. Treat it as untrusted: don't run scripts from it or open files with embedded scripts with auto-run enabled.
- Fill in the download date when you download.
- Only finished, adapted files enter the repository:

```
assets/third_party/<source>/<asset_id>/   adapted files + LICENSE.txt (source URL, creator, licence, changes)
assets/third_party/CREDITS.md             one line per asset
assets/materials/<family>/                shared texture families
```

Existing pipelines keep their folders (`assets/textures`, `assets/props`, `assets/weapons`).

## Blender

- Blender 4.5.17 is what the prop revamp uses. Run headless with `--factory-startup`; the build scripts clear the open scene.
- Work in metres, apply transforms and set the pivot per [geometry standards](../ArtDirection/GEOMETRY_STANDARDS.md#construction).
- Match the receiving importer. Preserve named material slots for key-based assets and authored maps for UV-textured models.
- Author in the game's frame; the exporter converts axes.
- Export GLB: UVs, normals, tangents, no cameras or lights. `project.godot` disables direct `.blend` import; keep it that way.
- Adapt third-party models with a script where the steps repeat. For realism assets use [fetch_polyhaven.py](../../tools/kit/fetch_polyhaven.py) and [adapt.py](../../tools/kit/blender/adapt.py), which write licence and credit files. The older [polyhaven_models.py](../../tools/polyhaven_models.py) still serves the current props. Catalog rows are still edited by hand.

### Native hard surfaces

Start with the [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) and the closest [Station 07 view](../Woodlands/station07/README.md). Read the local scenario-blender-expert and scenario-blender-hard-surface skills, including their reliability, procedure and critique notes. Use the sibling scripts directories in Blender Python. Keep paid services and mesh generation out of this workflow unless separately authorized.

1. Record the original game view, pivots, keys, intentional differences between sides and materials. Model the visible construction at metre scale. Place wear at contact points and protect sheltered surfaces.
2. Use editable Blender geometry. On planar forms use bx_hardsurface.hard_surface_stack with cuts before edge bevels and weighted normals last. Inspect shading_audit and verdict. Check connected assemblies with bx_audit.deliverable. Preserve masks, custom normals and the packed editable source outside the import tree.
3. Evaluate a copy, triangulate after all pinned modifiers, and check GLB tangents. On Blender 5.3 use bx_review.review directly on evaluated geometry for opposite profiles, quarter and top views in silhouette, matcap and wire. The tested specialist review wrapper misses the expert helper's sixth culling argument. Use bx_hardsurface.closeup separately for glossy detail.
4. Inspect the actual images and repeat after fixes. Compare Godot approach and close views under contrasting light, check LODs, material assignments and frame cost, and document open issues against the [checklist](QUALITY_CHECKLIST.md). Hold bulk revisions for owner approval.

## Godot

1. Place files, then `godot --headless --path . --import`.
2. Textures: VRAM compressed, mipmaps on, normal maps flagged. Don't reuse the palette-swatch import settings.
3. For GLB assets verify mesh LOD, UVs, tangents, normals, materials and scale. Exclude unused lights and cameras. Remap only where the consuming path requires it.
4. Register by key in the existing data (`data/prop_models.json` is written by the Blender build; `data/props.json` by `build_registry.py`; never hand-edit generated files).
5. Collision boxes, surface type, penetration values; keep the old footprint when replacing.
6. Keys, item ids and container loot tables don't change when art changes.
7. Re-bake item icons after changing an item model, then import.
8. Invalidate affected navigation caches when changing baked collision or walkable geometry. Follow the target zone's versioning contract.
9. Run `check_compile.gd`, then the relevant test suites (`props`, `modular_props`, `map_scene`, `layouts`, `raid`).

## Commands (built in Phase 2)

`<godot>` is the 4.7.2 console executable, `<blender>` Blender 4.5. Download folders are outside the repository.

```powershell
# Material library: download, then build assets/materials and its import settings
python -I tools/textures/fetch_ambientcg.py <download_dir>
<godot> --headless --path . --script res://tools/textures/prep_textures.gd -- <download_dir> --pbr

# Kit modules and original props: Blender sources to GLB plus data/kit.json
<blender> -b --factory-startup -P tools/kit/blender/build.py -- [--only a,b] [--check]

# Third-party props: fetch from Poly Haven, adapt, then fix texture imports
python -I tools/kit/fetch_polyhaven.py <download_dir>
<blender> -b --factory-startup --disable-autoexec -P tools/kit/blender/adapt.py -- <download_dir> [--only name]
<godot> --headless --path . --import
python tools/kit/texture_imports.py
<godot> --headless --path . --import

# Look an asset need up before any search (the research cache)
python tools/assets/find_asset.py <words> [--limit N]

# Material keys of a code-built prop, to rematerial it (data/pbr_remat.json)
<godot> --headless --path . --script res://tools/realism/prop_keys.gd -- <kind>...

# Validate and look
$env:LH_SUITES='kit'; <godot> --headless --path . res://tests/test_runner.tscn
<godot> --path . --position -4000,-4000 res://tools/realism/review.tscn -- <view> <out.png>
python tools/assets/check_catalog.py
```

`texture_imports.py` is needed because Godot extracts a GLB's textures with lossless, uncompressed import settings when run headless.

| Stage | How it is handled |
|---|---|
| Modelling | Scripted in `arch.py` and `props.py` on top of `kitlib.py`; related props share parts from `components.py` and register shape variants with `@family` |
| Existing props | Rematerialed, not remodelled: `data/pbr_remat.json` maps legacy `Mats` keys to families (`PbrRemat`, `remat` on map pieces) |
| Wear | Chosen per area at placement (`wear` option, `abandoned` for the facility), never baked |
| Materials | Surfaces are named with `pbr_` keys; the GLB carries no textures. Adapted third-party props keep their own maps |
| UVs and tangents | Written at one UV unit per metre; exported with every asset |
| LOD | Godot's automatic mesh LOD on import. `review.tscn -- perf` prints each prop's level count |
| Collision | Boxes written to `data/kit.json`, not into the GLB. `KitLib` builds the body |
| Export and import | GLB, then `--import`. No per-asset editor steps |
| Validation | Blender build fails on floating parts, coplanar faces and budgets; `test_kit.gd` checks the imported result |

## Production workflows

Start every brief and generated prompt with the [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md) and relevant [approved frames](../Woodlands/README.md). Use the repository skills for maps, level design, terrain, buildings, rooms, props, people and generated assets. The underlying tools may have older class limits, slot restrictions or specialized importers. Check these interfaces before export. Their defaults do not set the visual direction.

For a repeatable processing example see [the Woodlands texture script](../../tools/maps/woodlands/canopy.py) and [license register](../../assets/terrain/cove/CREDITS.md). For generated assets also record model, input origin, rights and adaptation. See [AI usage](AI_USAGE.md).

### Static environment kit checks

After importing a static multi-mesh kit, run `godot --headless --script res://tools/assets/check_import.gd -- res://path/to/budgets.json` with a kit-specific [budget file and procedure](../../tools/maps/woodlands/fidelity/deane/README.md). Compare the reported totals with the visible population, matched player views and measured frame costs. The Deane example is under owner review. Its limits apply only to that trial.
