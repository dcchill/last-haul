# Wildlife field review

Godot 4.7.2, Linux Forward+, High. See [the integration audit](Integration.md), [clip analysis and sourcing](Sourcing.md) and [population decisions](Population.md). The four [General Store benchmark views](../Architecture/Benchmark), [Woodlands Checkpoint B](../Environment/Photoreal/Woodlands/Pass/README.md) and [Station 07 views](../Woodlands/station07/README.md) informed the review of scale, contrast and placement. No benchmark asset, vegetation, landscape, building, lighting preset or ordinary route has been replaced.

## Matched movement

The [field scene](../../tools/wildlife/field.gd) spawns a real controller on each map, moves it through the game routes, then applies lethal damage. The rig and material are the deployed ones. The camera tracks the actor. Actions, severity and the final hit are staged for inspection. Each silent 21.6 s sequence shows ordinary, early, advanced and extreme at 0, 5.4, 10.8 and 16.2 seconds. The last wolf is the apex. The closest frames have a 55° camera about three metres away, slightly farther for the taller deer. The empty comparison uses the same ground without a subject.

| Motion | Ground | Ordinary | Early | Advanced | Extreme | After the fall |
| --- | --- | --- | --- | --- | --- | --- |
| [Boar](Field/boar.mp4) | [EDEN](Field/boar-before.jpg) | [Forage](Field/boar-0.jpg) | [Watch](Field/boar-1.jpg) | [Shoulder](Field/boar-2.jpg) | [Coat](Field/boar-3.jpg) | [Settled](Field/boar-settled.jpg) |
| [Dog](Field/dog.mp4) | [Airfield](Field/dog-before.jpg) | [Feed](Field/dog-0.jpg) | [Watch](Field/dog-1.jpg) | [Shoulder](Field/dog-2.jpg) | [Coat](Field/dog-3.jpg) | [Settled](Field/dog-settled.jpg) |
| [Deer](Field/deer.mp4) | [Creek](Field/deer-before.jpg) | [Scan](Field/deer-0.jpg) | [Watch](Field/deer-1.jpg) | [Shoulder](Field/deer-2.jpg) | [Coat](Field/deer-3.jpg) | [Settled](Field/deer-settled.jpg) |
| [Wolf](Field/wolf.mp4) | [Fir hollow](Field/wolf-before.jpg) | [Rest](Field/wolf-0.jpg) | [Watch](Field/wolf-1.jpg) | [Shoulder](Field/wolf-2.jpg) | [Apex](Field/wolf-3.jpg) | [Settled](Field/wolf-settled.jpg) |

The first boar and wolf checks showed unsupported feet. The corrected rigs brought the maximum idle support clearance to 6.4 mm in the exported keys. Replayed the clips on the wetland floor, field, snowy slope and hardpan. Sampled frames show extension, airborne stride, support, recovery and collapse. The boar's route passes through low palm leaves. The wolf follows a roughly 0.66 m descent. The buck's lower legs disappear naturally in tall grass. The dark dog is harder to read against its own shadow. The first airfield mark struck a built surface and the test dog stopped immediately. Moved the mark 14 m east and 4 m south, repeated all four stages and measured 4.6 m of forward travel in the ordinary sequence.

The original dog and deer roll put the torso below the surface. The corrected roll pivots around the rib cage and settles against the shoulder. Their legs still lack an authored collapse. Antlers, feet during sharp turns, the deer's scanning jaw and steep uneven surfaces need a further close pass. A shot sequence cannot certify all changes of direction. The combat test separately moves a survivor off the charge line. The [apex decision test](../../tests/test_wildlife.gd) uses a seeded animal and the real extraction and save path.

## Named sites

The [survey](../../tools/wildlife/survey.gd) first exercised twelve deterministic placement probes at each named point after streaming the local terrain. All 372 returned ground and clearance. All 341 consecutive pairs had a route to within one metre. An earlier Woodlands sweep with the camera left behind missed five sites. Moving both camera and observer and waiting 30 physics frames restored local collision. The game defers invalid locations for six seconds. The [raw output](survey.txt) includes the last point and exposure for each site.

For the second check the observer faced away at about 50 m, then moved to about 14 m. For each of seeds 0–31, each site rolled its normal group, daylight activity and local source bonus. We isolated one site at a time, supplied no additional weather modifier, and let the director check the animals at the inner point. A physical encounter requires clear line of sight inside 42 m. A group takes the highest stage encountered among its members. The director records identities only once. The five rejected body attempts in these rolls stayed absent. The zero active count at the end of a region follows removal of the last group. The table sums bodies before removal.

| Region | Ordinary / activated | Ordinary / encountered | Ordinary / encountered groups |
| --- | ---: | ---: | ---: |
| Woodlands | 551 / 569 | 493 / 509 | 221 / 236 |
| Everglades | 282 / 300 | 272 / 289 | 173 / 190 |
| Whiteout | 347 / 366 | 295 / 310 | 117 / 132 |
| Badlands | 204 / 225 | 204 / 225 | 91 / 105 |
| Total | 1,384 / 1,460 | 1,264 / 1,333 | 602 / 663 |

The site frames below put one ordinary representative from the habitat at the final valid probe. They are separate from the counts. The ridge, station, uplands, valley and freight trees have substantial foreground cover. The freight edge can put a crossing dog on the road. Keep these ordinary environments intact. Other seeds, the terrain grid, snowstorms, darkness and high-speed traversals need more sampling.

* **Everglades** — [pond bank](Sites/pond_bank.jpg), [cypress cut](Sites/cypress_cut.jpg), [camp edge](Sites/camp_edge.jpg), [skiff trail](Sites/skiff_trail.jpg), [eden margin](Sites/eden_margin.jpg), [lake ford](Sites/lake_ford.jpg), [mangrove](Sites/mangrove.jpg), [south verge](Sites/south_verge.jpg)
* **Whiteout** — [fir hollow](Sites/fir_hollow.jpg), [western shelf](Sites/western_shelf.jpg), [timber](Sites/timber.jpg), [south shelter](Sites/south_shelter.jpg), [freight trees](Sites/freight_trees.jpg), [tree line](Sites/tree_line.jpg), [west bench](Sites/west_bench.jpg), [south moraine](Sites/south_moraine.jpg)
* **Badlands** — [filters](Sites/filters.jpg), [orchard](Sites/orchard.jpg), [mercyside](Sites/mercyside.jpg), [airfield verge](Sites/airfield_verge.jpg), [freight edge](Sites/freight_edge.jpg), [last chance](Sites/last_chance.jpg)
* **Woodlands** — [ridge](Sites/ridge.jpg), [slope](Sites/slope.jpg), [valley](Sites/valley.jpg), [uplands](Sites/uplands.jpg), [station](Sites/station.jpg), [meadow](Sites/meadow.jpg), [mill](Sites/mill.jpg), [east street](Sites/east_street.jpg), [creek](Sites/creek.jpg)

## Reproduce

Use an imported project with a new data directory, the same native library on both builds and the assembled GLBs. The frame review runs offscreen with dummy audio. For a listening test, enter a normal solo raid with the system audio driver, stop near a group, darken the player light, then compare a walk, a sprint and a loud disturbance with and without cover.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
out="$(mktemp -d)"
LH_SITE_VIEWS="$out/sites" godot --path . --disable-vsync --fixed-fps 60 --resolution 800x450 \
  --audio-driver Dummy res://tools/wildlife/survey.tscn -- woodlands everglades whiteout badlands
for pair in 'everglades boar' 'badlands dog' 'woodlands deer' 'whiteout wolf'
do
  set -- $pair
  godot --path . --disable-vsync --fixed-fps 60 --resolution 1280x720 \
    --audio-driver Dummy res://tools/wildlife/field.tscn -- "$out" "$1" "$2"
  ffmpeg -framerate 20 -i "$out/$2-%04d.jpg" -an -c:v libx264 \
    -vf 'scale=960:540,format=yuv420p' -crf 26 -movflags +faststart "$out/$2.mp4"
done
```
