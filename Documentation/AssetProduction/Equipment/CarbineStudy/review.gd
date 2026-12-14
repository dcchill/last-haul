extends SceneTree

func _initialize():
    review.call_deferred()

func review():
    var cam = Camera3D.new()
    root.add_child(cam)
    cam.near = .01
    root.msaa_3d = Viewport.MSAA_4X
    var env = Environment.new()
    cam.environment = env
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("707674")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("dae8ff")
    env.tonemap_mode = Environment.TONE_MAPPER_ACES
    var key = DirectionalLight3D.new()
    key.light_color = Color("ffe8cf")
    key.rotation_degrees = Vector3(-40,-62,0)
    key.shadow_enabled = true
    root.add_child(key)
    var rim = DirectionalLight3D.new()
    rim.rotation_degrees = Vector3(-27,132,0)
    rim.light_color = Color("d4e7ff")
    rim.light_energy = .8
    root.add_child(rim)
    for asset in ["base","field07"]:
        var model = load("res://"+asset+".glb").instantiate()
        root.add_child(model)
        var count = 0
        var tangents = 0
        var lod = 0
        for m in model.find_children("*","MeshInstance3D"):
            for i in m.mesh.get_surface_count():
                count += 1
                if m.mesh.surface_get_format(i) & Mesh.ARRAY_FORMAT_TANGENT:
                    tangents += 1
                if not m.mesh.get("_surfaces")[i].get("lods",[]).is_empty():
                    lod += 1
        print(asset," surfaces ",count," tangent ",tangents," LOD ",lod)
        for shot in ["left","right","quarter","near","shade"]:
            var target = Vector3(0,-.05,-.154)
            cam.fov = 31
            key.light_energy = 1.45
            env.ambient_light_energy = .58
            match shot:
                "left": cam.position = Vector3(-.98,.012,-.154)
                "right": cam.position = Vector3(.98,.04,-.154)
                "quarter": cam.position = Vector3(-.81,.35,.55)
                "near","shade":
                    cam.fov = 56
                    cam.position = Vector3(-.096,.092,.14)
                    target = Vector3(-.055,.029,-.142)
                    if shot=="shade":
                        key.light_energy = .3
                        env.ambient_light_energy = .38
            cam.look_at(target)
            for i in 8:
                await RenderingServer.frame_post_draw
            var path = OS.get_cmdline_user_args()[0].path_join(asset+"_"+shot+".png")
            root.get_texture().get_image().save_png(path)
        model.free()
    quit()


