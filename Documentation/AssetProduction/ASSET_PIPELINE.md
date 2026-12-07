# Asset pipeline

The required path for every new or replacement asset. Standards: [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md). Gate: [quality checklist](QUALITY_CHECKLIST.md). Record: [catalog](ASSET_ACQUISITION_CATALOG.xlsx).

**Rule: search before you make. No licence record, no download.** A freely downloadable asset doesn't permit commercial use unless its licence says so. Don't take an inconsistent asset to save modeling time.

## The twelve steps

| # | Step | Do | Done when |
|---|---|---|---|
| 1 | Identify the requirement | Name, class, dimensions, where it's used, gameplay role (cover, container, decoration), what it replaces | A catalog row or research-gap row exists |
| 2 | Search the project | `python tools/assets/find_asset.py <words>` searches the kit, `data/props.json`, `data/modular_props.json`, the [audit](EXISTING_ASSET_AUDIT.csv) and the catalog (earlier research, rejected rows, research gaps). Open [docs/props.md](../../docs/props.md) or [modular_props.md](../../docs/modular_props.md) only for a row it finds | Reuse, upgrade, or "nothing suitable" |
| 3 | Search free libraries | Sources below, in order | Candidates added as `Discovered` |
| 4 | Verify the licence | On the asset's own page, today. Record licence, creator, URL, attribution text, check date | Passes the table below, or `Rejected` with reason |
| 5 | Evaluate | Score the criteria below | `Approved`, `Adaptation Required` or `Rejected` |
| 6 | Adapt | Download to staging, clean, rescale, repivot, simplify to the low-poly style (retopologize or decimate), rebake, repack maps, map to our families | Source changes listed in the catalog |
| 7 | Create only if needed | Original work in the project's scripted Blender pipeline | The research-gap row says why nothing fitted |
| 8 | Apply material standards | Map to `Mats` families; unique maps only where allowed | Within slot and texture budgets |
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
| Style fit | Do silhouette and density suit Stylized Low-Poly Realism at gameplay distance? |
| Geometry and topology | Clean, in or near budget, deforms if it must? |
| Scale and proportions | Real dimensions, or fixable by uniform scale? |
| Materials | PBR set, separable, mappable to our families? |
| Texture resolution | Enough at target texel density? |
| Godot compatibility | glTF or convertible; no unsupported shader tricks? |
| Performance | Slots, triangles, transparency within budget? |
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
- Work in metres; apply transforms; set the pivot per [geometry standards](../ArtDirection/GEOMETRY_STANDARDS.md#5-scale-frame-and-naming-decided-existing-conventions).
- Name materials after `Mats` keys so the game supplies textures, as `propkit.py` does.
- Author in the game's frame; the exporter converts axes.
- Export GLB: UVs, normals, tangents, no cameras or lights. `project.godot` disables direct `.blend` import; keep it that way.
- Adapt third-party models with a script where the steps repeat. For realism assets use [fetch_polyhaven.py](../../tools/kit/fetch_polyhaven.py) and [adapt.py](../../tools/kit/blender/adapt.py), which write licence and credit files. The older [polyhaven_models.py](../../tools/polyhaven_models.py) still serves the current props. Catalog rows are still edited by hand.

## Godot

1. Place files, then `godot --headless --path . --import`.
2. Textures: VRAM compressed, mipmaps on, normal maps flagged. Don't reuse the palette-swatch import settings.
3. GLB: mesh LOD generation on; no embedded lights or cameras; extract and remap materials to `Mats`.
4. Register by key in the existing data (`data/prop_models.json` is written by the Blender build; `data/props.json` by `build_registry.py`; never hand-edit generated files).
5. Collision boxes, surface type, penetration values; keep the old footprint when replacing.
6. Keys, item ids and container loot tables don't change when art changes.
7. Re-bake item icons after changing an item model, then import.
8. Bump `Zone.GEOMETRY_VERSION` after geometry changes.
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

## Production skills (updated in Phase 5)

The skills now carry the new look; this folder stays the authority for its numbers.

| Skill | State |
|---|---|
| `last-haul-props` (new, in the repository) | Hard props, furniture, fixtures and kit modules: find_asset first, reuse, rematerial, adapt or original; components and families; checks; KitLib, MapKit and KitDresser. Replaces the user-level `lowpoly-props-godot` for this project |
| `last-haul-maps` | Two looks during the transition; `references/realism_areas.md` says how a migrated room is built, its standards, budgets and validation. `check_look.py` still encodes the old look (noted there) |
| `last-haul-level-generation` | Kit-aware storey heights, ceiling void, openings and service routes for migrated areas |
| `map-room-forge` | Built cover stays cover; kit dressing keeps door and aisle clearance; story from finish and variants, not decals |
| `environment-naturalization` | PBR ground families and blends in migrated areas |
| `last-haul-humans` | Unchanged until humans migrate; what to keep and what to replace is noted |
| User-level `lowpoly-gun-godot`, `lowpoly-humans-godot`, `lowpoly-organics-godot` (outside this repository) | Not changed; weapons, humans and organics migrate later (plan groups 4, 6-8) |

Every production skill runs steps 1-5 before modelling (`find_asset.py` first), reads only the rows and sections it needs ([AI usage](AI_USAGE.md)), records what it adds, and keeps modular and procedural construction as the default.

AI-assisted modeling output passes the same steps: simplify to the style, map to families, record model licence and input origin, run the checklist.
