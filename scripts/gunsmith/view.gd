extends "res://scripts/field_os/preview.gd"
const Dressing := preload("res://scripts/gunsmith/dressing.gd")
var rails := preload("res://scripts/ui/rail_controls.gd").new()
var zoom := 1.0
var table: Node3D
var test := false
var aim := Vector2.ZERO
var kick := Vector2.ZERO
var hits := []
var cooldown := 0.0
var firing := false
var stats := {}
var tween: Tween
var ads := 0.0

func present(s: ItemStack, slot: String, physical: bool, tier: int) -> void:
	var previous := table.basis if table else Basis(Vector3.RIGHT,.94)
	if table:
		table.free()
		table = null
	var old := pivot.rotation
	inspect(s)
	pivot.rotation = old if old != Vector3.ZERO else pivot.rotation
	stats = WeaponParts.effective(item)
	if test:
		item = ItemStack.from_dict(s.to_dict())
	if physical and not test:
		table = Node3D.new()
		vp.add_child(table)
		var base := MeshInstance3D.new()
		base.mesh = BuildModels.for_def(BuildDefs.buildable("gunsmith_%d" % tier)).mesh
		table.add_child(base)
		Dressing.install(base,tier)
		table.add_child(Dressing.stand(s))
		table.position = Vector3(0,-.86,-.06)
		table.basis = previous
		table.position = table.basis * Vector3(0,-.86,-.06)
	for m: MeshInstance3D in pivot.find_children("*","MeshInstance3D",true,false):
		if slot != "" and (m.get_parent().name == "Part_"+slot or m.get_parent().name == slot.capitalize() or m.get_meta("slot","") == slot):
			var edge := StandardMaterial3D.new()
			edge.albedo_color = Color("44eca644")
			edge.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.material_overlay = edge
	pivot.visible = not table
	if rails.is_inside_tree():
		var model := table.get_child(-1) if table else pivot.get_child(0)
		rails.present(s,slot if not test else "",model)
	_frame()
	queue_redraw()

func _frame() -> void:
	if not item:
		return
	if _backdrop:
		_backdrop.visible = not test and not table
	_fit = maxf(.62,1.52*size.y/maxf(1,size.x)) if table else _needed()
	camera.size = _fit / zoom
	if test:
		pivot.rotation = Vector3(-.12,PI*.5+.23,0)
		camera.size = .85
		pivot.position = Vector3(.14,-.31,0)
	else:
		pivot.position = Vector3.ZERO
	_refresh()
	rails.surface.queue_redraw()

func range_mode(on: bool) -> void:
	test = on
	firing = false
	kick = Vector2.ZERO
	ads = 0
	aim = size*.5
	hits.clear()
	camera.position = Vector3(0,0,3)
	pivot.rotation = Studio.pose(item,_bounds)
	_frame()
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if test:
		if e is InputEventMouseMotion:
			aim = e.position
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			firing = e.pressed
		return
	if rails.handle(e):
		return
	if e is InputEventMouseMotion:
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			camera.position += Vector3(-e.relative.x,e.relative.y,0)*camera.size/maxf(1,size.y)
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var target := table if table else pivot
			target.rotate_y(e.relative.x*.014)
			target.rotate(Vector3.RIGHT,e.relative.y*.014)
			if table:
				table.position = table.basis * Vector3(0,-.86,-.06)
		_frame()
	if e is InputEventMouseButton and e.pressed:
		if e.double_click:
			camera.position = Vector3(0,0,3)
			zoom = 1
			pivot.rotation = Studio.pose(item,_bounds)
			_frame()
		elif e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom*(1.16 if e.button_index == MOUSE_BUTTON_WHEEL_UP else .86),.55,6)
			if tween:
				tween.kill()
			tween = create_tween()
			tween.tween_method(_zoom,camera.size,_fit/zoom,.12)

func _zoom(v: float) -> void:
	camera.size = v
	rails.surface.queue_redraw()
	_refresh()

var rng := RandomNumberGenerator.new()
func _process(dt: float) -> void:
	if not test:
		return
	cooldown -= dt
	var target := 1.0 if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) else 0.0
	ads = move_toward(ads,target,dt/maxf(.05,stats.get("ads_time",.25)))
	kick = kick.move_toward(Vector2.ZERO,stats.get("recoil_recover",8.0)*dt*size.y/48.0)
	if firing and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and cooldown <= 0 and Rect2(Vector2.ZERO,size).has_point(get_local_mouse_position()):
		_fire()
	pivot.rotation.x = -.12-kick.y*.002
	pivot.rotation.y = PI*.5+lerpf(.23,0,ads)-kick.x*.002
	pivot.position = Vector3(.14*(1-ads),-.31+.15*ads,0)+Vector3(aim.x-size.x*.5,size.y*.5-aim.y,0)*.00045
	_refresh()
	queue_redraw()

func _draw() -> void:
	if not test:
		return
	var center := size*.5
	for i in range(5,0,-1):
		draw_circle(center,size.y*.046*i,Color("54635d") if i%2 else Color("adac93"))
	for hit in hits:
		draw_circle(hit,3,Color("ffb45f"))
	draw_circle(aim+kick,6,Color.WHITE,false,1.5)


func _fire() -> void:
	if not test or not item:
		return
	cooldown = 60.0 / maxf(1,stats.get("rpm",400)) * Reliability.cycle_mult(item)
	if not WeaponParts.has_barrel(item) or WeaponParts.needs_magazine(item):
		Sfx.play("dry_fire",-15)
		firing = false
		return
	var scale := size.y/48.0
	var spread := lerpf(stats.get("spread_hip",1.0),stats.get("spread_ads",.1),ads)
	spread += Reliability.heat_spread(item)*stats.get("heat_penalty",1.0)
	hits.append(aim+kick+Vector2.from_angle(rng.randf()*TAU)*rng.randf()*spread*scale)
	if hits.size()>80:
		hits.pop_front()
	kick += Vector2(rng.randf_range(-1,1)*stats.get("recoil_h",1),-stats.get("recoil_v",2)*1.15)*scale*lerpf(.6,.4,ads)
	var cue := "shot_"+String(stats.get("sound",stats.model))
	Sfx.play(cue if Sfx.has_cue(cue) else "dry_fire",-26 if stats.get("suppressed",false) else -17)
	Reliability.on_shot(item,1.0,1.0,stats.get("heat",1.0))
