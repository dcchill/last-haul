extends Node
## Headless test runner.
##   godot --headless --path . res://tests/test_runner.tscn
## Set LH_SUITES=raid,ai to run only those suites, and LH_TESTS=word,word to run only the
## test methods whose names contain one of the words.
## Exits with code 0 when every test passes, 1 otherwise.

var _failures := 0
var _checks := 0
var _current := ""

func _ready() -> void:
	# Opt-in native comparison frames. Leave normal test and game settings alone.
	if OS.get_environment("LH_STUDIO_REVIEW") == "1" and DisplayServer.get_name() != "headless":
		await get_tree().create_timer(.35).timeout
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1920,1080))
		Game.settings.show_fps = false
		Input.warp_mouse(Vector2(6,6))
	# Sandboxed sessions can report the same process ID (e.g. Flatpak PID 3).
	# A unique profile also isolates any co-op journal left by an interrupted run.
	Profile.save_path = "user://test_profile_%d_%s.json" % [OS.get_process_id(), Crypto.new().generate_random_bytes(8).hex_encode()]
	var suites: Array = [
		preload("res://tests/test_wildlife_evidence.gd").new(),
		preload("res://tests/test_wildlife_contacts.gd").new(),
		preload("res://tests/test_wildlife.gd").new(),
		preload("res://tests/test_gi.gd").new(),
		preload("res://tests/test_meridian.gd").new(),
		preload("res://tests/test_meridian_persistence.gd").new(),
		preload("res://tests/test_ar_display.gd").new(),
		preload("res://tests/test_ar_equipment.gd").new(),
		preload("res://tests/test_ar_sensor.gd").new(),
		preload("res://tests/test_ar_economy.gd").new(),
		preload("res://tests/test_badlands_encounters.gd").new(),
		preload("res://tests/test_architecture.gd").new(),
		preload("res://tests/test_grips.gd").new(),
		preload("res://tests/test_third_person.gd").new(),
		preload("res://tests/test_redline.gd").new(),
		preload("res://tests/test_world_events.gd").new(),
		preload("res://tests/test_rocket.gd").new(),
		preload("res://tests/test_field_os.gd").new(),
		preload("res://tests/test_evidence_reader.gd").new(),
		preload("res://tests/test_fieldwork.gd").new(),
		preload("res://tests/test_ui_overhaul.gd").new(),
		preload("res://tests/test_whiteout.gd").new(),
		preload("res://tests/test_inventory.gd").new(),
		preload("res://tests/test_wardrobe.gd").new(),
		preload("res://tests/test_profile.gd").new(),
		preload("res://tests/test_field_case.gd").new(),
		preload("res://tests/test_service_record.gd").new(),
		preload("res://tests/test_campaign.gd").new(),
		preload("res://tests/test_quest_studio.gd").new(),
	]
	for extra in ["res://tests/test_trading.gd", "res://tests/test_bunker_hub.gd", "res://tests/test_compile.gd", "res://tests/test_level_designer.gd", "res://tests/test_raid.gd", "res://tests/test_ai.gd", "res://tests/test_ui.gd", "res://tests/test_loop.gd", "res://tests/test_helix.gd", "res://tests/test_weapons.gd", "res://tests/test_weapon_parts.gd", "res://tests/test_attachments.gd", "res://tests/test_audio.gd", "res://tests/test_thermal.gd", "res://tests/test_survival.gd", "res://tests/test_reliability.gd", "res://tests/test_items_thermal.gd", "res://tests/test_thermal_infection.gd", "res://tests/test_machines.gd", "res://tests/test_thermal_scenarios.gd", "res://tests/test_props.gd", "res://tests/test_modular_props.gd", "res://tests/test_layouts.gd", "res://tests/test_map_scene.gd", "res://tests/test_map_availability.gd", "res://tests/test_dpm.gd", "res://tests/test_player_body.gd", "res://tests/test_freeaim.gd", "res://tests/test_survivor.gd", "res://tests/test_ui_kit.gd", "res://tests/test_skill_progression.gd", "res://tests/test_skill_xp.gd", "res://tests/test_trait_manager.gd", "res://tests/test_trait_restrictions.gd", "res://tests/test_backgrounds.gd", "res://tests/test_perk_progression.gd", "res://tests/test_character_progression.gd", "res://tests/test_character_creation.gd", "res://tests/test_profile_migration.gd", "res://tests/test_progression_gameplay.gd", "res://tests/test_learning.gd", "res://tests/test_dev_console.gd", "res://tests/test_day_cycle.gd", "res://tests/test_water.gd", "res://tests/test_everglades.gd", "res://tests/test_eden.gd", "res://tests/test_terminal.gd", "res://tests/test_collector.gd", "res://tests/test_parallax.gd", "res://tests/test_helmets.gd", "res://tests/test_scav_gear.gd", "res://tests/test_scav_ai.gd", "res://tests/test_eidolon_traverse.gd", "res://tests/test_kit.gd", "res://tests/test_kit_dresser.gd", "res://tests/test_arch.gd", "res://tests/test_arch_pro.gd", "res://tests/test_bunker.gd", "res://tests/test_art_direction.gd", "res://tests/test_build.gd", "res://tests/test_build_world.gd", "res://tests/test_build_ui.gd", "res://tests/test_vehicle.gd", "res://tests/test_vehicle_use.gd", "res://tests/test_vehicle_parts.gd", "res://tests/test_vehicle_world.gd", "res://tests/test_aircraft.gd", "res://tests/test_aircraft_world.gd", "res://tests/test_woodlands_features.gd", "res://tests/test_roads.gd", "res://tests/test_distance_fade.gd"]:
		if ResourceLoader.exists(extra):
			var sc = load(extra)
			if sc == null or not sc.can_instantiate():
				_failures += 1
				printerr("FAIL could not compile ", extra)
			else:
				suites.append(sc.new())
	# Optional filter for quick iteration: LH_SUITES=raid,ai runs test_raid and test_ai only.
	var only := OS.get_environment("LH_SUITES")
	if only != "":
		var keep := []
		for suite in suites:
			var base: String = suite.get_script().resource_path.get_file().get_basename().trim_prefix("test_")
			if base in only.split(","):
				keep.append(suite)
		suites = keep
	# LH_TESTS=simple,noise runs only the test methods whose names contain one of the words.
	var methods := OS.get_environment("LH_TESTS").split(",", false)
	for suite in suites:
		suite.t = self
		for m in suite.get_method_list():
			var n: String = m.name
			if n.begins_with("test_") and (methods.is_empty() or Array(methods).any(func(w): return n.contains(w))):
				_current = "%s.%s" % [suite.get_script().resource_path.get_file().get_basename(), n]
				if OS.get_environment("LH_TEST_TRACE") == "1":
					print("RUN ",_current)
				await suite.call(n)
	Profile.delete_save()
	print("\n%d checks, %d failures" % [_checks, _failures])
	get_tree().quit(1 if _failures > 0 else 0)

func check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures += 1
		printerr("FAIL [%s] %s" % [_current, msg])

func eq(a, b, msg: String) -> void:
	check(a == b, "%s (got %s, expected %s)" % [msg, str(a), str(b)])
