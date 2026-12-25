extends "res://scripts/field_os/preview.gd"
const Dressing := preload("res://scripts/gunsmith/dressing.gd")
var rails := preload("res://scripts/ui/rail_controls.gd").new()
signal picked(slot: String)
var groups := {}
var selected := ""
var press := Vector2.INF
var focus_slot := ""
var marker := Control.new()
var paper: Control
var zoom := 1.0
var bench_size := Vector3.ZERO
var bench_center := Vector3.ZERO
signal target_changed(text: String)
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

func _ready() -> void:
	super()
	# A sibling behind the transparent 3D viewport. Impacts stay on the paper.
	paper = Control.new()
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	paper.show_behind_parent = true
	paper.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	paper.draw.connect(_draw_target)
	paper.hide()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(marker)
	marker.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	marker.draw.connect(_draw_focus)

func _set_lighting(_equipment: bool) -> void:
	if _lighting:
		return
	_lighting = Studio.light(vp,true)
	preload("res://scripts/ui/armory_style.gd").light(_lighting)

func _identify(mesh: MeshInstance3D) -> String:
	var key: String = mesh.get_meta("slot","")
	if key != "":
		return key
	var node := mesh.get_parent()
	while node and node != pivot:
		var n := String(node.name)
		if n.begins_with("Part_"):
			return n.trim_prefix("Part_")
		if n.to_lower() in item.parts:
			return n.to_lower()
		node = node.get_parent()
	return ""

func _rect_for(m: MeshInstance3D) -> Rect2:
	var box := m.get_aabb()
	var scale_2d := size/Vector2(vp.size)
	var area := Rect2(camera.unproject_position(m.to_global(box.get_endpoint(0)))*scale_2d,Vector2.ZERO)
	for i in range(1,8):
		area = area.expand(camera.unproject_position(m.to_global(box.get_endpoint(i)))*scale_2d)
	return area

func _component(key: String) -> Rect2:
	var bounds := Rect2()
	for m in groups.get(key,[]):
		if is_instance_valid(m) and m.is_visible_in_tree():
			var area := _rect_for(m)
			bounds = bounds.merge(area) if bounds.has_area() else area
	return bounds

func _draw_focus() -> void:
	if not can_detail() or not camera.is_inside_tree():
		return
	var rect := _component(selected)
	if not rect.has_area():
		return
	UITheme.Design.bracket(marker,rect.grow(6),Color("ffc276"),9.)

func _pick(point: Vector2) -> void:
	var nearest := ""
	var best := INF
	for key in groups:
		for m in groups[key]:
			if not m.is_visible_in_tree():
				continue
			var r := _rect_for(m).grow(3)
			if r.has_point(point) and r.get_area()<best:
				best = r.get_area()
				nearest = key
	if nearest != "":
		picked.emit(nearest)

func can_detail() -> bool:
	return not table and not test and groups.has(selected)

func detail() -> void:
	if not can_detail():
		return
	var r := _component(selected)
	if not r.has_area():
		return
	var center := camera.project_position(r.get_center()*Vector2(vp.size)/size,3.)
	var ratio := maxf(r.size.x/size.x,r.size.y/size.y)
	focus_slot = selected
	zoom = clampf(zoom*.58/maxf(.01,ratio),1.05,5.)
	_travel(Vector3(center.x,center.y,_fit/zoom))

func _showcase() -> Vector3:
	return Vector3(.22,-.46,-.072)

func profile() -> void:
	if test or table: return
	reset_view()
	pivot.rotation = Vector3.ZERO
	_frame()
	_travel(Vector3(0,0,_fit))

func reset_view() -> void:
	focus_slot = ""
	zoom = 1.
	if not item or test:
		return
	pivot.rotation = _showcase()
	if table:
		table.basis = Basis(Vector3.RIGHT,.94)
		table.position = table.basis * -bench_center
	_frame()
	_travel(Vector3(0,0,_fit))

func _travel(to: Vector3) -> void:
	if tween: tween.kill()
	if Game.settings.ui_reduce_motion:
		_move(to)
		return
	tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_method(_move,Vector3(camera.position.x,camera.position.y,camera.size),to,.18)

func _move(v: Vector3) -> void:
	camera.position = Vector3(v.x,v.y,3.)
	_zoom(v.z)

func present(s: ItemStack, slot: String, physical: bool, tier: int) -> void:
	if tween: tween.kill()
	if item and (item.id != s.id or (focus_slot != "" and (slot != focus_slot or not s.parts.has(slot))) or physical != is_instance_valid(table)):
		focus_slot = ""
		zoom = 1.
		camera.position = Vector3(0,0,3)
	selected = slot
	groups.clear()
	var previous := table.basis if table else Basis(Vector3.RIGHT,.94)
	if table:
		table.hide()
		table.queue_free()
		table = null
	var old := pivot.rotation if item and item.id == s.id else _showcase()
	# A different order can reuse the exact same visible assembly.
	if not test and item and item.id == s.id and _variant == ItemIcons.preview_key(s):
		item = s
	else:
		inspect(s)
	pivot.rotation = old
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
		var display := Dressing.stand(s)
		table.add_child(display)
		var box := ItemModels.visual_bounds(display)
		bench_size = box.size
		bench_center = box.get_center()
		table.basis = previous
		table.position = table.basis * -bench_center
	for m: MeshInstance3D in pivot.find_children("*","MeshInstance3D",true,false):
		var key := _identify(m)
		if key in s.parts:
			groups.get_or_add(key,[]).append(m)
	pivot.visible = not table
	if rails.is_inside_tree():
		var model := table.get_child(-1) if table else pivot.get_child(0)
		rails.present(s,slot if not test else "",model)
		for m in rails.meshes:
			m.material_overlay = null
	_frame()
	if focus_slot and can_detail(): detail.call_deferred()
	queue_redraw()

func _frame() -> void:
	if not item:
		return
	if table:
		var extent := (table.transform * AABB(-bench_size*.5,bench_size)).size
		_fit = Studio.fit(extent.x,extent.y,size)*1.27
	else:
		_fit = _needed()
	camera.size = _fit / zoom
	if test:
		pivot.rotation = Vector3(-.12,PI*.5+.23,0)
		camera.size = .68
		pivot.position = Vector3(.14,-.23,0)
	else:
		pivot.position = Vector3.ZERO
	_refresh()
	rails.surface.queue_redraw()
	marker.queue_redraw()

func range_mode(on: bool) -> void:
	test = on
	paper.visible = on
	paper.queue_redraw()
	firing = false
	kick = Vector2.ZERO
	ads = 0
	aim = size*.5
	hits.clear()
	target_changed.emit(readout())
	camera.position = Vector3(0,0,3)
	pivot.rotation = _showcase()
	_frame()
	queue_redraw()

func _gui_input(e: InputEvent) -> void:
	if test:
		if e is InputEventMouseMotion:
			aim = e.position
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			firing = e.pressed
		return
	if e is InputEventMouseButton and e.double_click and e.pressed:
		reset_view()
		return
	if rails.handle(e):
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not table:
		if e.pressed:
			press = e.position
		elif press.distance_to(e.position) <= 4.:
			_pick(e.position)
			press = Vector2.INF
	if e is InputEventMouseMotion:
		if not e.button_mask: return
		if tween: tween.kill()
		focus_slot = ""
		if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			camera.position += Vector3(-e.relative.x,e.relative.y,0)*camera.size/maxf(1,size.y)
		elif e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var target := table if table else pivot
			target.rotate_y(e.relative.x*.014)
			target.rotate(Vector3.RIGHT,e.relative.y*.014)
			if table:
				table.position = table.basis * -bench_center
		_frame()
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom*(1.16 if e.button_index == MOUSE_BUTTON_WHEEL_UP else .86),.55,6)
			if tween:
				tween.kill()
			tween = create_tween()
			tween.tween_method(_zoom,camera.size,_fit/zoom,.12)

func _zoom(v: float) -> void:
	camera.size = v
	rails.surface.queue_redraw()
	marker.queue_redraw()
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
	pivot.position = Vector3(.14*(1-ads),-.23+.12*ads,0)+Vector3(aim.x-size.x*.5,size.y*.5-aim.y,0)*.00045
	_refresh()
	queue_redraw()

func readout() -> String:
	var on_target := 0
	for hit in hits:
		if hit.distance_to(size*.5) <= size.y*.28:
			on_target += 1
	return "ON TARGET    %02d / %02d" % [on_target,hits.size()]

func _draw_target() -> void:
	var center := size*.5
	var unit := size.y*.056
	var sheet := Rect2(center-Vector2(6,7)*unit,Vector2(12,14)*unit)
	var ink := Color("272e2e")
	paper.draw_rect(sheet.grow(5),Color("0d141973"))
	paper.draw_rect(sheet,Color("c1b79d"))
	paper.draw_rect(sheet.grow(-6),ink,false,1.)
	for i in range(-5,6):
		var line := Vector2(i,6)*unit
		paper.draw_line(center+line,center+Vector2(line.x,-line.y),Color("675e502e"))
		paper.draw_line(center+Vector2(line.y,line.x),center+Vector2(-line.y,line.x),Color("675e502e"))
	paper.draw_circle(center,unit*3.,ink)
	for i in range(1,6):
		paper.draw_circle(center,i*unit,Color("e2dcc4") if i<3 else ink,false,1.25,true)
	paper.draw_circle(center,.5*unit,Color("d57132"))
	for hit in hits:
		paper.draw_circle(hit,4,Color("efcd89"))
		paper.draw_circle(hit,2.7,Color("1c1610"))

func _draw() -> void:
	if not test:
		return
	draw_circle(aim+kick,7,Color.BLACK,false,3.5,true)
	draw_circle(aim+kick,7,Color.WHITE,false,1.5,true)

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
	paper.queue_redraw()
	target_changed.emit(readout())
	kick += Vector2(rng.randf_range(-1,1)*stats.get("recoil_h",1),-stats.get("recoil_v",2)*1.15)*scale*lerpf(.6,.4,ads)
	var cue := "shot_"+String(stats.get("sound",stats.model))
	Sfx.play(cue if Sfx.has_cue(cue) else "dry_fire",-26 if stats.get("suppressed",false) else -17)
	Reliability.on_shot(item,1.0,1.0,stats.get("heat",1.0))
