# Eidolon props: audit and plan

Source list: `../Eidolon Headquarters Map/Eidolon Map Props - Props.csv` (110 rows). Catalog and system details: [modular_props.md](../../modular_props.md).

Method: read from the registry, builders, `tools/props/baseline.json` and the Eidolon room specs. The existing models were not re-reviewed visually one by one.

## What already exists

- 200 catalog props (`data/props.json`), 78 of them named in the Eidolon specs and dressing.
- 262 Blender-built GLBs in `assets/props` (some outside the catalog). 237 are indexed in `data/prop_models.json`, with 64 to 3,956 triangles, median 676. Waves 7 and 8 of that revamp are the camp and exterior or industrial sets.
- Variants come from geometry operations (`PropVariants`: dent, rust, burn, topple and so on).
- Materials: `Mats` keys, no UVs, triplanar textures at 512 px (two at 256 px).
- Typical sizes (W × H × D, m): desk 1.40 × 0.77 × 0.70, filing cabinet 0.47 × 1.32 × 0.64, lockers (3) 1.28 × 1.84 × 0.51, metal shelving 1.94 × 2.00 × 0.60, server rack 0.62 × 2.00 × 1.01, lab bench 2.40 × 1.60 × 0.90, medical cabinet 0.90 × 2.00 × 0.46.

## Gaps against the list

**Added in the wall fixtures batch:** signage (7), ventilation grilles (3), cable trays (4), fire extinguishers (powder, CO2, freestanding point), hose reel, eyewash, alarm call point, emergency equipment cabinet.

**Reuse as is:** office chairs (`chair`), conference and dining tables and chairs, reception desk, cubicle, lobby seating (`sofa`, `armchair`, `bench`), vending machine, kitchen counter, water cooler, wall clock, first-aid cabinet, security camera, trash bin, pallets, crates and boxes, junction and electrical boxes, ventilation duct and HVAC, ceiling and emergency lights, notice board, metal detector, guard desk and booth, boom gate, flag pole, forklift, hospital bed, gurney, IV stand, patient monitor, decontamination shower, generator, transformer, compressor, water pump, chemical tank, welding station, workbench, tool chest, shelving, pallet racking, weapon rack and cases, surveillance station, control console, server rack, military locker.

**Now covered by the modular families:** storage, chemical and weapons cabinets; refrigerated specimen cabinet; hazmat storage rack and locker; executive desk; credenza; examination table; sample transport cart; network cabinet; cooling unit; electrical panels; access and airlock control panels; analytical instrument and bio-sample analyzer (bench equipment); microscope and centrifuge (lab bench equipment).

**Overlap, by design:** the supply and filing cabinets, lockers, office desk, lab bench, medical cart, server rack and shelving have catalog equivalents. The modular ones add sizes, contents and five conditions. Maps still use the catalog ones; nothing was replaced.

**Added in the final batches:** fume hood, incubator, autoclave, environmental test chamber, specimen pods (2), isolation chamber, biological waste processor, refrigerated specimen drawer unit; wall monitor, presentation display, surveillance wall, status screens, visitor and exterior kiosks, corporate directory and floor guide, operator and quarantine observation consoles; queue barriers, turnstile, bollards, parking wheel stop, planters, waste and recycling bins, flag stand, logo sign, emblem plaque, wayfinding monument; microwave, badge printer, specimen cooler, pallet jacks, delivery trolley, transport and handling carts, mobile workstation, maintenance lift, parts washer, robotic arm and maintenance platform, reactor housing, coolant unit, cable management rack.

**Left to existing catalog props:** security checkpoint desk (`guard_desk`), equipment case (the case props), portable diagnostic machine (`diagnostic_terminal`, `patient_monitor`), cargo containers.

Every row of the CSV now has either a modular prop or a catalog prop assigned. That is a match by name and purpose; the requested variant counts were not checked row by row.

## Plan

| Phase | State |
|---|---|
| 1. Audit and standards | This page and the standards in `modular_props.md` |
| 2. Foundation families: cabinet, rack, bench, enclosure | Built, tested, 39 presets. Approved to continue |
| 3. Expansion, in batches | Built and tested: wall fixtures, chambers, displays, lobby and grounds, one-off machines. 109 presets in nine families |
| 4. Integration into Eidolon rooms (`tools/maps/eidolon/specs.gd`, then rebuild, map QA, traversal) | Not started. Checked only by spawning into loaded rooms; no map files changed. The room generator also needs to read each fixture's `mount` height |
| 5. Catalog | Kept in `modular_props.md` |
