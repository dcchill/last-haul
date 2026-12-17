# Quarantine War field records

For authors, start with the [Quarantine War canon](Last_Haul_Quarantine_War_Canon.md), [timeline](Last_Haul_Master_Timeline.md) and [dictionary](Last_Haul_Lore_Dictionary.md). See [JCC and Redline](JCC_AND_REDLINE.md), [One Nation](ONE_NATION.md), [197 decisions](JCC_DECISIONS.md) and the [change log, checks and outstanding work](JCC_INTEGRATION.md). The coverage and timings below document the original field-record release.

At the Woodlands family desk, the official count includes everyone who registered. The volunteer who kept the yellow mittens remembers which names nobody called. The route continues at the farm, where a letter can still travel in a jar crate.

Press **F** at a marked desk, cart or notice to copy its papers and recordings. **F5 → Field Guide → Records** reopens the copies. Use the arrows or mouse to choose a record, Page Up and Page Down or the wheel to scroll, **− / +** for text size and **Enter** to replay or stop audio. Stowing the tablet stops playback. See the [family notice](captures/reader_note.jpg), [Last Transmission](captures/reader.jpg) and [FIELD OS guide](../FieldOS/README.md).

## Coverage

| Area | Sites and story | Documents | Signs | Scripts with voice | Studio views |
|---|---|---:|---:|---:|---|
| Woodlands | Family registration, a stranded clinic delivery, conflicting relay orders and a farm kitchen | 8 | 4 | 5 | [Valley](captures/studio_woodlands.jpg) |
| Blackwater Everglades | A school visit, disputed EDEN records, a nursery survey and the marina's unreliable list of casualties | 8 | 4 | 5 | [Coast](captures/studio_everglades.jpg) |
| Whiteout | A delayed linen shipment, shared winter clothes, a partial seizure and the bearings that did arrive | 8 | 4 | 4 | [Borealis](captures/studio_whiteout.jpg) |
| Bunker | A repaired receiver, rail stock reused in the laundry and the owner of a quilt pocket | 6 | 3 | 4 | [Hub](captures/studio_bunker.jpg) |
| **Available in play** | **15 sites** | **30** | **15** | **18** | |
| Shipping Terminal, frozen | Dispatch, customs warehouse and gate. The fate of two consignments | 6 | 3 | 3 | [Terminal](captures/studio_terminal.jpg) |

The [evidence matrix](EVIDENCE_MATRIX.md) maps individual clues to scenes, sources, dates and competing accounts. It also records untouched areas, frozen maps and reuse suggestions for Cold Line and Sunline. No new destination was enabled. The [raid roster](../../scripts/raid/raid.gd) keeps Woodlands open for exploration without extraction. The review loads Terminal directly. Its records are inaccessible in normal play.

The [assembly manifest](../../assets/lore/props/manifest.json) counts 15 playable meshes with 61 component placements under 49 distinct names. Three frozen meshes add 12 placements, seven with names unique to Terminal. The parts are built together to share a surface and a print atlas. The standalone asset count falls below the proposed 35–60 variants. Each site has two physical paper faces, one main sign and a receiver. There are 159,232 highest-detail triangles across all playable areas and another 30,542 in Terminal. Each mesh uses native levels of detail, a 62 m visibility limit and a compressed 1024² atlas with shared grain and patina. Individual fittings, print stock and furniture can be reused in the [generator](../../tools/lore/props/fittings.py).

**Audio** includes 21 local English Vorbis recordings and zero text-only tracks. All voices are synthetic, made with Windows David and Zira. Check [source and rights](../../assets/lore/radio/CREDITS.md) before publication. Commercial clearance for the rendered voices remains unverified. The project supplies the fonts and wear materials. The [art credits and rebuild guide](../../assets/lore/props/CREDITS.md) document the five visual identities and original geometry.

## How it works

- The [placements](../../scripts/lore/sites.gd) use existing buildings and valley landmarks. [Fieldwork](../../scripts/lore/fieldwork.gd) installs the props and solid footprints before raid navigation, then connects the listener and inventory screen. The geometry cache version changed to invalidate the old footprints. The [bunker](../../scripts/world/bunker_hub.gd) uses the same stations.
- [Inspect](../../scripts/lore/field_station.gd) takes a [digital copy](../../scripts/lore/evidence.gd). The profile stores unique IDs in `tablet.evidence` immediately, including during a raid. Copies survive a loss and use no pack or Intelligence slots. Failure to save rolls back the new IDs. Older profiles start empty. The [reader](../../scripts/field_os/evidence_reader.gd) groups copies by location and links only discovered entries. Small world print has a full-size text equivalent here.
- A single [receiver](../../scripts/lore/receiver.gd) starts public tier-zero audio within 6 m and line of sight. It attenuates out to 10 m. A site plays automatically at most once per visit. Copied historical loops stay quiet across visits. The player initiates private playback. Radio volume and subtitle settings apply, and live FIELD traffic, damage, firing and leaving the scene interrupt the recording.
- Use edition 1.1 for contemporary command identities. A registration is no guarantee of evacuation, and the marina's equipment book cannot establish deaths. The Last Transmission preserves its canonical words. Repeated copies leave Washington's fate unresolved. The old ten-record Whiteout archive retains its extraction rules and later revelation. The ordinary reader provides no shortcut to that information, Redline's client or a definitive explanation for HELIX.

## In-engine review

These are Godot gameplay views with the regular player, environment and HUD. The reader examples above use a seeded review profile on the bunker tablet. The studio sheets isolate the objects for surface inspection.

| Site | Approach | At reading distance |
|---|---|---|
| Woodlands · Quarantine Zone | [Before](captures/before_intake_approach.jpg) · [Day](captures/after_intake_approach.jpg) · [Dusk](captures/dusk_intake_approach.jpg) | [Family services](captures/after_intake_close.jpg) |
| Industrial Sawmill | [Before](captures/before_mill_approach.jpg) · [After](captures/after_mill_approach.jpg) | [Filter cart](captures/after_mill_close.jpg) |
| Relay Station | [Approach](captures/after_relay_approach.jpg) | [Order 14](captures/after_relay_close.jpg) |
| Cove Farm | [Approach](captures/after_farm_approach.jpg) | [Jar returns](captures/after_farm_close.jpg) · [Dusk](captures/dusk_farm_close.jpg) |
| Everglades · Visitor center | [Approach](captures/after_visitor_approach.jpg) | [Egret count](captures/after_visitor_close.jpg) |
| EDEN headquarters | [Approach](captures/after_headquarters_approach.jpg) | [Files](captures/after_headquarters_close.jpg) |
| Conservatory | [Approach](captures/after_conservatory_approach.jpg) | [Nursery](captures/after_conservatory_close.jpg) |
| Marina | [Approach](captures/after_marina_approach.jpg) | [Returned vests](captures/after_marina_close.jpg) |
| Whiteout · G04 | [Approach](captures/after_cable_approach.jpg) | [Cable car](captures/after_cable_close.jpg) |
| F01 | [Approach](captures/after_housing_approach.jpg) | [Drying rail](captures/after_housing_close.jpg) |
| C02 | [Approach](captures/after_research_approach.jpg) | [Transfer case](captures/after_research_close.jpg) |
| H01 | [Approach](captures/after_plant_approach.jpg) | [Plant stores](captures/after_plant_close.jpg) |
| Bunker · Operations | [Approach](captures/after_operations_approach.jpg) | [Continuity copy](captures/after_operations_close.jpg) |
| Garage | [Approach](captures/after_garage_approach.jpg) | [Lot six](captures/after_garage_close.jpg) |
| Living quarters | [Approach](captures/after_quarters_approach.jpg) | [Quilt](captures/after_quarters_close.jpg) |
| Frozen Terminal · Freight Station B | [Approach](captures/after_dispatch_approach.jpg) | [Dispatch](captures/after_dispatch_close.jpg) |
| Customs Warehouse A | [Approach](captures/after_freight_approach.jpg) | [Freight](captures/after_freight_close.jpg) |
| Customs Gate | [Approach](captures/after_platform_approach.jpg) | [Boot repair](captures/after_platform_close.jpg) |

The mittens, cargo straps, vests and laundry provide silhouettes at approach distance. Several sites share the same receiver and desk construction. The largest lettering holds up better than body copy in dim rooms. The farm sign and housing textiles received a further studio pass after daytime captures. Breath particles in Whiteout and a live encounter at the visitor center obscure parts of some frames. Moving the lectern away from a partition, rotating the marina rack and shifting the nursery trolley and bunker desk cleared failed focus or overlap checks.

## Checks and limits

Run from the repository root with Godot 4.7.2 and imported assets. The [gameplay review](../../tools/lore/review.gd) uses a disposable profile and writes captures to `.tmp/lore_review`. Pass one map key in place of `all` for shorter runs. Add `quick` for three samples per view, `paired` for an additional hidden-mesh measurement, or `woodlands dusk mix` to capture the gameplay audio bus.

```powershell
python tools/lore/validate_evidence.py --self-test
python tools/assets/check_catalog.py
$engine = '.\Godot_v4.7.2-stable_win64_console.exe'
& $engine --headless --path . --script res://tests/check_compile.gd
& $engine --headless --path . --script res://tools/lore/props/review.gd
$previous = $env:LH_SUITES
try {
    $env:LH_SUITES = 'fieldwork,evidence_reader,field_os,ui_overhaul,profile,profile_migration,audio,bunker_hub'
    & $engine --headless --path . res://tests/test_runner.tscn
    $env:LH_SUITES = 'map_availability,everglades,terminal'
    & $engine --headless --path . res://tests/test_runner.tscn
} finally {
    $env:LH_SUITES = $previous
}
& $engine --headless --path . res://tests/field_radio.tscn
& $engine --path . --resolution 1280x720 --disable-vsync --audio-driver Dummy res://tools/lore/review.tscn -- all
```

- 491 scripts compiled. The catalogue passed its checks and rejected ten invalid test cases. Asset audit had 12 existing warnings and zero errors. All 18 assemblies passed the resource review. All 21 recordings decoded and imported. The 36 art files, 21 audio files and 47 captures had distinct content hashes. All 190 local links in the changed guides and credits resolved.
- 1,601 checks passed across the eight listed suites. The two new suites also passed 285 checks in isolation. The separate FIELD radio run passed 24 checks. The combined run reported resource cleanup warnings on exit. The isolated new suites exited cleanly.
- Across the latest individual map runs, all 18 sites passed floor, clearance, focus, interaction, reading, first-track replay/stop and return-to-control checks. Save reload restored 13 Woodlands, 13 Everglades, 12 Whiteout, 10 bunker and 9 Terminal IDs. The review positions the player near each site, moves forward briefly and aims from reading distance. It does not walk every route, drive vehicles or play an entire deployment through extraction.
- The Woodlands intake recording was audible with ambient wind in the captured gameplay mix. Review used the dummy output driver. Physical speakers, listening to every line and a packaged distribution remain untested.
- Before integration, the wider map tests reported a Woodlands deployment timeout and zero of ten expected Everglades scavenger bodies. Navigation precision and edge warnings also existed. The bunker renderer reported exhausted shader instance allocations and texture cleanup warnings in earlier and revised captures. Shared rendering limits and encounter settings were left alone.

### Map regression checks

**Final results** were 1,204 checks passed in the normal native run and 1,214 passed with `LH_LEGACY_SCAVS=1` for the map suites. The latter ran against the original physical spawn assertions. Both passed the deployment, crossing, swimming and extraction route checks. Neither emitted the earlier Woodlands timeout.

One intermediate run failed 11 of 1,184 checks. Nine failures concerned three crossings. The remaining two compared nearby physical scavengers to the full population. An isolated run with the new sites showed four distant Everglades fords missing from an early navigation update. They became usable on the following update. The [coast readiness check](../../scripts/world/zone_everglades.gd) now samples each nonempty tile before the raid indexes routes. The subsequent probe reached all 14 crossings at deployment and on both later checks. These checks can add load time when the western tiles finish late.

The native [scavenger director](../../scripts/ai/scav/scav_director.gd) registered ten characters each in Everglades and Terminal. Only zero and one respectively had a physical body near the insertion. The [Everglades](../../tests/test_everglades.gd) and [Terminal](../../tests/test_terminal.gd) tests now count simulation records when the director is active, following the [raid suite](../../tests/test_raid.gd). They also verify the navigation position of every registered character and retain checks on physical bodies. The original population thresholds still apply.

### Performance observations

Intel Iris Xe, Vulkan Forward+, 1280 × 720, VSync off. Daytime approach measurements used 12 warm-up frames followed by 30 timed frames. Counters are whole-frame totals. Setup includes map construction and any navigation work. Texture memory includes previously visited screens.

| Approach | Mean frame ms | Draws | Objects | Textures MiB |
|---|---:|---:|---:|---:|
| Family desk before | 169.48 | 2,703 | 2,996 | 383.5 |
| Family desk after | 441.30 | 2,723 | 3,190 | 387.0 |
| Mill before | 52.06 | 554 | 627 | 386.5 |
| Mill after opening the tablet at intake | 30.10 | 557 | 630 | 440.5 |

| Stage | Setup seconds before → after | Nodes before → after |
|---|---:|---:|
| Woodlands | 36.42 → 72.91 | 16,255 → 16,289 |
| Everglades | 101.39 → 23.31 | 18,725 → 18,759 |
| Whiteout | 112.64 → 94.77 | 45,293 → 45,327 |
| Terminal | 13.48 → 9.20 | 6,936 → 6,963 |
| Bunker | No clean baseline → 20.14 | 10,053 after |

The first Woodlands frame and load times warrant another run on an idle machine. Memory pressure, changing scene activity and cache state made these timings unstable. The dusk repeat loaded in 47.89 s and measured 162.98 ms at intake. A same-session check in bunker quarters with the mesh visible then hidden counted 1,060 → 1,059 draws, 1,099 → 1,098 objects and 868.8 MiB both ways. That short check isolates the visible surface only. It cannot establish a frame budget for a full raid.

## Adding a record

1. Choose an existing site or add a floor position and reading direction in [sites.gd](../../scripts/lore/sites.gd). Use a valley landmark offset in Woodlands. Keep paths, doors, loot, exits and existing interaction targets clear. Invalidate affected navigation caches if the footprint changes.
2. Add a permanent `qw_` ID to [evidence.json](../../data/lore/evidence.json). Copy the fields of a comparable entry. Check date, issuing source, owner, event, status, public visibility and tier against the [timeline](Last_Haul_Master_Timeline.md) and [dictionary](Last_Haul_Lore_Dictionary.md). Keep author conclusions in the matrix. A higher tier prevents ambient playback. It does **not** gate inspection, so leave protected revelations in their progression system.
3. Each assembly expects two `document` rows in print order with mode `copy`. Rebuild the affected artwork after changing the text, using the [prop instructions](../../assets/lore/props/CREDITS.md). Give each site at least one `radio` row in `archive` or `current` mode. Its body is the transcript. Follow the [audio instructions](../../assets/lore/radio/CREDITS.md) to create the matching `<id>.ogg` and import it.
4. Link related IDs and update the matrix. Recheck the validator, both distances in the actual map, readable text, receiver priority, save reload and the asset credits. Keep shipped IDs stable for returning players.
