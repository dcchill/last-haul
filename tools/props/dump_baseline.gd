extends SceneTree
## Records bounds, triangles, materials and collision of every prop kind drawn by the legacy
## code, into tools/props/baseline.json. New models are checked against it.
##   godot --headless --path . --script res://tools/props/dump_baseline.gd

const SOURCES := ["props", "props_urban"]
const OUT := "res://tools/props/baseline.json"

func _init() -> void:
	if FileAccess.file_exists(OUT):
		push_error("baseline.json exists. It describes the legacy models; delete it only on purpose.")
		quit(1)
		return
	seed(1)
	var kinds := {}
	var re := RegEx.create_from_string("(?m)^\\t\\t((?:\"[a-z_0-9]+\"(?:, )?)+):")
	var one := RegEx.create_from_string("\"([a-z_0-9]+)\"")
	for s in SOURCES:
		for m in re.search_all(FileAccess.get_file_as_string("res://scripts/art/%s.gd" % s)):
			for k in one.search_all(m.get_string(1)):
				kinds[k.get_string(1)] = true
	for d in PropRegistry.all():
		kinds[d.kind] = true
	var out := {}
	var names := kinds.keys()
	names.sort()
	for kind in names:
		var e := Props.entry(kind)
		var box: AABB = e.mesh.get_aabb()
		var mats := {}
		var tris := 0
		for i in e.mesh.get_surface_count():
			var n: int = e.mesh.surface_get_array_len(i) / 3
			mats[e.mesh.surface_get_name(i)] = n
			tris += n
		var cols := []
		for c in e.cols:
			var row := []
			for v: Vector3 in c:
				row.append([v.x, v.y, v.z])
			cols.append(row)
		out[kind] = {"min": [box.position.x, box.position.y, box.position.z],
			"max": [box.end.x, box.end.y, box.end.z], "tris": tris, "mats": mats, "cols": cols,
			"surface": e.info.surface, "pen": e.info.pen, "shadow": e.info.shadow}
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(JSON.stringify(out, "\t", true))
	f.close()
	print("baseline: %d kinds" % out.size())
	quit()
