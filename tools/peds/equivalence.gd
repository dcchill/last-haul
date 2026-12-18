extends SceneTree
## Compare two builds independently of resource paths, generation receipts,
## cache keys and Godot's internal serialization IDs. Arguments are path pairs.
func _initialize() -> void:
	var paths := OS.get_cmdline_user_args()
	var ok := paths.size()>0 and paths.size()%2==0
	for i in range(0,paths.size()-1,2):
		var same := equivalent(load(paths[i]),load(paths[i+1]))
		print("PEDS render equivalence ",paths[i]," ",paths[i+1]," ",same)
		ok = ok and same
	quit(0 if ok else 1)

func equivalent(first: Resource, second: Resource) -> bool:
	if not first or not second:
		return false
	var a: Dictionary = first.get_meta("items")
	var b: Dictionary = second.get_meta("items")
	if a.keys()!=b.keys():
		return false
	for path in a:
		for key in ["details","weights","salt","masks","climate","usage","wind","streamed","decal_limit","offset"]:
			if a[path].get(key)!=b[path].get(key):
				printerr("Changed ",path," ",key)
				return false
		var left: Array = a[path].surfaces
		var right: Array = b[path].surfaces
		if left.size()!=right.size():
			return false
		for i in left.size():
			for key in ["families","path","bounds"]:
				if left[i][key]!=right[i][key]:
					return false
			for slot in left[i].families.size():
				if left[i].mesh.surface_get_name(slot)!=right[i].mesh.surface_get_name(slot):
					return false
				if left[i].mesh.surface_get_arrays(slot)!=right[i].mesh.surface_get_arrays(slot):
					printerr("Changed geometry ",path," ",i," ",slot)
					return false
	return true
