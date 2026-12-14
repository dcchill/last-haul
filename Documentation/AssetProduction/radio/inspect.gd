extends SceneTree

func _initialize():
    capture.call_deferred()

func capture():
    var receiver = load("res://receiver.glb").instantiate()
    root.add_child(receiver)
    var mesh = receiver.find_children("*","MeshInstance3D")[0]
    print("Bounds ", mesh.get_aabb(), " surfaces ", mesh.mesh.get_surface_count())
    var desk = MeshInstance3D.new()
    desk.mesh = BoxMesh.new()
    desk.mesh.size = Vector3(3,.06,1)
    desk.position.y = -.03
    desk.material_override = StandardMaterial3D.new()
    desk.material_override.albedo_color = Color("78543d")
    root.add_child(desk)
    var camera = Camera3D.new()
    camera.fov = 52
    root.add_child(camera)
    var env = Environment.new()
    camera.environment = env
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("343738")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("d9e7ff")
    env.ambient_light_energy = .54
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    var light = DirectionalLight3D.new()
    light.light_color = Color("ffe5bf")
    light.light_energy = 2.1
    light.rotation_degrees = Vector3(-42,-34,0)
    light.shadow_enabled = true
    root.add_child(light)
    root.msaa_3d = Viewport.MSAA_4X
    var shots = {"approach":Vector3(-.42,.64,1.32),"near":Vector3(.095,.215,.455),
        "rear":Vector3(.36,.32,-.43),"shade":Vector3(-.28,.27,.4)}
    for key in shots:
        if key == "shade":
            light.light_energy = .25
            env.ambient_light_energy = .35
        camera.position = shots[key]
        camera.look_at(Vector3(0,.109,0))
        for frame in 15:
            await RenderingServer.frame_post_draw
        print(key, " draws ", root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
        var path = OS.get_cmdline_user_args()[0].path_join(key+".png")
        assert(root.get_texture().get_image().save_png(path)==OK)
    quit()
