# Downtown ground and building fits

[Downtown session](Downtown.md) · [Survey boundary and licence](Survey.md) · [Generated street record](../../../data/puas/richmond/streets.json) · [Elevation check](../../../data/puas/richmond/streets_audit.json) · [Building fits](../../../data/puas/richmond/lots.json)

The ground in [streets.scn](../../../assets/puas/streets.scn) covers the surveyed inner street cut. The small district around East Main and North 18th has the first installed properties. Most lots remain unbuilt. This record covers the ground and placement tests only. Production approval, city population and progress through the building brief remain open.

[![Daylight ground overview from Godot](streets/streets_city.jpg)](streets/streets_city.jpg)

## Source and scope

The owner’s 1 m USGS bare-earth raster supplies the heights. GeoWorld supplies the original OpenStreetMap road and rail vertices in the same projected frame. The retained source, cutoff along East Canal and origin are in [Survey](Survey.md). All 281 centerlines inside the cut have **estimated widths**. The floor surface covers 662,223.86 of 662,268.72 m². A 12 mm inset guards the outer boundary against quantization. There are no extra road links at the cutoff.

* The [surface compiler](../../../tools/architecture/puas/streets.py) unions at-grade streets, eases junctions clear of surveyed walls and clips a 2 m lattice against each material region. Paint boundaries share the ground geometry. A rising granite lip reaches up to 90 mm on the walk and tapers toward the building. Mapped pedestrian crossings and service drives lower the lip. Areas under the buildings remain closed. The foundations intersect this surface.
* The extract contains 195 crossing paths. Marking style follows tags where supplied. The placement of 1,673 individual bays at mapped parking aisles is an interpretation. Each bay has a 2.71 m pitch and a depth of 5.06 m. The guessed marking lengths and forms need field reference.
* The [structure builder](../../../tools/architecture/puas/streets_bridges.py) makes nine elevated ways with 84 piers, including three rail alignments, five highway alignments and a ramp. Original centerlines, bridge tags and layer order constrain the layout. Deck profiles, spans, girders, bearings and the paired rails are design estimates. The bare-earth raster has no deck survey. Only 3.3 m of way/185937323 remains at the abutment and meets the surface grade.
* The [fitting pass](../../../tools/architecture/puas/streets_fittings.py) fits 69 powered-down pedestrian signal heads to mapped signal crossings. It places 368 slotted drains and 120 ribbed covers at regular service intervals on the fitted carriageways. These are game fixtures. Their positions are inferred. The [runtime](../../../scripts/world/puas/streets_fittings.gd) builds separate utility castings with sunken fasteners, slots, raised rings and weathered faces. The poles have cylinder collision. The shallow ironwork uses the supporting surface for collision.

Geometry and derivative road data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Terrain from USGS 3DEP. Keep the database attribution and licence with derivatives. Surface maps come from the existing [Cove CC0 library](../../../assets/terrain/cove/CREDITS.md), including Asphalt 02, Worn Asphalt, Cracked Concrete 02, Leaf Scattered Gravel, Stony Dirt Path and Sparse Grass. Paired grains and contact masks break up repetition. Rails, girders, sleepers, pole finishes and wear use the existing [shared material library](../../../assets/materials/CREDITS.md). The Richmond photographs inform construction and scale. No photograph from the owner pack is embedded.

## Matched Godot review

The [photo index](photos.csv) covers the owner pack. East Cary at 14th informed the brick walk, setts, pole placement and gutter contact. Shockoe Slip views 09 and 27 show close frontages and interruptions along the street wall. The [four benchmark views](../Benchmark/), [Checkpoint B comparison](../../Environment/Photoreal/Woodlands/Pass/index.html) and [Station 07 verge](../../Woodlands/station07/after-verge.jpg) supplied the in-game scale and finish comparisons. The captures below isolate the ground pass. See [the corner study](Downtown.md) for occupied streets.

| Station | First test | Correction and retest |
|---|---|---|
| East Main kerb | [Pilot tile](streets/streets_before_kerb.jpg) | [Paired asphalt texture and a cut lip](streets/streets_kerb.jpg) reduce the visible grid. [Standing at the curb](streets/streets_front.jpg) and [looking along the street](streets/streets_lane.jpg) show remaining repetition on open stretches. |
| Main at 18th | [First junction](streets/streets_before_junction.jpg) | [Full junction](streets/streets_junction.jpg) has eased corners, crosswalks, paint interruptions and the adjacent parking pattern. [Signal](streets/streets_signal.jpg) · [drain](streets/streets_drain.jpg) · [cover](streets/streets_cover.jpg). Early visibility limits culled nearby castings when their batch center was distant. Each batch now includes its reach. |
| Viaduct | [First span](streets/streets_before_bridge.jpg) | [Revised approach profile](streets/streets_bridge.jpg) blends pavement crossfall into deck levels and introduces the diverging ramp. |
| Railway | [Initial view](streets/streets_before_rail.jpg) | [Retest after the bridge correction](streets/streets_rail.jpg) checks the shared elevation and support treatment. |

**Collision and cost.** Godot 4.7.2 loads 62 ground tiles, each 128 m across before clipping. The whole packet has 839,600 visual faces including the elevated structures. The 24,945,866-byte scene took 632 ms to install in the isolated Forward+ run on an RTX 4090. Ten settled views reported 175–406 draw calls. The headless install took 582 ms. These single runs omit buildings and gameplay. They do not qualify production performance. The startup log still reports missing Linux builds of the existing native scav and latency upscaling extensions.

Two thin triangles missed the first sampled collision rays. Changing the topology grid from 1 to 4 mm and preserving consistent winding removed the failures. In the full Godot retest **676,724 face-center rays returned hits, with zero misses**. Independent rays hit the Main junction at Y 8.78951, Deane frontage at 8.57366 and delivery walk at 8.62721 m. The local test evidence is in `temp/puas/streets-check.log`. A packet rebuilt from the cached survey matched all four original input buffers byte for byte. The binary Godot scene was tested by hash and contact rays.

## Elevations and open checks

The independent [surface sampler](../../../tools/architecture/puas/streets_audit.py) reads the exact float32 triangle positions used by the packer. It checks the active scene and source hashes before reading the local packet. It found ground under all 19,729 road-axis and 32,867 building perimeter stations at intervals of 1 m or less.

| Source comparison | Median absolute difference | 95th percentile | Largest |
|---|---:|---:|---:|
| Surface roads against bare earth | 2.73 mm | 16.73 mm | 415.41 mm |
| Building perimeters against raster plus kerb profile | 4.41 mm | 41.76 mm | 877.63 mm |
| 184,395 random interior stations against the same profile | 3.31 mm | 33.42 mm | 1,157.33 mm |

Two of the original random probes missed by up to 1.264 mm. The placement audit then measured 0.00325 m² of uncovered paving at `n18_studio` and 0.01631 m² at `n19_101`. The largest inscribed radii of those slivers were 1.261 and 1.538 mm. Separate rounding at the surface borders left 15,507 unpaired interior edges across the whole survey. Pooling the boundaries before triangulation and retaining added vertices on the full lattice cells closed the seams without changing the fit tolerances.

The new check compares the actual float32 X, Y and Z values across all tiles and finishes, including small changes in height. All 1,013,370 interior edges have opposing mates. The other 3,432 edges form one simple exterior ring. All 184,395 probes and the twelve placement tests passed after the geometry change, with zero uncovered floor area on the two affected properties. `Surface.height(x, z)` rejects any gap. The extreme grades near (4.96, −105.12) and (104.91, −42.79) merit direct inspection before any placement there. Use `Surface.clip(polygon)` for floor and ramp checks, which includes the vertices at every cut with every ground face. Do not fit buildings on the unsimplified raster alone.

The 35 interior centerline crossings of elevated and surface ways have a lowest estimated girder clearance of 5.2834 m. This compares a nominal 1.113 m girder depth to the baked ground at each centerline. The longest unsupported interval reaches 70.86 m on way/601107599. Structural plausibility, clearances across the complete road width and between decks, full vehicle routes, tunnel overhead treatment, bridge navigation, missing building context, lighting in adverse conditions and the edge treatment all remain open.

## Placement tests

[The lot validator](../../../tools/architecture/puas/lots.py) reads each exported GLB, physical solids and matching manifest. It checks the source geometry and hashes, envelope and yard, apron colliders, baked elevations, retained neighbors, street strips, adjacent upper meshes and tilted collision boxes. Every issued footprint replaces only its own source outline. Registered parked vehicle colliders may occupy the road. A party designation leaves the overlap checks active. Conservative vertical ranges over intersecting projected triangles flag uncertain contacts for review.

The Deane roof and Bindery drain extend over each other's original mapped outlines. The revised footprints are 98.66 mm apart. The actual projected parts have at least 3.786 m vertical separation. Juniper and Franklin have a 264.31 mm footprint gap. The approach check reserves a straight 0.84 m wide corridor to a mapped street and checks the exported slabs, survey obstacles, signal poles, head clearance and static building solids during approach. Doors are assessed in the passable state, including conditional doors. The test omits dynamic props, character motion and interaction logic. The [walkthrough tests](Downtown.md) cover those separately.

The first Linden drain projected about 5 mm into Franklin, including three colliders. The revised drain clears the shop and the footprint gap is 251 mm. At Rowan, the upper sash backing reached 103 mm past the wall and crossed into way/207703629. Its replacement stays inside the walls. The fresh audit of the two installations found neither overlap. Both failures occurred above the footpath.

## Reproduce

Restore the [GeoWorld survey and original cache](Survey.md) first. Generation used Python 3.13 and Shapely 2.2.0. The geometry compiler requires constrained Delaunay support in Shapely 2.1 or later. Verify the existing packet with the first command alone. The remaining commands regenerate local staging buffers and run the checks.

```sh
python -m tools.architecture.puas.streets_check
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m tools.architecture.puas.streets
flatpak run org.godotengine.Godot --path . --headless --script res://scripts/world/puas/streets_bake.gd
flatpak run org.godotengine.Godot --path . --script res://scripts/world/puas/streets_check.gd -- streets-next
flatpak run org.godotengine.Godot --path . --headless --script res://scripts/world/puas/streets_check.gd -- streets-next streets-all > temp/puas/streets-check.log 2>&1
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m tools.architecture.puas.streets_audit
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m tools.architecture.puas.lots
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m unittest tools.architecture.puas.test_lots -v
```

The ground packer writes `temp/puas/streets_next.scn`. The two Python audits use the installed scene. To deliberately promote a changed and reviewed ground, run `python -m tools.architecture.puas.streets_check --publish` after the full contact test. Regenerate both audit records with `--write`, inspect unresolved entries, then rebuild navigation and repeat the downtown tests. A changed building set requires a fresh lot audit even if the ground stays fixed.

## Franklin Coil · way/207703625

The two-storey [repair shop](downtown/main_1787/day/) replaces a surveyed footprint on East Main. A centered fit would extend 0.116 m² outside the source. A 65 mm shift along the frontage and 80 mm setback allow a 10.26 × 29.40 m building, clear of both neighboring outlines. Floor elevation 7.26 m clears the ground by 67–448 mm. The rebuilt 0.82 m service entrance drops 192 mm. Its concrete toe sits 9–72 mm beneath the sloped paving. The [inspection record](StreetReview.md) covers the fitted top and collision retest.

The supplied Philip Morris leaf storage 04 and Shockoe Bottom industrial masonry 35 show the high loading openings and repeated bays. The [Station 07 desk](../../Woodlands/station07/after-desk.jpg) and [locker bank](../../Woodlands/station07/after-lockers.jpg) guided the repair ticket, brass clips, enamel casings, scuffed pulls and letter holders. A returned generator sits on the floor beside a jack. Its smaller [armature](downtown/main_1787/day/armature.jpg) sits on bearing stands with end turns, brushes, a removed bearing and four fasteners at the [winding bench](streets/workshop_bench.jpg). [Drawer view](streets/workshop_drawer.jpg). The ticket names Juniper next door. The shop has one tool cabinet allocation across [the chest](downtown/main_1787/day/cabinet.jpg), bench and [parts shelf](downtown/main_1787/day/spares.jpg). The 65 fixture records include the upstairs records area and suspended lights. A fitted archive and a separate rewind ticket are baked into the shell. The assembly has 200,294 triangles and 80 shell solids.

The [isolated first terminal](streets/workshop_desk_before.jpg) inherited heavy paint scratches across the screen. A dark inset face and separately lit lettering restore [legibility](streets/workshop_desk.jpg) at the same view. The [in-place terminal](downtown/main_1787/day/dispatch.jpg) retains this treatment. At the [first intake](streets/workshop_intake_before.jpg) and [first desk](streets/workshop_office_before.jpg), the borrowed notices still advertised Mill Creek and firewood. The [revised intake](downtown/main_1787/day/intake.jpg) and [accounts desk](downtown/main_1787/day/desk.jpg) have Franklin work orders, winding diagrams and repair assignments. [Fitting program](../../../tools/architecture/puas/workshop_furnish.py) · [Fixed joinery](../../../tools/architecture/puas/workshop_furnish_build.py).

An [intermediate desk check](streets/workshop_office_middle.jpg) still showed heavy staining across the diagrams. Replacing the letter paper with a lighter matte finish separated the markings from the board on the [same view](downtown/main_1787/day/desk.jpg). Small type on the far wall still requires a closer inspection.

## Ward Four Hall · way/207703642

The [two-storey hall](downtown/main_1783/day/front.jpg) stands on East Main immediately west of [Juniper Lunch](downtown/main_1783/day/east.jpg). The owner pack's Mason’s Hall front view 57 and HABS civic plates 01 and 02 informed the lapped boards, grouped posts, green shutters, gable ornament and [vented octagon](downtown/main_1783/day/lantern.jpg). The association, room program and flood-relief register are fictional. The [roof view from the east](downtown/main_1783/day/east_roof.jpg) shows how the ridge, flue pots and return meet the neighboring restaurant.

The 13.08 × 11.70 m envelope fits on a brick plinth above 0.50 m of grade change. The front platform has 1.542 m of level depth. Six granite treads cover the 1.043 m drop. The sloping collider ends between 18 and 66 mm below the baked walk across its width. The game uses that slope for movement. The hall offers partial access to a relief desk, coatroom, [assembly](downtown/main_1783/day/assembly.jpg), public stair, upper committee table and records suite. The pantry and [serving hatch](downtown/main_1783/day/hatch.jpg) stay closed. A single office allocation spans three physical drawers at the desk, [coat rail](downtown/main_1783/day/cloak.jpg) and [archive](downtown/main_1783/day/ledgers.jpg). Public circulation uses the commercial PEDS preset while the plan retains its civic classification.

| First Godot check | Change and repeated view |
|---|---|
| [Door](streets/hall_before_entry.jpg) | Added continuous [casings, hinge pins and a crown](downtown/main_1783/day/entry.jpg) over exposed board ends. |
| [West stair](streets/hall_before_hall.jpg) and [lane](streets/hall_before_west.jpg) | The first sconce landed over glass. Moved the light opening toward the street and checked both [wall attachment](downtown/main_1783/day/hall.jpg) and [outside clearance](downtown/main_1783/day/west.jpg). |
| [Register](streets/hall_before_dispatch.jpg) and [reading room](streets/hall_before_reading.jpg) | Removed the grid weave from [posted forms](downtown/main_1783/day/dispatch.jpg), added missing ledger indexes and set the [current claim beside closed volumes](downtown/main_1783/day/reading.jpg). |
| [Blind rear wall](streets/hall_before_rear.jpg) | Fitted [joist anchor plates and brick courses](downtown/main_1783/day/rear.jpg) to the party wall. The adjoining property is still absent. |

[Plan](../../../tools/architecture/puas/neighborhood_hall.py) · [Shell](../../../tools/architecture/puas/neighborhood_hall_build.py) · [55 fittings](../../../tools/architecture/puas/neighborhood_hall_furnish.py) · [Joinery](../../../tools/architecture/puas/neighborhood_hall_furnish_build.py) · [Regression tests](../../../tools/architecture/puas/test_lots.py). Twelve parameter combinations check the fit of both association programs, two to four seating rows and the limits of the storey rise. The Ward Four configuration has 240,378 exported triangles and 100 shell solids. Its in-place review is specific to this property. Other combinations, more installations, approval and performance qualification remain open.

## Riverbend Pattern Works · way/207696517

The supplied Ellet-Todd-Lawrence HABS views 01–03 show the masonry bearings and impost block. Phillip Morris leaf storage 01–04 set the proportions of the recessed loading bays. The fictional conversion on North 19th combines a [four-storey freight house](downtown/n19_101/day/east.jpg), [north lights above a lower 14.2 m shed](downtown/n19_101/day/shed.jpg) and [separate delivery court](downtown/n19_101/day/yard.jpg). The 22.4 × 28.8 m principal footprint fits on the measured slope with 106–1,097 mm under the finished floor at Y 12.74 m. Four slab checks include the separate raised dock and stock pads.

The lease at Deane opens the [tenant door](downtown/n19_101/day/reader.jpg) to nine rooms across the first two floors. The [freight lift](downtown/n19_101/day/lift.jpg) and two upper tenancies stay shut. The first runtime pass found four operable private doors and two storage roles that the allocator rejected. The [plan](../../../tools/architecture/puas/loft_conversion.py) seals those doors and uses the existing records, issue and stock roles. One tool cabinet allocation covers [dispatch](downtown/n19_101/day/depot.jpg), [workroom tools](downtown/n19_101/day/tools.jpg) and [print drawers](downtown/n19_101/day/drawers.jpg).

The [first dispatch view](streets/loft_before_shipper.jpg) lacked job history. The [revised view](downtown/n19_101/day/shipper.jpg) adds routed tickets and the lease register. On the [initial shipping platform](streets/loft_before_stillage.jpg), bare board ends made the cases look unfinished. The [retest](downtown/n19_101/day/stillage.jpg) shows diagonal bracing, attached runners and end plates. [Early proofing table](streets/loft_before_proof.jpg) · [open fabric rolls](streets/loft_middle_proof.jpg) · [corrected roll ends and recessed cores](downtown/n19_101/day/proof.jpg). The repeated [loading](downtown/n19_101/day/loading.jpg), [press](downtown/n19_101/day/press.jpg) and [drawer](downtown/n19_101/day/drawers.jpg) views check the same task areas under the shed glazing. The installed property has 120 fixture records, two fitted cases, 428,971 exported triangles and 376 shell solids. The [lot tests](../../../tools/architecture/puas/test_lots.py) exercise 16 combinations of rise, shed depth, tenancy and rack count. Only the supplied configuration has in-place gameplay captures.

## East Main workshops

[Two programs](../../../tools/architecture/puas/workshop_variants.py) share the repair trade with Franklin. The [fittings](../../../tools/architecture/puas/workshop_variants_furnish.py) reserve standing space at each counter, drawer and shelf, and a clear route between active rooms. Each property has one register, three storage targets drawing from a single tool cabinet allocation and lighting. Hale has 27 fixture records and Canal has 26 plus a separate work ticket. Private floors are sealed. These are fictional businesses. The [owner photographs](photos.csv) inform construction and wear. They supply no texture pixels.

* **Hale Watch Repair · way/207703629** uses a 5.56 m iron front between Rowan and Bell. Shockoe Slip 03, 08 and 10 informed the fluted supports, bracket clock and rhythm of the upper arches. The west aisle goes from [dispatch](downtown/main_1795/day/display.jpg) through the repair screen to a [quiet calibration room](downtown/main_1795/day/timing.jpg). The [first bench](streets/hale_before_work.jpg) lacked a convincing movement. The [revised bench](downtown/main_1795/day/work.jpg) adds toothed wheels and slotted clamp screws. The [round sign](streets/hale_before_clock.jpg) lost the upright proportions of the reference. Its [second case](streets/hale_middle_casing.jpg) hid the dial. Moving both dials outward 35 mm restored the hands, hour marks and numerals in the [same casing view](downtown/main_1795/day/casing.jpg) and [from the walk](downtown/main_1795/day/clock.jpg). A maple blocked the original approach. The [first front](streets/hale_before_front.jpg) and [moved tree](downtown/main_1795/day/front.jpg) show the change, and the full-width approach check passed without changing the door or the validator. The floor has 94–665 mm of ground clearance. The assembly has 143,208 triangles and 99 shell solids.
* **Canal Cycle Works · way/207696506** follows Shockoe Bottom 35 and the Ellet-Todd-Lawrence industrial masonry studies. The 11.44 × 11.38 m gabled shop has a transverse route through fitting and machining, a separate public counter, and a lane opening beside the lower wheel rack. Ground clearance ranges from 106 to 816 mm. Its three operating areas and rear dispatch have a separate path around the truing stand. [First jig](streets/canal_before_axles.jpg) · [revised needle, graduations and feet](downtown/main_1809/day/axles.jpg). The [first roof view](streets/canal_before_roof.jpg) mostly showed the neighbor. The [corrected view](downtown/main_1809/day/roof.jpg) looks back across the ventilator and gable. Moving the number lights off the sign faces and adding a sheltered fitting improved the [rear landing](downtown/main_1809/day/lane.jpg) and [wheel rack](downtown/main_1809/day/yard.jpg). The assembly has 104,807 triangles and 106 shell solids.

The initial isolated exports missed the tree at Hale. The full joint test covers all 20 properties, including the Deane street furniture and Ashby’s revised side entrance. [Godot review and open checks](StreetReview.md).

## Screening the 200 proposals

The [offline fit study](fit_sites.json) evaluates the exact [planning sheet](proposal.csv). **It issues no lots.** The [solver](../../../tools/architecture/puas/fit_site.py) works against all imported outlines, including unselected neighbors. The first six rejected Cary frontages came from treating an oblique survey ray as a wall normal. Matching the ray origin to a source edge and recomputing its outward normal resolves them. Adjacent straight segments can share a frontage. A recessed bay stays separate. East Main frontage segments 6, 7 and 8 of way/225102314 are one run.

The tool sweeps inward sections through polygon vertices and 0.5 m depth stations. A final polygon containment check rejects escapes. Trial rectangles have a 0.25 m front setback and 0.15 m return allowance. Up to three candidates compete on checked approach, covered area and need for a split floor or extended apron. The report records the discarded options when it compares alternatives. A selected rectangle can still need secondary wings or special foundations.

The finished floor starts 80 mm above the highest clipped ground vertex. Entrance tests try up to 39 offsets and an apron 1.84 m wide. The standard maximum design grade is 0.32. A long apron can run up to 5 m where it leaves at least 1.55 m to the curb. The test requires 0.48 m remaining for shorter aprons up to 3 m. It samples the walk every 100 mm or less, checks the whole 0.84 m corridor for missing ground and tests crossfall at the two toe corners and all intersecting ground triangles. The survey estimates street widths. Actual door swings, uplifts between floor sections, full stairs, upper clearance and any local street furniture remain for each author to resolve.

| Check | All proposals | Main at 18th | Cary at 13th |
|---|---:|---:|---:|
| Proposals | 200 | 20 | 20 |
| Primary rectangles inside the mapped outline | 199 | 20 | 20 |
| Closed fronts kept without entrances | 60 | 6 | 6 |
| Potential entrance within standard grade | 138 | 14 | 14 |
| Additional stair design required | 2 | 0 | 0 |
| Front and back floors need a split | 26 | 1 | 3 |
| Extended apron study | 30 | 2 | 4 |
| Full floor exceeds 1.8 m above part of the ground | 78 | 1 | 12 |
| Secondary mass review below 65% coverage | 23 | 0 | 0 |
| Blocked rear centerlines | 112 | 10 | 16 |

The review flags overlap. Of 140 proposed open programs, 102 have a full-depth level with a straight approach no longer than 3 m. Two proposed entrances at way/113038418 and way/207693040 exceed the normal grade and need separate stair designs. The court on relation/11269673 needs interior returns. The narrow mouths at way/225102315 and way/225102316 and the 6.69 m depth at way/207703653 need dedicated rooms. Six sites favor a different rectangle after entrance checks. No two screened footprints or aprons cut across a reserved approach. A shared walk is allowed. This is a projection check. The independent exported geometry and navigation tests remain necessary.

**Cross streets.** All six proposed corners have a side ray to the expected street. Of 597 side and rear centerlines, 181 reach suitable streets, 367 meet a building or signal, and 49 have other limits including no street within 30 m. The South 17th tests at way/207703640 and way/207703637 rejected three positions each where an unnamed way intervened. Four further frontages meet another segment of the same road. At Ashby, way/207696505, the [final left approach](../../../data/puas/richmond/lots.json) reaches North 18th. Its original rear route intersects way/207696510.

**Cary.** The study area spans eleven East Cary fronts, five on South 13th and four on East Main. Way/225102292, way/225102294 and way/224759555 retain 12 m street levels and separate higher rear sections. The corner at way/225102302 keeps 22.72 m of depth with a long front approach and a clear right return to South 13th. The adjacent group way/225102308–311 offers 6.20–6.97 m widths and about 19 m of depth. It includes two closed fronts. No Cary properties have been generated from these results.

On this machine two complete in-process report replays took 6.50 and 6.28 seconds, including survey and ground loading. Peak process memory reached 724 MiB. Python 3.13.18, Shapely 2.2.0 and NumPy 2.5.5 produced matching records. These timings cover offline analysis only. The [eight regression tests](../../../tools/architecture/puas/test_fit_site.py) include reversed rings, unaligned rays, dropped returns, notches, clearance, alternative ranking and a complete replay.

```sh
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m tools.architecture.puas.fit_site
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m unittest tools.architecture.puas.test_fit_site -v
```

## Reading a survey fit

The [frame adapter](../../../tools/architecture/puas/site_frame.py) rechecks the signed front edge, center shift and setback in the rounded building frame. Positive X runs right when looking at the entrance. Positive Z points out to the street. Y is absolute outside the local room frame. The raw road ray stays in `site.frontage`. A proposed door has a separate ray to its first street in `entry.ray_xyz`. `door_xz_m` lies at the center of the 300 mm wall. `landing_xz_m` gives the center of any level run at the wall. With no level run, it is the outside face. The three other centerline checks in `returns` record the road or the reason it was rejected. They grant no entrance.

`SiteFrames().resolve(osm_id, width=..., depth=..., upper_rise=...)` rechecks each changed size against the indexed terrain, real source polygon, neighbors, signals and roads. Omit either dimension to keep the measured fit. The width and depth may only shrink. The frontage center stays fixed. Pass only `depth` or its equal `level_depth_m` to the street floor. Keep `total_depth_m` for the possible elevated continuation. Of 200 surveyed proposals, 198 fit this frame convention. All 140 intended public approaches have frames, including two requiring custom steps. Of 26 shortened street levels, 25 could extend behind the upper floor with 4.20 m rise, a 300 mm slab and 80 mm terrain clearance. Way/236488187 needs at least 5.14 m. These measurements omit supporting structure and headroom in occupied rooms.

The [held-out snapshot](cary_frames.json) keeps all 20 Cary proposals separate from the game. The Python standard library reader checks the survey, generation inputs, actual ground scene, record digest, group membership, placement and wall projections. Eighteen have shared-edge warnings. The 42 directional records list each exact shared segment of at least 2 m with its mapped owner, edge numbers and local endpoints. Each projected interval reports its overlap and signed outward gaps at both ends at street depth and at the possible upper depth. A null interval has no overlap along that face. The records do not replace actual mesh checks or a legal boundary survey. No plan, activation, route or production count is issued by this step.

```sh
python -S -m tools.architecture.puas.site_frame
python -S -c 'from tools.architecture.puas.site_frame import load_cary; print(load_cary()["way/225102302"]["returns"])'
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m tools.architecture.puas.site_frame --replay
uv run --python 3.13 --with-requirements tools/geo/requirements.txt python -m unittest tools.architecture.puas.test_site_frame -v
```

Use `--write` only to regenerate the documentary snapshot after a reviewed change. Twelve [frame tests](../../../tools/architecture/puas/test_site_frame.py) passed, including four independent of GIS. Tests cover input changes, replaced projections, a fabricated plan ID, missing addresses, translated or reversed frames, resized approaches and exact replay.

**Open exceptions.** Both are proposed closed buildings. Way/225102315 widens behind its narrow mouth. A separate study on edge 3 fits 3.15 × 24.29 m at a setback of 3.70 m, centered on the edge, with 188 mm minimum clearance and terrain from 13.576 to 14.794 m. Preserve a recessed forecourt. On relation/11269673, an inward offset of 175 mm around the outer and inner edges preserves one courtyard and 4,340.71 m² of usable plan. The terrain runs from 13.752 to 17.763 m. Step foundations around the inner returns. Both alternatives stayed inside the source and survey with continuous support and no mapped obstacle or street intersection. Neither has an issued frame. Retain the original identities and categories for bespoke work.

## Additional placement studies

The [Millrace steel hall and two shorter plans](market/README.md) test three spans on a single East Main site. [Moss Tea & Grocery](corner/README.md) tests a clipped corner and a deep site with a separate service door on North 19th. The [North 19th Music Society](hall/README.md) tests a double-height assembly room and enclosed gallery across the fall toward East Franklin. [Bellamy House](row/README.md) tests a side-hall house and domestic alterations room on East Franklin. The [first-pilot shops](downtown/Shops.md) include the adjoining counter shops and both installed corner stores. All private prototypes use a fresh copy of the Godot project, the surveyed streets and a separate navigation bake. They have no production credit.

## East Main asphalt

The former [curb](streets/asphalt_before_kerb.jpg) and [lane](streets/asphalt_before_lane.jpg) views show a long fissure repeating across traffic. Compare the revised [curb](streets/asphalt_kerb.jpg), [lane](streets/asphalt_lane.jpg) and [East district drain](streets/asphalt_east_drain.jpg) with [Checkpoint B paving](../../Environment/Photoreal/Woodlands/Pass/after/road_03.jpg) and the [General Store approach](../Benchmark/01_approved_street_approach.webp).

The [street finish](../../../scripts/world/puas/streets.gd) uses [ambientCG Asphalt025C](../../../assets/materials/CREDITS.md) at 2 m with [Poly Haven Asphalt 02](../../../assets/terrain/cove/CREDITS.md) at 3 m. Both are CC0. The first trial showed repeated pale spots. The [shader](../../../scripts/world/puas/streets.gdshader) reduces contrast in the normalized scan and brings the older fractured surface through in patches and at gutters. Color, OpenGL normals, occlusion and roughness share the wear mask. Paint stays on the surveyed geometry.

Godot 4.7.2 Forward+ daylight ground inspection at 1280 × 720 and 67° used the [same cameras](../../../scripts/world/puas/streets_check.gd) in both passes. The lane held at 360 draws and the curb went from 405 to 406. All 676,724 downtown contact rays and 21,900 sampled East rays hit. The terrain and navigation files stayed unchanged. Full street traversal, adverse lighting and frame timing remain open.
