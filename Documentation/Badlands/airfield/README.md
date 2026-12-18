# Ellis AFB exterior review

Godot 4.7.2 captured these views in the Badlands zone at 1280 × 720, High, Forward+ on Intel Iris Xe. The ground views use a 65° vertical field of view and a standing camera. The runway approaches are about 50 m above the thresholds.

| Area | Views |
| --- | --- |
| West checkpoint | [Road approach](gate.jpg) · [At dusk](dusk_gate.jpg) · [Barrier, cabinet and raised arm](post.jpg) |
| Regional command | [Arrival court](hq.jpg) · [Weather hood and reader](near.jpg) |
| Flight line | [Runway 04](runway04.jpg) · [Runway 22](runway22.jpg) · [Control tower](tower.jpg) · [Hangar 18](apron.jpg) |
| Mercy Springs | [House 358 at dusk](dusk_mercy.jpg) · [Doorway at arm’s length](mercy_near.jpg) |

The [exterior generator](../../../scripts/world/badlands/architecture.gd) uses existing [materials](../../../assets/materials/CREDITS.md) and the [JCC insignia sheet](../../../assets/loot/jcc_issue.png). The arms stay raised. The readers and cameras are fixed scenery. The ten concrete barriers have collision. Two ground probes per barrier found terrain within its footing. All 20 road traces across five offsets and four heights cleared the checkpoint. All 378 doorway traces through 42 house entrances cleared the walls and trim.

## Rendering cost

The [measurement log](performance.txt) compares each fixed daylight camera with the Architecture node hidden and then visible. Each sample uses 25 warm-up frames and 70 frame intervals with VSync off. The [ground paint](../../../scripts/world/badlands/ground.gdshader), structural walls and interiors remain active throughout.

| Camera | Mean ms, hidden → visible | p95 ms, hidden → visible | Draw calls, hidden → visible |
| --- | ---: | ---: | ---: |
| Command approach | 12.15 → 13.58 | 13.44 → 14.45 | 416 → 745 |
| West gate | 15.80 → 17.48 | 16.48 → 18.83 | 880 → 1,365 |
| Runway 04 | 15.34 → 15.40 | 16.38 → 16.25 | 474 → 595 |
| Mercy Springs | 13.29 → 14.51 | 14.57 → 15.21 | 494 → 814 |

The gate had the largest increase at 1.68 ms per frame. These short samples exclude raid actors and network traffic. Other local work could affect timings. The clearance probes leave vehicle handling and aircraft landings untested.

## The Boneyard

Eight [salvaged transports](../../../scripts/world/badlands/airframes.gd) share four sets of geometry and collision. Some still carry both engines. Others have a clipped tail or an exposed spar above a detached nacelle. Drums and trestles hold recovered fluids and panels beside the forward hatch. These are static props. The open lanes between aircraft remain clear.

[Salvage approach](salvage.jpg) · [Removed skin panels](skid.jpg) · [Engine inlet](jet.jpg) · [Tail and rear hatch](ramp.jpg) · [Measurement log](boneyard.txt)

Each main mesh spans at most 40.88 × 34.70 m inside the existing 43 × 36 m navigation exclusion. The main shells and salvage stands use 3,100 to 3,368 triangles per transport. Small fittings add 6,764 to 7,176 triangles within 155 m. Serial markings end at 116 m. All 24 lateral traces hit their intended fuselage.

With the same camera and sampling settings, showing all eight transports added 130 draw calls in both views. Mean frame time at the yard entrance rose from 10.70 to 11.42 ms. At the inlet it rose from 10.97 to 13.88 ms. The comparison hides the entire aircraft group, including its work stands. Full-night lighting and a moving camera crossing the detail cutoff remain untested.
