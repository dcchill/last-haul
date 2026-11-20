extends RefCounted
## Loads every script so a compile error anywhere fails the suite.

var t

func test_all_scripts_compile() -> void:
	var files := []
	_collect("res://scripts", files)
	for f in files:
		var s = load(f)
		t.check(s != null and s.can_instantiate(), "compiles: %s" % f)
	t.check(files.size() > 30, "found scripts (%d)" % files.size())

func _collect(dir: String, out: Array) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for f in d.get_files():
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for sub in d.get_directories():
		_collect(dir + "/" + sub, out)
