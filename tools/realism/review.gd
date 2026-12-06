extends Node
## Renders Enhanced Stylized Realism review views to PNG and prints render measurements.
##   godot --path . --position -4000,-4000 res://tools/realism/review.tscn -- <view> <out.png>
## Views:
##   materials[:condition[:0|1]]  family x variant board (sun overcast interior flashlight); 0/1 = half
##   colours                 every colour of every family
##   rooms:<name|all>[:h334|h424][:cutaway|flashlight|loose|noprobe]  the kit test rooms
##   props[:condition]       the representative props, with a 1.8 m figure
##   modules                 every architecture module, laid out in rows
##   perf                    measures scenes at 1920x1080 and writes a CSV to <out>

var view := "materials"
var out := "user://review.png"
var cam: Camera3D
var stage: Node3D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		view = args[0]
	if args.size() > 1:
		out = args[1]
	Profile.save_path = "user://review_profile.json"
	get_window().size = Vector2i(1600, 1000)
	RealismStudio.clean_screen()
	stage = Node3D.new()
	add_child(stage)
	cam = Camera3D.new()
	cam.near = 0.05
	stage.add_child(cam)
	if view == "perf":
		await _perf(out)
		get_tree().quit()
		return
	_build(view.split(":"))
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	measure(view)
	get_tree().quit()

func _build(parts: PackedStringArray) -> void:
	match parts[0]:
		"materials":
			var condition := parts[1] if parts.size() > 1 else "sun"
			var board := RealismStudio.material_board()
			stage.add_child(board)
			# A third argument picks the upper (0) or lower (1) half for a closer look.
			if parts.size() > 2:
				var y := 8.65 if parts[2] == "0" else 2.9
				look(Vector3(2.3, y + 0.5, 9.2), Vector3(2.3, y, 0), 38)
			else:
				look(Vector3(2.5, 5.9, 17.2), Vector3(2.5, 5.8, 0), 40)
			RealismStudio.light(stage, condition, cam)
		"colours":
			stage.add_child(RealismStudio.colour_board())
			look(Vector3(2.3, 3.4, 10.0), Vector3(2.3, 3.3, 0), 40)
			RealismStudio.light(stage, "overcast", cam)
		"rooms":
			_rooms(parts)
		"props":
			_props(parts)
		"modules":
			_modules()
		_:
			push_error("unknown view " + view)

func look(from: Vector3, at: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, at)

## One line of render counters for the frame just drawn.
func measure(label: String) -> void:
	var rs := RenderingServer
	print("PERF %s draw_calls=%d prims=%d objects=%d texture_mb=%.1f buffer_mb=%.1f video_mb=%.1f fps=%.0f" % [label,
		rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
		rs.get_rendering_info(rs.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
		rs.get_rendering_info(rs.RENDERING_INFO_BUFFER_MEM_USED) / 1048576.0,
		rs.get_rendering_info(rs.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		Engine.get_frames_per_second()])

## Eye-height and cutaway views of the kit rooms. "loose" places every module as its own
## node, to measure what merging saves.
func _rooms(parts: PackedStringArray) -> void:
	var which := parts[1] if parts.size() > 1 else "all"
	var height := ""
	var flags: Array = []
	for p in Array(parts).slice(2):
		if KitRooms.HEIGHTS.has(p):
			height = p
		else:
			flags.append(p)
	var dark := "flashlight" in flags
	var cut := "cutaway" in flags or which == "all"
	stage.add_child(RealismStudio.environment("flashlight" if dark else ("sun" if cut else "interior")))
	var names: Array = KitRooms.ROOMS if which == "all" else [which]
	var room: Node3D
	for name: String in names:
		room = KitRooms.build(name, height, not "loose" in flags)
		var layout: Array = KitRooms.LAYOUT[name]
		if which == "all":
			room.position = layout[1]
			room.rotation_degrees.y = layout[2]
		stage.add_child(room)
		if cut:
			_cut_ceiling(room)
		if not "noprobe" in flags:
			_probe(room, height if height != "" else layout[0])
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120, 60)
	ground.mesh = plane
	ground.material_override = PbrLib.get_mat("pbr_concrete_dark@dirty")
	ground.position = Vector3(24, -0.07, 0)
	stage.add_child(ground)
	if cut:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-55, -30, 0)
		sun.light_energy = 1.1
		sun.shadow_enabled = true
		stage.add_child(sun)
	if which == "all":
		look(Vector3(25, 22, 22), Vector3(25, 0, 3.5), 52)
		return
	var views := {
		"lab": [Vector3(6.75, 1.62, 3.15), Vector3(2.0, 0.95, 1.1)],
		"corridor": [Vector3(0.7, 1.62, 1.55), Vector3(8.0, 1.7, 1.15)],
		"office": [Vector3(3.9, 1.62, 6.7), Vector3(1.9, 0.9, 1.6)],
		"plant": [Vector3(8.4, 1.62, 6.0), Vector3(2.0, 1.7, 1.2)],
	}
	if cut:
		var c: Vector3 = room.get_meta("inside")
		look(c + Vector3(4.5, 9.0, 7.0), Vector3(c.x, 0.6, c.z - 0.8), 50)
	else:
		look(views[which][0], views[which][1], 75)
	if dark:
		for light: Light3D in stage.find_children("*", "OmniLight3D", true, false):
			light.visible = false
		cam.add_child(RealismStudio.flashlight())

## Cutaway: trims the merged shell above head height so the room can be seen from above.
func _cut_ceiling(room: Node3D) -> void:
	for node in room.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.name == "Merged":
			mi.mesh = _below(mi.mesh, 2.85)

## The triangles of `mesh` that lie below `height`.
func _below(mesh: Mesh, height: float) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count := idx.size() if not idx.is_empty() else v.size()
		var kept := 0
		for t in range(0, count, 3):
			var tri := [t, t + 1, t + 2]
			if not idx.is_empty():
				tri = [idx[t], idx[t + 1], idx[t + 2]]
			if minf(v[tri[0]].y, minf(v[tri[1]].y, v[tri[2]].y)) >= height:
				continue
			for k in tri:
				st.set_normal(a[Mesh.ARRAY_NORMAL][k])
				st.set_uv(a[Mesh.ARRAY_TEX_UV][k])
				var p: Vector3 = v[k]
				st.add_vertex(Vector3(p.x, minf(p.y, height), p.z))
			kept += 1
		if kept == 0:
			continue
		st.generate_tangents()
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
	return out

func _probe(room: Node3D, height: String) -> void:
	var box := AABB()
	for p: Vector2 in (room.get_meta("spec").outline as Array):
		box = AABB(Vector3(p.x, 0, p.y), Vector3.ZERO) if box.size == Vector3.ZERO and box.position == Vector3.ZERO else box.expand(Vector3(p.x, 0, p.y))
	var h: float = KitRooms.HEIGHTS[height]
	var probe := ReflectionProbe.new()
	probe.size = Vector3(box.size.x, h, box.size.z)
	probe.position = box.get_center() + Vector3(0, h / 2.0, 0)
	probe.interior = true
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	room.add_child(probe)

func _props(parts: PackedStringArray) -> void:
	var condition := parts[1] if parts.size() > 1 else "overcast"
	var rows := [["medical_cabinet", "filing_cabinet", "metal_shelving", "industrial_workbench"],
		["office_desk", "medical_cart", "storage_container", "microscope", "electrical_panel", "industrial_wall_lamp"]]
	for r in rows.size():
		var x := 0.0
		for name: String in rows[r]:
			var w := KitLib.size_of(name).x
			x += w / 2.0
			var n := KitLib.instance(name, {"lights": condition != "overcast" and condition != "sun"})
			var e := KitLib.entry(name)
			var lift := 1.1 if e.anchor == "wall" else 0.0
			if name == "microscope":
				lift = 0.75
				var stand := MeshInstance3D.new()
				var box := BoxMesh.new()
				box.size = Vector3(0.5, 0.75, 0.6)
				stand.mesh = box
				stand.material_override = PbrLib.get_mat("pbr_metal_painted_grey")
				stand.position = Vector3(x, 0.375, r * 2.4)
				stage.add_child(stand)
			n.position = Vector3(x, lift, r * 2.4)
			stage.add_child(n)
			x += w / 2.0 + 0.45
	var figure := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.height = 1.75
	capsule.radius = 0.2
	figure.mesh = capsule
	figure.material_override = PbrLib.get_mat("pbr_plastic_blue")
	figure.position = Vector3(-0.6, 0.875, 2.4)
	stage.add_child(figure)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 12)
	floor_mesh.mesh = plane
	floor_mesh.material_override = PbrLib.get_mat("pbr_concrete_grey@aged")
	floor_mesh.position = Vector3(3, 0, 1)
	stage.add_child(floor_mesh)
	look(Vector3(3.2, 3.3, 8.0), Vector3(2.8, 0.7, 0.8), 45)
	RealismStudio.light(stage, condition, cam)

func _modules() -> void:
	var names: Array = KitLib.index().keys().filter(func(k): return KitLib.entry(k).group == "arch" and not k.ends_with("h424"))
	names.sort()
	var x := 0.0
	var z := 0.0
	for name: String in names:
		var size := KitLib.size_of(name)
		var width := maxf(size.x, 0.4)
		if x + width > 26.0:
			x = 0.0
			z += 4.0
		var e := KitLib.entry(name)
		var n := KitLib.instance(name, {"lights": false})
		var lift := 0.0
		if e.anchor == "ceiling":
			lift = 2.2
		elif e.anchor == "wall":
			lift = 0.9
		n.position = Vector3(x - float(e.min[0]), lift - minf(float(e.min[1]), 0.0) if e.anchor == "floor" else lift, z - float(e.min[2]) * 0.0)
		stage.add_child(n)
		x += width + 0.5
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(50, 50)
	floor_mesh.mesh = plane
	floor_mesh.material_override = PbrLib.get_mat("pbr_concrete_dark")
	floor_mesh.position = Vector3(13, -0.08, z / 2)
	stage.add_child(floor_mesh)
	look(Vector3(13, 19, z + 17), Vector3(13, 0, z * 0.45), 52)
	RealismStudio.light(stage, "sun", cam)

# ------------------------------------------------------------------ measurements

const PERF_COLUMNS := ["scene", "draw_calls", "primitives", "objects", "gpu_ms", "cpu_render_ms", "texture_mb", "video_mb", "build_ms"]

func _perf(path: String) -> void:
	get_window().size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var rows: Array = [PERF_COLUMNS]
	var cases := ["empty", "materials", "props:overcast", "rooms:lab:h334:noprobe", "rooms:all"]
	for room: String in KitRooms.ROOMS:
		cases.append("rooms:%s:%s:eye" % [room, KitRooms.LAYOUT[room][0]])
		cases.append("rooms:%s:%s:loose" % [room, KitRooms.LAYOUT[room][0]])
	cases.append_array(["stress:24", "stress:24:loose", "atlas:256:16", "atlas:128:16"])
	for case: String in cases:
		for child in stage.get_children():
			if child != cam:
				child.queue_free()
		for child in cam.get_children():
			child.queue_free()
		for i in 5:
			await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		var parts := case.split(":")
		if parts[0] == "empty":
			look(Vector3(0, 2, 6), Vector3(0, 1, 0), 60)
			RealismStudio.light(stage, "sun", cam)
		elif parts[0] == "atlas":
			# A fresh world reads the reflection atlas settings again: all rooms with a
			# smaller atlas, to price the reflection probes.
			ProjectSettings.set_setting("rendering/reflections/reflection_atlas/reflection_size", int(parts[1]))
			ProjectSettings.set_setting("rendering/reflections/reflection_atlas/reflection_count", int(parts[2]))
			get_window().world_3d = World3D.new()
			_build(["rooms", "all"])
		elif parts[0] == "stress":
			_stress(int(parts[1]), not "loose" in parts)
		else:
			_build(parts)
		var build_ms := (Time.get_ticks_usec() - t0) / 1000.0
		for i in 90:
			await get_tree().process_frame
		var gpu := 0.0
		var cpu := 0.0
		var frames := 120
		for i in frames:
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid())
		var rs := RenderingServer
		var row := [case, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			"%.2f" % (gpu / frames), "%.2f" % (cpu / frames),
			"%.1f" % (rs.get_rendering_info(rs.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0),
			"%.1f" % (rs.get_rendering_info(rs.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0), "%.0f" % build_ms]
		rows.append(row)
		print("PERF ", ", ".join(PackedStringArray(row.map(func(v): return str(v)))))
	var f := FileAccess.open(path, FileAccess.WRITE)
	for row: Array in rows:
		f.store_csv_line(PackedStringArray(row.map(func(v): return str(v))))
	_report_lods()

## Many plant rooms and laboratories side by side, seen from one end.
func _stress(count: int, merged: bool) -> void:
	for i in count:
		var name: String = KitRooms.ROOMS[i % KitRooms.ROOMS.size()]
		var room := KitRooms.build(name, "", merged)
		room.position = Vector3((i % 6) * 11.0, 0, (i / 6) * -9.0)
		stage.add_child(room)
	look(Vector3(-8, 14, 18), Vector3(30, 0, -14), 70)
	RealismStudio.light(stage, "sun", cam)

## Mesh LODs Godot generated on import, per prop.
func _report_lods() -> void:
	for name: String in KitLib.index():
		if KitLib.entry(name).group != "prop":
			continue
		var levels := 0
		for part in KitLib.meshes(name):
			var mesh: Mesh = part[0]
			for i in mesh.get_surface_count():
				levels = maxi(levels, (RenderingServer.mesh_get_surface(mesh.get_rid(), i).get("lods", []) as Array).size())
		print("LOD %s tris=%d materials=%d lod_levels=%d" % [name, KitLib.entry(name).tris, KitLib.entry(name).materials.size(), levels])
