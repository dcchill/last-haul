# Attachment library validation

The catalog contains **62 independently exported GLBs** and **62 editable Blender collections** across ten batch sources. It includes 57 original designs and five verified reuses. The production manifest records provenance, material names, texture dimensions, triangle counts, and paths to each asset's individual previews. [Production manifest](../../../assets/weapons/attachments/manifest.json)

## Batch previews

| Batch | Entries | Reused | Isolated | Host third-person | Host first-person |
|---|---:|---:|---|---|---|
| A · AK-47 | 12 | 2 | [Neutral](previews/A/index.jpg) | [Third-person](previews/A/third.jpg) | [First-person](previews/A/first.jpg) |
| B · Universal optics | 8 | 0 | [Neutral](previews/B/index.jpg) | [Third-person](previews/B/third.jpg) | [First-person](previews/B/first.jpg) |
| C · Muzzle | 7 | 1 | [Neutral](previews/C/index.jpg) | [Third-person](previews/C/third.jpg) | [First-person](previews/C/first.jpg) |
| D · Rail | 8 | 0 | [Neutral](previews/D/index.jpg) | [Third-person](previews/D/third.jpg) | [First-person](previews/D/first.jpg) |
| E · M4 and M16 | 6 | 0 | [Neutral](previews/E/index.jpg) | [Third-person](previews/E/third.jpg) | [First-person](previews/E/first.jpg) |
| F · Vektor M45 | 5 | 1 | [Neutral](previews/F/index.jpg) | [Third-person](previews/F/third.jpg) | [First-person](previews/F/first.jpg) |
| G · SMG | 4 | 1 | [Neutral](previews/G/index.jpg) | [Third-person](previews/G/third.jpg) | [First-person](previews/G/first.jpg) |
| H · Galil | 4 | 0 | [Neutral](previews/H/index.jpg) | [Third-person](previews/H/third.jpg) | [First-person](previews/H/first.jpg) |
| I · Model 700 | 5 | 0 | [Neutral](previews/I/index.jpg) | [Third-person](previews/I/third.jpg) | [First-person](previews/I/first.jpg) |
| J · Parallax | 3 | 0 | [Neutral](previews/J/index.jpg) | [Third-person](previews/J/third.jpg) | [First-person](previews/J/first.jpg) |

[E batch M16 third-person](previews/E/third_m16.jpg) · [E batch M16 first-person](previews/E/first_m16.jpg)

## Verified results

- Blender 5.3 and Godot 4.7.2 agreed on every base mesh triangle count. The range is **96–596 triangles**. Each mesh is within its category's upper target. Newly authored exterior parts passed closed-edge and nondegenerate-face checks.
- Godot loaded all 62 models, their material assignments and documented texture sizes, all eight review hosts, and the four shared finishes. The model textures use 128 × 128, 256 × 256, and 512 × 512 maps. The 512-pixel maps preserve the approved AK wood and steel artwork. Optical coatings and indicators use PBR constants. A showroom smoke test loaded the existing-attachment comparison and applied the tan finish to ten coated surfaces.
- Every attachment has an inspected six-angle neutral sheet and static host captures under studio and industrial lighting. All shared AR pieces were checked on both M4 and M16. Universal optics and rail accessories were reviewed on the M4. Muzzle pieces were reviewed on the M4, with the compact SMG suppressor reviewed on the SMG. The existing attachment comparison is available in the [showroom](showroom.tscn).
- The existing weapons, weapon parts and Parallax test suites passed **1,828 checks with zero failures**. The repository diff is confined to the attachment library and showroom tools.

## Reuse and review decisions

- Extracted the existing AK wooden handguard and stock, the AR flash hider, the Vektor skeleton stock and the SMG folding stock. The five manifest entries identify their production source objects or generators.
- Closed small gaps at rail and cheek-rest joins during the clay review. Added solid visual cradles to the micro dot, fixed combat optic and digital housings. Differentiated the AR grip silhouettes and the Model 700 polymer furniture before final captures.
- The Vektor split preview uses the source material colors because its production atlas is baked onto a merged body. The Model 700 showroom uses a split of the fused production mesh to expose the stock area and preserve the trigger guard. Both display copies live under `hosts/`.
- First-person captures use a static shoulder view with representative industrial lighting. Use the third-person and isolated views to inspect rear stocks and grips outside that frame. Host placement data covers the recorded visual configurations. Godot emitted project startup and shutdown diagnostics during the runs, with zero model import or targeted regression failures.

[Reproduction commands and art references](README.md)
