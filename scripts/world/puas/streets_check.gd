extends SceneTree
## Detached ground inspection. Read actual static collision, including material seams.
const Streets := preload("streets.gd")
const VIEWS := {
	"signal": [Vector3(175.2,7.72,231.87),Vector3(176.716,8.21,228.67)],
	"drain": [Vector3(236.75,9.71,280.3),Vector3(236.475,8.14,279.046)],
	"cover": [Vector3(233.,9.8,287.82),Vector3(232.45,8.32,286.425)],
	"front": [Vector3(232.5,9.66,282.5),Vector3(242.,8.44,275.8)],
	"kerb": [Vector3(236.,9.92,281.),Vector3(234.,8.21,277.5)],
	"lane": [Vector3(244.,10.47,295.),Vector3(218.,5.81,280.)],
	"junction": [Vector3(249.,39.,302.),Vector3(239.,8.67,284.)],
	"rail": [Vector3(134.,7.43,206.),Vector3(94.,13.53,174.)],
	"bridge": [Vector3(9.,9.11,108.),Vector3(55.,15.02,146.)],
	"city": [Vector3(190.,757.,515.),Vector3(22.,12.,0.)]
}


func _initialize() -> void:
	begin.call_deferred()


func begin() -> void:
	var city := Streets.new()
	root.add_child(city)
	var start := Time.get_ticks_msec()
	var pilot := "streets-pilot" in OS.get_cmdline_user_args()
	var staging := "streets-next" in OS.get_cmdline_user_args()
	var path := Streets.PILOT if pilot else Streets.NEXT
	var ok := city._install_packet(path, pilot) if pilot or staging else city.install()
	if not ok:
		push_error("Street installation failed")
		quit(1)
		return
	print("STREETS INSTALL ms ",Time.get_ticks_msec()-start," ground ",get_nodes_in_group("city_surface").size())
	await physics_frame
	await physics_frame
	print("STREETS PACKAGE ",FileAccess.get_sha256(path if pilot or staging else Streets.PATH))
	var misses := 0
	var count := 0
	var space := root.world_3d.direct_space_state
	for p in [Vector2(243.605,294.582), Vector2(240.52,273.832),Vector2(252.682,267.919)]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x,55,p.y),Vector3(p.x,-20,p.y))
		var result := space.intersect_ray(q)
		if result.is_empty():
			misses += 1
		else:
			print("STREETS HIT ",result.position," normal ",result.normal)
	for body: StaticBody3D in get_nodes_in_group("city_surface"):
		var collision := body.get_child(0) as CollisionShape3D
		var s := collision.shape as ConcavePolygonShape3D
		var faces := s.get_faces()
		for j in range(0,faces.size(),3 if "streets-all" in OS.get_cmdline_user_args() else 99):
			var center := (faces[j]+faces[j+1]+faces[j+2])/3.
			var q := PhysicsRayQueryParameters3D.create(center+Vector3.UP*.25,center-Vector3.UP*.25)
			var result := space.intersect_ray(q)
			count += 1
			if result.is_empty():
				misses += 1
				if misses<6:
					print("STREETS MISS ", center)
	print("STREETS CONTACT ",count," sampled triangle centers, misses ",misses)
	if DisplayServer.get_name() != "headless":
		await inspect()
	city.queue_free()
	quit(0 if misses == 0 else 1)


func inspect() -> void:
	root.mode = Window.MODE_WINDOWED
	root.position = Vector2i(-5000,-5000)
	root.size = Vector2i(1280,720)
	var cam := Camera3D.new()
	cam.fov = 67.
	cam.far = 2200.
	root.add_child(cam)
	cam.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("b8c4cb")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ced9e5")
	env.ambient_light_energy = .54
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	cam.environment = env
	var sun := DirectionalLight3D.new()
	sun.light_energy = 1.05
	sun.light_color = Color("fff5e2")
	sun.rotation_degrees = Vector3(-41,-17,0)
	sun.shadow_enabled = true
	root.add_child(sun)
	for key: String in VIEWS:
		if "streets-pilot" in OS.get_cmdline_user_args() and key in ["city","bridge","rail","signal","drain","cover"]:
			continue
		cam.position = VIEWS[key][0]
		cam.look_at(VIEWS[key][1])
		for frame in 5:
			await RenderingServer.frame_post_draw
		var filename := "res://temp/puas/streets_" + key + ".jpg"
		var img := root.get_texture().get_image()
		img.save_jpg(filename,.95)
		print("STREETS VIEW ",key," draws ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
