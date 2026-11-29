"""
The 200-prop catalog. One row per base prop:

  id | key | name | variants | in-game kind | height m | type | what to draw

"in-game kind" is the Props kind that already covers this entry; other rows are modelled in
scripts/art/props_catalog*.gd under their key. "@decal" marks a flat surface overlay.
"""

CATEGORIES = [
    (1, 20, "streets"), (21, 40, "exteriors"), (41, 60, "interiors"), (61, 80, "industrial"),
    (81, 95, "utilities"), (96, 110, "medical"), (111, 125, "military"), (126, 140, "camps"),
    (141, 155, "nature"), (156, 170, "vehicles"), (171, 200, "containers"),
]

ROWS = """
001|concrete_road_barrier|Concrete road barrier|Clean,Cracked,Reinforced,Collapsed|jersey|||
002|traffic_cone|Traffic cone|Upright,Faded,Crushed|traffic_cone|||
003|metal_road_barricade|Metal road barricade|Standard,Rusty,Bent,Improvised|road_barrier|||
004|highway_guardrail|Highway guardrail|Straight,Curved,Broken,Overgrown||0.8|prop|a section of galvanized steel highway guardrail, one long W-profile rail bolted to three square steel posts
005|streetlight_pole|Streetlight pole|Working,Flickering,Broken,Fallen|streetlight|||
006|traffic_light|Traffic light|Intact,Hanging,Shattered|traffic_light|||
007|road_sign|Road sign|Directional,Warning,Faded,Vandalized|stop_sign|||
008|bus_stop_shelter|Bus stop shelter|Intact,Shattered,Fortified|bus_shelter|||
009|newspaper_dispenser|Newspaper dispenser|Closed,Broken,Empty||1.1|prop|a sidewalk coin-operated newspaper vending box on four short legs, faded blue steel body, angled top, a pull-down front door with a window and a coin box
010|parking_meter|Parking meter|Intact,Damaged,Stripped||1.5|prop|a street parking meter, a rounded grey steel head with a small display window and coin slot on a single thin steel post with a round base
011|wooden_pallet|Wooden pallet|Empty,Stacked,Broken,Loaded|pallet|||
012|garbage_pile|Garbage pile|Household,Industrial,Burned,Wet||0.8|prop|a low heap of household garbage, black bags, flattened cardboard boxes, a broken chair leg and plastic bottles piled together
013|trash_bag_cluster|Trash bag cluster|Small,Large,Torn|trash_bags|||
014|rubble_pile|Rubble pile|Brick,Concrete,Mixed,Large|debris|||
015|concrete_roadblock|Concrete roadblock|Single,Stacked,Cracked,Reinforced||0.9|prop|a heavy rectangular precast concrete roadblock cube with chamfered edges and two steel lifting loops on top
016|construction_fencing|Construction fencing|Straight,Bent,Torn,Fallen||2.0|prop|a temporary construction fence panel, a tubular steel frame with wire mesh infill standing on two heavy concrete feet
017|manhole_cover|Manhole cover|Closed,Ajar,Missing|manhole|||
018|drainage_grate|Drainage grate|Clean,Clogged,Broken||0.12|prop|a square cast iron street drainage grate with thick parallel bars set in a raised concrete frame
019|shopping_cart|Abandoned shopping cart|Empty,Loaded,Damaged,Overturned||1.05|prop|a metal supermarket shopping cart with a wire basket, push handle, lower rack and four small caster wheels
020|scrap_metal_heap|Scrap metal heap|Small,Large,Rusty,Burned||1.0|prop|a heap of rusty scrap metal, bent steel sheets, pipes, a wheel rim and angle iron piled together
021|metal_exterior_door|Metal exterior door|Plain,Rusty,Reinforced,Damaged||2.2|prop|a grey steel exterior security door in its steel frame, with a push bar handle, three hinges and a small wired glass window
022|wooden_exterior_door|Wooden exterior door|Residential,Boarded,Broken||2.2|prop|a residential wooden front door in its frame, six raised panels, faded green paint, a brass knob and a letter slot
023|rollup_garage_door|Roll-up garage door|Closed,Partially open,Destroyed||3.2|structure|a wide corrugated steel roll-up garage door in a steel frame with the roller drum housing across the top
024|storefront_shutter|Storefront shutter|Closed,Bent,Breached||2.8|structure|a shop front roller security shutter of horizontal steel slats between two guide rails with a box housing on top and a padlock at the bottom
025|window_frame|Window frame|Intact,Shattered,Boarded,Barred||1.5|prop|a double-hung building window in a thick painted wooden frame with a sill and dirty glass panes
026|exterior_air_conditioner|Exterior air-conditioner|Working,Rusty,Stripped||0.8|prop|an outdoor air conditioner condenser unit, a beige metal box with a round fan grille on the front and copper pipes at the side, on two feet
027|rooftop_ventilation_unit|Rooftop ventilation unit|Standard,Large,Broken|hvac|||
028|rain_gutter|Rain gutter|Straight,Bent,Detached||0.15|prop|a long section of grey metal half-round rain gutter held by three wall brackets
029|drainpipe|Drainpipe|Intact,Leaking,Broken||3.0|prop|a tall vertical metal drainpipe with an offset bend at the top, a curved outlet at the bottom and wall clamps
030|fire_escape_ladder|Fire escape ladder|Folded,Extended,Damaged||3.5|structure|a black iron fire escape drop ladder with two side rails, thick rungs and a small railed landing platform at the top
031|exterior_staircase|Exterior staircase|Metal,Concrete,Ruined||3.0|structure|a straight exterior steel staircase with open grated steps, side stringers and tube handrails on both sides
032|building_awning|Building awning|Fabric,Metal,Torn||1.3|prop|a shop front awning, a sloped striped muted red and cream canvas cover on a metal frame with a scalloped front edge and two wall arms
033|shop_sign|Shop sign|Lit,Faded,Hanging,Broken||1.0|prop|a blank rectangular projecting shop sign box with a metal frame and a wall bracket, faded cream face with no lettering
034|security_camera|Security camera|Active,Disabled,Smashed||0.3|prop|a wall-mounted outdoor security camera, a white rectangular housing with a sun hood and dark lens on an angled bracket
035|electrical_box|Wall-mounted electrical box|Closed,Open,Burned||0.8|prop|a wall-mounted grey steel electrical enclosure with a hinged door, a latch handle, and a thick conduit entering the bottom
036|chain_link_fence|Chain-link fence segment|Standard,Barbed,Torn,Patched|fence|||
037|fence_gate|Fence gate|Closed,Open,Locked,Broken||2.1|structure|a chain-link fence gate, a tubular steel frame with a diagonal brace and wire mesh infill, hinges on one thick post, a latch and chain
038|satellite_dish|Rooftop satellite dish|Intact,Tilted,Destroyed||1.2|prop|a rooftop satellite dish, a large white parabolic bowl with a feed arm and receiver, on a steel pole with a tripod base
039|window_barricade|Reinforced window barricade|Wood,Sheet metal,Welded||1.5|prop|a window frame barricaded from outside with thick overlapping wooden planks nailed diagonally and horizontally
040|entrance_canopy|Building entrance canopy|Concrete,Metal,Damaged||3.2|structure|a building entrance canopy, a flat concrete slab roof on two square columns
041|office_desk|Office desk|Clean,Cluttered,Looted,Broken|desk|||
042|office_chair|Office chair|Intact,Worn,Overturned|chair|||
043|filing_cabinet|Filing cabinet|Closed,Open,Locked,Damaged|filing_cabinet|||
044|bookshelf|Bookshelf|Empty,Stocked,Collapsed|bookshelf|||
045|metal_shelving|Metal shelving unit|Empty,Stocked,Damaged,Collapsed|shelf_metal|||
046|wooden_table|Wooden table|Small,Large,Broken|dining_table|||
047|dining_chair|Dining chair|Wood,Metal,Damaged||0.92|prop|a simple wooden dining chair with four tapered legs, a flat seat and a slatted back
048|sofa|Sofa|Clean,Torn,Stained,Barricaded|sofa|||
049|bed_frame|Bed frame|Single,Double,Damaged|bed_single|||
050|mattress|Mattress|Clean,Dirty,Bloodstained|mattress|||
051|wardrobe|Wardrobe|Closed,Open,Broken|wardrobe|||
052|kitchen_cabinet|Kitchen cabinet|Wall,Floor,Open,Damaged|kitchen_counter|||
053|refrigerator|Refrigerator|Closed,Open,Rusty,Stripped|fridge|||
054|stove_oven|Stove / oven|Intact,Dirty,Damaged|stove|||
055|bathroom_sink|Bathroom sink|Intact,Cracked,Detached||0.9|prop|a white ceramic pedestal bathroom sink with a basin, a chrome faucet and two taps
056|toilet|Toilet|Clean,Dirty,Broken|toilet|||
057|television|Television|CRT,Flatscreen,Shattered||0.92|prop|an old boxy CRT television with a deep dark grey plastic body, curved glass screen, two dials and a short antenna
058|computer_workstation|Computer workstation|Office,Gaming,Stripped,Destroyed||0.55|prop|a desktop computer set: a beige monitor on a stand, a keyboard in front and a tower case beside it, joined on one flat base
059|wall_clock|Wall clock|Working,Stopped,Broken||0.35|prop|a round institutional wall clock with a black rim, white face, thick hour marks and two black hands
060|interior_divider|Interior divider|Office partition,Curtain,Improvised|cubicle|||
061|industrial_workbench|Industrial workbench|Empty,Cluttered,Damaged|workbench|||
062|tool_trolley|Tool trolley|Closed,Open,Looted||0.95|prop|a red steel mechanic's rolling tool trolley with five drawers, a side push handle and four caster wheels
063|welding_station|Welding station|Complete,Dismantled,Damaged||1.2|prop|a welding cart carrying a boxy welder machine, a tall gas cylinder strapped at the back, coiled cables and a torch
064|industrial_lathe|Industrial lathe|Intact,Rusty,Destroyed||1.4|prop|a heavy industrial metal lathe in worn machine green, with a headstock, three-jaw chuck, long bed, tool carriage, tailstock and handwheels on two cast pedestal legs
065|drill_press|Drill press|Intact,Worn,Stripped||1.7|prop|a floor-standing drill press with a round column, cast base, square work table, motor head with belt cover and a three-spoke feed handle
066|hydraulic_press|Hydraulic press|Small,Large,Broken||2.0|prop|a shop hydraulic press, a tall H-frame of red steel with a bottle jack, a ram and an adjustable bed plate
067|conveyor_section|Conveyor section|Straight,Corner,Inclined,Damaged||1.0|prop|a straight factory conveyor section with a dark rubber belt between steel side rails, end rollers and four steel legs with cross braces
068|industrial_generator|Industrial generator|Small,Large,Ruined|generator|||
069|compressor_unit|Compressor unit|Portable,Stationary,Leaking||1.1|prop|an industrial air compressor, a horizontal red tank on feet with a motor, belt guard and pump mounted on top, a pressure gauge
070|industrial_water_tank|Industrial water tank|Horizontal,Vertical,Leaking|water_tank|||
071|chemical_tank|Chemical storage tank|Sealed,Leaking,Ruptured||2.4|prop|a vertical white chemical storage tank with a domed top, steel banding, a top hatch, a side ladder, an outlet valve, on a steel skid
072|pipe_section|Industrial pipe section|Straight,Elbow,Junction,Damaged||1.0|prop|a thick industrial steel pipe section with bolted round flanges at both ends, resting on two steel saddle supports
073|valve_assembly|Valve assembly|Manual,Wheel,Motorized,Broken||0.9|prop|a large industrial gate valve between two pipe flanges with a tall stem and a red round handwheel on top
074|control_console|Factory control console|Active,Unpowered,Smashed||1.4|prop|a factory control console, a steel cabinet with a sloped front panel holding large buttons, dials and a small screen
075|industrial_fan|Industrial fan|Wall,Floor,Broken||1.5|prop|a large floor-standing industrial drum fan with a round steel housing, wire guard, thick blades, on a wheeled yoke stand
076|crane_hook|Factory crane hook|Hanging,Lowered,Damaged||1.2|prop|a heavy yellow crane hook block with two pulley sheaves, a large forged hook and a short thick chain going up
077|chain_assembly|Suspended chain assembly|Short,Long,Rusted||2.0|prop|a chain hoist with a block body at the top, a thick looped chain with large links hanging down and a hook at the bottom
078|forklift_pallet|Forklift loading pallet|Empty,Cargo,Collapsed|pallet_stack|||
079|steel_storage_rack|Steel storage rack|Empty,Loaded,Damaged|rack_pallet|||
080|pressure_vessel|Pressure vessel|Small,Reinforced,Ruptured||1.8|prop|an upright steel pressure vessel with domed ends, welded bands, a round bolted manway, a pressure gauge and a relief valve, on three legs
081|electrical_transformer|Electrical transformer|Small,Large,Damaged|transformer|||
082|power_distribution_cabinet|Power distribution cabinet|Closed,Open,Burned|switchgear_cab|||
083|junction_panel|Electrical junction panel|Intact,Exposed,Ruined||1.0|prop|an open electrical junction panel with rows of breakers, thick colored cable bundles and a hinged grey door
084|portable_generator|Portable power generator|Civilian,Industrial,Improvised||0.7|prop|a portable gasoline generator in a tubular steel frame with a fuel tank on top, engine, pull starter, outlets panel and two wheels
085|cable_spool|Cable spool|Wooden,Metal,Empty,Loaded||1.1|prop|a large wooden industrial cable spool standing on its round flange, wound with thick black cable
086|cable_bundle|Cable bundle|Coiled,Loose,Hanging||0.25|prop|a thick coil of heavy black electrical cable tied with two straps, with the two ends sticking out
087|street_utility_pole|Street utility pole|Wooden,Concrete,Fallen|utility_pole|||
088|water_pump|Water pump|Small,Large,Damaged||0.7|prop|an industrial centrifugal water pump, a blue snail-shaped casing coupled to an electric motor on a steel base plate, with flanged inlet and outlet
089|water_filtration|Water filtration machine|Commercial,Improvised,Broken||1.8|prop|a commercial water filtration skid, three tall blue pressure filter cylinders on a steel frame linked by white pipes and valves
090|fuel_drum|Fuel drum|Sealed,Rusty,Leaking,Crushed|barrel|||
091|plastic_chemical_barrel|Plastic chemical barrel|Blue,Yellow,Damaged,Contaminated||0.95|prop|a blue plastic chemical drum with two molded rings around the body, a flat top with two screw bungs
092|propane_cylinder|Propane cylinder|Small,Large,Rusty||0.8|prop|a white steel propane cylinder with a domed top, a protective collar around the valve and a round foot ring
093|ventilation_duct|Ventilation duct|Straight,Bend,Branch,Collapsed||0.6|prop|a straight rectangular galvanized sheet metal ventilation duct section with raised flange joints at both ends and a hanging strap bracket
094|battery_bank|Backup battery bank|Functional,Depleted,Damaged||1.5|prop|a steel rack holding three shelves of large grey industrial batteries with terminals joined by thick red and black cables
095|radio_cabinet|Radio communications cabinet|Active,Abandoned,Stripped||1.9|prop|a tall dark communications cabinet with stacked radio units, dials and speaker grilles, cable ducts on the side and a short antenna on top
096|hospital_bed|Hospital bed|Clean,Abandoned,Bloody,Improvised|hospital_bed|||
097|medical_stretcher|Medical stretcher|Standard,Folded,Damaged|gurney|||
098|iv_stand|IV stand|Empty,Equipped,Bent|iv_stand|||
099|medical_cart|Medical equipment cart|Stocked,Empty,Overturned||1.0|prop|a hospital crash cart, a white and blue rolling cabinet with colored drawers, a top tray, a side handle and four casters
100|patient_monitor|Patient monitor|Working,Flickering,Broken||1.4|prop|a hospital patient monitor with a boxy white screen unit on a rolling pole stand with a five-wheel base
101|oxygen_rack|Oxygen cylinder rack|Full,Partial,Empty||1.5|prop|a steel rack holding a row of four tall green oxygen cylinders with valves, secured by a chain
102|surgical_table|Surgical table|Clean,Used,Damaged||1.0|prop|an operating table with a narrow padded dark top in sections, on a thick central steel column and a heavy flat base
103|instrument_tray|Medical instrument tray|Organized,Scattered,Contaminated||1.0|prop|a stainless steel mayo instrument tray on a single height-adjustable pole with a wheeled U base, with chunky surgical tools on the tray
104|pharma_fridge|Pharmaceutical refrigerator|Sealed,Open,Powerless||1.8|prop|a tall white medical refrigerator with a full glass door, wire shelves holding small boxes, and a digital panel on top
105|laboratory_workstation|Laboratory workstation|Empty,Active,Ruined|lab_bench|||
106|sample_rack|Sample storage rack|Empty,Filled,Shattered||0.3|prop|a white laboratory test tube rack holding two rows of chunky glass sample tubes with colored caps
107|quarantine_curtain|Quarantine curtain divider|Closed,Open,Torn|privacy_curtain|||
108|biohazard_bin|Biohazard waste bin|Sealed,Overflowing,Tipped||0.9|prop|a red medical waste bin with a hinged lid, a foot pedal and two rear wheels, a plain yellow label panel on the front
109|decon_shower|Decontamination shower|Intact,Leaking,Broken|decon_shower|||
110|diagnostic_terminal|Medtac diagnostic terminal|Active,Offline,Sabotaged,Emergency|terminal|||
111|sandbag_barricade|Sandbag barricade|Low,High,Corner,Breached|sandbags|||
112|concrete_defensive_barrier|Concrete defensive barrier|Single,Double,Damaged|twall|||
113|checkpoint_booth|Military checkpoint booth|Civilianized,Fortified,Abandoned|booth|||
114|guard_desk|Security guard desk|Empty,Staffed-era,Ransacked||1.15|prop|a security guard reception counter, an L-shaped grey desk with a raised front panel, two small monitors and a telephone on the work surface
115|metal_detector|Metal detector gate|Intact,Disabled,Destroyed||2.1|prop|a walk-through security metal detector gate, two tall flat grey side panels joined by a top beam with a small control display
116|weapon_rack|Weapon storage rack|Empty,Stocked,Looted||1.4|prop|an empty olive steel upright rifle storage rack with a row of notched slots at the top and a padded base trough, on a flat base
117|ammo_pallet|Ammunition stacking pallet|Sealed,Opened,Scattered||1.1|prop|a wooden pallet stacked with olive green metal ammunition cans strapped together with steel bands
118|field_radio|Military field radio|Active,Dead,Damaged||1.3|prop|an olive military field radio box with knobs, a handset on a coiled cord clipped to the side and a tall whip antenna
120|searchlight|Watchtower searchlight|Functional,Broken,Detached||1.2|prop|a large military searchlight, a round drum lamp with a glass front held in a U-yoke on a steel pedestal
121|razor_wire|Razor wire barricade|Straight,Coiled,Damaged||1.0|prop|a coil of thick razor wire barrier in large loops, held on X-shaped steel frame stands at each end
122|ballistic_shield|Portable ballistic shield|Standing,Leaning,Damaged||1.2|prop|a tall black rectangular ballistic shield with a small view port at the top, a rear handle and a folding kickstand
123|military_locker|Military equipment locker|Closed,Open,Forced||1.9|prop|a tall olive green steel military equipment locker with a single door, vent slots, a heavy hasp and padlock and reinforced corners
124|surveillance_station|Surveillance station|Active,Offline,Destroyed||1.5|prop|a security surveillance console with a bank of six small monitors in a steel frame above a desk with control panels
125|alarm_beacon|Emergency alarm beacon|Off,Flashing,Damaged||0.35|prop|a wall-mounted emergency alarm, a red dome beacon lamp above a round siren horn on a grey steel bracket
119|portable_floodlight|Portable floodlight|Upright,Folded,Damaged|floodlight|||
126|sleeping_cot|Improvised sleeping cot|Basic,Padded,Damaged|cot|||
127|scavenger_tent|Scavenger tent|Small,Large,Patched,Collapsed||1.5|prop|a patched scavenger ridge tent made of mismatched faded canvas panels with a visible patch, on poles, with guy ropes and an open flap
128|tarp_shelter|Tarp shelter|Lean-to,Covered,Torn|tarp_shelter|||
129|scrap_barricade|Scrap metal barricade|Low,Tall,Corner,Damaged|barricade|||
130|makeshift_stove|Makeshift cooking stove|Wood-fired,Gas-fired,Broken||1.65|prop|a homemade stove welded from a rusty steel drum on angle iron legs with a door cut in the front, a flat grill top and a short chimney pipe
131|campfire_ring|Campfire ring|Cold,Burning,Extinguished|campfire|||
132|scavenger_workbench|Scavenger workbench|Basic,Mechanical,Upgraded||1.3|prop|a workbench built from a door laid on oil drums and scrap wood, with a vise, a pegboard of tools at the back and salvaged parts on it
133|rainwater_collector|Rainwater collector|Empty,Full,Damaged||1.8|prop|a rainwater collector, a blue barrel on a wooden stand with a tarp funnel on a frame above it and a spigot at the bottom
134|drying_rack|Improvised drying rack|Empty,Clothes,Food||1.5|prop|a homemade drying rack of lashed wooden poles in an A-frame with horizontal rails and a few hanging cloths
135|bedroll|Bedroll|Rolled,Laid out,Abandoned||0.3|prop|a rolled-up olive canvas bedroll tied with two leather straps
136|watch_post|Makeshift watch post|Small,Raised,Reinforced||3.2|structure|a makeshift raised wooden watch post on four braced timber legs with a ladder, a small platform with scrap sheet metal walls and a corrugated roof
137|scrap_storage|Scrap storage pile|Metal,Electronics,Mixed||1.0|prop|an organized scavenger pile of salvaged parts in stacked plastic crates, with pipes, a car battery and coils of wire beside them
138|notice_board|Survivor notice board|Blank,Notices,Vandalized||1.9|prop|a weathered wooden notice board on two posts with a small pitched roof, covered in blank pinned paper sheets
139|improvised_heater|Improvised heater|Barrel,Electric,Broken||1.1|prop|a barrel heater, a rusty steel oil drum with vent holes cut in the side, standing on bricks with a stovepipe out of the top
140|supply_stash|Camouflaged supply stash|Buried,Wall-hidden,Disguised||0.6|prop|a low hidden supply stash, a wooden box half covered by a camouflage net, branches and dead leaves
141|dead_tree|Dead tree|Small,Medium,Large,Fallen|tree_dead|||
142|overgrown_tree|Overgrown tree|Young,Mature,Damaged|tree_fir|||
143|bush_cluster|Bush cluster|Sparse,Dense,Dead,Infected|bush|||
144|tall_grass|Tall grass patch|Green,Dry,Trampled|grass_tuft|||
145|climbing_vines|Climbing vines|Thin,Dense,Dried||2.2|plant|a flat curtain of thick climbing ivy vines growing up as if on a wall, with clumps of chunky dark green leaves
146|root_growth|Root growth|Wall,Pavement,Massive||0.5|plant|a sprawl of thick gnarled brown tree roots spreading out low along the ground
147|mushroom_cluster|Mushroom cluster|Small,Large,Pale,Decaying||0.15|plant|a cluster of five chunky pale tan mushrooms of different sizes growing from one mossy clump
148|rock_formation|Rock formation|Small,Medium,Large,Fractured|rock|||
149|fallen_trunk|Fallen tree trunk|Whole,Cut,Decayed||0.8|plant|a long fallen tree trunk lying on the ground with thick bark, a broken jagged end, a root plate and two stubby branches
150|stump|Stump|Fresh,Rotten,Overgrown||0.6|plant|a wide cut tree stump with flared roots, rough brown bark and a pale flat top
151|mud_mound|Muddy ground mound|Small,Large,Waterlogged||0.35|plant|a low lumpy mound of dark brown mud with a few rounded lumps
152|puddle_overlay|Puddle overlay|Clear,Muddy,Oily,Stagnant|@decal|||
153|contaminated_vegetation|Contaminated vegetation|Wilted,Discolored,Dead||0.7|plant|a wilted sickly plant clump with drooping thick leaves in muted yellow and grey-purple
154|leaf_litter|Leaf and litter pile|Dry,Wet,Mixed||0.25|plant|a low pile of chunky dry brown and orange fallen leaves with a few bits of paper and twigs
155|pavement_slab|Broken pavement slab|Small,Large,Raised,Root-split||0.3|prop|a thick broken slab of grey concrete pavement with jagged cracked edges and a tilted corner
156|sedan|Civilian sedan|Abandoned,Crashed,Burned,Stripped|car|||
157|hatchback|Compact hatchback|Intact,Rusty,Wrecked||1.45|prop|a generic small two-box hatchback car in faded blue, no logos, with four wheels, windows, headlights and a short rear
158|pickup_truck|Pickup truck|Empty,Loaded,Crashed,Fortified||1.85|prop|a generic full-size pickup truck in faded red, no logos, with a cab, an open cargo bed, big wheels and a front bumper
159|delivery_van|Delivery van|Closed,Open,Abandoned,Burned||2.4|prop|a generic white panel delivery van, no logos, with a tall boxy body, sliding side door, rear doors, a short hood and four wheels
160|cargo_box_truck|Cargo box truck|Sealed,Open,Wrecked|truck_box|||
161|ambulance|Ambulance|Operational-era,Abandoned,Ransacked|ambulance|||
162|police_cruiser|Police cruiser|Intact,Crashed,Burned|police_car|||
163|military_truck|Military transport truck|Covered,Open,Wrecked||3.2|prop|a generic six-wheel olive military cargo truck, no markings, with a flat-nosed cab, a canvas-covered rear bed on hoops and large off-road tires
164|city_bus|City bus|Intact,Abandoned,Destroyed|bus|||
165|motorcycle|Motorcycle|Intact,Fallen,Stripped||1.15|prop|a generic standard motorcycle standing on its side stand, no logos, with a fuel tank, a seat, an exposed engine, handlebars and two spoked wheels
166|bicycle|Bicycle|Standard,Cargo,Damaged||1.05|prop|a plain city bicycle with thick tubes, a diamond frame, two wheels, handlebars, a saddle and a rear rack
167|forklift|Forklift vehicle|Idle,Loaded,Wrecked|forklift|||
168|fuel_tanker|Fuel tanker trailer|Sealed,Leaking,Overturned||3.5|prop|a semi-trailer fuel tanker, a long oval polished steel tank with top hatches and a catwalk, on a chassis with rear double axles and landing gear
169|vehicle_chassis|Vehicle chassis|Sedan,Truck,Heavily stripped||0.8|prop|a bare rusty car chassis with ladder frame rails, axles, an engine block and no body, resting on two remaining wheels
170|utility_trailer|Utility trailer|Empty,Loaded,Damaged||1.1|prop|a small open steel utility trailer with mesh sides, a single axle with two wheels, a V-shaped tow hitch and a jack stand
171|wooden_crate|Wooden supply crate|Small,Medium,Reinforced,Broken|crate|||
172|metal_crate|Industrial metal crate|Standard,Rusty,Sealed,Damaged||0.9|prop|a heavy steel industrial shipping crate with ribbed sides, reinforced corners, forklift skids and two latches on the lid
173|ammo_box|Military ammunition box|Small,Large,Weathered||0.22|prop|an olive drab steel ammunition can with a folding top handle and a hinged lid with a side latch
174|military_chest|Military supply chest|Standard,Reinforced,Damaged|crate_mil|||
175|medical_case|Medical supply case|Civilian,Emergency,Medtac,Damaged||0.3|prop|a hard white plastic medical case with a red cross panel, a carrying handle and two front latches
176|first_aid_cabinet|First aid wall cabinet|Sealed,Open,Looted||0.55|prop|a white steel wall-mounted first aid cabinet with a hinged door, a green cross panel and a small latch
177|pharma_case|Pharmaceutical storage case|Standard,Refrigerated,Secure||0.45|prop|an insulated pharmaceutical transport case, a white box with a thick sealed lid, two clamps, a small temperature display and side handles
178|tool_box|Tool box|Plastic,Metal,Industrial,Worn||0.25|prop|a red metal hand tool box with a folding top handle, a hinged double-lid and two front latches
179|tool_chest|Mechanic's tool chest|Small,Large,Damaged||1.3|prop|a large mechanic's roll-cab tool chest in dark blue with many wide drawers, a top chest with a lid, side handles and casters
180|duffel_bag|Duffel bag|Civilian,Tactical,Worn,Overstuffed||0.35|prop|a stuffed olive canvas duffel bag lying on its side with two carry handles, a shoulder strap and a long zipper
181|backpack|Backpack|School,Hiking,Tactical,Scavenger||0.55|prop|a generic worn hiking backpack standing upright with a top flap, two straps, a front pocket and side pockets, no logos
182|suitcase|Suitcase|Hard-shell,Fabric,Damaged||0.7|prop|an upright hard-shell travel suitcase with vertical ribs, a telescoping handle, two latches and small wheels
184|wall_safe|Wall-mounted safe|Small,Reinforced,Damaged||0.5|prop|a small grey steel wall safe with a thick door, a round combination dial, a lever handle and heavy hinges
186|cash_register|Cash register|Old,Modern,Smashed||0.4|prop|a boxy retail cash register with a sloped keypad, a small display on top, a receipt slot and a cash drawer at the base
187|cash_drawer|Cash drawer|Closed,Open,Damaged||0.12|prop|a flat black steel point-of-sale cash drawer, partly open with a tray of coin cups and bill slots
188|electronics_case|Electronics storage case|Civilian,Industrial,Secure||0.25|prop|a rugged black hard electronics case with a ribbed shell, a molded handle, two heavy latches and pressure valve
189|computer_tower|Computer tower|Office,Workstation,Stripped||0.45|prop|a beige desktop computer tower case with drive bays, a power button and front vents
191|food_box|Food supply box|Cardboard,Plastic,Sealed,Rotten||0.35|prop|a sealed brown cardboard food supply box with tape across the top flaps and a plain label
192|food_cooler|Refrigerated food cooler|Small,Large,Broken||0.45|prop|a large hard camping cooler with a white lid, a blue body, side handles and a front drain plug
193|pantry_cabinet|Kitchen pantry cabinet|Full,Sparse,Ransacked||2.0|prop|a tall wooden kitchen pantry cabinet with two upper doors, two lower doors and small metal knobs
196|buried_cache|Buried scavenger cache|Plastic,Metal,Improvised||0.35|prop|a sealed plastic barrel container half buried in a mound of dirt with its round screw lid exposed
197|wall_compartment|Hidden wall compartment|Concealed,Exposed,Forced||1.1|prop|a section of plaster wall with a square panel removed, showing a small hidden compartment with a metal box inside
198|weapon_case|Weapon storage case|Civilian,Tactical,Reinforced||0.16|prop|a long black hard rifle case lying flat with a ribbed shell, a carrying handle and four heavy latches
199|research_case|Medtac secure research case|Locked,Damaged,Opened,Contaminated||0.35|prop|a sealed white and teal secure research transport case with a keypad lock, heavy steel corners, two clamps and a blank label plate
200|high_security_container|High-security supply container|Industrial,Military,Medtac,Breached||1.2|prop|a heavy high-security steel supply container with thick reinforced edges, a large central locking wheel, hinges and forklift skids
183|lockable_locker|Lockable metal locker|Civilian,Industrial,Military,Breached|locker|||
185|floor_safe|Floor safe|Standard,Heavy-duty,Breached|gun_safe|||
190|server_rack|Server rack storage|Standard,Secured,Damaged|server_rack|||
194|garbage_bin|Garbage bin|Residential,Commercial,Industrial|trash_can|||
195|dumpster|Dumpster|Closed,Open,Overflowing,Burned|dumpster|||
"""


def category(i):
    return next(name for lo, hi, name in CATEGORIES if lo <= i <= hi)


def load():
    out = {}
    for line in ROWS.strip().splitlines():
        f = line.split("|", 7)
        pid = int(f[0])
        if pid in out:
            raise ValueError(f"duplicate id {pid}")
        out[pid] = dict(id=pid, key=f[1], name=f[2], variants=f[3].split(","), existing=f[4],
                        height=float(f[5]) if f[5] else 0.0, subject=f[6], desc=f[7], category=category(pid))
    missing = sorted(set(range(1, 201)) - set(out))
    if missing:
        raise ValueError(f"catalog is missing ids {missing}")
    return dict(sorted(out.items()))
