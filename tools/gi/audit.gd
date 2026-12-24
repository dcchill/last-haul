@tool
extends RefCounted
const Policy := preload("res://scripts/core/gi_contributors.gd")

## Offline only. Call inspect() on an instantiated scene or an editor selection.
static func inspect(root: Node, eye: Vector3) -> Dictionary:
	var counts := {}
	var lights := []
	var suspects := []
	var largest := []
	var overrides := {}
	var animated := {}
	for player: AnimationPlayer in root.find_children("*","AnimationPlayer",true,false):
		var target_root := player.get_node_or_null(player.root_node)
		if not target_root: continue
		for name in player.get_animation_list():
			if name=="RESET": continue
			var clip := player.get_animation(name)
			for i in clip.get_track_count():
				if not clip.track_is_enabled(i): continue
				var path := clip.track_get_path(i)
				var target := target_root.get_node_or_null(NodePath(path.get_concatenated_names()))
				if target is Node3D:
					animated[target] = true
	for node: GeometryInstance3D in root.find_children("*","GeometryInstance3D",true,false):
		var category := node.get_class()
		var source := Policy.moving_root(node)
		if source:
			category = source.get_class()
			if source is Door: category = "door"
			if source is LooseItem: category = "pickup"
			if source is Vehicle: category = "vehicle"
			if source is Aircraft: category = "aircraft"
		var p: Node = node
		var moving := source!=null
		while p:
			if animated.has(p): moving = true
			if p is DemTerrain:
				category = "terrain/" + category
				break
			p = p.get_parent()
		if node.has_meta("gi_receiver_only"):
			overrides[str(root.get_path_to(node))] = "receiver only"
		if node.has_meta("gi_category"):
			category = str(node.get_meta("gi_category"))
		var key: String = category + "/" + ["disabled","static","dynamic"][node.gi_mode]
		var visible := node.is_visible_in_tree()
		if not counts.has(key):
			counts[key] = {"total":0,"visible":0,"instances":0}
		counts[key].total += 1
		counts[key].visible += int(visible)
		if node is MultiMeshInstance3D and node.multimesh:
			counts[key].instances += node.multimesh.instance_count
		if node.gi_mode != GeometryInstance3D.GI_MODE_STATIC:
			continue
		if moving or node.get_meta("gi_receiver_only",false):
			suspects.append(str(root.get_path_to(node)))
		if visible:
			var size := (node.global_transform * node.get_aabb()).size.length()
			if largest.size()<10 or largest.back()[0]<size:
				largest.append([size,str(root.get_path_to(node))])
				largest.sort_custom(func(a,b): return a[0]>b[0])
				largest.resize(mini(largest.size(),10))
	for light: Light3D in root.find_children("*","Light3D",true,false):
		var radius := INF
		if light is OmniLight3D: radius = light.omni_range
		if light is SpotLight3D: radius = light.spot_range
		var active := light.is_visible_in_tree() and light.light_energy>0.
		var policy := str(light.get_meta("gi_light","auto"))
		var path := str(root.get_path_to(light))
		if policy!="auto":
			overrides[path] = policy
		if (policy=="direct" and light.light_bake_mode!=Light3D.BAKE_DISABLED) or (policy=="bounce" and light.light_bake_mode!=Light3D.BAKE_DYNAMIC) or (light.light_bake_mode==Light3D.BAKE_STATIC and Policy.moving_root(light)):
			suspects.append(path)
		lights.append([str(root.get_path_to(light)),light.get_class(),light.light_bake_mode,active,light.light_indirect_energy,str(light.global_position),radius if is_finite(radius) else null])
	return {"geometry":counts,"static_movers":suspects,"largest_diagonal_m":largest,"lights":lights,
		"overrides":overrides,"dynamic_in_range_upper_bound":overlap(root,eye),"probes":root.find_children("*","ReflectionProbe",true,false).size()}

## Does not model spot angle, occlusion or influence masks.
static func overlap(root: Node, eye: Vector3) -> int:
	var count := 0
	for light: Light3D in root.find_children("*","Light3D",true,false):
		if light.light_bake_mode!=Light3D.BAKE_DYNAMIC or not light.is_visible_in_tree() or light.light_energy<=0.:
			continue
		var distance := light.global_position.distance_to(eye)
		if light is OmniLight3D and distance>light.omni_range: continue
		if light is SpotLight3D and distance>light.spot_range: continue
		count += 1
	return count
