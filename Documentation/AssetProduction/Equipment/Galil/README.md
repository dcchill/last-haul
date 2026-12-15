# Galil IMI and ACE

15 December 2026 · Godot 4.7.2 Forward+ · Blender 5.3 Cycles

One inventory item has three looks. The default IMI uses rubbed wood and dark steel. The mixed build keeps the same body and exchanges the wood for the charcoal ACE handguard. The Collector's paired modern slots select the ACE body. The modern stock alone leaves the IMI body in place. Other cosmetics have no effect on that selection.

| Classic IMI | Mixed IMI | ACE |
| --- | --- | --- |
| ![Wood and steel](imi.png) | ![IMI with ACE handguard](mixed.png) | ![Graphite and polymer](ace.png) |
| [Other side](imi-right.png) | [Other side](mixed-right.png) | [Other side](ace-right.png) |
| [Station 07 approach](imi-approach.jpg) | [Approach](mixed-approach.jpg) | [Approach](ace-approach.jpg) |
| [Inside](imi-entered.jpg) | [Inside](mixed-entered.jpg) | [Inside](ace-entered.jpg) |

Compare the [previous player view](before-entered.jpg), the [Collector in rain on Low](collector-approach.jpg) and the [Collector inside](collector-entered.jpg). The earlier [Quarry artwork](../Quarry/README.md) and procedural builder predate the supplied models.

## Art and integration

The [model loader](../../../../scripts/art/weapon_models.gd) uses the two alternate ACE scenes with the existing Galil metadata. The named nodes, animation pivots, markers and save keys are shared. The workbench previews a temporary copy of the item. The player, Collector and pickups use the same selection rule. The static rifle icon represents the classic build. Both sizes of that icon and the five changed accessory icons were rebaked.

Each model has a new 2048-square color, OpenGL normal and linear ORM atlas with VRAM compression and mipmaps. The IMI wood has long grain with a lighter rubbed edge. The ACE finish contrasts fine polymer texture with cooler metal highlights. Sheltered recesses remain darker, with subtle wear and fictional ochre inventory paint. The secondary UVs store wear and cavity masks. Averaging the masks at shared vertices restored automatic LODs. A thin broken canvas overlay was removed after the first studio comparison.

## Geometry and captures

The default AK reference measures 19,307 triangles. The earlier Galil measured 28,936. The [assembled models](appearances.json) all have normals, tangents and LODs on every surface with zero missing materials. The last column compares automatic and full-detail silhouettes at the far end of a 61-position camera sweep.

| Appearance | Full triangles | Surfaces | Far triangles | Silhouette overlap |
| --- | ---: | ---: | ---: | ---: |
| [IMI](imi-lods.csv) | 20,082 | 23 | 6,694 | 97.45% |
| [Mixed](mixed-lods.csv) | 19,737 | 23 | 8,102 | 99.45% |
| [ACE](ace-lods.csv) | 18,730 | 28 | 8,584 | 98.13% |
| [Collector with accessories](collector-lods.csv) | 26,316 | 33 | 9,208 | 97.37% |

Run `res://tools/weapons/raid_review.tscn -- OUTPUT rifle_galil roundtrip` with an absolute output directory. Append one of `mixed`, `ace` or `collector` for the other appearances. The last run used `collector low rain`. The captures cover walking, close camera, reload, third person, profile, inventory, pickup, forest, Station 07, night and flashlight. The inventory frame shows the inventory screen, which can still be transitioning on Low. The isolated 3D workbench hover was not captured.

## Performance

Intel Iris Xe, Vulkan Forward+, 1920 × 1080, Woodlands, 150 warmed frames. High used native resolution. Low used 67% render scale in rain. Counts include the map and UI. Concurrent work and variable frame times limit comparisons. The mixed build loads both texture sets and used 12 MiB more texture memory than either base look.

| View | Mean / p95 / p99 / max ms | CPU / GPU ms | Calls | Primitives | Video / texture MiB | Setup ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Previous High | 37.82 / 39.01 / 99.41 / 118.15 | 1.96 / 37.19 | 1,433 | 2,475,448 | 514 / 366 | 12,337 |
| IMI High | 40.54 / 53.51 / 77.48 / 107.01 | 1.96 / 39.25 | 1,430 | 2,473,490 | 513 / 366 | 12,331 |
| Mixed High | 40.44 / 45.12 / 52.10 / 53.48 | 3.15 / 39.44 | 1,430 | 2,473,145 | 526 / 378 | 11,803 |
| ACE High | 38.51 / 41.17 / 42.35 / 42.90 | 2.12 / 37.90 | 1,435 | 2,471,996 | 513 / 366 | 13,834 |
| Collector Low | 17.74 / 40.07 / 46.26 / 46.67 | 1.65 / 15.58 | 794 | 1,181,138 | 446 / 310 | 38,066 |

The 60 FPS target was missed on this integrated GPU. A matched discrete GPU run, continuous motion, fog, dusk and post-processing off remain unverified. The shared player pose retains imperfect finger contact in profile. Dark finishes lose contrast in forest shade.

## Regression checks

The weapons, weapon parts, attachments, Collector, Parallax, inventory and thermal suites passed 9,501 checks. The suite run began before the final canvas correction. The final assets passed 107 focused Galil checks and all four in-memory save round trips. All 439 scripts compiled. Godot reported navigation warnings, 25 leaked objects, five remaining resources and allocator pages at shutdown, as in the [previous review](../Checkpoint/README.md). The final import completed without the earlier texture checksum errors. Catalog validation returned zero errors and eleven warnings. Source clearance for the two supplied files remains open.

## Source record

Both FBXs were supplied locally. The original archives contain no licence or author information. Keep redistribution under review until the original pages, permission and attribution requirements are verified. No source FBX or downloaded texture is included in this directory.

| Source | Source triangles | SHA-256 |
| --- | ---: | --- |
| `scetchfub_galil.fbx` | 43,168 | `DE73A1F9A3B78A7422BA7BCE722510EE34A854CDCB853B9E0EFEF955BA7A5B0C` |
| `GalilAce21.fbx` | 111,230 | `D6753F98917B6DB188693BDA0817F1E340A1A41D506B1D9AC2F2A8515CB06848` |

The ACE file includes an 88,200-triangle display surface and loose presentation props. These were excluded. The supplied ACE has no extended rear stock, so the existing game mesh was simplified and retextured for that slot. The separate optional Collector accessories keep their previous materials. The working copies, authoring scripts and original assets are in `~/.codex/backups/last-haul/galil_duo` outside the import tree.
