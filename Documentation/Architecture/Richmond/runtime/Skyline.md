# Distant building detail on East Main

[Compare the 20 camera pairs](skyline/index.html) at 1920 × 1080. The screen divider reveals the same view with both loading strategies. The pairs were recorded on Bake 39. The [frame comparisons](skyline/pairs.json) record file digests and absolute RGB differences. Both runs used Godot 4.7.2, Vulkan Forward+, High, PEDS detail, 14.77 hours, the same 20 properties and streamed shop furniture.

The local test reduced the combined size of the distant building mesh buffers by **47.8%**. All 20 properties are close together. From Deane Market they still require full detail. The reduction applies to the distant geometry only.

## Run the trial

After the usual city import and support bake, run the following from the project root.

```sh
python -m tools.architecture.puas.route_suite --skyline --jobs 2
flatpak run org.godotengine.Godot --path . res://scenes/puas/downtown.tscn -- city-stream city-lod puas-detail
```

The [suite](../../../../tools/architecture/puas/route_suite.py) builds the cache and checks both return routes in separate user directories. To refresh the cache alone, run the [generator](../../../../tools/architecture/puas/skyline.gd) with `--headless --script res://tools/architecture/puas/skyline.gd`. Repeat after a change to the imported sources, registration or editor version. The [rebuild test](skyline/rebuild.txt) generated 20 scenes, reused all 20 on the next pass and rebuilt just Deane after its private cache digest was changed. Add `-- rebuild` to the generator command to refresh every scene. The optional mode checks the cache against source and import digests. The previous cache correctly refused admission after the stair revision. Regular launches ignore the local cache under `.godot/puas-skyline/`.

## Which data changes

The [mesh selector](../../../../scripts/world/puas/city_lod.gd) measures horizontal distance to a circle enclosing each plan. It requests the full imported model at 200 m, waits for it if necessary at 165 m and switches to the smaller file beyond 235 m. The gap limits repeated loads around a street corner. A turn in place needs no new meshes. Two background requests can run at once in the graphical build.

The distant file starts at the existing Godot import level whose error is at most 45 mm in world units. Surfaces without a suitable level keep their original detail. The generator preserves material assignments, quantized attributes and every vertex referenced by any remaining level. It omits the separate shadow mesh outside the directional shadow distance. Every doorway, moving leaf, trigger, support, FIELD OS station, PEDS wall and contact remains attached. To check a distant start, an isolated copy offset the preload origin by 500 m. All 20 properties started from the compact files. The [rain and contact test](skyline/initial.txt) restored them at player insertion, verified 20 wet wall receivers and marked one contact in 342 checks. The test compares node identities, transforms, bounds, materials and wall mesh identities before and after the switch.

| Bake 39, 337 mesh groups | Full import | Distant |
|---|---:|---:|
| Primary triangles | 3,898,925 | 2,651,774 |
| Packed mesh buffer bytes | 223,397,524 | 116,588,106 |

The [generation log](skyline/skyline.txt) counts the vertex, attribute, index, alternate level and shadow buffers. The local cache occupies 49,649,754 bytes for the compressed scenes. These counts exclude texture memory, overlapping requests, installed PEDS replacements, lighting, furniture, gameplay and the city ground. They do not measure total VRAM or frame rate.

## Camera and gameplay checks

- The 12 standard views use the [installed camera list](skyline/street/lod/frames.json). All 20 properties stayed at full detail. Four pairs have identical JPEG bytes. Across the other eight, the largest mean absolute channel difference was 0.0034 on the 0–255 scale.
- A separate test copy added [six distant angles](skyline/distant/lod/frames.json) followed by two street views. The cameras include views beyond the player boundary and fields of view down to 6°. The first five angles held all 20 at distant detail. Two properties returned to full detail at the rail angle. Both street angles brought all 20 back. After matching the 88-frame settling interval, the highest mean absolute channel difference among the six distant views was 0.0226. Small differences remain around high-contrast edges. The first attempt used extra settling frames on one side, making the temporal comparison unreliable.
- The [return test](../../../../tools/architecture/puas/skyline_cycle.gd) moves a camera back at 6 m/s while the player stays outside a closed door. [Deane](skyline/main_1801.txt) and [Franklin](skyline/main_1787.txt) both went from 20 full properties to zero and back to 20. The player reopened a searched drawer with the same inventory, access and raid admission. The conditional pass came from the Juniper till. Headless runs use serial loads because concurrent allocations with the Dummy renderer produced invalid material handles during an earlier Franklin test.
- The [Vulkan Deane walk](skyline/vulkan.txt) also exercised the approach. The camera covered 367.94 m. The largest update on the main thread for the exterior selector was 2.36 ms with no forced waits. Other scenery, simulation and rendering run separately. A concurrent gallery was active.

The first proposal unloaded distant buildings when the player turned away. Reversing the view cost approximately 590 ms in a private headless test. The selected approach leaves the skyline visible. A deliberate camera jump from the distant rail view back to the storefronts still [forced a 432 ms update](skyline/retirement.txt). Test higher speed travel, night, fog, Low and a wider installation with more than two dozen actual buildings before changing any defaults. The full city, campaign persistence, shipped cache packaging and the surrounding vacant blocks remain open.

## Repeat after the North 18th revision

The [Bake 40 generator](skyline/bake40/skyline.txt) measured 223,395,220 full-detail bytes and 116,586,870 distant bytes. The same two return tests ran on the updated installed stage with the serial headless loader and isolated profiles. [Deane](skyline/bake40/main_1801.txt) passed 390 checks over 140.2 m of player movement. [Franklin](skyline/bake40/main_1787.txt) passed 427 checks over 208.63 m. Both runs recorded 337 groups, with 20 full-detail properties at the start, zero at a distance and all 20 restored on return. Neither needed a late request. The displayed camera pairs still show the preceding build.
