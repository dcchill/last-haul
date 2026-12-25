extends Node
## Keep the drawer, door, inventory and collision graph in place. Stream only
## the imported shop furniture, stock batches and their local light sources.
## The same builder that fits the shop writes a compact static support scene.
const Interior := preload("city_furnish.gd")
const Binding := preload("city_bindings.gd")
const ROOT := Binding.BAKED + "/supports/"
const REQUEST := 85.
const REQUIRED := 67.
const RETIRE := 103.
const BUDGET_US := 1100
var _cells: Array[Dictionary] = []
# The regional cache uses weak references. Keep one set alive for this raid
# without pinning other regions or duplicating it each time a parcel returns.
var _banks := {}
var _weathered := {}
var _strip: Mesh
var _verbose := "city-profile" in OS.get_cmdline_user_args()
var _last := Vector3.INF
var _pending := false
var swaps := 0
var returns := 0
var peak := 0
var urgent := 0
var drops := 0
var work_us := 0
var worst_us := 0
var _initialized := false
var local_ranges := false
var vacancy: RefCounted


static func _solids(node: Node, root: Node) -> void:
	for child: Node in node.get_children():
		if child is VisualInstance3D:
			child.free()
		else:
			child.owner = root
			_solids(child,root)


static func write(host: Node3D, plan: Dictionary) -> bool:
	if DirAccess.make_dir_recursive_absolute(ROOT) != OK:
		return false
	var source := host.get_node("Fittings")
	var clone := source.duplicate(0)
	_solids(clone,clone)
	clone.set_meta("plan",Binding.signature(plan))
	var scene := PackedScene.new()
	var ok := not clone.find_children("*","CollisionShape3D",true,false).is_empty() \
		and scene.pack(clone) == OK and ResourceSaver.save(scene,ROOT+plan.id+".scn",ResourceSaver.FLAG_COMPRESS) == OK
	clone.free()
	return ok


func register(host: Node3D, plan: Dictionary) -> bool:
	var path: String = ROOT+plan.id+".scn"
	var packed := ResourceLoader.load(path,"PackedScene") as PackedScene
	if not packed:
		return false
	var body := packed.instantiate()
	if body.name != &"Fittings" or body.get_meta("plan","") != Binding.signature(plan) \
			or not body.find_children("*","VisualInstance3D",true,false).is_empty():
		body.free()
		push_error("Rebuild supports for " + plan.id)
		return false
	host.add_child(body)
	var extent := Vector3(plan.width*.5,0,plan.depth*.5)
	var origin := host.to_global(Vector3(0,0,-extent.z))
	_cells.append({"host":host,"plan":plan,"center":origin,"radius":extent.length(),
		"layer":null,"shop":null,"next":0,"distance":INF,"ever":false})
	if local_ranges:
		_pending = true
	return true


func _release(cell: Dictionary) -> void:
	if cell.layer:
		cell.layer.free()
		cell.layer = null
		drops += 1
	elif cell.shop:
		cell.shop._root.free()
	cell.shop = null
	cell.next = 0


func _step(cell: Dictionary, deadline: int) -> bool:
	var p: Dictionary = cell.plan
	if not cell.shop:
		var shop := Interior.Installation.new()
		cell.shop = shop
		shop._libraries = _banks
		shop._coated = _weathered
		shop._tubes = _strip
		shop.begin(p,cell.host)
		if vacancy and shop.history:
			shop.history.woodlands = true
		for group: String in shop.GROUPS.get(shop.family, []):
			if not cell.host.get_node_or_null(group) is MeshInstance3D:
				return false
	var build: Interior.Installation = cell.shop
	while cell.next < p.fixtures.size():
		if not build.install(p.fixtures[cell.next]):
			return false
		cell.next += 1
		if deadline and Time.get_ticks_usec() > deadline:
			return true
	if not build.finish():
		return false
	if build._tubes:
		_strip = build._tubes
	var layer: Node3D = build._root
	# The copied supports are already in the raid and carry the search IDs.
	for collision: CollisionObject3D in layer.find_children("*","CollisionObject3D",true,false):
		collision.free()
	for node: Node in layer.find_children("*","Node3D",true,false):
		if node.has_meta("fixture_id"):
			node.remove_meta("fixture_id")
		if local_ranges and node is Light3D and node.shadow_enabled:
			node.distance_fade_enabled = true
			node.distance_fade_shadow = 8.
			node.distance_fade_length = 6.
		if node is GeometryInstance3D and node.visibility_range_end == 0:
			var reach := Zone.INDOOR_RANGE
			if local_ranges:
				# Shelf goods and small hardware have no street silhouette.
				var span: float = node.get_aabb().size.length()
				reach = 22. if span<.7 else (38. if span<3.5 else reach)
			DistanceFade.settle(node,reach,5.)
	if vacancy:
		vacancy.retail(layer,p)
	layer.name = "RetailDetail"
	cell.host.add_child(layer)
	cell.layer = layer
	cell.shop = null
	swaps += 1
	if cell.ever:
		returns += 1
	cell.ever = true
	return true


func stats() -> Dictionary:
	return {"total":_cells.size(),"resident":swaps-drops,"peak":peak,"installed":swaps,
		"retired":drops,"revisits":returns,"urgent":urgent,"work_us":work_us,"peak_frame_us":worst_us}


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera or not camera.is_inside_tree():
		return
	var position := camera.global_position
	position.y = 0
	if not _pending and position.distance_squared_to(_last) < .25:
		return
	var begin := Time.get_ticks_usec()
	var due: Array[Dictionary] = []
	var count := drops+swaps
	for cell in _cells:
		var offset: Vector3 = position-cell.center
		offset.y = 0
		cell.distance = offset.length()-cell.radius
		if cell.distance <= (48. if local_ranges else REQUEST) and not cell.layer:
			due.append(cell)
		elif cell.distance > (62. if local_ranges else RETIRE) and (cell.layer or cell.shop):
			_release(cell)
	due.sort_custom(func(a,b): return a.distance < b.distance)
	_pending = false
	for cell in due:
		var close: bool = cell.distance <= (30. if local_ranges else REQUIRED)
		if close and _initialized:
			urgent += 1
		if not close and Time.get_ticks_usec() >= begin+BUDGET_US:
			_pending = true
			break
		if not _step(cell,0 if close else begin+BUDGET_US):
			set_process(false)
			push_error("Invalid interior at " + cell.plan.id)
			get_tree().quit(1)
			return
		_pending = _pending or not cell.layer
	_last = position
	peak = maxi(peak,swaps-drops)
	var elapsed := Time.get_ticks_usec()-begin
	work_us += elapsed
	if _initialized:
		worst_us = maxi(worst_us,elapsed)
	_initialized = true
	if _verbose and count != drops+swaps:
		print("CITY stream ", JSON.stringify(stats()))


func _exit_tree() -> void:
	for cell in _cells:
		if cell.shop:
			_release(cell)
