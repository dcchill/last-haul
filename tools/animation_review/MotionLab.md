# First-person skeletal motion lab

Use the [gold standard](../../Documentation/HumanAnimation/GoldStandard.md) and [current findings](../../Documentation/HumanAnimation/Reconstruction.md). All runs are local. Keep sources, bakes, captures and fitted data inside ignored private storage. Run from the project root with a graphical Godot 4.7.2, Blender 5.3, Python with NumPy, Pillow and SciPy, and FFmpeg. Use an isolated data profile. Pass absolute paths and a **new directory per capture**.

## Raw reference

The [analysis](../local_animation/reference_study.py) checks both source hashes before sampling. It writes one compressed NumPy archive per take and a summary to `.animation-local/reference-study/`. Joint IDs and names index every array. Positions use the calibrated scale in metres. Rotations use local xyzw. Velocity and acceleration use seconds. UVs use the initial camera, right and down positive. Ignore points behind the near plane or occluded. Threshold crossings are candidate events only.

```sh
source_dir="$HOME/Downloads/FPS_AR15_rifle_animation_set"
gltf="$source_dir/FPS_AR15_rifle_animation_set.gltf"
job="$PWD/.animation-local/review-$(date +%s)"
mkdir -p "$job/profile"
export XDG_DATA_HOME="$job/profile"
python3 tools/local_animation/reference_study.py "$source_dir"
blender --factory-startup --disable-autoexec -P tools/local_animation/source_player.py -- "$gltf" "Reload Empty" "$job/blender.csv"
"$GODOT" --path . --audio-driver Dummy res://tools/animation_review/source_player.tscn -- "$gltf" "Reload Empty" "$job/raw" film
```

The [Blender loader](../local_animation/source_player.py) needs a fresh session. Disable **Guess Original Bind Pose** on manual imports. The script assigns each action slot, mutes NLA duplicates and selects the original vertical camera. Use the Graph Editor for curves, Pose Mode with In Front for bones, and the Timeline for individual samples. In the [Godot source viewer](source_player.gd) omit the output folder for interactive playback. Space pauses, arrow keys step, 1 and 2 select real time and quarter speed. A folder enables the four-pivot CSV and every tenth frame. Add `film` for all frames. For positional parity rotate Blender xyz to x,z,−y and apply the converter scale to both traces. Compare silhouette separately. Workbench and Forward+ shading differ.

## Factory and changed assemblies

The [arena](motion_lab.gd) runs PlayerWeapons and the live camera rig with a fixed seed. Each folder gets the actual ItemDB catalog, a pose trace and 60 Hz images. The selected stock and rail pass through WeaponParts. The lab drives a visual clock. It does not simulate inventory transfer, trigger input, damage or network events. Existing breathing reads wall time, so the production baseline may vary slightly across runs.

```sh
lab=res://tools/animation_review/motion_lab.tscn
"$GODOT" --path . --fixed-fps 60 --audio-driver Dummy "$lab" -- "$job/before" smg_vektor_m45 empty hd gloves calibrate
"$GODOT" --path . --fixed-fps 60 --audio-driver Dummy "$lab" -- "$job/reference" rifle_ar15 empty hd gloves
python3 tools/animation_review/coverage.py "$job/before/catalog.json"
```

* Choose `idle draw holster aim fire tactical empty inspect walk sprint`. Use the [handling scene](handling.gd) for shell, cycle and clear review. Keep the weapon's real duration in each capture. The equipped AR draw can select the long presentation.
* Use `part=part_vektor_handguard_long part=part_red_dot_micro` to exercise a changed stack. Use `side`, `right` or `above` for external camera-rig diagnostics. These views expose the cut ends of the arms. Use the [human lab](../human/lab.gd) for the full body. Use `skeleton` to draw bones and grip, sight, muzzle and moving-part markers. `hd` sets 1280 × 720. `gloves` equips the standard pair.
* `measure` omits capture and runs ticks without waiting for rendering. `full-rig` records every local joint. Use `coverage.py --update` after reviewing a catalog change. The reconciler retains unavailable rows and rejects silent feed or family changes.

## Author, export and compare

Use `calibrate` on the factory Vektor for this pilot. The output includes a neutral assembly GLB and rig.json. Import the assembly and `assets/survivor/hands/fists.glb` into a fresh Blender scene at 60 fps. Clear the imported punch action and reset pose scale. Put the armature in the calibrated camera frame. Use metres and transform game xyz to Blender x,−z,y. Keep the game hip offset and depth projection on a common preview parent. Key `Hands`, the `Weapon_` object and its direct `Mag`, `Action` and `Trigger` children. Keep their original names. Never bake the preview scale into the tracks. The local study has editable examples in `v28/pilot.blend`, `v16/tactical.blend` and `v3/{draw,aim,fire,idle,walk,sprint}.blend`.

```sh
blender -b --disable-autoexec "$PWD/.animation-local/study/v28/pilot.blend" --python-exit-code 1 -P tools/local_animation/export_view_take.py -- "$job/before/rig.json" "$job/empty.json"
"$GODOT" --path . --fixed-fps 60 --audio-driver Dummy "$lab" -- "$job/candidate" smg_vektor_m45 empty hd gloves full-rig "clip=$job/empty.json"
python3 tools/animation_review/check_view_take.py "$job/before/rig.json" "$job/empty.json" "$job/candidate/trace.jsonl"
python3 tools/animation_review/compare_takes.py "$job/comparison" "$job/before" "$job/candidate" "$job/reference"
```

The [exporter](../local_animation/export_view_take.py) samples the evaluated rig and checks ancestry, rest registration and scale. The [review sampler](view_take.gd) binds a Godot animation once. It isolates the bake from procedural animation. Add `no-gun`, `no-arms`, `no-parts`, `no-digits` or `no-fit` to mute individual contributions. Use `overlay` to include the existing view update in the timed interval. Only the pilot uses the experimental support and sight adjustments. The [round-trip checker](check_view_take.py) expects an unmodified factory assembly and matching duration. It tests exported motion against engine samples with a 0.1 mm and 0.1° numerical tolerance. It does not grade motion.

Open comparison/index.html locally. The private pilot collection is at `.animation-local/study/review/index.html`. Space plays, arrows step, and the speed selector controls the synchronized reel. The [encoder](compare_takes.py) holds the last image of shorter clips without retiming. Use `--source` for an original Blender/Godot pair or `--labels 'First run' 'Second run'` for two different event sequences. Check normalized event frames separately when durations differ.

### Vektor seating study

The approved pilot reloads are in `.animation-local/study/v30`. Use `pilot.blend` and `tactical.blend` for the bakes. The separate `guide.blend` shows the covered upper section on the magazine. To reproduce its appearance in the lab or raid, set `LH_REVIEW_MAG_TOP` to the absolute path of `v30/top.glb` for the candidate process only. This optional static visual uses Mag-local coordinates. Omit it to check the animation on the unchanged exterior. For a direct comparison use the earlier `v28/empty.json` and `v16/tactical.json` without the extra visual. Preserve the same camera, glove and weapon stack.

## Live empty exchange

For an overlay comparison set `LH_STOCK_RELOADS=1` in both runs to disable installed banks and avoid duplicating the Vektor upper. Run the [raid scene](pilot_raid.gd) twice. Keep `LH_REVIEW_EMPTY` unset for the control, then set it to the absolute candidate JSON path. Set `LH_REVIEW_GLOVES=1` for gloved runs. For switch checks set `LH_REVIEW_CANCEL=.59` or `.68`. Leave it unset for completion.

```sh
LH_STOCK_RELOADS=1 LH_REVIEW_EMPTY="$job/empty.json" "$GODOT" --path . --fixed-fps 60 --audio-driver Dummy res://tools/animation_review/pilot_raid.tscn -- "$job/raid" smg_vektor_m45 motion
```

Compare real raid pixels. A successful sampling call is insufficient. The callback runs after the controller. It replaces the local rendered pose only, preserving the original gameplay, third-person and audio event paths. This is a review overlay. Production deployment requires transition blending, gameplay and visual approval.

## Arsenal reloads

Open `.animation-local/study/arsenal/review/index.html` on the owner machine. See the [assembly notes](../../Documentation/HumanAnimation/Reconstruction.md#arsenal-reloads). All bank and review paths below stay in ignored storage. Use the graphical editor executable. Unset `LH_REVIEW_EMPTY`, `LH_REVIEW_MAG_TOP`, `LH_REVIEW_CANCEL` and `LH_STOCK_RELOADS` for installed playback.

```sh
arsenal=res://tools/animation_review/arsenal.tscn
pilot="$PWD/.animation-local/study/v30"
"$GODOT" --path . --fixed-fps 60 --audio-driver Dummy "$arsenal" -- "$job/fits" before calibrate fits-only geometry
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P tools/local_animation/author_reload.py -- "$job/fits" "$job/bakes"
mkdir -p "$job/bakes/smg_vektor_m45"
cp "$pilot/empty.json" "$pilot/tactical.json" "$pilot/top.glb" "$job/bakes/smg_vektor_m45/"
"$GODOT" --headless --path . --script res://tools/local_animation/pack_reloads.gd -- "$job/fits" "$job/bakes" "$job/bank"
"$GODOT" --path . --fixed-fps 60 --audio-driver Dummy "$arsenal" -- "$job/candidate" "bank=$job/bank" full-rig
"$GODOT" --path . --fixed-fps 60 --audio-driver Dummy "$arsenal" -- "$job/events" "bank=$job/bank" events
```

* [Calibration](arsenal.gd) exports factory geometry and static contacts. [Blender](../local_animation/author_reload.py) builds 45 editable takes for 23 assemblies. Add individual weapon IDs after the bake directory to narrow the job. The Vektor keeps its v30 samples and P9 plays its native source. The AR-15 is excluded. The [packer](../local_animation/pack_reloads.gd) checks hierarchy, finite rotations, rigid links and joint steps and restores the palm convention for live channels.
* For installed testing the private banks reside in `.animation-local/reloads/<weapon>.res`. Replace the bank argument with `installed` to require automatic binding. Use `before` to compare with banks disabled. The original P9 comparison lives in `.animation-local/study/arsenal/baseline/pistol_p9`. Disabling the banks still plays the current P9 timing. Loading uses the equipped assembly's stock offsets, with live grip corrections when the resolved sockets differ.
* Normal capture drives the pose clock. `events` exercises the actual inventory and controller queue until the reload state ends. `measure` skips frame readback and `sample` saves every eighth image. Use `select rifle_ak47 part=rifle_ak47:part_ak_zenit_liderhg part=rifle_ak47:part_grip_stubby` to test a changed assembly. Supply supporting parts first. For a full-speed comparison use the contiguous 60 Hz folders with [compare_takes.py](compare_takes.py).
* For an installed live run use `LH_REVIEW_GLOVES=1` and the raid command above without either stock or overlay variable. Replace the Vektor ID with the selected weapon. The raid and event tools supply a full reload for the selected capacity.
