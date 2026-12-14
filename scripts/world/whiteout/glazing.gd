extends StaticBody3D
## Only the replaceable pane can break. Frame and concrete sill remain.
var intact := true
var zone: Zone
var pane: MeshInstance3D

func install(builder, p: Vector3, span: Vector3) -> void:
	zone = builder.host.get_parent()
	position = p
	set_meta("surface","glass")
	collision_mask = 0
	Interactables.tag(self,self)
	Zone.add_boxes(self,[[Vector3.ZERO,span]],Transform3D.IDENTITY)
	if builder.visual:
		var box := BoxMesh.new()
		box.size = span
		var sector := str(builder.host.name).left(1)
		var power: Dictionary = zone.conditions.facility
		var light := 0
		if not sector in power.disabled and posmod(hash(p),100)<41*float(power.lights):
			light = 2 if sector in ["C","B","E"] else 1
		box.material = zone.terrain.glazing(light)
		pane = MeshInstance3D.new()
		pane.mesh = box
		pane.visibility_range_end = 225
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pane)
	builder.host.add_child(self)
	zone.panes.append(self)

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
