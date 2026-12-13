"""
Which hard prop is modelled in which wave, and its triangle budget class.
Every kind in ../baseline.json is listed exactly once, here or in ORGANIC.
"""

ORGANIC = """bush climbing_vines contaminated_vegetation fallen_trunk grass_tuft hedge leaf_litter mud_mound
lilypad_cluster lilypad_patch grass_raft duckweed_mat sawgrass_clump cattail_reeds palmetto driftwood
mushroom_cluster plant_pot puddle_overlay rock root_growth stump tree_dead tree_fir""".split()

# Source mesh validation limits for the detailed models. Profile repeated instances in Godot.
BUDGETS = {
    "vehicle": (1500, 18000), "container": (200, 3600), "furniture": (100, 3200), "decoration": (50, 2000),
    "modular": (20, 2000), "pickup": (30, 900), "large": (200, 10000),
}

WAVES = {
    # Pilot
    1: """desk locker crate crate_mil filing_cabinet fridge shelf_metal barrel jersey car hospital_bed
        streetlight""",
    # Home and office
    2: """chair sofa sofa_red armchair coffee_table tv_stand bed_double bed_single wardrobe nightstand dresser
        kitchen_counter stove dining_table bookshelf bathtub toilet bathroom_cabinet washer workbench gun_safe
        bathroom_sink mattress cubicle copier water_cooler server_rack conference_table whiteboard
        reception_desk terminal vending light_ceiling light_ceiling_off light_emergency dining_chair television
        computer_workstation wall_clock boxes""",
    # Vehicles
    3: """car_rust car_white car_red car_green car_burnt police_car ambulance truck_box bus forklift
        hatchback pickup_truck delivery_van military_truck motorcycle bicycle fuel_tanker vehicle_chassis
        utility_trailer helicopter_wreck""",
    # Street, checkpoint and military
    4: """streetlight_lit traffic_light bus_shelter bench hydrant trash_can utility_pole traffic_cone
        road_barrier stop_sign manhole mailbox newspaper_dispenser parking_meter garbage_pile trash_bags
        debris dumpster picket_fence shed swing_set lawn_chair bleachers backstop flag_pole sign_board fence
        fence_cut construction_fencing pavement_slab concrete_roadblock twall sandbags tent_mil boom_gate booth
        floodlight barricade razor_wire searchlight ballistic_shield field_radio weapon_rack ammo_pallet
        military_locker generator fuel_tank water_tank hvac transformer switchgear_cab rack_pallet
        pallet pallet_stack shopping_cart highway_guardrail drainage_grate guard_desk
        metal_detector surveillance_station alarm_beacon""",
    # Medical, lab, store and civic
    5: """med_cabinet gurney gurney_tipped lab_bench iv_stand nurse_station privacy_curtain xray_unit
        decon_shower wheelchair body_bag medical_cart patient_monitor oxygen_rack surgical_table
        instrument_tray pharma_fridge sample_rack biohazard_bin store_shelf checkout diner_booth
        display_case cell_bars""",
    # Loot containers and pickups
    6: """metal_crate ammo_box medical_case first_aid_cabinet pharma_case tool_box tool_chest tool_trolley
        duffel_bag backpack suitcase wall_safe cash_register cash_drawer electronics_case computer_tower
        food_box food_cooler pantry_cabinet buried_cache wall_compartment weapon_case research_case
        high_security_container""",
    # Camps and shelters
    7: """campfire tarp_shelter cot scavenger_tent makeshift_stove scavenger_workbench rainwater_collector
        drying_rack bedroll watch_post scrap_storage notice_board improvised_heater supply_stash
        scrap_metal_heap""",
    # Catalog only: exteriors, industrial and utilities
    8: """metal_exterior_door wooden_exterior_door rollup_garage_door storefront_shutter window_frame
        exterior_air_conditioner rain_gutter drainpipe fire_escape_ladder exterior_staircase building_awning
        shop_sign security_camera electrical_box fence_gate satellite_dish window_barricade entrance_canopy
        industrial_lathe welding_station drill_press hydraulic_press conveyor_section compressor_unit
        chemical_tank pipe_section valve_assembly control_console industrial_fan crane_hook chain_assembly
        pressure_vessel junction_panel portable_generator cable_spool cable_bundle water_pump
        water_filtration plastic_chemical_barrel propane_cylinder ventilation_duct battery_bank
        radio_cabinet""",
	# New map props
	9: """skiff outboard_motor crab_trap fishing_net_rack buoy shipping_container airboat""",
}
WAVES = {w: names.split() for w, names in WAVES.items()}

# Budget class of every kind that has a builder.
CLASS = {
    "desk": "furniture", "locker": "container", "crate": "container", "crate_mil": "container",
    "filing_cabinet": "container", "fridge": "container", "shelf_metal": "furniture", "barrel": "decoration",
    "jersey": "modular", "car": "vehicle", "hospital_bed": "large", "streetlight": "decoration",
}
for _cls, _names in {
    "furniture": """chair sofa sofa_red armchair coffee_table tv_stand bed_double bed_single nightstand bathtub toilet
        bathroom_sink mattress copier terminal dining_chair reception_desk bathroom_cabinet boxes""",
    "container": "ammo_box first_aid_cabinet tool_box food_box cash_drawer wardrobe dresser kitchen_counter stove washer gun_safe vending server_rack",
    "decoration": """water_cooler whiteboard television wall_clock streetlight_lit hydrant bench stop_sign
        mailbox parking_meter trash_bags debris flag_pole sign_board backstop trash_can drainage_grate
        boom_gate alarm_beacon tent_mil pavement_slab
        iv_stand gurney_tipped body_bag privacy_curtain""",
    "modular": """light_ceiling light_ceiling_off light_emergency fence fence_cut picket_fence
        concrete_roadblock twall barricade pallet traffic_cone road_barrier manhole cell_bars""",
    "vehicle": """car_rust car_white car_red car_green car_burnt police_car ambulance truck_box bus forklift hatchback
        pickup_truck delivery_van military_truck fuel_tanker""",
    "large": """scavenger_tent makeshift_stove scavenger_workbench rainwater_collector drying_rack bedroll watch_post
        scrap_storage notice_board improvised_heater supply_stash scrap_metal_heap wooden_exterior_door
        rollup_garage_door storefront_shutter window_frame exterior_air_conditioner rain_gutter drainpipe fire_escape_ladder
        exterior_staircase building_awning shop_sign security_camera electrical_box fence_gate satellite_dish metal_exterior_door
        window_barricade entrance_canopy industrial_lathe welding_station drill_press hydraulic_press conveyor_section
        compressor_unit chemical_tank pipe_section valve_assembly control_console industrial_fan crane_hook
        chain_assembly pressure_vessel junction_panel portable_generator cable_spool cable_bundle water_pump
        water_filtration plastic_chemical_barrel propane_cylinder ventilation_duct battery_bank radio_cabinet
        campfire tarp_shelter cot highway_guardrail pallet_stack construction_fencing lawn_chair swing_set ballistic_shield floodlight traffic_light bus_shelter utility_pole newspaper_dispenser garbage_pile shed bleachers sandbags booth razor_wire
        searchlight field_radio weapon_rack ammo_pallet military_locker generator fuel_tank water_tank hvac transformer
        switchgear_cab rack_pallet shopping_cart guard_desk metal_detector surveillance_station dumpster
        motorcycle bicycle vehicle_chassis utility_trailer helicopter_wreck med_cabinet gurney lab_bench nurse_station xray_unit decon_shower
        wheelchair medical_cart patient_monitor oxygen_rack surgical_table instrument_tray pharma_fridge sample_rack
        biohazard_bin metal_crate medical_case pharma_case tool_chest tool_trolley duffel_bag backpack suitcase wall_safe
        cash_register electronics_case computer_tower food_cooler pantry_cabinet buried_cache wall_compartment
        weapon_case research_case high_security_container store_shelf checkout diner_booth display_case dining_table bookshelf workbench cubicle conference_table computer_workstation""",
}.items():
    CLASS.update(dict.fromkeys(_names.split(), _cls))

CLASS["skiff"] = "large"

CLASS["outboard_motor"] = "large"

CLASS["crab_trap"] = "large"

CLASS["fishing_net_rack"] = "large"

CLASS["buoy"] = "decoration"

CLASS["shipping_container"] = "large"

CLASS["airboat"] = "vehicle"


def wave_of(kind):
    return next(w for w, names in WAVES.items() if kind in names)
