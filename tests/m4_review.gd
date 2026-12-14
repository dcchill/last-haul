extends "res://tests/screenshot.gd"

const OUT = "res://Documentation/AssetProduction/Equipment/M4Review/"
func read_glb(path):
    var doc = GLTFDocument.new()
    var state = GLTFState.new()
    var err = doc.append_from_file(path, state)
    assert(err == OK)
    return doc.generate_scene(state)

func _ready() -> void:
    if OS.get_cmdline_user_args().has("game"):
        await gameplay()
        return
    if OS.get_cmdline_user_args().has("inventory"):
        await inventory()
        return
    if OS.get_cmdline_user_args().has("room"):
        await room()
        return
    var root = get_viewport()
    var cam = Camera3D.new()
    add_child(cam)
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
    add_child(key)
    var rim = DirectionalLight3D.new()
    rim.rotation_degrees = Vector3(-27,132,0)
    rim.light_color = Color("d4e7ff")
    rim.light_energy = .8
    add_child(rim)
    for asset in OS.get_cmdline_user_args():
        var model
        if asset=="reference":
            model = read_glb(OS.get_environment("LH_REFERENCE"))
            model.rotation.y = PI
            model.scale = Vector3.ONE * .117
            model.position = Vector3(0,-.163,-.111)
            var clay = StandardMaterial3D.new()
            clay.albedo_color = Color("626668")
            for m in model.find_children("*","MeshInstance3D",true,false):
                m.material_override = clay
        elif asset=="before" or asset=="parallax":
            model = WeaponModels.build_stack(ItemStack.create("rifle_parallax" if asset=="parallax" else "rifle_m4_carbine"))
        else:
            model = read_glb(OUT+asset+".glb")
        add_child(model)
        var count = 0
        var tangents = 0
        var lod = 0
        for m in model.find_children("*","MeshInstance3D",true,false):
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
            for i in 3:
                await RenderingServer.frame_post_draw
            var path = OUT.path_join(asset+"_"+shot+".png")
            root.get_texture().get_image().save_png(path)
        model.free()
    get_tree().quit()




# Run only from the inspection scene. Swap visual children on the live preview instance.
func gameplay():
    Game.settings.merge(Graphics.PRESETS.Low,true)
    print("Beginning M4 preview")
    await _view_raid("0,2,0,25,-8,MnX")
    print("Raid ready")
    var raid = Game.main.current
    raid.player.velocity = Vector3.ZERO
    raid.player.global_position = raid.zone.player_spawn.origin + Vector3.UP * .1
    raid.player.reset_physics_interpolation()
    for i in 30:
        await get_tree().physics_frame
    var live = raid.player.weapons.model
    assert(raid.player.weapons.stack.id=="rifle_m4_carbine")
    await compare(live,"game")
    raid.player.view.set_third_person(true)
    for i in 20:
        await get_tree().process_frame
    await compare(raid.player.body._weapon,"third")
    get_tree().quit()

func inventory():
    Profile.save_path = "user://shot_profile.json"
    Profile.new_profile()
    var stack = ItemStack.create("rifle_m4_carbine")
    var loadout = Profile.loadout
    loadout.unequip("primary")
    loadout.equip("primary",stack)
    var panel=InventoryPanel.new()
    add_child(panel)
    panel.setup(loadout,"hub")
    panel.set_other(InvGrid.new(10,12),"Stash")
    panel.open_modify(stack)
    await compare(panel.mod_panel._pivot.get_child(0),"inventory")
    get_tree().quit()

func compare(live, suffix, observer=null):
    var preview=read_glb(OUT+"depot.glb")
    for step in ["before","depot"]:
        if step=="depot":
            for holder in ["Body","Mag","Action","Trigger"]:
                var target=live.get_node(holder)
                var layers=1
                for child in target.get_children():
                    if child is MeshInstance3D:
                        layers=child.layers
                        child.visible=false
                for child in preview.find_child(holder,true,false).get_children():
                    var visual=child.duplicate()
                    visual.layers=layers
                    if suffix=="game":
                        visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                    target.add_child(visual)
        if observer:
            observer.make_current()
            await RenderingServer.frame_post_draw
            get_viewport().get_texture().get_image().save_png(OUT+step+"_side.png")
            observer.clear_current(false)
            observer.get_meta("restore").make_current()
        for i in 16:
            await get_tree().process_frame
        await RenderingServer.frame_post_draw
        get_viewport().get_texture().get_image().save_png(OUT+step+"_"+suffix+".png")
        print("Captured ",step," ",suffix)
    preview.free()


func room():
    Profile.save_path = "user://shot_profile.json"
    Profile.new_profile()
    var stack = ItemStack.create("rifle_m4_carbine")
    Profile.loadout.unequip("primary")
    Profile.loadout.equip("primary",stack)
    _studio(Vector3(1,2,3),Vector3.ZERO)
    var floor_node=StaticBody3D.new()
    add_child(floor_node)
    var box=BoxShape3D.new()
    box.size=Vector3(20,.1,20)
    var shape=CollisionShape3D.new()
    shape.shape=box
    floor_node.add_child(shape)
    floor_node.position.y=-.05
    var actor=Player.new()
    actor.setup(Profile.loadout,Profile.character)
    add_child(actor)
    actor.camera.make_current()
    for i in 60:
        await get_tree().physics_frame
    await compare(actor.weapons.model,"player")
    actor.view.set_third_person(true)
    for i in 20:
        await get_tree().physics_frame
    var observer=Camera3D.new()
    add_child(observer)
    observer.set_meta("restore",actor.view.chase)
    observer.cull_mask=actor.view.chase.cull_mask
    observer.fov=38
    observer.look_at_from_position(Vector3(-1.48,1.53,-.72),Vector3(0,1.34,-.32))
    await compare(actor.body._weapon,"chase",observer)
    get_tree().quit()



