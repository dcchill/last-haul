# Last Haul equipment art review

Use the [attachment standard and current review](Attachments/README.md) for attachment art, editor eligibility, persistence, hands, sights and icons. It supersedes the earlier attachment measurements below.

The [weapon fidelity review](Fidelity/README.md) records the earlier set of 23 weapons and 164 attachments. Open the [offline comparison gallery](Fidelity/gallery.html) for Godot views or the [triangle ledger](Fidelity/triangles.csv) for loose and fitted costs.

The [armory review](Armory/README.md) covers the eleven supplied builds, removable parts, ammunition, rate sources and Godot captures.

The [MCX Dispatch review](Dispatch/README.md) covers the bare game asset, optional catalog accessories, new finish and Woodlands captures.

The [Galil review](Galil/README.md) covers the supplied IMI and ACE artwork. The [M4 and AK integration review](Checkpoint/README.md) documents the earlier M4 and AK assets and captures. The [collection review](Atelier/Collection/README.md) records the previous AK-47 pilot and eight studies in the private playable copy. See the [reconstruction review](Reconstruction/README.md) for the benchmark and photographic register. The earlier revisions below remain production history.

## Quality standard

Use the [owner-supplied Parallax with Field 07 textures](Meshy/README.md) as the visual minimum. Its geometry is fixed by the texture-only request. Compare each new asset under the same lighting and at the same player distance. Judge silhouettes in clay, distinct surface responses in daylight and shadow, sharpness at the player camera, localized wear, plausible finish boundaries and uninterrupted animation. Preserve individual palettes. The [project skill](../../../.agents/skills/last-haul-realistic-weapons/SKILL.md) describes the capture sequence and [comparison tool](../../../tools/weapons/compare_benchmark.py).

| Original Woodlands asset | Supplied Parallax with final textures |
| --- | --- |
| ![Original art](before.png) | ![Field 07](Meshy/preview.png) |
| ![Earlier Woodlands](before.jpg) | ![Current Woodlands](Meshy/day.jpg) |

The earlier generated version was retired after feedback on the square silhouette. Keep the supplied Blender file as the geometry source. The separate textured copy contains packed maps. Do not rebuild this model with a procedural generator.

## All ten default models

Compare [forest shade](review-day.jpg), [Station 07](review-entered.jpg) and [animation frames](review-reload.jpg) at the same crop. These sheets collect gameplay captures from each model's review. The pale Parallax casing and Vektor markings read most clearly in shade. Darker service finishes show finer edge separation indoors. The service pair still looks similar from the player camera. See the individual studio sheets for side profiles and surface detail.

The [forest shade follow-up](Shade/README.md) compares the updated Hornet and both service finishes with Parallax. It also records the Blender round trip for all 108 standard game exports.

## Inventory and status

[Source inventory](inventory.csv) lists 137 standard GLBs including retired assets and the separate P9 arm rig, plus one optional HD GLB. The [source audit](../../../tools/weapons/audit_art.py) checks each current accessory ID. A blank catalog field can indicate an indirect reference or integrated visual. [Godot measurements](assemblies.json) cover visible default assemblies, excluding hidden poses and first-person arms. [Studio baseline](parts/left.jpg), [Woodlands baseline](parts/day.jpg) and [Station 07 baseline](parts/entered.jpg) show the starting point for the other nine assets alongside the supplied Parallax.

| Item | Full triangles | LOD surfaces / total | Review |
| --- | ---: | ---: | --- |
| pistol_p9 | 7,161 | 6 / 6 | [Supplied pistol and first-person animations](P9/README.md) |
| rifle_ak47 | 19,307 | 13 / 13 | [Supplied AK exterior](Checkpoint/README.md) |
| rifle_galil | 20,082 | 23 / 23 | [IMI, mixed and ACE appearances](Galil/README.md) |
| rifle_m16_service | 26,954 | 31 / 31 | [Service geometry and accessories](ServiceGeo/README.md) |
| rifle_m4_carbine | 29,083 | 25 / 25 | [Checkpoint M4](Checkpoint/README.md) |
| rifle_parallax | 5,528 | 5 / 9 | Owner-selected reference, geometry preserved |
| rifle_rem700 | 28,138 | 4 / 4 | [Lodge finish and five accessories](Lodge/README.md) |
| shotgun_farmhand | 23,128 | 2 / 2 | [Walnut finish and geometry pass](Settlement/README.md) |
| smg_hornet | 19,856 | 16 / 16 | [Harbor finish and geometry pass](Hornet/README.md) |
| smg_vektor_m45 | 19,266 | 7 / 7 | [Pine finish and geometry pass](Vektor/README.md) |

ItemStack.create resolves starting selections. WeaponModels.build_stack reads metadata, companion visuals, split hosts, moving nodes and material overrides. The player view, third-person body, scavenger, loose world item and customization panel use that assembly. Preserve all these interfaces. Gameplay statistics, audio, save data and shared shader defaults are outside this art pass.

## Service rifle texture pass

The two shared builds previously used flat swatches. Eight GLBs now use two shared 2048-square texture sets with color, OpenGL normals and packed occlusion, roughness and metal channels. The new UVs retain the secondary masks. Both sets use VRAM compression and mipmaps. The cooler charcoal, muted olive, lightly worn inventory paint and ochre band draw on the [Station 07 desk](../../Woodlands/station07/after-desk.jpg). The markings are fictional art direction. The geometry and moving groups remain unchanged. The second pass corrected a low label and extended the treatment to seven companion GLBs serving eight catalog IDs. The two grid and examine icons and the eight corresponding accessory icon pairs were rebaked.

The Parallax occupies the first column throughout. The top row predates the new service textures. The bottom row shows the revised builds. Ambient lighting in the working tree changed between runs, so compare the models within each row.

- [Left](Service/left.jpg), [right](Service/right.jpg), [top](Service/top.jpg), [rear](Service/rear.jpg), [quarter](Service/quarter.jpg), [studio perspective](Service/first_person.jpg), [clay](Service/clay.jpg), [textured](Service/textured.jpg) and [wireframe](Service/wireframe.jpg)
- [Forest](Service/day.jpg), [approach](Service/approach.jpg), [desk](Service/entered.jpg), [night](Service/night.jpg), [flashlight](Service/torch.jpg), [ADS](Service/ads.jpg), [reload](Service/reload.jpg) and [walking](Service/walking.jpg)
- [Chase](Service/third.jpg), [profile](Service/profile.jpg), [inventory](Service/inventory.jpg) and [pickup](Service/pickup.jpg)

Both builds now have tangent data and normal maps on every visible surface. The side views show clearer material boundaries. A third pass separated the muted sage coating from the dark trim in [forest shade](Service/forest-detail.jpg). Broad transitions still look softer than the Parallax. A triangle-by-triangle comparison against the local backups confirmed identical positions, normals, secondary UV masks and node transforms across all eight files. Neither build has final visual sign-off. Both exceed the starting triangle target. At the nearest samples the silhouettes overlap full detail by more than 99.9%. The M16 drops to 93.1% at 21.82 m. Review the distant transition in motion.

Rain runs tested distinct alternate builds for the [M4](Service/rifle_m4_carbine-wet.jpg) and [M16](Service/rifle_m16_service-wet.jpg). The capture tool recorded seven and six changed slots respectively. The room views show the changed profiles most clearly.

### Short deployment samples

Godot 4.7.2 Forward+, RTX 4090, 1920 x 1080 High Woodlands, 150 warmed frames each. Values cover the viewport. Background rendering and tests varied across runs. These numbers cannot isolate a model's frame cost.

| Model | Mean ms | p95 ms | GPU ms | Calls | Texture MiB |
| --- | ---: | ---: | ---: | ---: | ---: |
| Parallax | 2.57 | 3.25 | 1.51 | 1,083 | 328 |
| M4 | 2.57 | 3.30 | 1.32 | 1,107 | 336 |
| M16 | 1.92 | 2.42 | 1.27 | 1,104 | 336 |

Before the new maps, the M4 sample recorded 315 MiB of texture memory and 1,107 calls. Recheck the texture cost on lower tiers. Source backups are outside the import tree under ~/.codex/backups/last-haul in service-art and m77-3055334f.

## Accessories and distance

The loose mesh merge previously discarded all imported levels of detail. The revised merge preserves index buffers by material and retains full detail for surfaces without a matching level. Before texture work, all 90 full-detail vertex array hashes matched across this change. [Loose measurements](parts.json) now show 259 of 262 surfaces with levels and no missing materials. One runtime-modified item retains full detail.

[Assembly sweep](distance.csv) and [630 loose comparisons](parts/distance.csv) use seven matched pairs per item. The adaptive distances differ by model size. Nearest complete views appear on sheets [1](parts/sheet-1.jpg), [2](parts/sheet-2.jpg), [3](parts/sheet-3.jpg), [4](parts/sheet-4.jpg), [5](parts/sheet-5.jpg) and [6](parts/sheet-6.jpg). Small or dark previews and unused alternatives still need closer inspection. This survey cannot certify all combinations.

## Restored build review

[Low and High previews](TierReview/README.md) cover all ten items after JSON round trips. The [camera comparison](Outfitter/camera.jpg) shows the corrected alternate AK view. The experimental HD option now uses the default mesh in first person to avoid clipping. The low preset ran on the same desktop GPU as the High captures.

## Catalog results

The [15 service and compact variants](Outfitter/README.md) and [26 remaining variants](Signal/README.md) complete material coverage for 90 IDs. Of 263 visible accessory surfaces, 246 use normal maps and 17 retain smooth glass or indicator finishes. All 133 default assembly surfaces have normal maps. The supplied Parallax still measures 5,528 triangles. Its four surfaces without imported detail levels remain at full resolution.

The [custom finish review](Finishes/README.md) covers all 360 catalog and color combinations. Matching atlas materials now retain their surface detail after recoloring. The revised finishes have been rendered in Blender from Godot exports. All four restored variants passed the [headless player material check](Finishes/README.md#restored-first-person-variants). Their in-game lighting check remains open.

## Limits

The reference for visual acceptance is the supplied game model and the approved project art. Independent photographic verification of real-world variants remains outside this review. The HD mesh is an experimental world option. The [integrated GPU check and motion results](TierReview/README.md#integrated-graphics-follow-up) include one Intel UHD 770 frame and 4,800 headless movement steps. The Intel renderer stalled before completing a timing sample. All complete graphical sweeps used the RTX 4090. The restored previews sample a subset of possible combinations. Long sessions on lower-spec hardware remain unverified. Use the [art bible](../../ArtDirection/LAST_HAUL_ART_BIBLE.md) and [quality checklist](../QUALITY_CHECKLIST.md) for future revisions.

## Regression checks

The 4× Fixed Combat Optic mounted with its wide objective toward the stock in the original Godot profiles. The corrected asset faces the muzzle and places its scope display inside the rear opening. Matched M4 and AK profiles confirmed the correction. A restored M4 build in Woodlands showed a centered 4× view at the near, default and far rail stops. Local captures are in `%TEMP%/last-haul-acog-review`. The mesh uses 14,000 triangles and two material surfaces before and after the rotation. Frame-time impact, loose inventory and pickup views, and regeneration from the original source archive remain unverified.

The weapons, weapon_parts, attachments, parallax, inventory and thermal suites passed 8,442 checks with zero assertion failures after the custom finish update. The test now reads all accessory IDs from the catalog. It checks transparent glass independently from packed materials. The preview camera now clamps its field of view to the range Godot accepts. The out-of-range diagnostic did not recur. Navigation warnings and exit diagnostics for 25 leaked objects, five resources and allocator pages remain in the headless run.
