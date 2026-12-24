# Eastern Downtown condition review

This pass covers the [49 review placements](../coverage.csv) in the eastern cut. It keeps nine full, 17 partial, nine conditional and 14 permanently sealed buildings, 202 reachable rooms and 94 search locations. The city target remains 200 buildings with 30 full, 70 partial, 40 conditional and 60 sealed. None of these reviews grants production credit.

## Matched Godot views

The left image in each pair shows the original installation. The right shows the condition pass. [Camera coordinates and measurements](paired.csv) cover the 24 matching views from the initial five locations. Godot 4.7.2 ran at 1920 × 1080, Forward+, High, seed 1801, clear weather at 14.77. The camera uses the existing PUAS parcel transform, field of view and local eye and aim points. The old district camera library predates several neighboring placements. Keep blocked views in the record.

| Comparison | What to look for |
| --- | --- |
| [East Main Street](street.jpg) | Deane Market retains the shop opening. At Juniper Lunch the planting follows the wall. Bell Bindery keeps the books behind two jamb strips and screwed boards. |
| [Commercial and residential rooms](rooms.jpg) | Compare surviving price strips with gaps in the stock at Deane, and the floor below the cabinet and desk at Orchard Court. |
| [Office, dock and rear courts](service.jpg) | Riverbend's loading access stays open. The first rear views show why a window-only placement rule misses lengths of blank masonry. |

The [street fronts](street-wall.jpg), [thresholds](entrances.jpg), [rooms and displays](interiors.jpg) and [rear views](yards.jpg) cover 203 daytime frames. [Night fog](fog.jpg) covers 72 views across the five exemplars. These are contact sheets. They do not establish that every room, floor contact, line of sight or weather condition passed close inspection.

## Decisions and retests

The original city bake used the maintained PEDS profile and zero generic debris on every parcel. Furnishing installed the full authored stock list. Most walls had no planting anchors. The first trial stripped 644 pieces of scenery from Deane. Reducing the depletion rate and retaining occasional stock within a row brought that down to 583. Shelf contact marks now use the surviving stock. A second trial had ivy appearing through the diner glazing and left the kitchen disturbance outside the view. The revised rule finds a pier clear of the low openings and favors the counter, desk or dresser when placing the first cluster.

The 20-building East Main and 18th Street review exposed repeated horizontal boarding. The damaged variant now has a diagonal brace with separate fixings. The first district review showed barren service walls. The subsequent pass checks blank rear runs with an inward ray against the host's wall and a downward ray for support. It rejects unsupported spans and leaves delivery openings clear.

[The implementation](../../../../../scripts/world/puas/city_history.gd) uses the existing seed and parcel ID, with five local overrides. Flight, searched, growth, secured and breached histories are independent of the access class. The PEDS receiver uses existing exposure and opening masks. The furnished and streamed paths share the same cosmetic stock filter and floor placement. Door clearance, stair rectangles, fixture bounds and search stands constrain the scatter. Added items are decorative. There are no new loot rolls, moving furniture, interaction IDs, lights or collision bodies.

## Reference record

The supplied offline reference index and manifest retain attribution. Photos 01 and 05 informed the difference between stripped shelves and displaced domestic equipment, 03 and 10 the contrast between intact rooms and localized wear, 18 the securing of a glazed shop, and 23, 27 and 29 the gaps between rooted patches. No image was incorporated into a texture or model. The [Richmond survey](../../Survey.md), [approved regional comparisons](../../../../Environment/Photoreal/Woodlands/Pass/README.md) and [Station 07](../../../../Woodlands/station07/README.md) govern construction and finish.

The pass reuses the project's Cove and realism props, MeshKit, PbrLib, PEDS and PUAS. It adds original procedural timber rails and fasteners. The [eastern survey](../README.md) carries the underlying map attribution.
