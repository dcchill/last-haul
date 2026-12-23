extends StaticBody3D
## Only the replaceable pane can break. Frame and concrete sill remain.
var intact := true
var zone: Zone
var pane: MeshInstance3D
static var fractures := {}
static var edges: StandardMaterial3D

func install(builder, p: Vector3, span: Vector3) -> void:
	zone = builder.host.get_parent()
	position = p
	set_meta("surface","glass")
	set_meta("ar_scan_panel", true) # Replaceable pane only. Steel frames and bulkheads remain opaque.
	collision_mask = 0
	Interactables.tag(self,self)
	Zone.add_boxes(self,[[Vector3.ZERO,span]],Transform3D.IDENTITY)
	if builder.visual:
		var box := BoxMesh.new()
		box.size = span
		var sector := str(builder.host.name).left(1)
		var power: Dictionary = zone.conditions.facility
		var light := 0
		var damage := posmod(hash(str(builder.host.name)+str(p)),100)
		var chance := (59 if absf(p.x)<6 else 32) if p.y<3 else 6
		var cracked: bool = not builder.buried and damage<chance
		var lit_percent := 41 if builder.buried else 24
		if not cracked and not sector in power.disabled and posmod(hash(p),100)<lit_percent*float(power.lights):
			light = 2 if sector in ["C","B","E"] else 1
		box.material = zone.terrain.glazing(light)
		pane = MeshInstance3D.new()
		pane.mesh = box
		pane.visibility_range_end = 225
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pane)
		if cracked:
			_cracks(span,damage)
	builder.host.add_child(self)
	zone.panes.append(self)

# Stress fractures held in the laminate, confined to one side of the
# mullion. Parent to the pane so the entire repair goes when it breaks.
func _cracks(span: Vector3, seed_value: int) -> void:
	var variant := seed_value%7
	if not fractures.has(variant):
		var rng := RandomNumberGenerator.new()
		rng.seed = variant+61
		var kit := MeshKit.new()
		var count := rng.randi_range(9,14)
		var previous := Vector3.ZERO
		for i in count:
			var angle := (i+rng.randf_range(-.32,.32))*TAU/count
			var axis := Vector3(cos(angle),sin(angle),0)
			var crosswise := Vector3(-axis.y,axis.x,0)
			var point := Vector3.ZERO
			for reach in [.055,.127,.25,.44,.66]:
				var next: Vector3 = axis*reach+crosswise*rng.randf_range(-.033,.033)
				var edge := crosswise*(.006 if reach<.17 else .0025)
				kit.quad("metal_white",point-edge,point+edge,next+edge*.6,next-edge*.6,Vector3.BACK)
				if reach==.127:
					if i and rng.randf()>.24:
						kit.poly("metal_white",[previous,next,next*.91],Vector3.BACK)
					previous = next
				if reach>.2 and rng.randf()<.28:
					break
				point = next
		if variant in [0,2,5]:
			# Adhesive strips over the cracked face, still see-through around them.
			for s in [-1,1]:
				kit.box("road_line" if variant==2 else "fabric_tan",Vector3(.025*s,.04,.008+.005*s),
					Vector3(.081,.97+.19*s,.003),0,Vector3(0,0,39*s+variant))
		var mesh := kit.build()
		Mats.make_still(mesh)
		if not edges:
			edges = StandardMaterial3D.new()
			edges.albedo_color = Color("b6c9cf")
			edges.roughness = .37
			edges.cull_mode = BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(0,edges)
		fractures[variant] = mesh
	var patch := MeshInstance3D.new()
	patch.mesh = fractures[variant]
	var side := 1 if seed_value%2 else -1
	patch.position = Vector3(side*span.x*.245,.12*sin(seed_value),signf(position.z)*.025)
	patch.rotation.y = PI if position.z<0 else 0.0
	patch.scale = Vector3.ONE*minf(span.x*.31,.83+.06*(seed_value%3))
	patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	patch.visibility_range_end = 42
	pane.add_child(patch)

func get_prompt(_p) -> String:
	return "Break glass" if intact else ""

func get_interact_time(_p) -> float:
	return .75

func interact(_p) -> void:
	break_pane()

func apply_ballistic(_info) -> void:
	break_pane()

func break_pane() -> void:
	if not intact:
		return
	intact = false
	collision_layer = 0
	if pane:
		pane.hide()
		var fx := CPUParticles3D.new()
		fx.amount = 26
		fx.one_shot = true
		fx.lifetime = .64
		fx.gravity = Vector3(0,-10,0)
		fx.initial_velocity_min = .8
		fx.initial_velocity_max = 2.4
		fx.spread = 150
		fx.scale_amount_min = .3
		fx.scale_amount_max = 1.3
		var fragment := BoxMesh.new()
		fragment.material = Mats.get_mat("glass")
		fragment.size = Vector3(.048,.076,.009)
		fx.mesh = fragment
		add_child(fx)
		fx.finished.connect(fx.queue_free)
		fx.emitting = true
	Sfx.play_at("wo_glass",global_position,-3,27)
	Stimuli.emit(global_position,25,"impact",null)
	if Game.raid and Game.raid.zone==zone and Game.raid.thermal:
		for volume in Game.raid.thermal.volumes:
			if volume.aabb.grow(.4).has_point(global_position):
				volume.open_doors += 3
				volume.control *= .7
