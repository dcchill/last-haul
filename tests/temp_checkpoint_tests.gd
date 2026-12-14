extends Node
## Headless test runner.
##   godot --headless --path . res://tests/test_runner.tscn
## Set LH_SUITES=raid,ai to run only those suites.
## Exits with code 0 when every test passes, 1 otherwise.

var _failures := 0
var _checks := 0
var _current := ""

func _ready() -> void:
	Profile.save_path = "user://test_profile_%d.json" % OS.get_process_id()
	var suites: Array = []
	for name in OS.get_environment("LH_SUITES").split(","):
		var extra := "res://tests/test_%s.gd" % name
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

