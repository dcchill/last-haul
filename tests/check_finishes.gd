extends "res://tests/run_tests.gd"
## Run the same material regressions as the main suites without unrelated
## navigation, rig conversion or full geometry stress tests.
func _ready() -> void:
	Profile.save_path = "user://test_finishes_%d.json" % OS.get_process_id()
	var items := preload("res://tests/test_art_direction.gd").new()
	var kit := preload("res://tests/test_kit.gd").new()
	var props := preload("res://tests/test_props.gd").new()
	var modular := preload("res://tests/test_modular_props.gd").new()
	for suite in [items, kit, props, modular]:
		suite.t = self
	for test: Callable in [
		items.test_sewing_follows_the_asset_family,
		items.test_unfinished_item_is_rejected,
		items.test_loot_finishes,
		kit.test_remat_maps_legacy_keys_onto_the_library,
		kit.test_every_material_key_builds,
		kit.test_every_model_matches_its_entry,
		modular.test_every_condition_builds,
		props.test_every_variant_builds,
	]:
		_current = test.get_method()
		var start := _checks
		test.call()
		if _checks == start:
			check(false, "No checks ran")
		print(_current, "  ", _checks - start, " checks")
	Profile.delete_save()
	print("Material review  ", _checks, " checks, ", _failures, " failures")
	get_tree().quit(1 if _failures else 0)
