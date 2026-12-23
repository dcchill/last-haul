# River Bend plants

The [owner benchmark](../../../../Architecture/Benchmark), [Woodlands pass](../../Woodlands/Pass/README.md) and [Station 07 verge](../../../../Woodlands/station07/after-verge.jpg) set the inspection distance. Keep the basin's open ground between plants. The six survey slots, separate wash stream, irrigated trees in town, trunk collision and raid settings retain their existing interfaces. The check covers eight species. Visual approval and a full placement review remain open.

## Site evidence and first trial

The recovery pack’s `references/terrain_vegetation/badlands/` photographs set the proportions. In `badlands_scrub.jpg`, pale crowns part over woody stems. The narrow sprays along `badlands_roadside.jpg` rise at several heights. In `badlands_rock_draw.jpg` taller groups follow the drainage. Compare the [basin habitat sources](../../../../Badlands/geo/assets.md#basin-vegetation) and [NPS wash photographs A and D](../../../Badlands/README.md#references-and-iteration) for spacing, straw tips, clustered pads and fruit. These photographs are for observation only.

The first Godot trial replaced batches near the review cameras in a local copy of the regional survey. The original line cutouts left bare gaps between the willow's large forks, with rows of pale sprays on the shrubs. The wash shader stretched a ground texture across pads and strap leaves. The trial connected the stems and improved the crown contours, but sage read too bright, ricegrass stayed spring green and the pads lacked colour variation. [Trial and retest](Plants/study.jpg) show sage, pear and sedge in order. The integrated version lowers sage brightness, grades the willow toward grey green, warms the dry blades and adds violet variation on stressed pads. The normal field follows the bends and forks. An unrelated lamp argument error occurred during the first trial. It was corrected before the retest.

## Matched gameplay views

Read the following two sheets left to right from the original Ultra view to the integrated Ultra retest. Each row is a full frame resized for comparison. Eye position, view axes, time and field of view were compared from the capture manifests.

| [Shrubs and canopy](Plants/shrubs.jpg), top to bottom | Nearest inspection |
| --- | --- |
| Red willow | Flared root buttresses, a scarred trunk and seven unequal scaffolds with hanging whips. At the distant switch the same seed and fork positions carry a reduced set of sprays. |
| Big sagebrush | Eleven low arms carry silvery secondary shoots of unequal height. The lower sprays leave openings to the main stool. |
| Desert saltbush | Shorter, spreading branches and broader chalky leaves. The nearest plant is a small specimen. Inspect the larger neighbours across the upper edge too. |
| Rubber rabbitbrush | Upright thin sprays rise from the dry skirt. Broken gold clusters sit toward the shoot tips. |

| [Wash and dry fans](Plants/wash.jpg), top to bottom | Nearest inspection |
| --- | --- |
| Indian ricegrass | Bowed straw blades surround taller stems with separate grains. The thinnest seeds lose definition at a distance. |
| Prickly pear | Flattened flesh, inset spine beds, edge spines and dark fruit caps. Secondary pads join at the shoulders. |
| Yucca | Stiffer folded blades rise from a low crown. Older leaves relax outward and bleach along their ridges. |
| Sedge | A wider foot above wet silt, arched outer leaves, darker seed spikes and variation in the drying tips. |

[Bank, channel, channel margin and window trail](Plants/route.jpg) and [window floor, cut floor and plateau](Plants/ground.jpg) preserve the ordinary routes and the sparse and sheltered sites. Columns are original Ultra, integrated Ultra and integrated Low. The separate regional review covers the adverse sky and route tests. Changes to terrain, rocks and buildings during the review also affect these scenes.

## Sources, reproduction and limits

The [atlas generator](../../../../../tools/maps/badlands/bend_flora.py) reuses Lennart Demes’ [Leaf Set 005](https://ambientcg.com/a/LeafSet005) under CC0. It validates the scan archive, resamples and reorients individual blades and their relief, and builds twelve original branch layouts. Pad, strap, sedge and grass surfaces occupy the fourth column of the 2048² colour, normal and packed occlusion/roughness maps. Charlotte Baglioni’s [Jolcham Oak Bark 01](https://polyhaven.com/a/jolcham_oak_bark_01), CC0, supplies longitudinal fissures for the woody parts. Both sources are in the [project credits](../../../../../assets/terrain/cove/CREDITS.md). These are texture donors. The [mesh builder](../../../../../scripts/world/badlands/bend_flora.gd) determines the species shapes.

From the project root, use a writable external cache and empty output directories. The photographs are unnecessary for replay. The [camera list](Plants/cameras.json) supplies eye and target XYZ in metres.

```sh
python tools/maps/badlands/bend_flora.py "$cache"
godot --headless --path . --import
godot --headless --path . --script res://tools/maps/badlands/verify_flora.gd
godot --path . --audio-driver Dummy --script res://tools/maps/badlands/verify_flora.gd
mkdir -p "$out/after" "$out/low"
for run in after low
do
    cp Documentation/Environment/Photoreal/Badlands/Pass/Plants/cameras.json "$out/$run/"
done
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- "$out/after" badlands survey
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy res://tools/environment/regional.tscn -- "$out/low" badlands survey low preview
```

## Verification

- The [plant checks](../../../../../tools/maps/badlands/verify_flora.gd) passed 155 assertions headless and 159 with Vulkan. They cover both willow meshes, reduced indices, all four population tiers, scaled trunk positions and dispatch through all six wash slots. The dummy renderer returns identity transforms. The Vulkan run checks the actual scaled cylinders.
- At full resolution the first pear study showed two buds that could separate on the thin axis. The revised joint sits 61 mm out along the broad face. The terminal rings now close with single triangles at both resolutions. The earlier Low ground showed a visible grid. A runway shader naming collision affected an intermediate retest. The final views were repeated after terrain integration and runway correction.
- Rebuilding all three atlas files in a second directory produced identical bytes. The [wash verifier](../../../../../tools/maps/badlands/washes.py) reproduced the 9,477,141 byte delivery and 202,978 instances, including 46,889 stone groups. It passed road, lot, insertion, stop, path and conductor clearances. Standalone CPython 3.13 with zlib 1.3.1 or 1.4 reproduced all 18,724,225 decoded bytes but compressed differently. The system Python 3.14.10 with zlib-ng 1.3.1 and scikit-image 0.26.0 reproduced the gzip as well. Run `uv run --no-project --python /usr/bin/python --with shapely --with scipy --with scikit-image --with pillow python tools/maps/badlands/washes.py --verify` on this host.
- [Original](Plants/before.json), [integrated](Plants/after.json) and [Low](Plants/low.json) manifests cover the same fifteen stations on Godot 4.7.2 Forward+, RTX 4090, 1920 × 1080. The Ultra surveys use 100 frame samples per station. The Low preview uses 0.67 render scale. Other regional captures ran concurrently and the integrated views include the new terrain. Median Ultra pass counts across the stations were 29.10 million primitives and 3,742 calls before, 26.91 million and 3,816 calls after. Concurrent rendering makes the frame times unsuitable for attributing costs to foliage. The optional Linux latency upscaler was unavailable. The surveys used the standard renderer.
- The three 2K compressed atlas maps add roughly 16 MiB with mips at one byte per texel. A sage stool uses 396 triangles up close and 154 reduced. A willow uses 2,450, then 1,442 and finally 700 on the distant mesh. The original 350 m and 285 m switch distances remain in place. The fruiting pear uses 4,004 and 816 triangles. Individual growth positions still share one mesh per species. Edge-on sprays, switches during a fast traversal, all slope contacts and low-end hardware remain open.

### Low shadow trial

The Low column above preserves the vegetation retest before the shadow adjustment. The regular bands on open ground also appeared on the earlier terrain. For the [four matched crops](Plants/low_shadows.jpg), read across from the initial Low settings to the proposed bias pair and then to a diagnostic control with sun shadows disabled. Rows show plateau, window trail, bank and sage. The [36 frames](Plants/shadow_trial.json) used the same regional survey, two cascades, 340 m range and 2,048 shadow atlas. The local test changed only the directional light after placing each camera.

| Capture suffix | Bias | Normal bias | First split | Plateau | Window trail |
| --- | ---: | ---: | ---: | ---: | ---: |
| current | 0.031 | 1.15 | 0.120 | 19.63% | 16.04% |
| moderate | 0.065 | 1.65 | 0.120 | 0.00% | 0.00% |
| high | 0.120 | 2.25 | 0.120 | 0.00% | 0.00% |
| split | 0.031 | 1.15 | 0.043 | 16.70% | 11.41% |
| short | 0.065 | 1.65 | 0.046 | 0.00% | 0.00% |
| normal | 0.031 | 2.35 | 0.120 | 0.25% | 0.01% |
| bias | 0.145 | 1.15 | 0.120 | 0.00% | 0.00% |
| maxbias | 0.380 | 2.70 | 0.120 | 0.00% | 0.00% |
| off | 0.031 | 1.15 | 0.120 | control | control |

Each percentage is the fraction of pixels where the absolute difference of the RGB channel mean exceeds 10 on the 0–255 scale against the control. The 540 × 260 ground crops begin at (470, 675) and (915, 717) in the original frames. Rounding is to two decimals. Shortening the first split alone left the bands visible. The moderate pair cleared the bands and retained the willow shadow near its roots. Further increases removed more contact shading. This diagnostic supports a Badlands Low adjustment only.

The [raid](../../../../../scripts/world/badlands/river_raid.gd) applies the moderate pair on Badlands Low. See the [live Low retest](sheets/low-01.jpg) for the integrated result after this trial.
