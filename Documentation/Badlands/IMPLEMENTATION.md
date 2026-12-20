# Badlands — Ellis AFB

**Legacy Nevada build.** Use the [River Bend deployment](redrock/deployment.md) for current geography, captures, rebuild commands and performance. The historical reports linked below document earlier work on the retained locations and kits.

In **Operations → Badlands**, choose **Mercy Commons** for the civilian route. Take the northwest cottage at the crossroads. Inspect the papers in the front room, then check the driver's suitcase beside the bed. At Camp Haven, look for the matching triage roll in the evacuation ward. FIELD OS keeps copies of the records when you die. The duty desk only files physical evidence after you extract with it.

For the military route, start at **Ellis Command Court**. Follow Harlow's orders from the headquarters desk to range control at the Proving Grounds. Compare the transfer with the intake log at Eidolon Site 09. **Filter Road** and **Isolation Approach** provide two more ways into the east. There is a return beacon near each insertion. Other survivors can get to the cargo first.

![Mercy Springs living room seen from the hall, with the driver's papers by the window](implementation/living.jpg)

## What you can explore

The raid uses the [regional survey](README.md) with 30.67 km² of playable ground inside a traced boundary and another 87.68 km² of distant terrain. The [district plan](../../tools/maps/badlands/layout.py) connects 14 named locations and 20 smaller stops with 24.74 km of road and 10.22 km of track. One runway and two taxiways serve the military apron. The offline planning map opens from `tools/geo/generated_maps/badlands_ellis/index.html` after the atlas build.

| Area | Route and activity | Gameplay views |
| --- | --- | --- |
| Ellis AFB | Cross the West JCC checkpoint. Flight operations shares the building with reception, dispatch and a separate briefing area. The raised doors and marked parking lane leave a route through the hangars. | [Checkpoint, runway and tower](airfield/README.md) · [Command before](implementation/empty.jpg) · [Command now](implementation/interior.jpg) · [Consoles](implementation/watch.jpg) · [Dusk](implementation/dusk_watch.jpg) · [Barracks](implementation/quarters.jpg) · [Hangar](implementation/bay.jpg) |
| Mercy Springs | The kitchen and sitting area face the street. The hall leads to a bedroom, bathroom and back exit. The family packed a bag by the kitchen wall. | [Approach](implementation/mercy.jpg) · [Kitchen](implementation/cottage.jpg) · [Bedroom](implementation/bedroom.jpg) · [Living room at dusk](implementation/dusk_living.jpg) |
| Camp Haven | Follow the evacuation south through a screening area to the ward. Beds and privacy screens flank the route past the nursing desk. | [Approach](implementation/haven.jpg) · [Ward](implementation/ward.jpg) |
| Proving Grounds and Site 09 | Recover the timing equipment at range control. Redline guards the intake area where the handover trail ends. | [Range](implementation/trials.jpg) · [Intake](implementation/site09.jpg) |
| The Boneyard, Sunfield and Blackrock Quarry | Compare the flight recorder, relay and weigh ticket. Expect scavengers, infected and competing claims to the solar plant. | [Salvage yard](airfield/README.md) · [Records and loot](FIELD_RECORDS.md) |
| Roadside stops | Check the solar crew's case next to the cable reel or follow the evacuation route to the wheelchair left at a barrier. Supplies follow the crew's job. | [Array service](implementation/service.jpg) · [Aid convoy at dusk](implementation/dusk_aid.jpg) |

The [duty watch and patrol report](watch/README.md) covers the command sentries, infected routes, Redline and scavenger navigation. The [field records guide](FIELD_RECORDS.md) covers 16 documents, eight radio recordings, nine physical items, ten regional loot tables and the eight evidence stations. The four [recovery assignments](../../scripts/world/badlands/dispatch.gd) track cargo across deployments and file a debrief in the Field Guide.

## Construction and limits

The [room plans](../../tools/maps/badlands/rooms.py) place workstations, patient spaces and household furniture in local metres. Each plan reserves both doorways, a continuous aisle, the storage positions and space for the evidence desk where applicable. The bake rejects fittings that collide with those reservations and removes the occupied areas from the navigation surface. The [interior builder](../../scripts/world/badlands/interiors.gd) shares those coordinates with physical partitions and prop collision. The 124 accessible ground floors contain 3,140 planned fittings and 254 partition segments. Buildings of the same type share layouts, with variations in equipment and furniture.

The [Station 07 rooms](../Woodlands/station07/README.md) informed the task lighting, cable runs and placement of handled objects. Existing project meshes and worn materials provide the furniture and equipment. Painted steel guards protect the hangar walls at vehicle height. Interior shades follow the light outside. Their glazing is fixed and opaque. The upper control cab, lookout platforms and office façades are scenery. The rooftop and backdrop silhouettes simplify with distance. Some large bays and settlement edges are still sparse.

## Verification

The [raid check](../../tools/maps/badlands/prove.gd) passed 741 assertions. The test found routes to all 14 districts, checked all 124 through passages, confirmed 138 indoor containers within interaction range of a navigation endpoint and located 20 roadside containers. It walked under the HQ lintel, checked four insertion and return pairs, drove an SUV 28.9 m under power, lifted a helicopter 25.85 m and extracted with the vehicle. It also checked the shared boundary, FIELD OS signal, climate, lagoon and vegetation streaming. The last movement between insertions left 13 of 147 cells resident after 57 evictions. The navigation mesh has 22,603 faces.

These tests sample traversal and line clearance. They do not simulate opening every container or manually walking every room. Co-op guests, extended combat, aircraft landings and full-length journeys between every pair of sites remain unverified. Radio playback used a dummy audio driver. Review [voice rights](../../assets/lore/radio/CREDITS.md) before commercial distribution.

### Rendering cost

The [bake and rendering report](implementation/checks.json) includes the terrain hash, placement totals, 28 furnished views before wall occlusion, 30 daylight views with occlusion and nine at dusk. The daylight comparison used Godot 4.7.2, Forward+, High, Intel Iris Xe and a 1280 × 720 viewport. The review waited 12 frames per position and measured the next 24. Draw calls and submitted primitives are final-frame counters. These are short fixed-camera samples with other jobs running. A full frame-time distribution, graphics-memory cost and lower-spec hardware remain unmeasured.

| View | Original ms | Furnished ms | With occlusion ms | Original → with occlusion draws | Original → with occlusion primitives |
| --- | ---: | ---: | ---: | ---: | ---: |
| Command court | 9.96 | 13.42 | 13.22 | 294 → 794 | 638,257 → 1,376,118 |
| HQ entrance | 10.40 | 17.15 | 14.43 | 278 → 490 | 613,233 → 783,707 |
| HQ interior | 14.02 | 19.51 | 16.67 | 254 → 497 | 689,720 → 920,501 |
| Control tower | 9.43 | 10.86 | 10.77 | 215 → 473 | 417,667 → 527,873 |
| Mercy sitting room | — | 23.10 | 15.59 | 1,565 furnished → 497 | 2,389,180 furnished → 912,268 |

The daylight deployment took 30.1 seconds. The barracks sample averaged 21.57 ms, above a 16.67 ms frame budget. The structural shell supplies the occluder triangles, with openings preserved. The later passes also include changes to hangar framing, lighting and luggage. The dedicated [airfield review](airfield/README.md) covers the final transport details. The dusk views include the last rock material pass.

### Review record

The [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md) was applied on 18 December 2026. The review used the [revised office](../Woodlands/station07/after-office.jpg), [lockers](../Woodlands/station07/after-lockers.jpg), [desk](../Woodlands/station07/after-desk.jpg) and [close wear comparison](../Loot/wear/near-pair.jpg). The [terrain credits](../../data/terrain/CREDITS.md) cover the Mojave surfaces. All nine regional inventory assets passed the loot checks. The shared catalog returned 16 warnings and no errors. Existing items outside the new set account for nine finish failures and 11 loot verification failures. Details are in the [item review](FIELD_RECORDS.md).

| Area | Grounded realism | Silhouette | Materials | Detail | Lighting | Scale | Cohesion | Performance |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ellis and surrounding settlements | 1 | 2 | 1 | 1 | 1 | 2 | 2 | 1 |

The review leaves issues open for the repeated buildings, sparse rooms, older vehicle models, limited window treatment and frame cost. The indoor and outdoor captures cover clear day and dusk. Fog was exercised headlessly. Flashlight-only, studio and overcast inspections remain open.

The [traversal log](implementation/traversal.txt) includes the Windows certificate-store warning from the sandbox. The local test uses no network data. Godot compiled 598 scripts without failures. The combined fieldwork, inventory, evidence reader, profile, encounters, FIELD OS and map availability run passed 7,857 of 7,858 checks. Woodlands exceeded its ten-second deployment deadline and then passed all 21 checks when run alone. The separate [Perimeter AI checks](watch/README.md) have four unresolved failures.

### Reproduce locally

Use the cached survey and the project GeoWorld environment. Run from the repository root. The build rewrites the Badlands terrain, room plans, navigation and region data. The atlas and test captures use local output directories.

```powershell
$python = ".\tools\geo\.venv\Scripts\python.exe"
$godot = ".\Godot_v4.7.2-stable_win64_console.exe"
& $python -B tools/maps/badlands/build.py
& $python -B tools/maps/badlands/atlas.py
& $godot --headless --path . --script res://tools/maps/badlands/chart.gd
& $python -B tools/maps/badlands/verify.py
& $godot --path . --headless res://tools/maps/badlands/prove.tscn
& $godot --path . --disable-vsync --log-file .tmp/day.log res://tools/maps/badlands/review.tscn -- res://.tmp/day districts
& $python -B tools/maps/badlands/verify.py --render .tmp/day.log --report .tmp/checks.json
```

Run [review.tscn](../../tools/maps/badlands/review.tscn) with F6 to walk the map in an isolated profile. Ctrl+1 through Ctrl+4 jump to the four survey stations.
