# Last Haul — Prop Production Catalog

Companion backlog for the Codex Automated Prop Production Pipeline goal.

## Production instructions

- Treat the current repository art bible, approved assets, materials, and Godot conventions as authoritative. Target the established low-poly geometry with realistic materials and lighting; do not introduce a new style.
- Inventory existing assets first. Reuse or extend equivalents instead of duplicating them.
- Use local ComfyUI → TRELLIS → Blender for suitable assets; prefer procedural Blender geometry for precise hard-surface or architectural pieces when appropriate.
- Variant targets include the base asset. They are not a requirement to create separate meshes: use shared geometry, materials, interchangeable components, damage states, and reusable compositions.
- For clusters and arrangements, reuse constituent props wherever possible. Keep standalone loot and environmental dressing distinct according to existing gameplay interfaces.
- Validate scale, silhouette, materials, geometry, collision, pivots, performance, and visual consistency in Godot.
- Run the proof of concept below first and stop before bulk production for developer visual approval. After approval, process batches of 10–15 families, checkpoint progress, and quarantine failures after the retry limit in the main goal.
- Do not overwrite approved assets or change production map floorplans. Use the main goal for implementation and acceptance criteria.
- All catalog entries are proposed; existing repository coverage has not yet been audited. Maintain actual progress in the persistent production manifest, keyed by the IDs below.

## Scope and production order

- Base families: 150 across 10 categories.
- Variant targets (including base assets): 463.
- Maximum variants per family: 4.

| Order | Category | Priority | Families | Target variants |
|---:|---|---|---:|---:|
| 1 | Architectural details | Critical | 15 | 50 |
| 2 | Industrial infrastructure | Critical | 15 | 45 |
| 3 | Environmental storytelling | Critical | 15 | 47 |
| 4 | Small environmental clutter | High | 15 | 55 |
| 5 | Destruction and deterioration | High | 15 | 51 |
| 6 | Medical and biological research | High | 15 | 42 |
| 7 | Shipping and logistics | Normal | 15 | 44 |
| 8 | Office and corporate equipment | Normal | 15 | 42 |
| 9 | Survivor and settlement equipment | Normal | 15 | 43 |
| 10 | Rural and outdoor equipment | Normal | 15 | 44 |

## Proof of concept — first 10 families

These entries are already included in the catalog below; do not count them twice.

| ID | Asset | Target variants |
|---|---|---:|
| IND-03 | Electrical distribution cabinet | 4 |
| ARC-15 | Wall ventilation grille | 4 |
| IND-01 | Industrial water pump | 3 |
| ENV-01 | Abandoned suitcase | 3 |
| OFF-01 | Commercial photocopier | 2 |
| MED-02 | Laboratory centrifuge | 2 |
| LOG-03 | Industrial pallet jack | 3 |
| OUT-04 | Portable water pump | 2 |
| SUR-01 | Improvised workbench | 3 |
| CLT-03 | Hand tool assortment | 4 |

## Full asset backlog

### Architectural details (Critical)

| ID | Asset | Target variants |
|---|---|---:|
| ARC-01 | Exposed ceiling framework | 4 |
| ARC-02 | Suspended ceiling panel | 4 |
| ARC-03 | Wall access hatch | 3 |
| ARC-04 | Structural column cladding | 3 |
| ARC-05 | Wall protection railing | 3 |
| ARC-06 | Floor drainage channel | 4 |
| ARC-07 | Expansion joint cover | 2 |
| ARC-08 | Decorative wall panel | 4 |
| ARC-09 | Recessed lighting fixture | 3 |
| ARC-10 | Protective corner guard | 3 |
| ARC-11 | Service window | 3 |
| ARC-12 | Security shutter | 3 |
| ARC-13 | Industrial floor hatch | 3 |
| ARC-14 | Ceiling cable bundle | 4 |
| ARC-15 | Wall ventilation grille | 4 |

### Industrial infrastructure (Critical)

| ID | Asset | Target variants |
|---|---|---:|
| IND-01 | Industrial water pump | 3 |
| IND-02 | Pressure tank | 3 |
| IND-03 | Electrical distribution cabinet | 4 |
| IND-04 | Industrial transformer | 2 |
| IND-05 | Ventilation unit | 3 |
| IND-06 | Hydraulic power unit | 2 |
| IND-07 | Industrial air compressor | 3 |
| IND-08 | Backup generator | 3 |
| IND-09 | Industrial pipe manifold | 4 |
| IND-10 | Cable management tray | 4 |
| IND-11 | Mechanical control console | 3 |
| IND-12 | Industrial filtration unit | 2 |
| IND-13 | Wall-mounted valve assembly | 4 |
| IND-14 | Industrial cooling tower | 2 |
| IND-15 | Fuel transfer station | 3 |

### Environmental storytelling (Critical)

| ID | Asset | Target variants |
|---|---|---:|
| ENV-01 | Abandoned suitcase | 3 |
| ENV-02 | Overturned backpack | 3 |
| ENV-03 | Scattered paperwork | 4 |
| ENV-04 | Employee personal belongings | 4 |
| ENV-05 | Broken family picture frame | 3 |
| ENV-06 | Improvised sleeping area | 3 |
| ENV-07 | Burned document pile | 2 |
| ENV-08 | Emergency supply cache | 3 |
| ENV-09 | Abandoned evacuation cart | 2 |
| ENV-10 | Overturned workstation | 3 |
| ENV-11 | Improvised barricade | 4 |
| ENV-12 | Discarded protective clothing | 3 |
| ENV-13 | Makeshift memorial | 3 |
| ENV-14 | Spilled medical supplies | 3 |
| ENV-15 | Abandoned meal arrangement | 4 |

### Small environmental clutter (High)

| ID | Asset | Target variants |
|---|---|---:|
| CLT-01 | Cleaning chemical bottles | 4 |
| CLT-02 | Electrical component assortment | 4 |
| CLT-03 | Hand tool assortment | 4 |
| CLT-04 | Coffee cup and mug set | 4 |
| CLT-05 | Empty food packaging | 4 |
| CLT-06 | Adhesive tape rolls | 3 |
| CLT-07 | Small hardware containers | 4 |
| CLT-08 | Maintenance clipboard | 3 |
| CLT-09 | Battery assortment | 4 |
| CLT-10 | Lubricant containers | 3 |
| CLT-11 | Cable spool | 3 |
| CLT-12 | Personal electronics | 4 |
| CLT-13 | Cleaning equipment cluster | 3 |
| CLT-14 | Disposable protective equipment | 4 |
| CLT-15 | Discarded beverage containers | 4 |

### Destruction and deterioration (High)

| ID | Asset | Target variants |
|---|---|---:|
| DST-01 | Broken concrete slab | 4 |
| DST-02 | Exposed rebar cluster | 4 |
| DST-03 | Collapsed ceiling assembly | 4 |
| DST-04 | Damaged ventilation duct | 3 |
| DST-05 | Ruptured pipe assembly | 3 |
| DST-06 | Broken glass cluster | 4 |
| DST-07 | Collapsed shelving unit | 3 |
| DST-08 | Hanging electrical wiring | 4 |
| DST-09 | Burned furniture cluster | 3 |
| DST-10 | Damaged wall panel | 4 |
| DST-11 | Broken light fixture | 3 |
| DST-12 | Mixed construction debris | 4 |
| DST-13 | Bent metal railing | 3 |
| DST-14 | Partially collapsed staircase | 2 |
| DST-15 | Damaged insulation cluster | 3 |

### Medical and biological research (High)

| ID | Asset | Target variants |
|---|---|---:|
| MED-01 | Biological safety cabinet | 3 |
| MED-02 | Laboratory centrifuge | 2 |
| MED-03 | Sample storage freezer | 3 |
| MED-04 | Specimen transport case | 3 |
| MED-05 | Portable decontamination station | 2 |
| MED-06 | Patient monitoring cart | 3 |
| MED-07 | Surgical instrument trolley | 3 |
| MED-08 | Medical isolation chamber | 2 |
| MED-09 | Laboratory chemical cabinet | 3 |
| MED-10 | Hazardous waste container | 4 |
| MED-11 | Medical oxygen station | 3 |
| MED-12 | Experimental incubation unit | 2 |
| MED-13 | Research specimen rack | 4 |
| MED-14 | Emergency eyewash station | 2 |
| MED-15 | Portable quarantine partition | 3 |

### Shipping and logistics (Normal)

| ID | Asset | Target variants |
|---|---|---:|
| LOG-01 | Cargo weighing platform | 2 |
| LOG-02 | Container locking mechanism | 3 |
| LOG-03 | Industrial pallet jack | 3 |
| LOG-04 | Cargo restraint assembly | 4 |
| LOG-05 | Collapsible cargo cage | 3 |
| LOG-06 | Refrigerated cargo unit | 2 |
| LOG-07 | Warehouse packing station | 3 |
| LOG-08 | Plastic shipping tote | 4 |
| LOG-09 | Loading dock control station | 2 |
| LOG-10 | Cargo inspection table | 3 |
| LOG-11 | Heavy-duty shipping reel | 4 |
| LOG-12 | Industrial rolling staircase | 3 |
| LOG-13 | Damaged cargo stack | 4 |
| LOG-14 | Portable loading ramp | 2 |
| LOG-15 | Shipping container ventilation unit | 2 |

### Office and corporate equipment (Normal)

| ID | Asset | Target variants |
|---|---|---:|
| OFF-01 | Commercial photocopier | 2 |
| OFF-02 | Modular office cubicle | 4 |
| OFF-03 | Conference room AV cart | 2 |
| OFF-04 | Employee locker bank | 4 |
| OFF-05 | Water dispenser | 2 |
| OFF-06 | Document shredder | 2 |
| OFF-07 | Reception security desk | 3 |
| OFF-08 | Rolling filing cabinet | 3 |
| OFF-09 | Corporate display pedestal | 3 |
| OFF-10 | Electronic directory kiosk | 2 |
| OFF-11 | Network equipment rack | 4 |
| OFF-12 | Breakroom kitchenette | 3 |
| OFF-13 | Office telephone | 3 |
| OFF-14 | Mail sorting station | 2 |
| OFF-15 | Mobile whiteboard | 3 |

### Survivor and settlement equipment (Normal)

| ID | Asset | Target variants |
|---|---|---:|
| SUR-01 | Improvised workbench | 3 |
| SUR-02 | Scrap metal storage cabinet | 3 |
| SUR-03 | Makeshift cooking station | 3 |
| SUR-04 | Ammunition reloading bench | 3 |
| SUR-05 | Improvised medical station | 3 |
| SUR-06 | Weapon maintenance table | 3 |
| SUR-07 | Water purification station | 3 |
| SUR-08 | Salvaged mattress and bed frame | 3 |
| SUR-09 | Handmade weapon rack | 3 |
| SUR-10 | Salvaged entertainment center | 2 |
| SUR-11 | Improvised hydroponics unit | 3 |
| SUR-12 | Equipment drying rack | 2 |
| SUR-13 | Salvaged refrigerator | 3 |
| SUR-14 | Handmade display shelving | 3 |
| SUR-15 | Improvised radio station | 3 |

### Rural and outdoor equipment (Normal)

| ID | Asset | Target variants |
|---|---|---:|
| OUT-01 | Fiberglass fishing boat | 3 |
| OUT-02 | Outboard motor | 3 |
| OUT-03 | Fishing equipment rack | 3 |
| OUT-04 | Portable water pump | 2 |
| OUT-05 | Weathered dock ladder | 3 |
| OUT-06 | Floating dock section | 4 |
| OUT-07 | Outdoor utility cabinet | 3 |
| OUT-08 | Rainwater collection barrel | 3 |
| OUT-09 | Small utility trailer | 3 |
| OUT-10 | Flood monitoring station | 2 |
| OUT-11 | Septic tank access cover | 2 |
| OUT-12 | Camping equipment cluster | 4 |
| OUT-13 | Abandoned wildlife observation stand | 2 |
| OUT-14 | Marine fuel tank | 3 |
| OUT-15 | Fishing net and rope bundle | 4 |

## Environmental composition prefabs

Create these from accepted assets after the base catalog and modular variants are ready. These are additional composition deliverables, not extra base prop families.

- Industrial maintenance corner
- Abandoned employee workstation
- Emergency evacuation checkpoint
- Contaminated research station
- Looted storage area
- Shipping inspection station
- Survivor sleeping area
- Improvised workshop
- Flooded utility room
- Damaged corridor section

## Manifest requirements

Track each stable asset ID, existing equivalent, priority, intended map usage, generation method, reference images, prompt and seed where applicable, current stage, source and final paths, polygon and texture metrics, variants, validation evidence, retry count, and approval status. Do not mark untested assets as approved.
