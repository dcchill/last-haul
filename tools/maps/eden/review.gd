extends Node
## Orthographic plans of the campus greybox, cut 1.9 m above each floor, rooms named:
##   godot --path . --position -4000,-4000 res://tools/maps/eden/review.tscn -- <out dir>

const Plan := preload("res://tools/maps/eden/plan.gd")
const ROOT := "res://scenes/maps/everglades/eden/"
## view -> [scene, hidden meshes, ortho width m, centre x, z, room data, floor height]
const SHEETS := {
	"plan_hq_ground": ["headquarters", ["Upper", "Roof"], 86.0, 0.0, 0.0, "HQ_GROUND", 0.06],
	"plan_hq_upper": ["headquarters", ["Roof"], 86.0, 0.0, 0.0, "HQ_UPPER", 4.24],
	"plan_visitor_center": ["visitor_center", ["Roof"], 84.0, 0.0, 0.0, "VC_ROOMS", 0.06],
	"plan_conservatory": ["conservatory", ["Roof"], 60.0, 0.0, 0.0, "", 0.06],
	"plan_campus": ["campus", [], 232.0, -118.0, 124.0, "", 0.0],
}
const GH_LABELS := [["Entry display", 0, -11.5], ["Palm house", 0, -5.6], ["Fern and orchid house", 11.5, 0], ["Water house", -11.5, -6.5],
		["Propagation", 0, 13.5], ["Gardener's store", 10, 12.5], ["NW breach", -7.5, -9.5]]

func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.17, 0.2, 0.16)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.77, 0.8)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.rotation_degrees = Vector3(-90, 0, 0)
	cam.far = 200.0
	add_child(cam)
	for view: String in SHEETS:
		var s: Array = SHEETS[view]
		var scene: Node3D = (load(ROOT + s[0] + ".tscn") as PackedScene).instantiate()
		add_child(scene)
		for l in scene.find_children("*", "OmniLight3D", true, false):
			l.visible = false
		for hide: String in s[1]:
			var mi := scene.get_node_or_null(hide)
			if mi != null:
				mi.visible = false
		var upper_hidden: bool = "Upper" in s[1]
		for n: Node in scene.find_children("*", "Node3D", true, false):
			if n is Label3D:
				(n as Label3D).visible = false
			var script: Script = n.get_script()
			if script == null:
				continue
			var file := script.resource_path.get_file()
			if file == "map_prop.gd":
				var prop := MeshInstance3D.new()
				prop.mesh = Props.entry(n.kind).mesh
				n.add_child(prop)
			elif file == "map_door.gd" and not (upper_hidden and n.position.y > 2.0):
				var leaf := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(n.width, 0.1, 0.12)
				leaf.mesh = box
				leaf.position = Vector3(n.width * 0.5, 0.1, 0)
				n.add_child(leaf)
		sun.shadow_enabled = view == "plan_campus"
		# Poche: fill whatever the section cuts through, so walls read as walls.
		if view != "plan_campus":
			var cut := float(s[6]) + 1.3
			var ink := StandardMaterial3D.new()
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			ink.albedo_color = Color(0.93, 0.93, 0.9)
			for cs: CollisionShape3D in scene.find_children("*", "CollisionShape3D", true, false):
				var shape := cs.shape as BoxShape3D
				var xf := cs.global_transform
				var box := xf * AABB(-shape.size * 0.5, shape.size)
				if box.position.y > cut or box.end.y < cut:
					continue
				var fill := MeshInstance3D.new()
				var mesh := BoxMesh.new()
				mesh.size = Vector3(shape.size.x, 0.02, shape.size.z)
				fill.mesh = mesh
				fill.material_override = ink
				scene.add_child(fill)
				fill.global_transform = Transform3D(xf.basis, Vector3(xf.origin.x, cut, xf.origin.z))
		var labels: Array = GH_LABELS.duplicate() if s[0] == "conservatory" else []
		if s[5] != "":
			for r: Array in (Plan as Script).get_script_constant_map()[s[5]].values():
				labels.append([r[4], (r[0] + r[2]) * 0.5, (r[1] + r[3]) * 0.5])
		if view == "plan_campus":
			labels = [["MAIN HQ", Plan.HQ_AT.x, Plan.HQ_AT.y], ["VISITOR CENTER", Plan.VC_AT.x, Plan.VC_AT.y], ["CONSERVATORY", Plan.GH_AT.x, Plan.GH_AT.y],
					["PARKING", -132.0, 143.0], ["ACCESS ROAD", -32.0, 150.0], ["RIVER WALK", -98.0, 80.0], ["SERVICE YARD", -183.0, 92.0], ["MONUMENT", -29.0, 129.0]]
		var texts: Array = []
		for def: Array in labels:
			var t := Label3D.new()
			t.text = String(def[0]) if view == "plan_campus" else "
".join(String(def[0]).split(" "))
			t.font_size = 48
			t.pixel_size = s[2] / (2600.0 if view == "plan_campus" else 4400.0)
			t.outline_size = 14
			t.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			t.no_depth_test = true
			t.position = Vector3(def[1], 12.0 if view == "plan_campus" else float(s[6]) + 1.6, def[2])
			add_child(t)
			texts.append(t)
		cam.size = s[2] * 9.0 / 16.0
		cam.position = Vector3(s[3], 60.0 if view == "plan_campus" else float(s[6]) + 1.9, s[4])
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, view])
		print("saved ", view)
		scene.free()
		for t: Node in texts:
			t.free()
	get_tree().quit()
