extends RefCounted
## Optional extension of the normal Deane / Franklin retirement test.
## Walk the observation camera back at six metres per second, leaving
## gameplay and the player's physical body at the closed entrance.
const PACE := 6.
var cells: Node
var _initial := {}
var _far := {}
var _identity := {}
var _start := Vector3.ZERO


func _snapshot() -> Dictionary:
	var result := {}
	for cell: Dictionary in cells.get("slots"):
		for key: String in cell.groups:
			var path := "Shell/Shell" if key=="Shell" else key
			var mesh := cell.host.get_node(path) as MeshInstance3D
			var materials := []
			for i in mesh.mesh.get_surface_count():
				materials.append(mesh.get_active_material(i).get_instance_id())
			result[mesh.get_instance_id()] = [mesh.global_transform,mesh.mesh.get_aabb(),
				mesh.visible,mesh.cast_shadow,materials,mesh.mesh.get_instance_id() if key=="Shell" else 0]
	return result


func leave(test: Node, remote: Camera3D) -> void:
	cells = test.raid.site.get_node("ExteriorCells")
	_identity = _snapshot()
	_initial = cells.call("stats")
	# A single survey move can retire the whole cluster. Wait on the
	# asynchronous jobs, including machines running uncapped headlessly.
	_start = remote.global_position
	remote.look_at(test.site.global_position)
	await test._ticks(6)
	for batch in 180:
		if not cells.get("pending"):
			break
		await test._ticks(6)
	_far = cells.call("stats")
	test._check(_far.drops>_initial.drops and _far.active<_initial.active,"distant levels installed")
	test._check(_snapshot()==_identity,"same shell nodes, materials and PEDS at distance")
	remote.look_at(_start+Vector3(-.79,0.,-.63))
	await test._ticks(30)
	remote.look_at(test.site.global_position)
	await test._ticks(30)
	var turn: Dictionary = cells.call("stats")
	test._check(turn.loads==_far.loads and turn.drops==_far.drops,"no reload on reversal")


func approach(test: Node, remote: Camera3D, standing: Vector3) -> void:
	var target := standing + Vector3.UP*1.6
	var length := _start.distance_to(target)
	var frames := ceili(length*Engine.physics_ticks_per_second/PACE)
	for i in frames:
		remote.global_position = _start.lerp(target,float(i+1)/frames)
		await test._ticks(1)
	await test._ticks(18)
	var restored: Dictionary = cells.call("stats")
	test._check(restored.loads>_far.loads and restored.active>=_initial.active,
		"full surrounding detail restored")
	test._check(_snapshot()==_identity,"same shell nodes, materials and PEDS after return")
	test._check(restored.urgent==_initial.urgent,"no blocking requests at approach speed")
	print("CITY skyline cycle ",JSON.stringify({"groups":_identity.size(),"distance":length,
		"speed":PACE,"initial":_initial,"far":_far,"returned":restored}))
