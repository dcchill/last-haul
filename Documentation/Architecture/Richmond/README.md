# Richmond downtown

[Open the current playable area and relocation map](east/README.md) · 31 buildings retained and 18 refitted

[Play the downtown review and inspect the East Main buildings](Downtown.md) · [Godot gallery](downtown/index.html) · [Review decisions](Qualification.md) · [Survey](Survey.md) · [Street boundary](boundary.svg) · [Design briefs](Programs.md)

The original [downtown review](Downtown.md) connects 51 structures on Main, Cary and Franklin and their side streets. Thirty-seven have interiors, including nine secured sites. The [assignment](Runtime.md) leads from Deane Market to Juniper Lunch and Franklin Coil. Use the [gallery](downtown/index.html) to find an installed building or compare the [district inspections and gameplay tests](downtown/reviews/51/README.md). Full-city integration and production acceptance remain open.

## Wick & Vale · South 19th Street

**Richmond production count 0 of 200.** One playable partial-access building in this separate wharf review. Its four-bay alternative replaces it temporarily in a separate build. Neither is a city entry. The six [planning areas](Programs.md) reserve 200 possible sites. [Open the matched Godot views](index.html) or [inspect the street boundary](boundary.svg).

![Wick and Vale at the public entrance](day/threshold.jpg)

## Walk the building

From an imported checkout at the repository root, run

```sh
flatpak run org.godotengine.Godot --path . res://scenes/puas/wharf.tscn -- puas-detail
```

Enter through the recessed shopfront, use the register station for the FIELD OS plan, circle behind the counter for the prescription drawers, then visit receiving and the office. The delivery door opens onto a graded apron. The two upper print lofts are permanently closed. Pause and choose **Abandon raid** to exit. This separate session uses a temporary profile and discards progress. It has no live extraction or population. The automated walk alone adds a patrol and exit to test those systems.

| Public approach | Floor plan | Receiving |
|---|---|---|
| [![South 19th](walk/street_approach.jpg)](day/front.jpg) | [![At register](walk/register_plan.jpg)](walk/register_plan.jpg) | [![Stockroom](day/receiving.jpg)](day/receiving.jpg) |

## Study and construction

* The [street survey](Survey.md) combines the supplied USGS one-metre tile with imported OpenStreetMap roads and outlines. The area inside the estimated street edges is 662,268.72 m². East Canal ends at South 14th. The southern cut continues conservatively to 21st and East Cary. No road was added along that cut. All 39 perimeter spans have estimated widths. These are planning dimensions. No cadastral survey was supplied.
* The 13 × 43.71 m design lot replaces part of a mapped apartment outline with a fictional wholesale stationer converted to a neighborhood pharmacy. The front faces southeast onto South 19th, the back northwest onto a service loop. The [lot](../../../data/puas/richmond/wharf_lot.json) stores the full placement. The runtime uses metres relative to the front threshold so the single-floor chart and collision share axes. A city deployment still needs the map-space transform and adjoining lots.
* The [photo ledger](photos.csv) preserves 43 supplied references, credits, usage notes and hashes. Shockoe Slip 03 informed the fluted iron, recessed panels and jamb depth. Photo 05 informed the arched upper windows and stone bands. Photo 07 informed the [faded stationer lettering](day/east.jpg). HABS Columbian Block 06 informed the beam and post scale. Additional studies include the projecting clock in 08 and the tree spacing in 09 and 27. No reference image is a texture. See [source bindings and remaining rights checks](Sources.md).
* Street floor 9 × 14 m, two upper levels 9 × 11.2 m, floor-to-floor heights 4.15 / 3.55 / 3.55 m. Bearing brick, iron shopfront, braced alley stair, stepped copings, separate service roof, collectors and strapped downpipes. The [compiled plan](../../../assets/puas/wharf.json) contains 33 openings, seven room records and three reachable rooms. Retained approaches fall away from the 30 mm threshold reveal. Upper windows use roll shades, bay returns and storage silhouettes. No loot or objectives are upstairs.

## Visual review and corrections

Applied [Art Bible v6](../../ArtDirection/LAST_HAUL_ART_BIBLE.md) from `6cc729e2`, [architecture and environmental loot](../../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md), [regional standard](../../Environment/STANDARD.md) and [quality checklist](../../AssetProduction/QUALITY_CHECKLIST.md) as of `c6b74936`. Comparisons include [Woodlands Checkpoint B](../../Environment/Photoreal/Woodlands/Pass/index.html) at `44f92dde`, [the four approved General Store views](../Benchmark/), [Station 07](../../Woodlands/station07/README.md) and [wear studies](../../Loot/README.md). The gallery compares the four benchmark stations at approach, entrance, aisle and stock. All images below are engine captures.

| Check | Earlier finding and change | Current result |
|---|---|---|
| Scale and structural depth | [Flat study](before/front.jpg) had no surveyed crossfall. The initial 8 m forecourt drained toward the building at one edge. Raised the floor to 10.38 m and extended the walk to 10 m. | [Front](day/front.jpg) · [Street](day/street.jpg) · [Roof](day/roof.jpg). Both approaches traversed. Surrounding street wall and terrain seams remain open. |
| Entrance and wear | [First entrance](before/threshold.jpg) needed better threshold contact and service detail. Fitted the mat, hours plaque, inset brass and handled trim. | [Threshold](day/threshold.jpg) · [Clock](day/clock.jpg) · [Return](day/return.jpg). Inspect the glazing from both sides. |
| Exposed returns | [Old lettering](before/east.jpg) disappeared in shadow. Changed the paint loss mask. Added a keeper and hinges, side drain grates and a bolted rail on the high return. | [Stair](day/gate.jpg) · [East](day/east.jpg) · [West](day/west.jpg) · [Gas service](day/side_service.jpg). East and west elevation cameras sit outside the walking limits for inspection. |
| Receiving and back court | [Early loading bay](before/delivery.jpg) lacked service hardware. Connected risers, saddles, hood light and collector, fitted moving locksets and supported the waste barrels. | [Rear](day/rear.jpg) · [Lane](day/lane.jpg) · [Bell](day/delivery.jpg) · [Latch](day/service_latch.jpg). Van masks part of the rear, so keep both distant and near views. |
| Room fit and light | [First stockroom](before/receiving.jpg) needed appliance connections and localized light. Kept the hand-truck route and staff swing clear. | [Aisle](day/sales.jpg) · [Counter](day/counter.jpg) · [Stock](day/stock.jpg) · [Receiving](day/receiving.jpg) · [Sink](day/sink.jpg) · [Office](day/office.jpg) · [Desk](day/desk.jpg). All three rooms visited. Rear office and back partition still read sparsely. |
| Time and materials | Replaced the flat test lighting with the regional day cycle, local lamps and a maintained PEDS shell. | [Day](day/frames.json) · [Dusk](dusk/frames.json) · [Night](night/frames.json). Both entrances readable. Surrounding sky, vacant ground and missing adjacent properties prevent a regional pass. Weather and a second installation remain open. |

## Acceptance record

| Wick & Vale requirement | Disposition and evidence for this detached study |
|---|---|
| Richmond limits | **Provisional.** [Versioned boundary](../../../data/puas/richmond/boundary.json), [overhead](boundary.svg) and parcel replay. Review lot and its elevation patch inside the cut. No out-of-scope construction. |
| Art standard | **Open.** The isolated property cannot establish the required street enclosure, adjacent uses, ground transitions or repeated-installation quality. Keep this version out of the city register. |
| Census | **Exemplar review in progress.** 0 full, 0 partial, 0 conditional, 0 inaccessible in production. [Proposed](proposal.csv) 30 / 70 / 40 / 60. Only the separate [downtown deployment](Downtown.md) contains connected streets. |
| Reusable generation | **Partial.** One [recipe](../../../data/puas/wharf.json), semantic plan, Blender compiler and Godot bake. [Reproduction](results/rebuild.json) matched the original plan, GLB and assembly byte for byte. [Variant](variant/result.json) changed openings and route while leaving the source parcel intact. |
| Exterior and interior | **Single site tested.** Both approaches and all reachable rooms exercised. Upper tenancies use closed visual proxies. No vertical playable route. |
| Diversity | **Open.** Four-bay [front](variant/front.jpg) and [office entry](variant/sales.jpg) change the facade and plan signatures. The same mass and stock layout make them unsuitable as neighboring businesses. 21 proposed nearby repeats need design review. |
| Closures and conditions | **Partial.** One sealed stair and two working door leaves. No boarded family, credential chain or playable conditional property qualified. |
| Provenance | **Open.** [Local source audit](Sources.md) records CC0 assets, original geometry, prototype security leaf, inherited lettering and source dates requiring review. |
| Context and loot | **Single site tested.** 48 fittings and 665 decorative stock and label placements. Three real search handles divide one pharmacy allocation. No extra loose pickup budget. [Prescription search](walk/prescriptions_search.jpg) · [Reopened reserve](walk/reserve_reopen.jpg). City scarcity untested. |
| Integration and performance | **Single site tested.** [Test and performance record](Checks.md). No scaled population, streaming, map registration, quest progression, production extraction or full-city timing. |
| Further work | **Detached only.** Wick & Vale still needs the street setting and its own renewed source and variant checks. See [East Main](Downtown.md) for the adjoining buildings, corner and vertical route. The [first group](Programs.md) has a separate review deployment. Cary is held out. |

Existing map registrations, inventory and quest tables, player saves, global presets, original benchmarks and protected maps were left in place. [Rebuild and retest](Checks.md) before reviewing any change. Street data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL 1.0. Terrain from USGS 3DEP.
