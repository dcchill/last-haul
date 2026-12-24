# Richmond design briefs

[Survey and boundary](Survey.md) · [Edit the briefs](../../../data/puas/richmond/program.json) · [Read the proposed workload](proposal.csv) · [Source photos and rights](photos.csv)

**Planning only.** The 200 rows reserve design work against named OSM outlines. Wick & Vale is the detached study. The [downtown ledger](Downtown.md) tracks separate installations on East Main. No row issues a game building ID, accepts a parcel, grants access or contributes to a production count. The fictional shop replaces part of a mapped apartment footprint on South 19th. Its iron frontage draws from Shockoe Slip. Neither the reference location nor the original apartment use moves to the new design.

## Where to begin

| Planning area | Street and service pattern | Full | Partial | Conditional | Inaccessible | Sites |
|---|---|---:|---:|---:|---:|---:|
| Financial | Bank and Governor rise uphill from the deep Main and Cary offices. Split the podiums across grade. Keep rear plant clear of public stairs. | 0 | 7 | 7 | 8 | 22 |
| Slip | Shops on Cary turn up 12th and 13th. Deep Main plots can take lodgings and conversions. Use the alley where surveyed. | 6 | 16 | 9 | 12 | 43 |
| Service | Around the rail approaches and along East Cary, mix repair bays with loft conversions. Protect the tracks, service loop and loading courts. | 4 | 8 | 5 | 5 | 22 |
| Market | East Main, 17th to 19th. Mix short counter shops and long workrooms. Keep intersecting walks open to the market. | 9 | 17 | 7 | 13 | 46 |
| Grace | Upper Franklin and Grace step from narrow attached homes and small halls toward larger courts near 20th. Keep domestic thresholds distinct. | 8 | 16 | 9 | 16 | 49 |
| East | Between 19th and 21st, narrow Main shops face larger residential conversions. Place collective entries away from servicing. | 3 | 6 | 3 | 6 | 18 |
| **Proposed** | | **30** | **70** | **40** | **60** | **200** |

These six areas organize the workload within the locked cut. They make no claim to historic district boundaries. The mapped use is unclassified in 154 cases. Storeys, businesses and tenancies are design decisions. The small, level shops and houses carry most of the full interior work. Larger complexes need credible divisions between leases. Give sealed units a readable physical closure and the same exterior finish as occupied neighbors.

The two study groups each reserve 3 full, 7 partial, 4 conditional and 6 inaccessible briefs within the totals. Each fits a single cluster at 60 m or shorter hops between surveyed wall stations, roughly half a local block. This tests proximity only. The first group now has [real buildings and walking tests](Runtime.md). The second has a [frozen survey](cary_frames.json) for independent testing after the first passes.

* **Main at 18th** runs along the northeast side of Main and up 18th toward Franklin between 17th and 19th. Six have an opposing road ray and 17 share mapped edge segments. Study the corner return at way/207706411 and the long, narrow repair shop at way/207703625. Preserve separate work and public approaches.
* **Cary at 13th** follows the northeast side of Cary between 12th and 14th, back toward Main on both sides of 13th. Three have an opposing ray and 18 share edge segments. Six exceed 3 m perimeter relief. Use the deeper loft court at way/225102314 to test vertical circulation and retaining work under a heavier load. Maintain this as a separate generalization sample.

The South 19th exemplar belongs to neither group. Each pilot needs qualified versions of all families in its sample. Both need original plans and three substantial variations for recurring designs. The survey says nothing about navigation through the proposed interiors.

## Main Street wall fit

The [frontage compiler](../../../tools/architecture/puas/frontage.py) resolved [nine adjoining outlines](frontages.json) on East Main, way/47969575. Their frontage totals 81.246 m, including both angled portions of the hall. The ground at the first and last center stations differs by 2.018 m at the walls and 1.845 m at the estimated curb. Both exceed the flat lot tolerance. The shop's two open side passages also conflict with eight internal party walls. The detached foundation and side stair cannot be carried across this row.

Use `check_opening(run, center_m, width_m, jamb_m)` for a proposed cut on an original survey segment. Measure from `start_xz` toward `end_xz`. Blind intervals keep both the opening and its casing clear of adjacent buildings, including unselected way/207703652. The corner store shares its full 15.623 m western return with the narrow counter shop. Check the exposed return separately. This test knows nothing about the neighbor's roof height. Partial-height party walls need a vertical survey and an explicit design. Use `python -m tools.architecture.puas.frontage` to verify the saved spans. Supply `--write` after reviewing a changed input. No fronts here authorize a lot, a cut or an installation.

## Photo studies and original programs

The [rules](../../../data/puas/richmond/program.json) give the exact two to four filename stems per family and the scale ranges. Numbers below are modern image prefixes. C, E, P, M, S and V denote the historic Columbian Block, Ellet-Todd-Lawrence, leaf storage, Mason’s Hall, Stearns and Virginia Fire & Marine sequences. The 43 supplied views inform construction, scale and transitions. Historical wear does not date the abandonment. Keep pictures out of assets. The proposed room uses are design work. Gather dedicated fit-out and service references before modeling, especially for the hospital, apartments, fire house and parking ramps.

| Family | Study | Build and occupation brief |
|---|---|---|
| iron_druggist/1 | 03, 05, 07, C06 | Fluted iron carries a deep glazed bay. Sales and prescriptions lead to receiving and the office. Separate the closed upper print tenancy and drain its stepped roof to the service side. |
| counter_shop | 10, 27, S01 | Insert a low display sill between narrow masonry piers. Recess the door out of the walk. Carry stock through to a rear bench and light the stair from above. |
| corner_store | 01, 05, C01, C02 | Wrap the fascia and upper sills across a chamfer. Open sales to two elevations, return the back counter to the blind wall and give the upstairs tenant a side stair. |
| shop_flat | 04, C04, C05, 27 | A narrow street stair passes the display bay. Stack kitchen and bath risers behind living rooms, with a rear sleeping bay. Repair dentils separately from later plate glass. |
| lunch_room | 03, 09, 27 | Set booth backs against the panel rail. Separate the serving pass from the dish return. Run a grease duct beyond the parapet and keep refuse off the dining route. |
| market_hall | 30, 55, 02 | Carry a raised ridge on long steel trusses. Keep a central aisle between vendor counters with wash stations and a separate cart bay at one end. |
| row_house | 57, M02, 04 | Vary brick bases with the street fall. Pair narrow entrance stairs with parlors and rear kitchens. Put private rooms under the pitched roof, with downspouts clear of adjoining steps. |
| walkup | C02, C04, 46 | Turn a shared stair around an open well. Align room windows over a plinth that can step on grade. Give each pair of flats a common plumbing wall and refuse route. |
| court_flats | 02, 39, C03 | Break the deep plan around a court. Use two stair ends, inward galleries and stacked service risers. Recess masonry stair bays against later infill panels. |
| loft_conversion | 35, P03, C07, E03 | Preserve deep industrial piers, post caps and a hoist bay. Cut light into the deep center. Keep apartment partitions clear of ironwork and route wet services through a new core. |
| boarding_house | C01, C07, 46, 08 | A projecting bracket marks the vestibule. Wind the guest stair around a roof light, change passage width at linen storage and keep housekeeping clear of the desk. |
| counting_house | 38, V01–03 | A dressed arch frames the public counter hall. Step the narrower upper offices back around the stair. Protect ledger storage and run deliveries behind the glazed partitions. |
| office_slab | 06, 39, 41, 42 | Set a repetitive concrete frame on a lower public base. Deepen plant louvers around a compact lift and stair core. Step the service floor against the hill. |
| civic_chambers | 45, 46, 38 | Set a flight between solid stone cheeks. Separate the public gallery and records desk from the staff return stair. Continue the rusticated base across the grade change. |
| neighborhood_hall | M01, M02, 57 | Raised frame hall with a pedimented porch and tall meeting room. Put cloak space and stairs beside the entry, with a committee room above and service hatch behind. |
| hospital_annex | 39, 45, 46 | Group paired consultation windows behind a deep patient entrance. Separate waiting, examination, clean storage and staff lift. Screen the roof plant and retain a delivery court. |
| workshop | E01–03, 07 | Seat timber beams on post caps. Combine a broad repair opening with an inset pedestrian door. Vary between a short bench shop and a deep daylight bay with parts mezzanine. |
| freight_depot | P01, P02, P04, 35 | Recess masonry between tall piers. Align a braced dock canopy with hoist positions. Place dispatch where it overlooks the pallet lanes and reserve a turning apron. |
| parking_deck | 02, 42 | Keep the concrete decks open behind a brick stair tower. Study a split-level ramp, separate foot exit and drainage at the low edge. Confirm vehicle turns before using this site. |
| fire_house | 53, 10, S02 | One tall arched vehicle bay under a smaller brick upper storey. Separate the watch desk and gear drying space from the crew stair. Make the apron and exhaust path explicit. |

Across the families, check stone wear on stair noses, polish at pulls, grime below sills, gutter discharge, late utility penetrations and repaired brick bonds at the nearest playable distance. Long runs need differences in massing, occupancy and circulation. No family gains approval from a photo or a row in this sheet.

## Reading and rebuilding the sheet

Each group in the editable file lists triples of **survey ID, proposed family, proposed storeys** under the four design categories. The [allocator](../../../tools/architecture/puas/allocation.py) checks each choice against its use, area, projected spans and storey range. Width and depth describe the whole oriented source outline, including any wings. They do not guarantee a rectangle fits. Wall X and Z are the surveyed frontage station in Godot metres. Side is the compass bearing from estimated curb to wall. Gap is horizontal. Positive rise means the wall is higher. Relief spans the outline perimeter. A rear ray identifies a possible connection to another road.

* Rank the 209 screened, named fronts by their largest burden among **4.5 / width**, **√area / 72** and **absolute rise / 1.5**, all in metres. These compare a narrow single bay, a large floor plate approaching block scale and a half-storey change at the entrance. They are scheduling weights. Reserve the highest nine, breaking ties by survey ID. The three narrow Main outlines, two oversized plates and four difficult approaches including the station remain available for redesign. Never auto-promote a reserve or expand the boundary.
* Investigate the nine gaps below 1.5 m, 23 rises over 0.30 m in magnitude and 42 perimeter ranges over 3 m. Verify recessed thresholds, supported landings, grade and drainage against the original roads before fitting. Keep every neighbor in the obstruction set. The 60 opposing rays still require delivery and egress checks.
* **Shared edge** lists mapped neighbors with an identical segment of at least 2 m. The 162 flagged sites need party-wall review. Split segments and narrow gaps may escape detection. **Corner review** requires a transverse street edge within 15 m of an outline vertex, enough to screen for nearby intersections. Check the exposed return and intervening obstacles on site.
* **Repeat review** pairs same-family wall stations within 25 m, including across a street. Initial grouping flagged 60 sites. Reassignments based on span, use and local context reduced that to 21. Keep those open, especially the 17th Street rows and workshops opposite Main. Review the built elevations, room graphs and sightlines before any ensemble exception.
* **Need** marks 19 mechanical key and 21 credential studies. [Door](../../../scripts/world/door.gd) and [Whiteout’s bulkhead](../../../scripts/world/whiteout/bulkhead.gd) illustrate existing patterns. No Whiteout credential carries over. No condition, loot, route or unlock is registered here. Require a discoverable prerequisite outside the lock, finished destination, safe egress and persistence tests before counting any conditional site.

Run from the repository root with the Python standard library. The boundary digest, complete screened survey and photo manifest must match. If they change, review the [survey](Survey.md) and author the affected site decisions again before updating the pinned values. Use the write command only after editing the briefs. The check command compares without writing.

```bash
python -m tools.architecture.puas.allocation --write
python -m tools.architecture.puas.allocation --check
python -m unittest tools.architecture.puas.test_allocation
```

Mapped outlines and street data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Keep attribution and licence with the derived data. Elevations come from USGS 3DEP. Retain individual source credits, rights and checksums in [photos.csv](photos.csv).
