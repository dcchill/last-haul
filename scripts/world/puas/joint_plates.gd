extends RefCounted
## An explicit, stage-bound inspection overlay. Validate all buildings once
## before moving the camera. Never mutate a manifest or a shared pose library.
const FILE := "res://.godot/joint_views.json"
const OUTDOOR := ["street","front","corner","east","west","rear","roof","approach","threshold","dock","balconies","delivery"]
var digest := ""
var _schedule := {}


func setup(args: PackedStringArray, buildings: Dictionary, native: Callable) -> bool:
	var flags := Array(args).filter(func(arg): return arg.begins_with("city-joint"))
	if flags.is_empty():
		return true
	if flags.size()!=1 or not FileAccess.file_exists(FILE):
		return false
	digest = FileAccess.get_sha256(FILE)
	if digest.is_empty() or flags[0] != "city-joint="+digest:
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if not data is Dictionary or data.get("schema")!="puas-joint-views/2" \
			or not data.get("inputs") is Dictionary or not data.get("changes") is Dictionary \
			or not data.get("authored") is Dictionary or data.authored.size()!=buildings.size() \
			or not buildings.has_all(data.changes.keys()):
		return false
	var files := ["data/puas/richmond/stage.json","assets/puas/downtown/baked/routes.res","assets/puas/streets.scn"]
	for id: String in buildings:
		for suffix: String in [".json",".assembly.json",".glb"]:
			files.append("assets/puas/downtown/"+id+suffix)
	if files.size()!=data.inputs.size():
		return false
	for path: String in files:
		if not data.inputs.get(path) or FileAccess.get_sha256("res://"+path)!=data.inputs[path]:
			return false
	for id: String in buildings:
		var plan: Dictionary = buildings[id].plan
		var frames: Dictionary = native.call(plan)
		if not _matches(frames,data.authored.get(id,{})):
			return false
		var patch: Dictionary = data.changes.get(id,{})
		for key: String in patch:
			if not _valid(patch[key]):
				return false
			if key in OUTDOOR:
				if key not in frames or patch[key][6]!=frames[key][6]:
					return false
				for room: Dictionary in plan.rooms:
					if room.reachable and room.id==key:
						return false
			elif key in frames or not _companion(key,patch):
				return false
	_schedule = data.changes
	return true


static func _matches(frames: Dictionary, authored: Dictionary) -> bool:
	if frames.is_empty() or frames.size()!=authored.size():
		return false
	for key: String in frames:
		if not _valid(authored.get(key)) or frames[key].size()!=7:
			return false
		for i in 7:
			if absf(float(authored[key][i])-float(frames[key][i]))>.000001:
				return false
	return true


static func _valid(view) -> bool:
	if not view is Array or view.size()!=7:
		return false
	for value in view:
		if not (value is float or value is int) or not is_finite(float(value)):
			return false
	return view[6]>20 and view[6]<100


static func _companion(key: String, patch: Dictionary) -> bool:
	for name: String in OUTDOOR:
		if name in patch and key in ["joint_"+name+"_seam","joint_"+name+"_walk"]:
			return true
	return false


func apply(id: String, original: Dictionary, record: Dictionary) -> Dictionary:
	if digest.is_empty():
		return original
	record["joint_sha256"] = digest
	record["authored"] = original
	var views := original.duplicate()
	views.merge(_schedule.get(id,{}),true)
	return views
