extends Node
## Headless test runner.
##   godot --headless --path . res://tests/test_runner.tscn
## Exits with code 0 when every test passes, 1 otherwise.

var _failures := 0
var _checks := 0
var _current := ""

func _ready() -> void:
	Profile.save_path = "user://test_profile.json"
	var suites: Array = [
		preload("res://tests/test_inventory.gd").new(),
		preload("res://tests/test_profile.gd").new(),
	]
	for extra in ["res://tests/test_compile.gd", "res://tests/test_raid.gd", "res://tests/test_ai.gd", "res://tests/test_ui.gd", "res://tests/test_loop.gd"]:
		if ResourceLoader.exists(extra):
			var sc = load(extra)
			if sc == null or not sc.can_instantiate():
				_failures += 1
				printerr("FAIL could not compile ", extra)
			else:
				suites.append(sc.new())
	for suite in suites:
		suite.t = self
		for m in suite.get_method_list():
			var n: String = m.name
			if n.begins_with("test_"):
				_current = "%s.%s" % [suite.get_script().resource_path.get_file().get_basename(), n]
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
