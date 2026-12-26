# First-person weapon motion

The owner selected the **FPS AR15 rifle animation set** as Last Haul's gold standard for first-person handling on 25 December 2026. The direction is the weight and responsiveness of a 2019-era tactical shooter. Use the supplied set to judge pace, contact, follow-through and transitions. Author each weapon against its own geometry and mechanics.

The reference is private. The owner will provide licence information later. Keep the download, Blender scene, textures, sampled tracks, local weapon, icons and captures on the owner's machine. Leave them out of Git, exported games and distributed builds. The reference establishes the motion direction. Release approval for the assets remains open.

Follow the [Last Haul Animation Gold Standard](GoldStandard.md) for new and revised takes. See the [audit and local reload review](Reconstruction.md#arsenal-reloads) before reusing earlier reviews.

## What to look for

| Action | Review in the player's camera |
|---|---|
| Draw and holster | The receiver clears the body on a curved path. The support hand finds its purchase and the muzzle settles after the stock. A quick switch reads differently from a loaded first draw. |
| Walk and sprint | Left and right footfalls differ. Roll, lateral swing and depth peak at different times. A compact gun comes up after a sustained run. The loose glove swings from the elbow. Heavy guns stay braced. |
| Aim and fire | The sights arrive through a slight cant and settle on the aim axis. One shot gives one short setback, delayed muzzle rise, counterstroke and recovery. A burst carries some displacement into the next shot. |
| Reload | Show the initial release, weight leaving the receiver, the returning hand leading the magazine, a clean seat and the grip recovering. Track the magazine lip on rocking designs and each round on individually loaded guns. Check the empty mechanism against the last shot. |
| Inspect and clear | Give the player time to read each side. Fingers stay on moving parts until release. Distinguish the two clearing strokes. The support hand returns before normal carry resumes. |

Compare the old and new takes at the same field of view, loadout and event times. Review at real speed, then step through handoffs, exits to aim, an interrupted reload and a slot swap. Check the opposite side and overhead when hands obscure a contact. Use the [matching procedure](../../tools/local_animation/MATCHING.md) and [reload checks](../../tools/local_animation/RELOAD_REVIEW.md). Keep visual sampling separate from the controller's decisions about firing, ammunition, recoil, damage and movement.

### Magazine grip

The AK-47, AK-105 and AKS-74U share their original rock-in grip. Keep the hand and magazine rotating together about the front lip. This includes both AK reload variants and replacement magazines.

On the P9, Hornet, Vektor M45, GHM9G, FMG-9 and Meridian, cup the base with the lower fingers. The thumb and index guide the magazine. Let the top find the opening, then give the base one quick upward smack. The receiver reacts to the impact and the hand springs off the plate. Keep the magazine seated from the 62% cue onwards. The P9 uses a flatter palm to clear the firing hand and keeps its separate inspection grip.

Fit the other detachable magazines to their exposed sides. The VSS, M200, L115A3 and Parallax lose space for the lower fingers near seating. Keep the thumb and index in contact while the other fingers open to clear the corner, then curl under the base. Reverse the motion on removal. On the M249 the fingers hook the outside end of the wide box. Preserve the individual round, launcher and dedicated rifle tracks.

Open `.animation-local/palm-seat/Review.html` locally for the nine matched comparisons. Step from 55% through 66% to see the drive and release. `Woodlands.mp4` shows the same weapons in a raid with an interrupted GHM9G reload. Both reloads for all three AKs matched the saved pre-change traces. The original AK-105 and AKS-74U have looser fingertip contact than the AK-47. The earlier side-grip review in `.animation-local/magazine-hold/` remains useful for the other weapons. Separate Parallax support and firing grips and the right wrist on its empty bolt stroke still need review.

## Local installation

The editor detects `.animation-local/fps-ar15/rifle.scn` and `motion.res` at startup. Restart the game after installing. The Arms Dealer sells **AR-15 Carbine**. In a debug session at the settlement or in a raid, the backtick key opens the console.

```text
give rifle_ar15
give ammo_556_nato 60
```

Equip it as the primary and reload. Enter a raid with rounds loaded to see the longer presentation. The local item uses the MCX's 5.56 tuning with a fixed offset reflex and furniture, 720 rpm and 2.75 s / 3.35 s reloads. No additional loot entries are needed. Use a test profile. A save containing this item depends on the local installation.

To rebuild, use Python with NumPy, SciPy and Pillow, and set `GODOT` to the Godot 4.7 executable. Run from the project root.

```sh
python3 tools/local_animation/ar15.py "$HOME/Downloads/FPS_AR15_rifle_animation_set" --godot "$GODOT"
"$GODOT" --path . --audio-driver Dummy res://tools/icons/bake_item_icons.tscn -- rifle_ar15
LH_SUITES=weapons,grips,weapon_parts,attachments,parallax,inventory,thermal,trading,freeaim,player_body,third_person "$GODOT" --headless --path . res://tests/test_runner.tscn
```

The [converter](../../tools/local_animation/ar15.py) checks the two source hashes and reads each channel at its own timestamps. The [Godot bake](../../tools/local_animation/ar15_bake.gd) converts the palms and digit chains for both survivor rigs. It stores 2,239 samples across 12 takes at 60 Hz, including the static `Origim` pose. The [player sampler](../../scripts/player/ar15_motion.gd) maps both exchanges to the controller's release, seat and close events. The other 25 guns use independent [carry](../../scripts/player/weapon_carry.gd), [handling](../../scripts/player/weapon_handling.gd) and weapon-specific tracks. Those work without the private files.

## Local review record

Evidence is under `.animation-local/fps-ar15/`. The original files in Downloads remain untouched.

* `studio/` and `equipped/` contain the isolated and registered comparisons with the Parallax, original M4 assembly and MCX. The supplied exterior has 70,498 triangles and 18 surfaces. The opaque materials share packed occlusion, roughness and metalness textures after correcting duplicated import data. The offset window uses the game's projected dot.
* Open `Review.html` locally to scrub the AR-15 against any of the other 25 weapons. It uses `before/` and `arsenal/` to compare sampled player poses at the same percentage of an action. The previous build is available for the MCX, AK-47, P9, Farmhand and Model 700. `angles-previous/` and `angles-current/` show the exchange from above, each side and the player camera.
* `raid/` covers Woodlands, the Station 07 approach and interior, aiming, inventory, pickup, third person, darkness and flashlight. `Woodlands.mp4` is a silent 60 fps review of six weapons using scripted inputs in a live raid. Its captured playback rate is separate from performance measurements.
* On Godot 4.7.2 Forward+ with an i7-14700K and RTX 4090, all 26 default assemblies completed the eight-second Woodlands walk at 1920 × 1080 on High. The local rifle averaged 6.98 ms per frame with 11.85 ms at the 95th percentile. Other jobs were active. Use `walk/motion.csv` for each run's timing and memory figures.
* In the separate 960 × 540 arena check, the five existing weapons retained their draw and triangle counts. The new rifle used 69 scene draws versus 56 for the MCX. Its view, hand and sight update averaged 0.29 ms over 180 warmed frames with 0.40 ms at the 95th percentile. See `paired-previous.log` and `paired-current.log`. CPU scheduling varied between passes.
* A late bolt return was corrected to source frame 361. The last-shot catch now respects remaining ammunition. The high sprint's loose arm is isolated from the two-handed chase carry. The release ledger still matches 170 registered items, 25,123 assemblies and 42,460 refits.

The Linux build lacks a compatible latency-upscaling extension. The strict scale comparison ran in a local test copy with that extension disabled. The material suite had the same seven issues with and without the private pack, covering Redline headwear, gloves and Rook ammunition.

This is a local motion review. Licence review, full production art scoring, all attachment and camera combinations at gameplay speed, live co-op and lower-end hardware remain open.
