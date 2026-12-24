# Wildlife sources and animation coverage

Review date 23 December 2026. Four licensed rigs are integrated. **Art acceptance remains open.** The [raid audit](Integration.md) found ambient wildlife recordings and no deployed land animal models, skins, clips or equivalent controllers at the baseline. The original comparison is therefore the same location without an animal. See the [field review](README.md) for in-game evidence and limitations.

## Selected downloads

[Model credits](../../assets/wildlife/CREDITS.md) give the page, rigged GLB, author, external cache layout, dates and original SHA-256 for each animal. The [project catalog](../AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx) includes the four rigs, ten recordings and nine rejected model listings. Integrated means the game can use the file. The separate visual and motion checks below govern sign-off.

All four downloads are free from Grab3D under [CC0 1.0](https://grab3d.com/license/), including commercial modification and redistribution, with no attribution requirement. Each armature identifies the same source and licence. Grab3D discloses AI-assisted modelling and Blender cleanup. The older [process article](https://grab3d.com/how-we-make-models/) describes limitations of its biped tool. We inspected the newer **rigged** downloads directly. Each contains a distinct quadruped hierarchy with one skin and five animated takes. Upstream prompts and individual model versions are unavailable.

The rigged GLBs each contain **300,000 triangles**, one material, 2,048² JPEG base colour, normal and packed metal/roughness maps, and no authored LOD chain. The static quality options on the pages have different counts. The dimensions below are measured from the processed bind mesh at game scale and include antlers and tails. Width, height and length are in metres.

| Source and role | Bones | Scale | Size | Reduced triangles | Takes in addition to idle, walk and run | Field use and remaining gap |
| --- | ---: | ---: | --- | ---: | --- | --- |
| [Wild boar](https://grab3d.com/models/animals/wild-boar/) in hammock and farmland | 39 | 1 | 0.436 × 0.868 × 1.502 | 25,500 | sniff, death | Rooting and collapse. Charge uses the running take and head pitch. Inspect bristles and shoulder fold during turns. |
| [Red deer stag](https://grab3d.com/models/animals/red-deer-stag/) for grazing herds | 48 | 0.79 | 0.587 × 1.635 × 1.680 | 30,600 | look-around, jump | Scan and flight. Jump is stored only. Reduced rack and scale still leave a red deer silhouette, an imperfect regional match. No doe, grazing take or skeletal death. |
| [Labrador retriever](https://grab3d.com/models/animals/labrador-retriever/) for loose dogs near settlements | 30 | 1 | 0.341 × 0.718 × 1.100 | 25,500 | eat, wag-tail | Feed and pursue. Wag is stored only. Single domestic breed, no skeletal bite or death. |
| [Arctic wolf](https://grab3d.com/models/animals/arctic-wolf/) for a light-coated Whiteout predator | 34 | 0.91 | 0.506 × 1.075 × 1.547 | 30,600 | howl, death | Howl and collapse. Forage currently uses idle. Inspect shoulder and tail when turning. |

### Evaluation

The [pipeline](../AssetProduction/ASSET_PIPELINE.md#evaluation-criteria) scores each criterion from 0 to 2. A 1 identifies work or verification still needed. Rights and supported scene import are required independently. Each model has a credible standing silhouette, a compatible native gait and a single reusable PBR surface. Their common limitations are the authored actions and the exposure of short edges at strongly flexed joints. All four require adaptation and further field review.

| Rig | Style | Geometry | Scale | Maps | Detail | Godot | Performance | Effort | Coverage and cost |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| Boar | 2 | 1 | 2 | 2 | 1 | 2 | 1 | 1 | Foraging and death included. Moderate reduction and snout correction. |
| Deer | 1 | 1 | 1 | 2 | 1 | 2 | 1 | 1 | Most bones and largest rack. Regional and death work remain. |
| Dog | 2 | 1 | 2 | 2 | 1 | 2 | 1 | 1 | Smallest skeleton. Needs additional combat motion. |
| Wolf | 2 | 1 | 2 | 2 | 1 | 2 | 1 | 1 | Howl suits territory calls. Dense fur silhouette and high shoulder strain. |

## Other sources checked

Discovery covered realistic rigged feral dogs, white-tailed deer with flight and alert clips, boar charges, gray wolf locomotion, altered boars and separate quadruped action libraries. The following comparisons use publisher listings and previews. No rejected file was bought, downloaded or tested in Godot. Missing technical details remain unknown. The alternative Grab3D pages are also free CC0 with no credit requirement. Their light downloads are separate meshes. For Fab the page required licence selection and gave no confirmed price, attribution terms or permission to redistribute the source files publicly. The paid listings below also lacked confirmed public source rights. No payment or subscription was made.

| Source and creator | Format, rig and cost indicators | Decision |
| --- | --- | --- |
| [Golden retriever](https://grab3d.com/models/animals/golden-retriever/) by Grab3D | Rigged GLB with walk, run, idle, eat and sit. Static model 800k triangles, 4K. Rigged counts and LODs unverified. | Extra feathering obscures feet and sit adds no bite or death. |
| [German shepherd](https://grab3d.com/models/animals/german-shepherd/) by Grab3D | Static GLB/FBX, 800k triangles, 4K. No bones or takes. | Good working dog outline. Requires complete rigging. |
| [White-tailed deer](https://grab3d.com/models/animals/deer/) by Grab3D | Static GLB/FBX, 745,466 triangles, 4K. No bones or takes. | Better regional features. Keep as a reference for a future local buck and doe. |
| [Roe buck](https://www.fab.com/listings/ea5c3bf3-8d8a-4813-89af-841f088c401c) by Zachery Studios on Fab | FBX with 42 bones, 34 deforming, 37 clips including turns and trot, about 8,700 triangles, 4K. LODs unknown. | Broader locomotion, different deer and unconfirmed distribution terms. |
| [Gray wolf](https://grab3d.com/models/animals/wolf/) by Grab3D | Static GLB/FBX, 448,652 triangles, 4K. No bones or takes. | Useful coat reference. Would need new skin and motion. |
| [Wolf Pack](https://www.fab.com/listings/583c97a4-d174-4632-b6de-a925e109f384) by KasitStudio on Fab | Blender and FBX, 204 deform bones plus root, 13 in-place takes at 24 fps, 4K. LODs at 61,077, 33,251, 16,446 and 8,121 triangles. | More coats and fur cards. High pose cost and unverified rights. |
| [Animalia wild boar](https://cubebrush.co/gim/products/1drnjg/animalia-wild-boar-pack) by GiM s.r.o. on Cubebrush | USD 149 basic or 299 commercial. FBX, Maya and Max rigs, 142 clips at 60 fps with root and in-place versions, 4K and LODs. Bone and triangle counts unknown. | Strongest start and stop coverage. Paid download with unresolved source distribution. |
| [Low poly boar](https://www.fab.com/listings/1c593960-7879-4aaf-80e2-86c86b64e363) by mem1nce on Fab | FBX/GLB, 3,500 triangles, 23 bones, palette PNG of unspecified size. Idle, walk, run, graze and death. LODs unknown. | Stylized body. The Meshy base carries a CC BY disclosure, which does not clear the whole package. |
| [Infecter Animal Zombie](https://www.cgtrader.com/3d-model-packs/infecter-animal-zombie) by Evin3D-StoreStudio on CGTrader | USD 185 royalty-free listing. Rigged and animated boar and rooster in FBX, MA and Unreal packages. Clips, bones, LODs, texture and triangle counts unspecified. | Exaggerated size and extensive wounds conflict with the restrained HELIX stages. |

Separate clip search also covered [Quaternius](https://quaternius.com/packs/ultimateanimatedanimals.html), a free CC0 collection of animated animals in FBX, glTF and Blender, [Meshy's quadruped presets](https://www.meshy.ai/animation-library/quadruped), which use a workspace auto-rig, and [shanghaishibaoshanqu's Fab wolf actions](https://www.fab.com/listings/cc393ac8-4476-4a01-97b6-e66dd85dc52c), with FBX turns, hit reactions and attacks. None demonstrated the same bind pose, joint map and proportions on the selected skins. No project asset was uploaded to a service. The [human matching tools](../../tools/local_animation/MATCHING.md) have no calibrated quadruped profile.

## Conversion and replay

Stage originals outside the project per the [model checksums](../../assets/wildlife/CREDITS.md#source-checksums). Run in a working copy from the project root with Blender 5.3.1 and Python with NumPy. The first command regenerates all four game GLBs. Append a model key to rebuild only one.

```sh
OPENBLAS_NUM_THREADS=1 blender -b -t 6 --python-exit-code 1 -P tools/wildlife/prepare.py -- /tmp/haul-wildlife-sources
python tools/wildlife/motion.py
python tools/assets/check_catalog.py
```

[Preparation](../../tools/wildlife/prepare.py) welds coincident rest vertices within 0.01 mm, preserves loop UVs, narrows the high deer antler branches and reduces triangles before skinning. [The bake](../../tools/wildlife/gait.py) moves incorrect chest weights off the jaw, smooths upper skin weights over connected edges and normalizes the largest four influences. It preserves the foot pads. Bind coordinates in vertex colour keep [coat breaks](../../shaders/wildlife_coat.gdshader) fixed on the animal. Wetness changes albedo and roughness. The same skeleton and mesh support ordinary, early, advanced and extreme stages, with an additional ruff scar for the apex variant.

The Blender export uses selected mesh and armature, separate NLA tracks, Y up, rest pose and embedded maps. The [Godot import settings](../../assets/wildlife/deer.glb.import) enable tangents, generated LODs, shadow meshes and named skins. Import is set to 30 fps with immutable tracks removed. The source keys are at 24 fps. [Runtime playback](../../scripts/wildlife/pelt.gd) turns local +Z toward gameplay −Z and scales the model uniformly. Movement belongs to the [animal controller](../../scripts/wildlife/animal.gd). The physical capsule, torso box and head sphere are approximations. See [combat checks](Contacts.md).

### Foot and skin review

The original gallop omits its closing key. The first conversion overwrote its last distinct pose because the NLA strip started one frame after the action. Extending the strip relative to its actual start preserves all ten poses and adds the first at frame ten. Walk closes at frame sixteen. The bake adjusts pitch and lateral angle around each joint with a shared vertical body offset. It fits planted feet to controller travel, preserves flight and remeasures the weighted skin on a second pass. Stationary takes fit around the median foot position. The deer retains the foreleg lift during its scan. The boar neck rises enough for the snout to clear the ground.

[Motion checks](../../tools/wildlife/motion.py) evaluate the exported skin at every key. They verify finite positions, indices, normalized weights, loop closure and support from each leg. A grounded interval has the same foot within 25 mm of a flat plane at both ends. Travel is the horizontal change of the low pad centroid after applying nominal controller distance. It includes paw roll. The walk column compares the initial reduced model and corrected model. Each corrected cycle yielded 28 grounded intervals over four legs walking and four running. Original gallops gave at most one grounded interval, too little for a useful comparison.

| Rig | Walk before → after, mm per interval | Run after, mm | Idle maximum clearance, mm | Walk / run nominal m/s | Walk / run 99th percentile edge ratio |
| --- | ---: | ---: | ---: | ---: | ---: |
| Boar | 53.9 → 0.8 | 3.0 | 6.4 | 1.14 / 5.50 | 1.29 / 1.39 |
| Deer | 41.1 → 0.3 | 0.9 | 0.6 | 1.90 / 7.80 | 1.39 / 1.50 |
| Dog | 25.8 → 0.6 | 1.8 | 5.5 | 0.88 / 4.30 | 1.35 / 1.29 |
| Wolf | 75.5 → 0.4 | 1.3 | 3.4 | 1.48 / 6.55 | 1.58 / 1.66 |

All 20 takes passed the [exported motion checks](motion.txt). Maximum supporting foot clearance across other stationary takes was 15.3 mm during the howl. Two exports from the staged originals produced byte-identical files. The edge ratio compares deformed length to rest length for edges longer than 4 mm before scaling. A deer chest edge stretched over 25 times in the uncorrected full gallop. After smoothing, isolated gait edges still reach 5.62 times rest length. The deer scan also has a local 11.88× peak at the jaw and neck seam. Check it alongside the hip and shoulder creases. A flat-plane key check cannot qualify terrain contact, blending, acceleration, start/stop pivots or interpolated run motion.

### Remaining review

The [field scene](../../tools/wildlife/field.tscn) exercises the real model loader. Keep matched side, front and three-quarter views, slow contact playback, daylight and adverse conditions in the [review](README.md). The first boar and wolf checks exposed unsupported idle feet. Watch for recurrence after the corrected bake, especially during turns and transitions between forage and flight. Check the actual player camera and live animal collision separately from staged poses.

Starts, stops and turns use controller steering and blending. Alert, warning, rush, hurt and recovery use neck motion over the base actions. Dog and deer use a procedural collapse. These approximations still need close review. For dedicated actions, key the missing bite, shove, turn and fall motions on each native rig in Blender. Align the visible strike with the controller's contact window, then replay at normal and reduced speed with interruption tests. No humanoid motion or footage was transferred.

The [population settings](../../data/wildlife.json) cap active animals at eight. Eight full-detail 30,600-triangle skins would contribute 244,800 triangles before shadow passes, corpses and LOD reduction. This is an arithmetic bound for live bodies. The profiler must measure imported texture memory, shadows, LOD transitions, animation, collision and AI on representative routes before performance sign-off.

## Audio

The [recording ledger](../../assets/audio/CREDITS.md#wildlife-recordings) links each of ten Freesound artists' CC0 source recordings, the public preview files and cut times for 22 one-shots across 13 cues. The [audio builder](../../tools/audio/wildlife.py) verifies original hashes and makes mono 32 kHz Vorbis with trims, filtering, fades and level matching. Run `python tools/audio/build_sfx.py --wildlife /tmp/haul-wildlife-sources/audio` after staging those files. Original and rendered hashes were checked.

Domestic pig recordings cover boar. The wolf has real wolf howl and yip recordings, with a dog for close growl and effort. The deer exertion cue reuses a shortened alarm snort. These substitutions need listening checks for repetition and range in live encounters.
