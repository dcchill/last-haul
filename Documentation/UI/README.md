# Last Haul   /   Interface art review

[Loadouts, operator fittings and gunsmith verification](Loadouts/README.md)

The [player experience review](usability/README.md) covers subsequent workflow changes. Use the [UI and notification standard](usability/spec.md), [issue ledger](usability/ledger.md) and [latest comparisons and tests](usability/validation.md) alongside the earlier art review below. The revised input lists, tablet, shop signs, clinical exam and trade controls supersede those details in the original frames.

[Compare 13 screens locally](compare.html) · [Decision register](DECISIONS.md) · [Test evidence and performance](QA.md) · [Sources, prompts and rights](ART_SOURCES.md) · [Future equipment work](FUTURE.md) · [Design bible](../ArtDirection/Last_Haul_UI_Overhaul_Goal_and_Design_Bible.md)

![The bunker at the title screen](frames/title.jpg)

## In the game

A survivor sees the world through different objects. The menu opens on a steel locker and desk, lit by one work lamp. The tablet has to remain legible inside a small physical aperture. A local merchant can paint an entire sign. A clinical instrument needs to show exactly where a selection belongs. These differences determine where the eye goes first.

The comparisons below are full frames from Godot. The earlier column records the game at the start of the work. The current column opens the implemented screens. The review harness uses a disposable account and exercises specific states, so funds, conditions, timing and sample records can differ.

| Surface | Earlier | Current | Main composition decision |
| --- | --- | --- | --- |
| Start | [Title](frames/before_title.jpg) | [Title](frames/title.jpg) · [desk](frames/desk.jpg) · [interface controls](frames/interface.jpg) | Cut the name into two deep lines over the dark locker. Leave the light on the desk free of copy. A short focus move connects options to the room. |
| FIELD OS | [Launcher](frames/before_app_Home.jpg) | [Home](frames/app_Home.jpg) · [approach](frames/approach.jpg) | The printed porter, location and live status occupy the left edge. An open two-column index accommodates long names, pins and shortcut hints. |
| Packing | [Inventory](frames/before_inventory.jpg) | [Inventory](frames/inventory.jpg) · [transfer](frames/transfer.jpg) | The body establishes where gear goes. Carried and external space share a scale. Inspection borrows a separate strip of glass. Keep cell geometry where it conveys physical capacity. |
| Deployment | [Briefing](frames/before_operations.jpg) | [Everglades](frames/operations.jpg) · [Woodlands](frames/ops_woodlands.jpg) · [Whiteout](frames/ops_whiteout.jpg) | Set the decision directly under the actual map. Cut the place name across a screenshot from the selected map. |
| Loading | [Earlier](frames/before_loading.jpg) | [Deployment dossier](frames/loading.jpg) | Give the map most of the frame. Pair the map screenshot with actual loading progress. |
| In the field | [Raid](frames/before_world.jpg) | [Steady](frames/stowed.jpg) · [high stress](frames/triage.jpg) · [quick use](frames/radial.jpg) · [navigation](frames/app_Navigation.jpg) | Keep the horizon and center open. Use a quiet compass tape, a short vital trace and transient information. Quick use retains radial selection. |
| Pause | [Earlier](frames/before_pause.jpg) | [Session](frames/pause.jpg) · [graphics](frames/graphics.jpg) | Put the frequent return action first and bindings on a common baseline. Keep the world visible around session controls. |
| Trade | [Clinic shop](frames/before_Medical.jpg) | [Medical](frames/Medical.jpg) · [provisions](frames/FoodEast.jpg) · [supplies](frames/FoodWest.jpg) · [materials](frames/Materials.jpg) · [miscellaneous](frames/RandomGoods.jpg) · [apparel](frames/ApparelArmor.jpg) · [counter signs](frames/ArmsDealer.jpg) · [workshop sign](frames/Gunsmith.jpg) | Paint a different counter sign over the transactional list. Baselines stay consistent so prices, stock, sell actions and buy actions can be compared by eye. |
| HELIX | [Tree](frames/before_adaptations.jpg) | [Latent](frames/adaptations.jpg) · [critical](frames/critical.jpg) · [tier](frames/tier.jpg) | Trace from anatomy to family to tier to one legible clinical report. Corruption affects the scan surface and the extent of vascular growth. Procedure text stays clean. |
| Construction | [Catalog](frames/before_catalog.jpg) | [Catalog](frames/catalog.jpg) · [placement](frames/placement.jpg) | Let real model silhouettes carry the catalog. Defer to the world during placement and keep the resource shortfall close to the preview. |
| After action | [Report](frames/before_results.jpg) | [Extracted](frames/results.jpg) · [lost contact](frames/mia.jpg) · [death](frames/died.jpg) · [inspection](frames/inspect.jpg) | Print an arrival, interrupted signal or loss mark across the edge of the map screenshot. An open line of figures separates the headline from the receipt. Return stays within reach. |

### Further production views

- [Personnel](frames/creator.jpg) replaces the [earlier inspection page](frames/before_creator.jpg). It uses three one-shot portrait cameras and a live turntable. See [profile](frames/profile.jpg), [occupation](frames/occupation.jpg), [review](frames/personnel.jpg) and the [survivor record](frames/survivor.jpg).
- [Garage](frames/garage.jpg) develops the [original service screen](frames/before_garage.jpg). It places a rotatable vehicle above a floor datum opposite the component readings. The [empty bay](frames/empty.jpg) keeps the corresponding storage state.
- [Medical](frames/app_Medical.jpg) pairs an injury drawing with vital signs. [HELIX on the tablet](frames/app_HELIX.jpg) uses a history trace. [Biolab](frames/clinic.jpg) keeps the procedure at its existing site.
- [Hardware](frames/app_Hardware.jpg) uses an engraved bay diagram. [Network](frames/app_Network.jpg), [intelligence](frames/app_Intelligence.jpg), [mail](frames/app_Messages.jpg) and [alerts](frames/app_Alerts.jpg) have distinct illustrations for disconnected or empty states.
- [deCay](frames/app_deCay.jpg) carries a wire globe and its current access state. [Field guide](frames/app_Field_Guide.jpg) uses the actual item library. [Operations](frames/app_Operations.jpg) leaves room for assignments provided by the game. [Settings](frames/app_Settings.jpg) keeps pin order and bindings directly editable.

## Composition studies

The six [Godot study sheets](../../tools/ui/contact.gd) put three alternatives across each row. They test graphic weight, eye movement and available space. The [identity study](frames/study_board.jpg) records the type, symbol, color and motion vocabulary. See the [larger sketches](../../tools/ui/exploration.gd) for alternate arrangements in context.

| Sheet | What carried into the game |
| --- | --- |
| [Launch, launcher, inventory](frames/sheet0.jpg) | Left-weighted title, vertical launcher index and a body at the edge of the packing area. Central orbit navigation lost clear reading order. |
| [HELIX, dossier, outcome](frames/sheet1.jpg) | Scan first, a regional panorama and a large outcome with the figures below. A central body split the family names from their tier controls. |
| [Counters, workshop, garage](frames/sheet2.jpg) | An oversized counter signature, loose catalog silhouettes and a large left-side vehicle. Repeating a parts shelf in the garage competed with the selected car. |
| [Personnel, market, HUD](frames/sheet3.jpg) | Tall survivor view and record, network globe and account, low-left vitals. A banner above the sightline stole attention on bright terrain. |
| [Navigation, medical, settings](frames/sheet4.jpg) | Map and attached legend, anatomy with a right-hand report, settings with a calibrated sample. A center illustration obstructed long labels. |
| [Archive, hardware, signals](frames/sheet5.jpg) | File index, pictured expansion bays and a broad signal illustration for an offline link. Leave room for actual records as the player discovers them. |

The scores below are art-review judgments on a 1–5 scale. Each pair reads **alternative → production**. Speed estimates how many shifts of attention a routine action needs. Performance scores reflect composition complexity. [Frame measurements](QA.md) are separate.

| Alternative and production | Cohesion | Originality | Clarity | Speed | Credibility | Accessibility | Feasibility | Performance |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| [Bottom strip](frames/study_title.jpg) → [locker title](frames/title.jpg) | 3→5 | 3→4 | 3→5 | 4→5 | 3→5 | 3→4 | 5→4 | 5→4 |
| [Top cluster](frames/study_hud.jpg) → [edge cues](frames/stowed.jpg) | 4→4 | 3→3 | 3→5 | 3→4 | 3→4 | 3→4 | 5→5 | 4→5 |
| [Double bay](frames/study_inventory.jpg) → [in-hand layout](frames/inventory.jpg) | 4→5 | 4→4 | 3→4 | 3→5 | 4→5 | 3→3 | 3→4 | 4→4 |
| [Orbital tree](frames/study_helix.jpg) → [clinical scan](frames/adaptations.jpg) | 4→5 | 4→5 | 2→4 | 3→4 | 3→5 | 2→4 | 3→4 | 4→4 |

The bottom strip compressed a large name into shallow lettering. The central HUD disrupted the horizon. The two equal bays took space from the current item description. The orbital tree forced repeated scanning between a numbered circle and a detached legend. Each issue informed the corresponding production pass.

The physical FOT-08 housing and cursor interaction follow the [existing FIELD OS contract](../FieldOS/README.md). The graphic overhaul preserves their dimensions and the player’s ability to return to the previous camera. The [decision register](DECISIONS.md) identifies incomplete, provider-dependent and unverified areas individually.
