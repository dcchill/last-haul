extends Node
## Keep every frontage in view, including when the player turns or uses a scope.
## Swap detail on the existing mesh nodes. The PEDS shell, supports, lights,
## interaction targets and room graph stay attached throughout the raid.
const PATH := "res://assets/puas/downtown/"
const CACHE := "res://.godot/puas-skyline/"
const ERROR := .045
const REQUIRED := 165.
const REQUEST := 200.
const RETIRE := 235.
const BUDGET_US := 1400
const QUEUE := 2
var slots: Array[Dictionary] = []
var last := Vector3.INF
var pending := false
var initial := Vector3.ZERO
var swaps := 0
var drops := 0
var urgent := 0
var worst_us := 0
var active := 0
var work_us := 0
var calls := 0
var _manifest := {}
# The Dummy renderer cannot safely allocate material RIDs in the background
# while the player updates its current equipment on the main thread.
var _serial := DisplayServer.get_name()=="headless"
var _verbose := "city-profile" in OS.get_cmdline_user_args()


static func signature(id: String, spec: Dictionary) -> String:
	return "|".join(["1",str(ERROR),Engine.get_version_info().string,
		spec.geometry_sha256,FileAccess.get_sha256(PATH+id+".glb.import")])


func _ready() -> void:
	if FileAccess.file_exists(CACHE+"index.json"):
		var loaded = JSON.parse_string(FileAccess.get_file_as_string(CACHE+"index.json"))
		if loaded is Dictionary:
			_manifest = loaded
	var start := "main_1801"
	for tag in OS.get_cmdline_user_args():
		if tag.begins_with("city-start="):
			start = tag.trim_prefix("city-start=")
	var src := PATH+start+".json"
	if start in preload("res://data/puas/richmond/stage.json").data.properties and ResourceLoader.exists(src):
		var plan: Dictionary = load(src).data
		initial = Vector3(plan.origin[0],0.,plan.origin[2])


func stats() -> Dictionary:
	return {"serial":_serial,"active":active,"loads":swaps,"drops":drops,"urgent":urgent,
		"worst_us":worst_us,"total_us":work_us,"calls":calls}


func _path(slot: Dictionary, full: bool) -> String:
	return PATH+slot.id+".glb" if full else CACHE+slot.id+".scn"


func _fit(slot: Dictionary, packet: PackedScene, high: bool) -> bool:
	if not packet:
		return false
	var geo := packet.instantiate()
	var source_ok: bool = high or geo.get_meta("source","") == slot.source
	var needed: Array = slot.groups.duplicate()
	var updates: Array[Dictionary] = []
	if source_ok:
		for part: MeshInstance3D in geo.find_children("*","MeshInstance3D",true,false):
			if not needed.has(str(part.name)):
				source_ok = false
				break
			needed.erase(str(part.name))
			if part.name == &"Shell":
				continue
			var child := slot.host.get_node_or_null(str(part.name)) as MeshInstance3D
			if not child or not part.mesh or part.transform != child.transform \
					or part.mesh.get_surface_count() != child.mesh.get_surface_count() \
					or not child.mesh.get_aabb().is_equal_approx(part.mesh.get_aabb()):
				source_ok = false
				break
			var materials: Array[Material] = []
			for index in part.mesh.get_surface_count():
				var mat := child.get_active_material(index)
				var incoming := part.mesh.surface_get_material(index)
				if not mat or not incoming or mat.resource_name != incoming.resource_name:
					source_ok = false
					break
				materials.append(mat)
			if not source_ok:
				break
			updates.append({"node":child,"mesh":part.mesh,"materials":materials})
	geo.free()
	if not source_ok or not needed.is_empty():
		return false
	for update in updates:
		update.node.mesh = update.mesh
		for index in update.materials.size():
			update.node.set_surface_override_material(index,update.materials[index])
	slot.high = high
	active += 1 if high else -1
	if high:
		swaps += 1
	else:
		drops += 1
	return true


func offer(host: Node3D, plan: Dictionary, spec: Dictionary, palette: Node3D) -> bool:
	var center := host.to_global(Vector3(0.,0.,-plan.depth*.5))
	center.y = 0.
	var radius := Vector2(plan.width,plan.depth).length()*.5
	var high := center.distance_to(initial)-radius<REQUEST
	var source := signature(plan.id,spec)
	var slot := {"id":plan.id,"host":host,"groups":spec.groups,"source":source,
		"center":center,"radius":radius,"high":high,"loading":"","distance":INF}
	if _manifest.get(plan.id,"") != source or not FileAccess.file_exists(_path(slot,false)):
		push_error("Build the local skyline cache before enabling city-lod")
		return false
	var packet := ResourceLoader.load(_path(slot,high)) as PackedScene
	if not packet:
		return false
	var geo := packet.instantiate()
	var ok: bool = (high or geo.get_meta("source","") == source) \
		and get_parent().call("_skin",geo,host,spec,palette)
	geo.free()
	if high:
		active += 1
	slots.append(slot)
	return ok


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or not camera.is_inside_tree():
		return
	var position := camera.global_position
	position.y = 0.
	if not pending and position.distance_squared_to(last)<.25:
		return
	var begin := Time.get_ticks_usec()
	var count := swaps+drops
	var queue := 0
	var due: Array[Dictionary] = []
	for slot in slots:
		slot.distance = slot.center.distance_to(position)-slot.radius
		if not slot.loading.is_empty():
			queue += 1
			due.append(slot)
		elif slot.high and slot.distance>RETIRE or not slot.high and slot.distance<REQUEST:
			due.append(slot)
	due.sort_custom(func(a,b): return a.distance < b.distance)
	pending = not due.is_empty()
	for slot in due:
		var close: bool = slot.distance <= REQUIRED and not slot.high
		if not close and Time.get_ticks_usec() > begin+BUDGET_US:
			break
		if _serial:
			var scene := ResourceLoader.load(_path(slot,not slot.high),"PackedScene") as PackedScene
			if close:
				urgent += 1
			if not _fit(slot,scene,not slot.high):
				_failed(slot)
				return
			continue
		if slot.loading.is_empty():
			if queue >= QUEUE and not close:
				continue
			slot.loading = _path(slot,not slot.high)
			if ResourceLoader.load_threaded_request(slot.loading,"PackedScene") != OK:
				slot.loading = ""
				_failed(slot)
				return
			queue += 1
		var status := ResourceLoader.load_threaded_get_status(slot.loading)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			if not close:
				continue
			urgent += 1
		var packed := ResourceLoader.load_threaded_get(slot.loading) as PackedScene
		slot.loading = ""
		queue -= 1
		if not packed:
			_failed(slot)
			return
		if (slot.high and slot.distance > RETIRE or not slot.high and slot.distance < REQUEST) \
				and not _fit(slot,packed,not slot.high):
			_failed(slot)
			return
	last = position
	var elapsed := Time.get_ticks_usec()-begin
	worst_us = maxi(worst_us,elapsed)
	work_us += elapsed
	calls += 1
	if _verbose and count != drops+swaps:
		print("CITY LOD ",stats())


func _failed(slot: Dictionary) -> void:
	set_process(false)
	push_error("Failed to restore original shell details " + slot.id)
	get_tree().quit(1)


func _exit_tree() -> void:
	for slot in slots:
		if not slot.loading.is_empty():
			ResourceLoader.load_threaded_get(slot.loading)
