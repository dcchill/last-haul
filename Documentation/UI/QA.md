# In-engine review   /   15 December 2026

[Art review](README.md) · [Traceability](DECISIONS.md) · [Review scene](../../tools/ui/review.gd) · [UI tests](../../tests/test_ui_overhaul.gd)

## Test conditions

Windows, Godot 4.7.2 stable console, Vulkan Forward+, Intel Iris Xe. Captures came from the running viewport. The [review scene](../../tools/ui/review.tscn) redirects profile storage to a unique disposable file, seeds the run, drives production scenes and uses explicit fixtures for unusual conditions. The personal profile is outside the test account.

The bunker route visits the title, settings, creator, FOT-08, counter services, clinic, HELIX, catalog, garage and report screens. The field route starts a real Everglades raid with a protected player. It exercises the radial, tablet, external inventory, all launcher applications, stow, pause and graphics. The container, garage vehicle, severe infection, outcomes, sample receipt and dense HUD states are supplied to the review scene. They illustrate presentation and do not demonstrate earning those outcomes.

### Map imagery

The region headers use fixed Godot captures from the playable locations. All three runtime JPEG files match the [original captures](ART_SOURCES.md) byte for byte. A center crop fills the available space. A vertical shadow supports caption contrast in Operations. The tactical charts, marker data and map controls continue to use their existing sources. The performance table below predates the switch to full-color screenshots.

### Changes driven by the captures

- The first menu pass redrew the entire 3D room at rest. [Quarters](../../scripts/ui/quarters.gd) now refreshes during focus movement and stops after settling. The name sits against the dark locker, leaving the lit working area clear.
- The [first HUD stress capture](frames/early_triage.jpg) had poor contrast in the sky. The [revised frame](frames/triage.jpg) holds the high-priority message on a soft shadow. The lower words share measured lines and leave the crosshair clear. Environmental warnings vary with the sampled frame.
- The [720p survivor view](frames/creator720.jpg) uses three cameras with a single shared stage. An earlier attempt rendered blank photos. The final views capture once in place and preserve the three original buttons.
- The [ultrawide scan](frames/wide.jpg) now derives every callout origin from the drawn image dimensions. This prevents anatomy references drifting into the open space as width grows.
- The [catalog](frames/catalog.jpg) capture now waits for the normal thumbnail queue. The wait is confined to the review harness. [Placement](frames/placement.jpg) leaves the world visible and wraps missing-resource text.
- The [1440p medical screen](frames/medical1440.jpg), [2160p launcher](frames/home2160.jpg), [first-person approach](frames/approach.jpg), [external transfer](frames/transfer.jpg) and [reduced-effects pause](frames/reduced.jpg) exercise different raster sizes and surfaces. These are selected checks. The newest portraits and stamps were rechecked at 720p and 1080p.
- The nine missing Whiteout item previews were rendered from project models at both UI sizes. The font coverage and preview completeness suite passed on rerun.

## Regression record

Counts below are independent runs. Several suites overlap. The counts must not be added together as unique tests.

| Run | Result | Scope |
| --- | --- | --- |
| Script load | 443 compiled, 0 failures | All scripts under scripts and tests. The graphical runs additionally exercise the review tools. |
| Focused regression | 4,920 checks, 0 failures | FIELD OS, presentation, inventory, UI, HELIX, construction UI, trading, bunker hub, creation and UI kit. Reran after the deployment correction. |
| Region regression | 54 checks, 0 failures | Region availability, fallback selection, stale selection, deployment and Woodlands entry. |
| Follow-up | 879 checks, 0 failures | Character creation, HELIX, UI overhaul, profile, migration, vehicle use and art direction. The headless renderer reports its transform limitation. |
| Settings and UI kit | 1,522 checks, 0 failures | Includes in-memory migration from a legacy configuration, explicit reduced effects, window choice, save-format round trip and kit validation. |
| Final journey | 150 checks, 0 failures | The [three-raid loop](../../tests/test_loop.gd), presentation and map availability suites ran together after the last HUD revision. |
| Earlier expanded run | 5,701 checks, 2 failures | Two stale deployment assertions during rapid region selection. A concurrent Whiteout script parse error also appeared. Later compile and isolated region runs passed. |

The production hub now detaches old children before queuing them for deletion. The deployment test resolves the named button after a layout change. Original state expectations still apply. The [presentation tests](../../tests/test_ui_overhaul.gd) exercise interrupted startup, rapid application changes, restoration of the prior camera, alert priority, stow and suspended viewports, visible assignments, read-only snapshots and settings compatibility. The nine-point projection round trip had a maximum observed error of 0.000245 screen pixels or less across the measured runs, below the 0.5 threshold.

An earlier unfiltered baseline was stopped after extended inactivity during Everglades checks. It had already reported failures in several groups including AI, layouts, water, progression and item previews. A separate construction-world fixture expects eleven bunker interactions and sees twelve with the garage. Those runs do not establish a clean whole-project baseline. No unrelated world behavior or fixture counts were changed to force a pass.

## Cost

Each pair is **earlier → revised**, 1920 × 1080, VSync disabled, 100 consecutive post-draw intervals in each state. Frame intervals and percentiles are in milliseconds. The last two columns use Godot's frame draw count and video memory monitor. The memory number is for the running scene. It includes world data, textures, caches and render targets.

| Scene | Mean | p95 | p99 | Draws | MiB |
| --- | --- | --- | --- | --- | --- |
| Title at rest | 13.66 → 8.33 | 26.42 → 9.27 | 28.00 → 10.33 | 22 → 16 | 149 → 277 |
| Bunker inventory | 38.09 → 32.85 | 47.40 → 34.87 | 88.25 → 37.91 | 6,981 → 7,023 | 1,072 → 1,168 |
| Bunker navigation | 50.16 → 33.61 | 114.20 → 38.03 | 128.02 → 39.62 | 6,900 → 6,902 | 1,072 → 1,169 |
| Everglades inventory | 35.69 → 38.08 | 38.36 → 45.86 | 39.59 → 48.83 | 522 → 553 | 2,191 → 2,240 |
| Everglades navigation | 34.50 → 35.04 | 36.58 → 37.87 | 37.30 → 38.82 | 689 → 700 | 2,196 → 2,243 |
| Everglades stowed | 31.14 → 30.94 | 32.72 → 32.35 | 33.57 → 36.10 | 452 → 421 | 2,196 → 2,250 |

The expensive case in the field is the open inventory. Mean frame time rose by 2.39 ms and p95 by 7.50 ms. The new room adds about 127 MiB to the title at rest. Stowed mean frame time changed by less than one percent. A frozen room excludes the cost of animating between focus points. The tablet's two viewports stop when stowed. No project-wide renderer defaults were changed.

Concurrent work, streaming and different warm caches make these single-run samples directional. These measurements precede the final portrait cameras, stamps, warning typography and scan-anchor refinements. The harness's OPEN line includes deliberate waits and image capture. It cannot measure interactive latency.

### Reproduction

Use a clean terminal at the project root with the game's imported resources available. The example isolates the Windows application data folder for settings as well as saves. The capture script saves JPEGs under the ignored temporary directory.

```powershell
$engine = ".\Godot_v4.7.2-stable_win64_console.exe"
$env:APPDATA = Join-Path $PWD ".tmp\ui_review_account"
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$env:LH_RAID_LOAD_TIMEOUT_MS = "480000"
& $engine --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES = "ui_overhaul,field_os,inventory,helix,ui,build_ui,trading,bunker_hub,character_creation,ui_kit"
& $engine --headless --path . res://tests/test_runner.tscn
$env:LH_SUITES = "loop,ui_overhaul,map_availability"
& $engine --headless --path . res://tests/test_runner.tscn
& $engine --path . --resolution 1920x1080 --disable-vsync res://tools/ui/review.tscn -- res://.tmp/review_hub hub
& $engine --path . --resolution 1920x1080 --disable-vsync res://tools/ui/review.tscn -- res://.tmp/review_field everglades
& $engine --path . --resolution 1280x720 --disable-vsync res://tools/ui/review.tscn -- res://.tmp/review_stress everglades fast reduced stress
& $engine --path . --resolution 2560x1080 --disable-vsync res://tools/ui/review.tscn -- res://.tmp/review_wide quick fast reduced
```

### Open checks

The bunker emitted shader-instance allocation errors in both the earlier and revised captures. Navigation edge warnings and resource or texture leak messages at shutdown remain. The runs did not isolate every allocation to an owner. Verify long sessions, input hardware, audio mix and spatial balance, localization, unusual aspect ratios, cold-start frame pacing and additional GPUs before release. Live market providers, quest content, terminal camera variants and combinations of status effects need separate checks. The HELIX plate remains two-dimensional. No new equipment rules, reputation data, devices or power simulation were added.
