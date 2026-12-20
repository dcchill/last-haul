# Orchard Exchange

[Gallery](index.html#exchange) · [Plan](exchange.png) · [Measurements](exchange.json) · [Layout](../../../tools/maps/badlands/exchange.py) · [Building](../../../scripts/world/badlands/orchard.gd)

[![Produce and ice along Old Fuel Road](exchange/approach_dusk.jpg)](exchange/approach_dusk.jpg)

[Moab's account of the old Miller's Shopping Center](https://www.moabhappenings.com/Archives/business0209.htm) suggested retaining the local red stone on the shop frontage. Split piers carry a folded teal canopy. The recessed pair of glass doors divides the trading floor from the produce exchange. The cooperative had moved into emergency distribution when the coolers went down. The [last tins](exchange/till_day.jpg) are still at the till. Packing leads directly to the high receiving shutter. The manager had time to list [outstanding grower accounts](exchange/orders_day.jpg). No one collected the [empty crates](exchange/fruit_torch.jpg).

## Review

* [First storefront](before/exchange_e1_front_day.jpg) had bare dirt right up to the entrance. Its fascia hid two letters on the projecting sign. The [second attempt](before/exchange_e2_approach_day.jpg) had a high lip and a van cutting across multiple bays. The [revision](exchange/front_day.jpg) has a tapered apron, marked parking and a clear sightline through to the till. A [bare office](before/exchange_e1_office_day.jpg) now holds the growers' tally board.
* [Ground checks](exchange_phys.txt) found the original 192 mm curb and then a 250 mm drop to the gravel. After tapering the apron the largest change along the approach was 67 mm. All 1,402 exterior and 1,723 interior samples cleared. Largest remaining step at the loading shutter measured 144 mm.
* [54 views](exchange.txt) yielded 2.50 ms median across 120-frame means. Highest per-view 95th percentile was 3.16 ms. Draw calls ranged from 318 to 1,070 and the renderer reported up to 851,741,360 bytes. These measurements cover one occupied building with the landscape, ahead of raid logic and the adjoining streets.

Use the [launcher](README.md#reproduce-the-review) before repeating the review.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://market network exchange all profile
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://market network exchange physics
```
