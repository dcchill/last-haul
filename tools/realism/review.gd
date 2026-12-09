extends Node
## Renders Stylized Low-Poly Realism review views to PNG and prints render measurements.
##   godot --path . --position -4000,-4000 res://tools/realism/review.tscn -- <view> <out.png>
## Views:
##   materials[:condition[:0|1]]  family x variant board (sun overcast interior flashlight); 0/1 = half
##   colours                 every colour of every family
##   rooms:<name|all>[:h334|h424][:cutaway|flashlight|loose|noprobe|clean]  the kit test rooms
##                           ("clean" drops the abandoned wear and grime: the Phase 2 look)
##   props[:condition]       the representative props, with a 1.8 m figure
##   families[:condition]    prop families (components.py) beside their damaged variants
##   modules                 every architecture module, laid out in rows
##   sheet:<a,b,..>[:condition[:back]]  up to 12 props, each framed on its own, labelled with
##                           its size, in abandoned wear; "back" looks from the other side
##   lineup_at:<a,b,..>:<metres>[:condition]  props in a row seen from a distance at eye
##                           height beside a 1.75 m figure: small ones on a bench, wall ones hung
##   forms:<condition>:<page>  V1: families x variants on wall, faceted barrel and chamfered box
##   lineup:<condition>        V1: the once-confusable families, close up
##   shimmer:<condition>       V1: crawl and sparkle on every family 5 m away, as numbers
##   detail:<metres>           V2: detail frequency at a distance; also writes <out>_half.png
##   facets[:condition[:row]]  V3: pipe, barrel and wheel, flat, smooth and doubled; a row
##                             (0-2) is viewed from 1.5 m
##   remat:<kind>[:condition]  V4: prop, weapon, human or infected, today and rematerialed
##   motion:<human|infected>   V4: three poses, today (left) and rematerialed (right)
##   lights:<yard|office>:<state>[:low|high]  V5: day dusk fog practicals flashlight
##   post:<today|proposed|off>[:yard|office]  the screen treatment prototype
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
	var parts := view.split(":")
	if parts[0] == "lights" and parts.size() > 3:
		_probe_preset(parts[3])
	if parts[0] == "shimmer":
		await _shimmer(parts[1] if parts.size() > 1 else "sun")
		get_tree().quit()
		return
	if parts[0] == "sheet":
		await _sheet(parts)
		get_tree().quit()
		return
	_build(parts)
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(out)
	print("saved ", out)
	if parts[0] == "detail":
		var half := image.duplicate() as Image
		half.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_BILINEAR)
		half.save_png(out.get_basename() + "_half.png")
	_read_card(image)
	if parts[0] == "lights":
		await _read_threat(parts[1], parts[2], image)
	measure(view)
	get_tree().quit()

func _build(parts: PackedStringArray) -> void:
	match parts[0]:
		"materials":
			var condition := parts[1] if parts.size() > 1 else "sun"
			var board := RealismStudio.material_board()
			stage.add_child(board)
			# A third argument picks the upper (0) or lower (1) half for a closer look.
			var tall := PbrLib.families().size() * 1.15
			if parts.size() > 2:
				var y := tall * (0.75 if parts[2] == "0" else 0.25)
				look(Vector3(2.9, y + 0.5, 13.6), Vector3(2.9, y, 0), 38)
			else:
				look(Vector3(2.9, tall / 2.0 + 0.1, tall * 1.5), Vector3(2.9, tall / 2.0, 0), 40)
			RealismStudio.light(stage, condition, cam)
		"colours":
			stage.add_child(RealismStudio.colour_board())
			look(Vector3(2.3, 3.4, 10.0), Vector3(2.3, 3.3, 0), 40)
			RealismStudio.light(stage, "overcast", cam)
		"rooms":
			_rooms(parts)
		"props":
			_props(parts)
		"families":
			_props(parts, [["steel_locker", "steel_locker_damaged", "lab_fume_hood", "lab_fume_hood_damaged"]])
		"compare":
			_compare(parts)
		"modules":
			_modules()
		"lineup_at":
			_lineup_at(parts)
		"forms":
			stage.add_child(RealismValidation.forms(int(parts[2]) if parts.size() > 2 else 0))
			look(Vector3(4.0, 4.3, 12.6), Vector3(4.0, 3.55, 0), 38)
			RealismStudio.light(stage, parts[1] if parts.size() > 1 else "sun", cam)
		"lineup":
			stage.add_child(RealismValidation.lineup())
			look(Vector3(2.5, 1.45, 4.3), Vector3(2.5, 0.95, 0), 46)
			RealismStudio.light(stage, parts[1] if parts.size() > 1 else "sun", cam)
		"detail":
			var d := float(parts[1]) if parts.size() > 1 else 5.0
			stage.add_child(RealismValidation.detail())
			look(Vector3(0.35 * d, 1.62, 0.4 + 0.94 * d), Vector3(0, 0.85, 0.3), 60)
			RealismStudio.light(stage, "overcast", cam)
		"facets":
			stage.add_child(RealismValidation.facets())
			if parts.size() > 2:
				var x := (int(parts[2]) - 1) * 1.45 - 0.1
				look(Vector3(x, 1.4, 1.5), Vector3(x, 0.55, 0), 60)
			else:
				look(Vector3(0, 1.45, 2.9), Vector3(0, 0.6, 0), 62)
			RealismStudio.light(stage, parts[1] if parts.size() > 1 else "overcast", cam)
		"remat":
			var pose := RealismValidation.rematerial(stage, parts[1])
			look(pose[0], pose[1], pose[2])
			RealismStudio.light(stage, parts[2] if parts.size() > 2 else "sun", cam)
		"motion":
			var moved := RealismValidation.motion(stage, parts[1])
			look(moved[0], moved[1], moved[2])
			RealismStudio.light(stage, parts[2] if parts.size() > 2 else "sun", cam)
		"lights":
			_lights(parts[1], parts[2])
		"post":
			_lights(parts[2] if parts.size() > 2 else "office", "day")
			RealismValidation.apply_post(parts[1])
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

## Crawl and sparkle: each panel is drawn from two views half a pixel apart, natively and
## with four samples a pixel. Detail that moves with the view changes both alike; what
## changes natively but not in the supersampled pair is crawl or sparkle. "moved" is the
## share of a panel's pixels that change by more than SHIMMER_STEP natively, "crawl" the
## share that do so and also differ from the supersampled change by that much.
const SHIMMER_STEP := 10.0 / 255.0
const SHIMMER_LIMIT := 0.01

func _shimmer(condition: String) -> void:
	var made: Array = RealismValidation.panels()
	stage.add_child(made[0])
	look(Vector3(0, 0.45, 5.0), Vector3(0, 0.45, 0), 46)
	RealismStudio.light(stage, condition, cam)
	var first := await _grab()
	var pixel := 2.0 * 5.0 * tan(deg_to_rad(cam.fov) / 2.0) / first.get_height()
	cam.position.x += pixel * 0.5
	var second := await _grab()
	cam.position.x -= pixel * 0.5
	get_viewport().scaling_3d_scale = 2.0
	var fine_first := await _grab()
	cam.position.x += pixel * 0.5
	var fine_second := await _grab()
	cam.position.x -= pixel * 0.5
	get_viewport().scaling_3d_scale = 1.0
	first.save_png(out)
	var worst := 0.0
	var failed: Array = []
	for panel: Array in made[1]:
		var centre: Vector3 = panel[2]
		var scale := Vector2(first.get_size()) / get_viewport().get_visible_rect().size
		var a := cam.unproject_position(centre + Vector3(-0.24, 0.2, 0)) * scale
		var b := cam.unproject_position(centre + Vector3(0.24, -0.2, 0)) * scale
		var crawl := 0
		var moved := 0
		var n := 0
		for y in range(int(a.y), int(b.y)):
			for x in range(int(a.x), int(b.x)):
				var l := first.get_pixel(x, y).get_luminance()
				var change := second.get_pixel(x, y).get_luminance() - l
				var ideal := fine_second.get_pixel(x, y).get_luminance() - fine_first.get_pixel(x, y).get_luminance()
				moved += int(absf(change) > SHIMMER_STEP)
				crawl += int(absf(change) > SHIMMER_STEP and absf(change - ideal) > SHIMMER_STEP)
				n += 1
		var f := float(crawl) / n
		worst = maxf(worst, f)
		if f > SHIMMER_LIMIT:
			failed.append("%s@%s" % [panel[0], panel[1]])
		print("SHIMMER %s %s@%s crawl=%.4f moved=%.4f pixels=%d" % [condition, panel[0], panel[1], f, float(moved) / n, n])
	print("SHIMMER %s worst_crawl=%.4f limit=%.4f over=%s" % [condition, worst, SHIMMER_LIMIT, failed])

func _grab() -> Image:
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()

## The V5 scenes under one lighting state.
func _lights(scene: String, state: String) -> void:
	var indoor := scene == "office"
	for n in RealismValidation.environment(state, indoor):
		stage.add_child(n)
	var dark := state == "practicals" or state == "flashlight"
	var lamps := state != "flashlight" and (indoor or dark or state == "dusk")
	if indoor:
		var room := KitRooms.build("office", "", true)
		stage.add_child(room)
		_probe(room, KitRooms.LAYOUT.office[0])
		var panel: Array = RealismValidation.OFFICE_PANELS[state]
		for light: OmniLight3D in room.find_children("*", "OmniLight3D", true, false):
			light.light_energy = panel[0]
			light.omni_range = panel[1]
		RealismValidation.set_power(room, lamps)
		# The room is too small for 10 m: the threat stands at its far side, about 5 m off.
		stage.add_child(RealismValidation.threat(Vector3(1.25, 0, 2.5)))
		stage.add_child(RealismValidation.grey_card(Vector3(3.25, 1.2, 4.6)))
		look(Vector3(3.9, 1.62, 6.7), Vector3(1.9, 0.9, 1.6), 75)
	else:
		var pose := RealismValidation.yard(stage, lamps)
		look(pose[0], pose[1], pose[2])
	var card := stage.find_child("GreyCard", true, false) as Node3D
	# Lit states tip the card half toward the sky, where practicals and daylight come from;
	# the flashlight is at the camera.
	var facing := (cam.position - card.position).normalized()
	if state != "flashlight":
		facing = (facing + Vector3.UP).normalized()
	card.look_at_from_position(card.position, card.position + facing, Vector3.UP, true)
	if state == "flashlight":
		cam.add_child(RealismStudio.flashlight())

## Reflection atlas settings are read when a world is made, so the window gets a new one.
func _probe_preset(name: String) -> void:
	var preset: Dictionary = RealismValidation.PROBE_PRESETS[name]
	ProjectSettings.set_setting("rendering/reflections/reflection_atlas/reflection_size", preset.size)
	ProjectSettings.set_setting("rendering/reflections/reflection_atlas/reflection_count", preset.count)
	get_window().world_3d = World3D.new()

## Whether the threat shows: the frame with and without it, over the pixels its silhouette
## covers (found by painting it flat magenta). Also the share of the frame that is black.
func _read_threat(scene: String, state: String, with_it: Image) -> void:
	var threat := stage.find_child("Threat", true, false) as Node3D
	var meshes := threat.find_children("*", "MeshInstance3D", true, false)
	threat.visible = false
	var without := await _grab()
	threat.visible = true
	var flat := StandardMaterial3D.new()
	flat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flat.albedo_color = Color(1, 0, 1)
	for mi: MeshInstance3D in meshes:
		mi.material_override = flat
	var painted := await _grab()
	var covered := 0
	var shown := 0
	var total := 0.0
	var black := 0
	for y in with_it.get_height():
		for x in with_it.get_width():
			var a := with_it.get_pixel(x, y).get_luminance()
			black += int(a < RealismValidation.CRUSH_LEVEL)
			var p := painted.get_pixel(x, y)
			if p.r > 0.25 and p.b > 0.25 and p.g < p.r * 0.7 and p.g < p.b * 0.7:
				var d := absf(a - without.get_pixel(x, y).get_luminance())
				covered += 1
				total += d
				shown += int(d > RealismValidation.THREAT_STEP)
	var share := float(shown) / maxi(covered, 1)
	var mean := total / maxi(covered, 1)
	var crushed := float(black) / (with_it.get_width() * with_it.get_height())
	var ok := covered > 0 and share >= RealismValidation.THREAT_SHARE and mean >= RealismValidation.THREAT_MEAN
	print("THREAT %s:%s distance=%.1f pixels=%d shown=%.2f mean=%.1f detectable=%s" % [scene, state,
		cam.position.distance_to(threat.global_position + Vector3(0, 1, 0)), covered, share, mean * 255.0, ok])
	print("CRUSH %s:%s black=%.2f ok=%s" % [scene, state, crushed, state == "flashlight" or crushed <= RealismValidation.CRUSH_LIMIT])

## The rendered value of the grey card, as sRGB 0..255.
func _read_card(image: Image) -> void:
	var card := stage.find_child("GreyCard", true, false) as Node3D
	if card == null:
		return
	var at := cam.unproject_position(card.global_position) * (Vector2(image.get_size()) / get_viewport().get_visible_rect().size)
	var sum := 0.0
	for dx in range(-3, 4):
		for dy in range(-3, 4):
			sum += image.get_pixel(clampi(int(at.x) + dx, 0, image.get_width() - 1), clampi(int(at.y) + dy, 0, image.get_height() - 1)).get_luminance()
	print("CARD %s value=%d (albedo %d)" % [view, int(sum / 49.0 * 255.0), RealismValidation.CARD])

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
		room = KitRooms.build(name, height, not "loose" in flags, "dressed" in flags, "" if "clean" in flags else "abandoned")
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

## Phase 3 item 3: the game's current prop (front row) against the kit's version of the same
## prop (back row; original in the kit for most, adapted third-party for desk, shelving).
func _compare(parts: PackedStringArray) -> void:
	var names := ["office_desk", "filing_cabinet", "metal_shelving", "industrial_workbench", "medical_cart", "electrical_panel", "storage_container"]
	var x := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for name: String in names:
		var w := KitLib.size_of(name).x
		x += w / 2.0
		var e := KitLib.entry(name)
		var lift := 1.1 if e.anchor == "wall" else 0.0
		var kit := KitLib.instance(name, {"lights": false})
		kit.position = Vector3(x, lift, 0.0)
		stage.add_child(kit)
		if PropRegistry.def(name).is_empty():
			var now := Props.place(stage, "crate", Vector3(x, lift, 2.6))
			now.name = "missing_" + name
		else:
			var now := PropRegistry.spawn(stage, name, Vector3(x, lift, 2.6), 0.0, 0, rng)
			if now != null and e.anchor == "wall":
				now.position.y = lift
		x += w / 2.0 + 0.5
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 30)
	floor_mesh.mesh = plane
	floor_mesh.material_override = PbrLib.get_mat("pbr_concrete_dark")
	floor_mesh.position = Vector3(x / 2.0, -0.01, 1.3)
	stage.add_child(floor_mesh)
	look(Vector3(x / 2.0, 4.2, 11.5), Vector3(x / 2.0, 0.7, 1.3), 58)
	RealismStudio.light(stage, parts[1] if parts.size() > 1 else "overcast", cam)

func _props(parts: PackedStringArray, rows: Array = []) -> void:
	var condition := parts[1] if parts.size() > 1 else "overcast"
	var lineup := rows.is_empty()
	if lineup:
		rows = [["medical_cabinet", "filing_cabinet", "metal_shelving", "industrial_workbench"],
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
	figure.position = Vector3(-0.6, 0.875, 2.4 if lineup else 0.0)
	stage.add_child(figure)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(20, 12)
	floor_mesh.mesh = plane
	floor_mesh.material_override = PbrLib.get_mat("pbr_concrete_grey@aged")
	floor_mesh.position = Vector3(3, 0, 1)
	stage.add_child(floor_mesh)
	if lineup:
		look(Vector3(3.2, 3.3, 8.0), Vector3(2.8, 0.7, 0.8), 45)
	else:
		look(Vector3(5.6, 2.3, 5.4), Vector3(2.9, 0.9, 0.0), 55)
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

## One tile per prop, each rendered close from a three-quarter view and set in a grid.
func _sheet(parts: PackedStringArray) -> void:
	var names := parts[1].split(",")
	var condition := parts[2] if parts.size() > 2 else "overcast"
	var side := -1.0 if parts.size() > 3 and parts[3] == "back" else 1.0
	var columns := 4
	var tile := 500
	var sheet := Image.create(columns * tile, ceili(names.size() / float(columns)) * tile, false, Image.FORMAT_RGB8)
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 10)
	layer.add_child(label)
	RealismStudio.light(stage, condition, cam)
	for i in names.size():
		var name: String = names[i]
		var e := KitLib.entry(name)
		var holder := Node3D.new()
		stage.add_child(holder)
		holder.add_child(KitLib.instance(name, {"wear": "abandoned", "solid": false}))
		for mi: MeshInstance3D in holder.find_children("*", "MeshInstance3D", true, false):
			mi.visibility_range_end = 0.0
		var low := KitLib._v3(e.min)
		var size := KitLib.size_of(name)
		var centre := low + size / 2.0
		holder.add_child(_slab(Vector3(centre.x, -0.026, centre.z), Vector3(8, 0.05, 8), "pbr_concrete_grey"))
		if e.anchor == "wall":
			holder.add_child(_slab(Vector3(0, 1.0, -0.026), Vector3(4, 3, 0.05), "pbr_drywall_cream"))
		var from := Vector3(0.55 * side, 0.5, 0.75 * (side if e.anchor != "wall" else 1.0)).normalized()
		var away := size.length() / 2.0 / sin(deg_to_rad(15.0))
		look(centre + from * away, centre, 30)
		label.text = "%s
%.2f x %.2f x %.2f m" % [name, size.x, size.y, size.z]
		var view_size := get_viewport().get_visible_rect().size
		label.position = Vector2((view_size.x - view_size.y) / 2.0 + 14, 8)
		var image := await _grab()
		image.convert(Image.FORMAT_RGB8)
		var square := image.get_height()
		var cut := image.get_region(Rect2i((image.get_width() - square) / 2, 0, square, square))
		cut.resize(tile, tile, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(cut, Rect2i(0, 0, tile, tile), Vector2i(i % columns, i / columns) * tile)
		holder.free()
	sheet.save_png(out)
	print("saved ", out)

func _slab(at: Vector3, size: Vector3, key: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = PbrLib.get_mat(key)
	mi.position = at
	return mi

func _lineup_at(parts: PackedStringArray) -> void:
	var names := parts[1].split(",")
	var distance := float(parts[2]) if parts.size() > 2 else 5.0
	var condition := parts[3] if parts.size() > 3 else "overcast"
	var x := 0.6
	for name: String in names:
		var e := KitLib.entry(name)
		var size := KitLib.size_of(name)
		var width := maxf(size.x, 0.2)
		var n := KitLib.instance(name, {"wear": "abandoned", "solid": false})
		var lift := 0.0
		if e.anchor == "wall":
			lift = 1.1
			stage.add_child(_slab(Vector3(x + width / 2.0, 1.1, -0.03), Vector3(width + 0.2, 1.0, 0.04), "pbr_drywall_cream"))
		elif size.y < 0.46 and maxf(size.x, size.z) < 0.5:
			lift = 0.85
			stage.add_child(_slab(Vector3(x + width / 2.0, 0.425, 0), Vector3(width + 0.14, 0.85, 0.5), "pbr_metal_painted_grey"))
		n.position = Vector3(x - float(e.min[0]) - (size.x - width) / 2.0, lift, 0)
		stage.add_child(n)
		x += width + 0.3
	var figure := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.height = 1.75
	capsule.radius = 0.2
	figure.mesh = capsule
	figure.material_override = PbrLib.get_mat("pbr_plastic_blue")
	figure.position = Vector3(0, 0.875, 0)
	stage.add_child(figure)
	stage.add_child(_slab(Vector3(x / 2.0, -0.03, 0), Vector3(60, 0.05, 40), "pbr_concrete_grey@aged"))
	look(Vector3(x / 2.0, 1.62, distance), Vector3(x / 2.0, 0.75, 0), 60)
	RealismStudio.light(stage, condition, cam)
