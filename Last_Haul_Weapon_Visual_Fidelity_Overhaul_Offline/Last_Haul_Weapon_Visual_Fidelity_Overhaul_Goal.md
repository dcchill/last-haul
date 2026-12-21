# Last Haul — Weapon Visual Fidelity Overhaul
## Codex implementation goal

### Mission

Bring the existing Last Haul weapon and attachment assets to a consistent, high-quality grounded AAA-style visual standard using their original source models wherever possible. The current weapons have generally recognizable silhouettes and considerable detail, but their materials look excessively uniform, dark, soft and procedurally weathered. Some read like molded plastic replicas rather than distinct manufactured materials.

This is an asset-quality and rendering overhaul for fictional in-game props, not a redesign of the combat system. Prioritize genuinely better imported visuals over asset counts, automated processing reports or superficial texture filters. Preserve Last Haul's established grounded near-future art direction.

## 1. Recover the original models FIRST

Before modifying any existing meshes or rebuilding textures, search my **Downloads folder** for the original assets I downloaded when acquiring the models.

- Resolve the real Downloads directory for the current user. On Windows, check the standard Known Folder location (including redirected or OneDrive-backed Downloads when applicable) and `%USERPROFILE%\Downloads`. If working in WSL, inspect the appropriate mounted Windows user Downloads directory when accessible. Use the equivalent user Downloads directory on other platforms.
- Search recursively within Downloads for relevant model files, texture folders and archives, including BLEND, FBX, OBJ, GLB, GLTF, ZIP, 7Z and RAR files. Match names and recognizable visual characteristics of existing game assets; do not rely on filenames alone.
- Inspect archive listings before extracting. Extract relevant data into a dedicated staging directory, not over the original archive or project. Do not execute downloaded scripts or binaries.
- Look for unmodified source meshes, higher-detail versions, original UV layouts, original materials, texture sets and author-supplied documentation or licenses. When several candidates exist, compare them against the current game asset in Blender using geometry, UVs and visual evidence.
- Also inspect the repository's existing source-asset directories, import history and asset documentation. Use those to establish the provenance of current assets.
- Preserve the original downloads untouched. Never delete, move or overwrite them. Record source path, archive member path, format, source variant, matching confidence, license/provenance and intended project asset in a recovery ledger.
- Do not search unrelated personal directories, transfer Downloads contents externally or import unrelated files.
- Do not assume the original model is always superior. Compare the actual geometry, maps and visual quality. If multiple versions exist, choose the strongest authorized source that fits the game's visual direction.
- If the local Downloads folder is inaccessible, explicitly report that limitation and the exact directory/path access required. Continue with available project assets; never claim source recovery succeeded or invent a match.
- If no original can be found, retain the current authorized mesh and improve its visual treatment where feasible. Flag source-limited assets individually.

The recovery phase is mandatory because previous conversions, decimation, mesh processing, texture resizing or import settings may have degraded the original assets. Establish whether degradation actually occurred before attempting to fix it.

## 2. Audit and capture baselines

Read applicable AGENTS.md files, art-style guidance, asset conventions and existing weapon, attachment, animation, inventory and inspection systems. Use the actual repository as the authority for names, paths and resource formats.

Inventory every existing weapon model and associated visual attachment, including all variants and shared assets. Start with the three problematic screenshot examples (identify their actual resource IDs in the project rather than guessing from their appearance), then expand to the entire existing catalog.

Capture standardized before screenshots in both the actual Godot game and a neutral Blender or equivalent studio setup:
- Side, three-quarter and close-up views.
- First-person and third-person gameplay views where supported.
- FIELD OS inventory/inspection and gunsmith preview views where present.
- Identical camera, exposure and lighting for comparisons.

Review the imported asset alongside the original source. Check mesh quality, normals, material slot assignments, UV islands, texel density, texture maps, compression, texture filtering, mipmaps and lighting/reflection behavior. Record specific suspected causes and verify through isolated tests.

Classify each asset: retain, material-only improvement, source restoration, visual mesh cleanup, or source unavailable/needs manual review. Changes must be proportional to demonstrated problems.

## 3. Establish a representative visual benchmark

Select a representative asset from the supplied examples and complete its visual improvements and Godot integration first. Use a second asset with a contrasting material palette to prove the standard generalizes.

Create a reusable visual benchmark:
- Strong silhouette readability at gameplay distance.
- Crisp, appropriately softened edges and clean shading.
- Visibly distinct finishes even when components share the same black or gray palette.
- Believable highlights at grazing angles and under changing lighting.
- High-detail surfaces without excessive noise.
- Subtle localized wear rather than uniformly highlighted edges.
- Consistent art direction across the whole asset.

Do not bulk-process the arsenal until the actual imported pilot assets visibly improve. Inspect them under neutral lighting and representative game lighting. Iterate if they still look muddy, toy-like, oversmoothed or artificially distressed.

## 4. Shared PBR material standard

Create or extend the project's reusable material library using Blender and Godot-compatible physically based workflows. Distinguish these finishes where appropriate to existing props:

| Material family | Desired visual appearance |
|---|---|
| Anodized or coated aluminum | Controlled satin highlights, subtle finish variation, no blanket silver edges |
| Treated or finished steel | Defined metallic response, restrained directional surface variation |
| Painted or coated metal | Coating reads as its own surface; exposed substrate only in localized worn regions |
| Molded polymer | Fine restrained microtexture, nonmetallic response, softer highlights |
| Rubber | Dark diffuse appearance and broad subdued reflections |
| Fabric and webbing | Appropriate weave and roughness rather than metallic sheen |
| Glass or transparent decorative surfaces | Appropriate optical presentation using existing game rendering conventions |
| Wood, where present | Natural directional grain and finish variation rather than generic brown noise |

- Use base color, roughness, metallic, normal and ambient occlusion maps consistently; use optional detail maps only where justified by the existing renderer.
- Check texture color-space handling, normal map orientation, packed-channel conventions and import settings. Avoid double-applying baked lighting or AO.
- Keep reflectance and roughness physically plausible. Do not solve dark renders by making everything brightly metallic or simply increasing exposure.
- Avoid one universal material preset for all weapons. Reuse validated material families with authored per-asset assignments.
- Make materials visibly distinguishable in neutral lighting and real scenes. Dark materials should retain readable shape and highlights without appearing washed out.
- Ensure surfaces do not look oily, uniformly polished, chalky, rubberized or covered in random noise unless intentional.
- Preserve existing material variants, cosmetic finishes and faction identity.

## 5. Mesh and shading restoration

Prioritize the recovered source data. Restore lost visual detail when supported by the original asset and justified by the comparison.

- Inspect existing normal smoothing, discontinuities, tangent-space issues, bevel shading and faceting. Correct visual defects in non-destructive working copies.
- Use appropriate restrained visual edge treatment; avoid uniformly rounding the object so that it appears melted or toy-like.
- Correct visibly distorted shading, z-fighting, seams, broken faces, unintended intersections and texture stretching.
- Reuse original detailed geometry or original normal bakes when appropriate rather than indiscriminately subdividing or generating new shapes.
- Preserve the original design, functional abstraction, visible silhouette and existing component boundaries. Do not add or redesign real-world mechanical internals.
- Do not decimate hero assets blindly. Keep quality appropriate to close-range inspection, while maintaining sensible lower-detail variants for distant rendering when applicable.
- Retain stable asset transforms, origins, existing visual attachment interfaces and animation bindings. Any necessary migration must be explicit, reversible and tested.

## 6. Texture quality and weathering

Audit actual texture limitations before allocating more resolution. Set a consistent texel-density policy based on asset size, screen coverage and inspection needs. Prefer appropriate UV layout and source-quality maps over AI upscaling or oversized blurry textures.

- Use authentic-looking fine manufacturing and finish details without excessive sharpening or exaggerated bump depth.
- Reduce uniform curvature-driven edge wear. Wear should be selective, asymmetric, subtle and coherent with the object's visual history.
- Separate broad material variation, localized scratches, dust, finish loss and fine microtexture.
- Leave significant regions intact. A used object need not be destroyed or covered in scratches.
- Avoid mirrored obvious scratch patterns, tiled grime, bright outlines around every edge and heavy noise.
- Where consistent with lore, include restrained fictional markings, asset identification, paint marks and finish variations. Use Last Haul's own fictional identity rather than duplicating proprietary game graphics.
- Ensure markings remain legible where intended without dominating the asset.
- Preserve artistic continuity among weapons, magazines and attachments so mixed equipment looks as though it belongs in the same game.

### Condition-dependent appearance

If the existing item condition/durability system exposes suitable normalized values, integrate optional deterministic appearance variation without altering gameplay behavior.

Use pristine, lightly used, heavily used and severely weathered visual states as a starting design proposal; adapt to the actual existing data model. Blend or select cosmetic overlays deterministically per item. Do not conflate cosmetic appearance with new gameplay penalties. Preserve save compatibility, existing item identity and network synchronization where relevant. Do not introduce a new durability system merely to satisfy this phase; if integration is unavailable, document it and retain authored static variants.

## 7. FIELD OS and inspection rendering

Improve the actual weapon preview renderer alongside asset quality so the user can see the results.

- Use a neutral, unobtrusive background with sufficient contrast to dark silhouettes.
- Establish soft directional key lighting, restrained fill, controlled rim highlights and suitable environment/reflection lighting.
- Maintain stable exposure and a consistent camera framing policy across shapes and sizes.
- Avoid crushed blacks, excessive bloom, harsh glare, aggressive vignette or stylized filters that hide surface defects.
- Validate close viewing and rotation using the existing inspection UI. Keep controls, layout and behavior intact unless a minimal change is necessary for correct rendering.
- Where inventory thumbnails are generated from assets, refresh them through the existing pipeline.
- Do not change global gameplay lighting simply to improve inventory presentation. Scope preview changes to the inspection context.

Validate the same materials in outdoors, interiors, low light and the normal gameplay atmosphere. A studio-only improvement is not sufficient.

## 8. Asset pipeline and compatibility

Maintain non-destructive editable sources, reproducible imports and a versioned visual quality standard:
- Prefer the established Blender-to-Godot import workflow; do not assume a particular export format.
- Use project naming and material conventions, record source attribution and respect licenses.
- Keep original backups or version-control recovery points before replacing assets.
- Maintain stable resource paths or provide tested migration/remapping.
- Avoid changing combat values, item balance, economies, loot availability, animation timing, input, progression or AI.
- Preserve existing inventory and equipment data, preview functions, attachment compatibility, character presentation, animation events and saved builds.
- Test modular variants and representative existing configurations, including mixed visual attachments, in actual scenes.
- Avoid global material changes that unintentionally alter unrelated environment and character assets.
- Automate repeatable import/map validation and screenshot capture where possible, while requiring actual visual review for every migrated asset.
- Do not claim generation, successful import, automated tests or file counts alone constitute visual improvement.

## 9. Performance and quality

Fidelity is the first priority during pilot development. Then assess actual runtime impact:
- Check texture memory, material count, draw calls, mesh complexity and rendering performance using representative existing scenes.
- Use appropriate mipmaps, texture compression, shared resources and LODs without sacrificing close-up fidelity.
- Avoid duplicate texture sets when identical surfaces can safely share them.
- Do not invent measured frame rates or VRAM usage. Document any machine or renderer limitations and distinguish estimates from measurements.
- Avoid sacrificing the benchmark visual quality to arbitrary asset budgets. If an existing hard performance budget applies, report the tradeoff and resolve it with measured evidence.

## 10. Definition of done

For every asset and applicable variant, maintain a ledger with original-source status, baseline defects, changes, import status, visual review, compatibility checks, remaining issues and before/after screenshot references.

Acceptance gates:
- [ ] Downloads search performed or access limitation documented, with recovery results and source provenance.
- [ ] Reference board studied, relevant visual cues recorded, and representative imported assets compared against the quality targets.
- [ ] All existing visual weapon assets inventoried; examples diagnosed and benchmark assets validated before rollout.
- [ ] Existing originals preserved, with reversible project changes.
- [ ] Distinct material types are recognizable without relying on color alone.
- [ ] No pervasive uniform silver edge wear, muddy shading or artificial glossy-plastic appearance.
- [ ] Clean shading, UVs, map handling and appropriate visual detail at intended screen sizes.
- [ ] Before/after comparisons use matching camera and lighting settings.
- [ ] Actual imported Godot assets inspected in preview and gameplay contexts.
- [ ] Existing modular assets, animation bindings, item persistence and unrelated gameplay systems remain intact.
- [ ] Condition-based cosmetics integrated where compatible, or limitations clearly documented.
- [ ] Performance impact measured where possible, with unresolved issues identified.
- [ ] No asset marked complete solely on successful export, import or an automated check.
- [ ] Every catalog entry marked pass, fail or blocked; failed visual gates corrected and re-rendered or explicitly reported.

## 11. Final deliverables

1. Updated weapon and attachment visual assets integrated into the actual project.
2. Original-source recovery and asset coverage ledger.
3. Reusable PBR library and documented texture/normal/import conventions.
4. Improved FIELD OS preview lighting and refreshed applicable thumbnails.
5. Deterministic condition-based cosmetic appearance when supported.
6. Version-controlled visual quality standard and before/after screenshot gallery.
7. Compatibility, performance and regression test report with explicit known limitations.

### Execution directive

Implement and validate this goal; do not stop after writing another plan. Work in phases: source recovery and audit → pilot benchmark → shared material and lighting standard → catalog migration → runtime verification → documented quality gates. Use authorized existing original assets, not wholesale replacements from unrelated sources. If a source is missing or an asset fails, document the issue honestly and continue independent work.

The intended result is that Last Haul's weapons look like believable, high-quality grounded game props in both close inspection and ordinary play, with materially distinct surfaces, crisp shading, restrained weathering and consistent visual identity. Simply making them darker, shinier, noisier or higher-poly is not success.

## 12. Visual reference board — required quality target

The following reference images and source pages supplement the original requirements. Study these as examples of **visual surface quality and presentation only**. The intent is to improve Last Haul's own authorized assets, not reproduce somebody else's model, component designs, markings, texture artwork or game assets. All ten reference images are bundled as local files in the references/ directory. No internet access is needed to inspect these references. Source-page links are provided for attribution only; do not attempt to fetch the images again. Do not use the reference photos directly as textures without appropriate rights.

### A. Game-art benchmarks

#### A01 — High-quality PBR game prop: distinct dark finishes

![Professional game prop with distinct dark finishes](references/A01_PBR_dark_finishes.jpg)

[Source portfolio preview — TurboSquid](https://www.turbosquid.com/3d-models/micro-uzi-aaa-game-ready-pbr-lowpoly-3d-model-model-2008300)

Study the separation between different dark surfaces, controlled highlights, texture definition and visible depth. Dark material is not equivalent to a uniform flat gray. Do not copy the depicted object or buy the asset; this is a quality comparison.

#### A02 — Consistent shading from another view

![Alternative studio preview of the PBR asset](references/A02_PBR_alternate_view.jpg)

[Source portfolio preview — TurboSquid](https://www.turbosquid.com/3d-models/micro-uzi-aaa-game-ready-pbr-lowpoly-3d-model-model-2008300)

Compare the same asset from different viewing angles. Evaluate the consistency of material response and shape readability. Last Haul's assets must not rely on a single favorable camera angle.

#### A03 — Studio presentation and surface clarity

![Sergey Kolesnik hard-surface game-art portfolio render](references/A03_studio_surface_clarity.jpg)

[Source — Sergey Kolesnik, Behance portfolio](https://www.behance.net/KsnArt)

Study how lighting outlines dark surfaces, how broad forms remain legible and how fine surface variation remains visible. Apply these principles to FIELD OS without duplicating the depicted design.

#### A04 — Higher-end portfolio lighting and material coherence

![Game-asset portfolio render showing directional studio lighting](references/A04_portfolio_lighting.png)

[Source — BERYL M762, Behance](https://www.behance.net/gallery/195530643/BERYL-M762)

Study the restrained highlights, dark-surface readability and deliberate presentation. Treat this as an aspirational rendering reference, not a requirement to reproduce the asset, lighting rig exactly or its original game's art direction.

### B. Real-world material reference photographs

#### B01 — Brushed dark aluminum

![Dark brushed aluminum finish](references/B01_dark_brushed_aluminum.jpg)

[Source — Norcorp, dark brushed aluminum finish](https://www.norcorp.com/design-aluminum-surfaces-blog/bid/105957/Dark-Brushed-Aluminum-Finish-Inspired-by-a-Saucepan)

Fine directional grain and restrained tonal variation should be visible without aggressive contrast. Brushed finishes are one reference family, not a blanket treatment for all metal surfaces.

#### B02 — Variation among molded polymer finishes

![Injection-molded surface finish samples](references/B02_molded_polymer_finishes.png)

[Source — Plastopia, Mold-Tech texture sample book](https://www.plastopialtd.com/mold-tech-texture-book/)

Notice how objects with essentially the same base color differ visibly through gloss, roughness and texture. This is a core target: visually distinguish the game's material families without resorting to exaggerated colors or excessive noise.

#### B03 — Fine polymer surface texture

![Molded plastic texture sample](references/B03_polymer_microtexture.jpg)

[Source — FirstMold, mold texturing](https://firstmold.com/tips/mold-texturing/)

Use this to understand authored, repeatable surface microdetail. Do not copy this exact texture pattern. The game surface should remain subtle at normal viewing distances.

#### B04 — Rubber surface response

![Textured rubber macro photograph](references/B04_rubber_surface.webp)

[Source — orange-peel rubber sheet product photograph](https://ahsatuo.en.made-in-china.com/product/VESRxOTwChWc/China-Different-Colors-Orange-Peel-Rubber-Floor-Mat-Sheet-Roll.html)

Study the soft highlights and texture depth of rubber compared with aluminum. Avoid making rubber look like a polished metal or using pronounced grain on every surface.

#### B05 — Authentically localized paint wear

![Worn black-painted camera finish](references/B05_localized_paint_wear.jpg)

[Source — Leitz Auction, worn black-paint Leica camera](https://www.leitz-auction.com/en/Leica-M4-black-paint-Richard-Young/A00926)

A non-weapon manufactured object makes a useful reference for naturally accumulated cosmetic wear. Study the irregular chipped finish, localized abrasions and substantial regions of intact coating. The exposed color depends on the actual material underneath; do not apply the camera's specific brass color to unrelated materials.

#### B06 — Long-term finish variation on used equipment

![Used camera with black paint patina](references/B06_used_equipment_patina.jpg)

[Source — Leitz Auction, Leica black-paint camera](https://www.leitz-auction.com/en/Leica-M3-black-paint/AI-38-39319)

Compare surviving finish, texture separation and concentrated cosmetic marks. Last Haul is relatively recently abandoned; do not interpret this vintage equipment's age as a mandate to heavily age every weapon. Use it to understand natural variation rather than impose its condition directly.

### C. Translate references into actual acceptance criteria

For each pilot and each migrated game asset, include a screenshot comparison with the relevant visual benchmark. The comparison must include the original imported model, revised imported model and a relevant reference (or a source link if the reference cannot be locally reproduced). Judge the following rather than trying to match the reference's geometry:

| Quality dimension | Reference cues | Pass criterion in Last Haul |
|---|---|---|
| Dark material separation | A01–A04, B01–B04 | Coexisting dark finishes remain visibly distinct in the same scene. |
| Reflection quality | A01–A04, B01–B02 | Highlights describe shape and finish without flattening the asset or clipping. |
| Detail readability | A02–A04, B03 | Crisp intentional surface definition rather than blurry or melted-looking detail. |
| Localized weathering | B05–B06 | Wear is selective and irregular; intact finish remains visible. |
| Preview quality | A01–A04 | Neutral composition, readable silhouette and controlled exposure. |
| Cross-angle consistency | A01–A02 | Improvements remain convincing while rotating the inspection view. |

If a bundled visual reference is unreadable, first use the other local references in the same category and document the limitation. Internet research is optional and is not required for these reference comparisons. Do not falsely claim the images were viewed. Record observations for each reference actually inspected. Use image comparisons as evidence before bulk rollout and after final Godot import. Do not recreate existing proprietary models or texture artwork.
