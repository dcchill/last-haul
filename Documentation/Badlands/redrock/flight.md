# Ellis · Flight operations

[Gallery](index.html#operations) · [Crew rooms](flight.png) · [Cab floor and stair section](tower.png) · [Measurements](flight.json) · [Layout](../../../tools/maps/badlands/flight_ops.py) · [Building](../../../scripts/world/badlands/flight_ops.gd)

[![The controllers face the runway](flight/desk_day.jpg)](flight/desk_day.jpg)

The [Hill Field operations hangar survey](https://tile.loc.gov/storage-services/master/pnp/habshaer/ut/ut0500/ut0578/data/ut0578data.pdf#page=4) informed the horizontal airside window bands. [Offutt's control tower](https://www.offutt.af.mil/News/Article-Display/Article/3168895/offutts-air-traffic-control-tower-receives-face-lift/) informed the mix of working areas and the importance of clear glazing. The [tower case study](https://cdn2.hubspot.net/hubfs/477837/Collateral/Case%20Studies/Taking-Air-Traffic-Control-to-New-Heights-case-study-burns-mcdonnell-13079.pdf#page=1) shows operators alongside the windows. The shorter tower, split stair flights and low annex are original to Ellis.

The flight line faces west. Dispatch can see departures from behind canvas blinds. The crew route crosses a day room, lockers and the briefing area before the release desk. The line crew holds return tags near the apron door. A powered bench and a battery rack occupy the radio room. The day bed, coffee maker and spare bag explain the long watch while West waits for the tanker.

## Review findings

* The [first number board](before/flight_f1_front_day.jpg) duplicated Repair 18. The [revised marker](flight/front_day.jpg) identifies the control tower. A cable riser and [switchgear](flight/panel_day.jpg) run down the shaded side.
* [Office furniture in the first cab](before/flight_f1_desk_day.jpg) gave way to two dedicated positions with angled displays, housed drawers, paper strips, control knobs and boom microphones. Check [north](flight/north_day.jpg) and [south](flight/south_day.jpg) through the outward-raked glass near the operator seats. Window posts interrupt the view at intervals. The displays are scenery.
* The [first briefing screen](before/flight_f1_brief_day.jpg) covered part of a window. The revision places it on the [solid dividing wall](flight/brief_day.jpg). A [formerly blank line room](before/flight_f1_line_day.jpg) now has a [tag return rack](flight/line_dusk.jpg).
* [Clearance checks](ops_phys.txt) include 2,417 capsule placements on the crew level and 2,807 along the ten stair flights, landings and cab circulation. New threshold landings solved 12 floor offsets of roughly 56 to 59 mm on the sloping apron. The stairs have 100 visible treads and use continuous sloping collision between flat landings. These are geometric checks. [Deployment](deployment.md) checks ground routes and powered lift. The upper cab stair has no dedicated AI path and long-range aircraft visibility still needs flight testing.
* Across [72 views](ops.txt), the median of 120-frame means was 2.02 ms. The maximum per-view 95th percentile was 2.98 ms, with 284 to 1,540 calls and a peak renderer memory counter of 931,285,856 bytes. Only this building and the graded landscape were loaded.

Use the [launcher](README.md#reproduce-the-review) before repeating the review.

```powershell
godot --path . res://tools/maps/badlands/bend_review.tscn -- user://flight network ops all profile
godot --headless --path . res://tools/maps/badlands/bend_review.tscn -- user://flight network ops physics
```
