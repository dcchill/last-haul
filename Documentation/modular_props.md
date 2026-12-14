# Modular props

> Use Woodlands quality for new assets. Preserve modular interfaces and verify realistic scale and surface response. See the [current art bible](ArtDirection/LAST_HAUL_ART_BIBLE.md).

109 props built from nine families of shared parts, each in five conditions, shut or open. Made for Eidolon Headquarters; usable on any map. They sit beside the 200-prop catalog ([props.md](props.md)) and do not replace it.

## Using one

A key in `data/modular_props.json` is an ordinary prop kind. Add a condition and `open` as variant ops:

| Kind | Result |
|---|---|
| `mod_cab_supply` | Clean, doors shut |
| `mod_cab_supply#damaged` | Sagging door, missing door, dropped shelf |
| `mod_cab_supply#abandoned,open` | Left behind, doors swung open |
| `mod_cab_supply#abandoned,topple` | Any `PropVariants` op still applies |

- **Decorative:** `MapProp`, or `zone.prop_at(kind, xf)`.
- **Searchable:** `MapContainer` with a label and loot table, or `zone.container(...)`. The same mesh serves both. A searched container swaps to its open build when it has doors or drawers.
- **Eidolon room specs:** `_a("mod_rack_wire#worn", x, z, yaw)` for scenery, `_w("mod_cab_hazmat", "W", 0.4, "Hazmat Locker", "medical_cabinet")` for a searchable piece.

The "Suggested search" column below is the `loot` entry in the data file. Nothing reads it at runtime: copy it into the `MapContainer`. Carts and any prop without doors or drawers keep their look after a search.

## Conditions

| Op | Structure | Surface |
|---|---|---|
| (none) | Shut, fully stocked | Clean |
| `worn` | One drawer slightly out, some stock gone | Light rust |
| `damaged` | Sagging and missing doors, dropped shelf or deck, buckled leg, knocked-over monitor, torn face plate, hanging wires | Rust, scorch, debris on the floor |
| `abandoned` | Doors and drawers left open, little stock, dead screens | Stains, paper on the floor |
| `contaminated` | One door ajar, growth climbing one side with a faint glow | Mould and stains |

Not every part reacts to every condition: a door effect needs a door. Fixtures react in their own way: a damaged sign hangs from one screw and loses letters, an abandoned vent has lost its cover, growth comes out of a contaminated vent, and an abandoned extinguisher bracket is empty.

## Parts

| File | Holds |
|---|---|
| `scripts/art/modular/mod_kit.gd` | Doors (solid, vented, glazed, mesh), drawers, handles (bar, knob, lever, keypad, recess), marks (label, hazard, cross, bio, status), feet (plinth, legs, casters, skids), shelf stock (binders, bottles, jars, boxes, bins, drums, parts, spools, masks, towels, cases, ammo), condition dressing, shading, palette folding |
| `mod_cabinet.gd` | Carcass, columns, shelves, drawer stacks, flat, capped or sloped tops |
| `mod_rack.gd` | Posts (angle, upright, wire), decks (steel, wire, plywood, grate), bays, backs (cross, panel, mesh) |
| `mod_bench.gd` | Frames (legs, panel, pedestal, pedestals, cupboard, cart, column), backs (splash, reagent shelf, pegboard, screen), tabletop equipment |
| `mod_enclosure.gd` | Shell, optional door, face modules (vent, units, switches, breakers, gauges, screen, keypad, keyboard, patch, fan, hazard, blank, gap), top fittings (conduit, fan, duct, antenna, cables) |
| `mod_fixture.gd` | Wall signs lettered from data (3 × 5 geometric font, header band, symbols and arrows, lightbox), grilles (louvre, mesh, hood), cable trays (ladder, wire, trunking, riser), extinguishers, fire point, hose reel, eyewash, call point |
| `mod_chamber.gd` | Fume hood, door-fronted appliances (glazed, vented or round pressure door, shelves, control strip, stand), specimen pods, walk-in isolation cell, waste processor |
| `mod_display.gd` | One framed monitor reused by wall screens, video walls, kiosks and operator consoles; lettered directory boards |
| `mod_campus.gd` | Queue barriers, turnstile, bollards, wheel stop, planters, bins, flag stand, and the company mark (logo sign, plaque, monument) |
| `mod_machine.gd` | Microwave, badge printer, specimen cooler, pallet jack, hand truck, flatbed carts, scissor lift, parts washer, robot arm and service platform, reactor housing, coolant skid, cable rack |
| `modular_props.gd` | Reads the data file and dispatches to a family |

## Adding a variation

Add an entry to `data/modular_props.json`; no code is needed unless you want a new part. Unset values come from the family defaults.

| Family | Parameters |
|---|---|
| All | `w`, `h`, `d`, `mat`, `mark`, `surface`, `pen` |
| cabinet | `columns`, `front` (door, vent, glass, mesh, drawers, open), `front_mat`, `inner_mat`, `drawers`, `shelves`, `contents` (`a+b` alternates), `handle`, `base`, `top` (flat, cap, slope), `top_mat`, `stripe`, `mark_column`, `wall` |
| rack | `bays`, `levels`, `post`, `deck`, `deck_mat`, `back`, `contents`, `first`, `headroom` |
| bench | `frame`, `top_mat`, `top_t`, `front_mat`, `drawers`, `tiers`, `back`, `under` (shelf), `items` (comma list: monitor, papers, tray, microscope, flasks, centrifuge, analyzer, sink, vise, tools, pad, pillow, binders, meal), `contents`, `shelf_goods`, `handle` |
| enclosure | `door` (none, door, glass, mesh, vent), `door_mat`, `face_mat`, `stack` (`module:weight`, bottom to top), `fitting`, `handle`, `base`, `door_lost`, `wall` |
| fixture | `type` (sign, grille, tray, extinguisher, fire_station, hose_reel, eyewash, callpoint), `mount`; signs: `lines`, `header`, `header_mat`, `symbol` (hazard, bio, cross, arrow_left, arrow_right), `plate_mat`, `ink`, `style` (lightbox); grilles: `style`; trays: `style`, `cables`, `vertical`, `lid_mat`; extinguishers: `agent` (co2) |
| chamber | `type` (hood, appliance, pod, cell, waste); appliance: `door` (glass, vent, solid, round), `stand`, `strip` (control band height), `shelves`, `contents`, `exhaust`, `door_lost` |
| display | `type` (screen, kiosk, directory, console), `columns`, `rows`, `feed` (first picture), `title`, `roof`, `header`, `lines`, `board`, `screens`, `wall`, `mount`, `flat` |
| campus | `type` (queue, turnstile, bollard, wheel_stop, planter, bins, flag, logo, monument), `posts`, `belt`, `count`, `radius`, `band`, `plant` (shrub, grass), `colors` (one bin per comma-separated material), `cloth`, `title`, `lines`, `wall`, `mount`, `flat` |
| machine | `type` (microwave, printer, cooler, pallet_jack, hand_truck, flatbed, lift, washer, robot, platform, reactor, coolant, cable_rack), `load`, `contents`, `lid_mat` |

A new sign is one entry: `{"family": "fixture", "name": "Server hall sign", "w": 0.6, "h": 0.3, "lines": ["SERVER HALL"]}`. Letters are A–Z, 0–9, space, `-`, `.` and `/`; text shrinks to fit the plate.

## Hanging wall pieces

A wall prop is placed by its bottom edge. Fixtures, wall displays and logo signs have a recommended height, `mount`, shown in the catalog. The Eidolon room generator ignores it and hangs every wall prop at 1.15 m, so for now place fixtures that belong higher or lower with an explicit `MapProp`.

Signs, vents (except the hood), trays, the call point and anything marked `flat` (wall screens, logo signs) have no collision. The microwave and badge printer are tabletop pieces: place them at counter height. A pod, kiosk or machine has no door, so searching it does not change its look. A damaged or abandoned horizontal tray droops and drops cables up to 0.45 m below its mounting edge.

A key must not contain `open` or `break` (the looted-model logic reads those as ops) and must not repeat a catalog key.

## Standards

- **Scale and frame:** metres. Origin on the floor, front facing +Z. Wall props have their back at z = 0 and their origin on the bottom edge. `h` is the working height; benches with a back structure, racks with top stock and enclosures with fittings rise above it.
- **Materials:** `Mats` keys only. Accents and surfaces under 260 vertices fold into the shared `palette` surface, tinted per vertex. No MeshKit mesh has UVs; textures are the shared 512 px triplanar set.
- **Shading:** facing, edge wear and floor dirt are painted into vertex colours, close to the Blender props. There is no ray-cast occlusion.
- **Collision:** boxes. Cabinets and enclosures are one box. The isolation chamber has walls with a way in when its door stands open. Racks and benches are posts, decks, stock and cupboards, so there are gaps to see and shoot through. Doors swung open have no collision.
- **Budgets (enforced by test):** at most 10 surfaces and 4,500 triangles in the heaviest condition, These are heavier than the catalog props (median 676 triangles), mostly because of shelf stock. Use racks and the lab bench in moderation.
- **LOD:** none. `Zone` already gives props a visibility range by size.
- **Determinism:** a key and condition always build the same mesh, and opening it leaves its contents in place.

## Catalog

Triangle counts span all ten condition and open builds.

### Wall fixtures and emergency equipment

| Key | Prop | W x H x D (m) | Tris | Surfaces, max | Suggested search | Placement |
|---|---|---|---|---|---|---|
| `mod_sign_restricted` | Restricted area sign | 0.60 × 0.42 × 0.01, wall | 480–884 | 3 | — | Stands on the floor |
| `mod_sign_biohazard` | Biohazard sign | 0.70 × 0.42 × 0.01, wall | 492–864 | 3 | — | Stands on the floor |
| `mod_sign_voltage` | High voltage sign | 0.55 × 0.30 × 0.01, wall | 227–613 | 2 | — | Stands on the floor |
| `mod_sign_decon` | Decontamination sign | 0.90 × 0.36 × 0.01, wall | 420–816 | 2 | — | Stands on the floor |
| `mod_sign_wayfinding` | Wayfinding board | 1.10 × 0.55 × 0.01, wall | 383–829 | 3 | — | Hang at 1.5 m |
| `mod_sign_room` | Room number plate | 0.30 × 0.14 × 0.01, wall | 148–502 | 2 | — | Hang at 1.5 m |
| `mod_sign_exit` | Lit exit sign | 0.55 × 0.20 × 0.10, wall | 153–499 | 3 | — | Hang at 2.3 m |
| `mod_vent_louvre` | Louvre vent | 0.60 × 0.40 × 0.04, wall | 108–648 | 3 | — | Hang at 2.4 m |
| `mod_vent_return` | Mesh return grille | 0.65 × 0.65 × 0.04, wall | 108–846 | 3 | — | Hang at 0.15 m |
| `mod_vent_hood` | Duct outlet hood | 0.95 × 0.55 × 0.28, wall | 220–802 | 3 | — | Hang at 2.2 m |
| `mod_tray_ladder` | Ladder cable tray, 2 m | 2.00 × 0.30 × 0.14, wall | 512–836 | 3 | — | Hang at 2.6 m |
| `mod_tray_wire` | Wire basket tray, 2 m | 2.00 × 0.20 × 0.20, wall | 556–874 | 3 | — | Hang at 2.5 m |
| `mod_tray_trunking` | Cable trunking, 2 m | 2.00 × 0.16 × 0.12, wall | 212–550 | 3 | — | Hang at 1.1 m |
| `mod_tray_riser` | Cable riser, 3 m | 0.35 × 3.00 × 0.14, wall | 560–898 | 3 | — | Stands on the floor |
| `mod_fire_powder` | Powder extinguisher on bracket | 0.24 × 0.72 × 0.20, wall | 122–650 | 3 | — | Hang at 0.75 m |
| `mod_fire_co2` | CO2 extinguisher on bracket | 0.24 × 0.72 × 0.20, wall | 112–668 | 3 | — | Hang at 0.75 m |
| `mod_fire_point` | Freestanding fire point | 0.70 × 1.40 × 0.34 | 516–996 | 5 | — | Stands on the floor |
| `mod_fire_hose` | Fire hose reel | 0.72 × 0.75 × 0.15, wall | 704–1264 | 3 | — | Hang at 0.8 m |
| `mod_fire_callpoint` | Fire alarm call point | 0.12 × 0.12 × 0.06, wall | 130–442 | 2 | — | Hang at 1.35 m |
| `mod_wall_eyewash` | Eyewash station | 0.42 × 0.72 × 0.40, wall | 438–750 | 4 | — | Hang at 0.75 m |

### Cabinets

| Key | Prop | W x H x D (m) | Tris | Surfaces, max | Suggested search | Placement |
|---|---|---|---|---|---|---|
| `mod_cab_supply` | Supply cabinet | 0.95 × 1.95 × 0.45 | 412–1282 | 4 | Supply Cabinet (`tool_cabinet`) | Stores, corridors, maintenance |
| `mod_cab_chemical` | Chemical cabinet | 1.05 × 1.65 × 0.45 | 849–1917 | 6 | Chemical Cabinet (`lab_bench`) | Labs, chemical stores |
| `mod_cab_medical` | Glazed medical cabinet | 0.90 × 1.85 × 0.40 | 1240–2098 | 6 | Medical Cabinet (`medical_cabinet`) | Medical, quarantine |
| `mod_cab_locker` | Employee lockers, three | 1.20 × 1.98 × 0.50 | 840–2246 | 6 | Staff Lockers (`locker`) | Changing rooms, security |
| `mod_cab_hazmat` | Hazmat suit locker | 0.75 × 2.00 × 0.55 | 580–1948 | 6 | Hazmat Locker (`medical_cabinet`) | Airlocks, quarantine |
| `mod_cab_filing` | Filing cabinets, pair | 0.96 × 1.35 × 0.62 | 952–2164 | 5 | Filing Drawers (`filing_drawer`) | Offices, archive |
| `mod_cab_credenza` | Office credenza | 1.80 × 0.72 × 0.45 | 732–1470 | 5 | Credenza (`office_desk`) | Boardroom, executive offices |
| `mod_cab_wall` | Wall cupboard | 1.00 × 0.60 × 0.30, wall | 552–1160 | 4 | Wall Cupboard (`bathroom_cabinet`) | Labs, kitchens, washrooms (hang at 1.3 m) |
| `mod_cab_specimen` | Specimen refrigerator | 1.30 × 1.95 × 0.70 | 1080–2130 | 9 | Specimen Refrigerator (`research_case`) | Biological research |
| `mod_cab_weapons` | Mesh-front armoury cabinet | 1.30 × 1.95 × 0.50 | 1168–2456 | 5 | Armoury Cabinet (`weapon_crate`) | Security armoury |
| `mod_cab_evidence` | Parts drawer bank | 1.40 × 1.05 × 0.55 | 1864–3706 | 6 | Parts Drawers (`tool_kit`) | Workshops |
| `mod_cab_emergency` | Emergency equipment cabinet | 0.80 × 0.80 × 0.28, wall | 864–1316 | 6 | Emergency Cabinet (`medical_cabinet`) | Corridors, labs (hang at 0.9 m) |

### Racks and shelving

| Key | Prop | W x H x D (m) | Tris | Surfaces, max | Suggested search | Placement |
|---|---|---|---|---|---|---|
| `mod_rack_light` | Slotted-angle shelving | 1.00 × 1.90 × 0.45 | 1564–2164 | 4 | — | Stores, mail room |
| `mod_rack_archive` | Archive stack, double bay | 2.00 × 2.20 × 0.40 | 3516–4344 | 4 | — | Archive, data library |
| `mod_rack_heavy` | Pallet racking | 2.80 × 2.80 × 0.90 | 2360–3320 | 6 | — | Depot, loading bay |
| `mod_rack_wire` | Sterile wire shelving | 1.20 × 1.75 × 0.50 | 1484–2148 | 5 | — | Labs, clean rooms |
| `mod_rack_hazmat` | Hazmat storage rack | 1.60 × 1.90 × 0.55 | 2276–3288 | 6 | — | Quarantine, chemical stores |
| `mod_rack_maint` | Maintenance stores | 2.40 × 2.00 × 0.60 | 2932–4036 | 8 | — | Maintenance |
| `mod_rack_security` | Security stores | 1.40 × 2.00 × 0.45 | 2076–3304 | 5 | — | Security cache |

### Desks, benches, tables and carts

| Key | Prop | W x H x D (m) | Tris | Surfaces, max | Suggested search | Placement |
|---|---|---|---|---|---|---|
| `mod_desk_office` | Office desk | 1.40 × 0.75 × 0.70 | 744–1386 | 4 | Desk Drawers (`office_desk`) | Offices |
| `mod_desk_workstation` | Screened workstation | 1.60 × 0.75 × 0.75 | 384–768 | 3 | — | Open-plan offices |
| `mod_desk_executive` | Executive desk | 2.20 × 0.77 × 1.00 | 1144–2268 | 6 | Executive Desk (`office_desk`) | Executive offices |
| `mod_bench_lab` | Laboratory bench | 2.40 × 0.92 × 0.80 | 2560–4456 | 9 | Lab Bench (`lab_bench`) | Labs |
| `mod_bench_sink` | Wash-up bench | 1.80 × 0.90 × 0.70 | 1696–2732 | 8 | Sink Cupboards (`lab_bench`) | Labs, medical |
| `mod_bench_analysis` | Instrument bench | 2.00 × 0.90 × 0.80 | 624–1436 | 9 | — | Analysis labs, prototype room |
| `mod_bench_maint` | Maintenance bench | 2.00 × 0.90 × 0.75 | 1636–2714 | 7 | Bench Drawers (`tool_cabinet`) | Workshops |
| `mod_table_cafeteria` | Canteen table | 1.80 × 0.75 × 0.80 | 480–1032 | 4 | — | Canteen |
| `mod_table_exam` | Examination table | 1.90 × 0.74 × 0.70 | 1176–2388 | 6 | Exam Table Cupboards (`medical_cabinet`) | Medical |
| `mod_cart_medical` | Medical cart | 0.80 × 0.92 × 0.55 | 616–1012 | 4 | Medical Cart (`medical_cabinet`) | Medical, corridors |
| `mod_cart_sample` | Sample transport cart | 0.95 × 0.95 × 0.60 | 1024–1376 | 4 | Sample Cart (`research_case`) | Research corridors |
| `mod_cart_workstation` | Mobile workstation | 0.90 × 0.95 × 0.60 | 808–1172 | 3 | Mobile Workstation (`electronics_case`) | Server rooms, labs |

### Electrical and electronic enclosures

| Key | Prop | W x H x D (m) | Tris | Surfaces, max | Suggested search | Placement |
|---|---|---|---|---|---|---|
| `mod_encl_server` | Server rack | 0.62 × 2.00 × 1.00 | 1552–2722 | 5 | Server Rack (`server_rack`) | Server rooms |
| `mod_encl_network` | Glazed network cabinet | 0.60 × 0.80 × 0.42, wall | 1472–1968 | 7 | Network Cabinet (`server_rack`) | Comms rooms (hang at 1.2 m) |
| `mod_encl_panel` | Wall breaker panel | 0.75 × 1.00 × 0.24, wall | 561–2035 | 6 | — | Plant rooms (hang at 0.9 m) |
| `mod_encl_switchgear` | Switchgear cabinet | 0.90 × 2.05 × 0.60 | 2097–2643 | 8 | — | Substructure power |
| `mod_encl_control` | Process control cabinet | 1.20 × 1.75 × 0.55 | 1728–2264 | 9 | Control Cabinet (`electronics_case`) | Control rooms, AI core |
| `mod_encl_cooling` | Cooling unit | 1.30 × 1.70 × 0.90 | 1028–1634 | 8 | — | Cooling room, server rooms |
| `mod_encl_comms` | Communications cabinet | 0.70 × 1.35 × 0.55 | 1260–1732 | 8 | Comms Cabinet (`electronics_case`) | Security operations |
| `mod_encl_junction` | Junction box | 0.36 × 0.45 × 0.16, wall | 517–1075 | 6 | — | Service runs (hang at 1.4 m) |
| `mod_encl_access` | Access control panel | 0.26 × 0.46 × 0.09, wall | 748–1048 | 7 | — | Beside locked doors (hang at 1.1 m) |
| `mod_encl_airlock` | Airlock control post | 0.50 × 1.30 × 0.30 | 1040–1372 | 7 | — | Quarantine airlocks |

### Containment and processing equipment

| Key | Prop | W x H x D (m) | Tris | Surfaces, max | Suggested search | Placement |
|---|---|---|---|---|---|---|
| `mod_chm_fumehood` | Chemical fume hood | 1.50 × 2.35 × 0.85 | 1253–2117 | 9 | Fume Hood Cupboards (`lab_bench`) | Labs |
| `mod_chm_incubator` | Culture incubator | 0.80 × 1.65 × 0.70 | 860–1424 | 9 | Incubator (`research_case`) | Biological research |
| `mod_chm_autoclave` | Autoclave | 0.95 × 1.55 × 0.85 | 1112–1666 | 9 | Autoclave (`lab_bench`) | Biological research, medical |
| `mod_chm_environment` | Environmental test chamber | 1.35 × 2.10 × 1.10 | 788–1593 | 7 | Test Chamber (`research_case`) | Prototype and test rooms |
| `mod_chm_analyzer_fridge` | Refrigerated specimen drawer unit | 1.10 × 0.95 × 0.65 | 784–1310 | 9 | Specimen Unit (`research_case`) | Under or beside lab benches |
| `mod_chm_pod` | Specimen containment pod | 1.00 × 2.40 × 1.00 | 732–1466 | 9 | — | Biological research, vault |
| `mod_chm_pod_large` | Large containment pod | 1.50 × 2.90 × 1.50 | 724–1466 | 9 | — | Specialised research |
| `mod_chm_isolation` | Isolation chamber | 2.40 × 2.70 × 2.20 | 1460–2128 | 8 | — | Quarantine |
| `mod_chm_waste` | Biological waste processor | 2.00 × 1.80 × 1.00 | 1072–1604 | 7 | — | Quarantine, waste handling |

### Screens, kiosks and consoles

| Key | Prop | W x H x D (m) | Tris | Surfaces, max | Suggested search | Placement |
|---|---|---|---|---|---|---|
| `mod_dsp_monitor` | Wall monitor | 0.90 × 0.55 × 0.08, wall | 76–416 | 3 | — | Offices, corridors (hang at 1.5 m) |
| `mod_dsp_presentation` | Presentation display | 2.20 × 1.25 × 0.08, wall | 88–356 | 2 | — | Boardroom (hang at 1 m) |
| `mod_dsp_surveillance` | Surveillance wall | 3.00 × 1.50 × 0.08, wall | 744–1332 | 4 | — | Security operations (hang at 1 m) |
| `mod_dsp_status` | Status screen pair | 1.40 × 0.45 × 0.08, wall | 144–424 | 3 | — | Control and server rooms (hang at 1.9 m) |
| `mod_dsp_kiosk` | Visitor kiosk | 0.60 × 1.40 × 0.45 | 288–534 | 4 | — | Reception |
| `mod_dsp_kiosk_outdoor` | Exterior information kiosk | 0.75 × 2.00 × 0.70 | 456–860 | 6 | — | Campus paths, gate |
| `mod_dsp_directory` | Corporate directory | 1.10 × 1.10 × 0.08, wall | 560–1016 | 3 | — | Lobbies (hang at 0.9 m) |
| `mod_dsp_directory_stand` | Standing floor guide | 0.90 × 1.50 × 0.40 | 492–822 | 5 | — | Lobbies, lift halls |
| `mod_dsp_console` | Operator console | 2.00 × 1.40 × 0.95 | 860–1426 | 7 | — | Security operations, control rooms |
| `mod_dsp_console_quarantine` | Quarantine observation console | 1.40 × 1.50 × 0.85 | 692–1052 | 6 | — | Beside isolation chambers |

### Lobby, grounds and company identity

| Key | Prop | W x H x D (m) | Tris | Surfaces, max | Suggested search | Placement |
|---|---|---|---|---|---|---|
| `mod_cmp_queue` | Queue barriers | 2.40 × 1.00 × 0.34 | 400–750 | 4 | — | Reception, checkpoints |
| `mod_cmp_turnstile` | Turnstile | 1.00 × 1.05 × 1.20 | 272–654 | 4 | — | Security checkpoint |
| `mod_cmp_bollard` | Bollard | 0.24 × 0.95 × 0.24 | 176–490 | 3 | — | Entrances |
| `mod_cmp_bollard_row` | Bollard row | 3.00 × 0.80 × 0.24 | 704–1034 | 4 | — | Building frontages |
| `mod_cmp_wheelstop` | Parking wheel stop | 1.80 × 0.14 × 0.22 | 48–370 | 2 | — | Car parks |
| `mod_cmp_planter` | Concrete planter | 1.40 × 0.55 × 0.55 | 348–1008 | 4 | — | Forecourt, lobby |
| `mod_cmp_planter_long` | Long grass planter | 2.60 × 0.45 × 0.60 | 828–2136 | 4 | — | Forecourt |
| `mod_cmp_bin_waste` | Outdoor waste bin | 0.55 × 1.05 × 0.55 | 192–478 | 2 | — | Grounds |
| `mod_cmp_bin_recycle` | Recycling station | 1.35 × 1.00 × 0.45 | 576–898 | 3 | — | Canteen, lobby, grounds |
| `mod_cmp_bin_paper` | Single recycling bin | 0.45 × 0.95 × 0.45 | 192–462 | 2 | — | Offices |
| `mod_cmp_flag` | Company flag stand | 0.90 × 2.30 × 0.40 | 244–544 | 2 | — | Reception, boardroom |
| `mod_cmp_logo` | Company logo sign | 2.40 × 0.80 × 0.06, wall | 156–492 | 3 | — | Reception wall, frontage (hang at 1.9 m) |
| `mod_cmp_emblem` | Company emblem plaque | 0.80 × 0.80 × 0.06, wall | 60–396 | 2 | — | Doors, corridors (hang at 1.5 m) |
| `mod_cmp_monument` | Wayfinding monument | 1.50 × 2.20 × 0.40 | 439–880 | 3 | — | Campus approach |

### Machines, handling equipment and small appliances

| Key | Prop | W x H x D (m) | Tris | Surfaces, max | Suggested search | Placement |
|---|---|---|---|---|---|---|
| `mod_mch_microwave` | Microwave (tabletop) | 0.52 × 0.31 × 0.40 | 532–652 | 6 | Microwave (`food_supply`) | On a kitchen counter |
| `mod_mch_badge` | Visitor badge printer (tabletop) | 0.38 × 0.26 × 0.30 | 160–216 | 3 | — | On the reception desk |
| `mod_mch_cooler` | Specimen transport cooler | 0.62 × 0.42 × 0.40 | 520–902 | 4 | Specimen Cooler (`research_case`) | Floor, benches, carts |
| `mod_mch_palletjack` | Pallet jack | 0.56 × 1.20 × 1.60 | 360–704 | 3 | — | Logistics |
| `mod_mch_palletjack_loaded` | Loaded pallet jack | 0.56 × 1.20 × 1.60 | 412–720 | 3 | — | Logistics |
| `mod_mch_handtruck` | Delivery trolley | 0.50 × 1.20 × 0.50 | 492–828 | 4 | — | Mail room, loading bay |
| `mod_mch_flatbed` | Heavy transport cart | 1.70 × 1.10 × 0.90 | 820–1238 | 5 | — | Logistics, plant |
| `mod_mch_flatbed_cargo` | Material handling trolley | 1.30 × 1.00 × 0.75 | 668–1200 | 5 | — | Logistics, stores |
| `mod_mch_lift` | Maintenance scissor lift | 1.60 × 2.30 × 0.80 | 820–1150 | 5 | — | Maintenance, high bays |
| `mod_mch_washer` | Parts washer | 0.95 × 1.45 × 0.60 | 633–997 | 4 | — | Workshops |
| `mod_mch_robot` | Robotic arm | 1.40 × 1.90 × 0.70 | 540–854 | 6 | — | Prototype room |
| `mod_mch_platform` | Robotic maintenance platform | 3.00 × 2.10 × 1.80 | 1412–1862 | 7 | — | Specialised research |
| `mod_mch_reactor` | Experimental reactor housing | 2.60 × 3.20 × 2.60 | 1305–2027 | 9 | — | Reactor hall (needs 3.2 m clear) |
| `mod_mch_coolant` | Coolant processing unit | 2.40 × 2.00 × 1.10 | 1092–1446 | 9 | — | Cooling room |
| `mod_mch_cablerack` | Cable management rack | 0.80 × 2.10 × 0.45 | 732–1098 | 5 | — | Server and comms rooms |

## Checking

```
LH_SUITES=modular_props godot --headless --path . res://tests/test_runner.tscn
python tools/modular/sheets.py <godot console exe> <out dir>
```

The second renders a sheet per family, shut and open, plus the conditions side by side. To see props inside a loaded map:

```
LH_ZONE=eidolon godot --path . --position -4000,-4000 res://tools/modular/review.tscn -- "mroom:226.2,0.1,305.4,0,-10,FfX;mod_encl_switchgear@225.8,0.06,300.7,0" out.png
```
