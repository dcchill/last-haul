extends VBoxContainer
## Shared by Modify and Gunsmith. During a drag, move only preview meshes.
## Submit one change on release, so a drag is one timed action or undo step.
const Rails := WeaponParts.Rails
signal changed(slot: String, target: Array, signature: String)
var surface := Control.new()
var caption := UITheme.label("",14,UITheme.ACCENT)
var buttons := HBoxContainer.new()
var back: Button
var forward: Button
var switch: Button
var reset: Button
var model: Node3D
var meshes := {}
var rows := []
var selected := ""
var signature := ""
var current := {}
var active := {}
var dragging := false
var press := Vector2.ZERO
var locked := false:
	set(value):
		locked = value
		if visible and not active.is_empty():
			_update()

func _button(title: String, action: Callable) -> Button:
	var b := UITheme.button(title,action)
	b.add_theme_font_size_override("font_size",13)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	buttons.add_child(b)
	return b

func attach(view: Control) -> void:
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(caption)
	add_child(buttons)
	back = _button("Closer",step.bind(-1))
	forward = _button("Further",step.bind(1))
	switch = _button("Switch rail",_switch_face)
	reset = _button("Reset",_reset)
	surface.mouse_filter = MOUSE_FILTER_IGNORE
	view.add_child(surface)
	surface.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	surface.draw.connect(_ticks)
	hide()

func present(s: ItemStack, slot: String, root: Node3D) -> void:
	dragging = false
	meshes.clear()
	model = root
	selected = "optic" if slot=="magnifier" or (slot=="riser" and s and s.parts.has("riser")) else slot
	rows = Rails.choices(s,selected) if model and s else []
	surface.queue_redraw()
	visible = rows.size()>1
	if not visible:
		return
	signature = WeaponParts.signature(s)
	current = Rails.nearest(rows,s.rail_positions.get(selected,[]))
	if current.is_empty():
		hide()
		return
	active = current
	var tint := StandardMaterial3D.new()
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.albedo_color = Color("44eca638")
	for m: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		var parent := String(m.get_parent().name)
		var paired: bool = parent in ["Optic","Part_magnifier","Part_riser"] or m.get_meta("slot","")=="riser"
		if m.get_meta("slot","")==selected or parent=="Part_"+selected or (selected=="optic" and paired):
			meshes[m] = m.position
			m.material_overlay = tint
	_update()

func _face() -> Array:
	return rows.filter(func(r): return r.key[0]==active.key[0] and not r.blocked)

func _update() -> void:
	var face := _face()
	var i := face.find(active)
	var label := String(active.key[0]).capitalize()
	if label=="Under":
		label = "Lower"
	if label=="Cover":
		label = "Handguard"
	caption.text = "%s rail %d/%d · Drag to move" % [label,i+1,face.size()]
	back.disabled = locked or i<=0
	forward.disabled = locked or i>=face.size()-1
	reset.disabled = locked or active==Rails.nearest(rows,[])
	switch.visible = rows.front().key[0]!=rows.back().key[0]
	switch.disabled = locked
	surface.queue_redraw()

func _submit(row: Dictionary) -> void:
	if not locked and not row.is_empty() and row.key!=current.key:
		changed.emit(selected,row.key,signature)

func step(direction: int) -> void:
	var face := _face()
	var n := face.find(active)+direction
	if n>=0 and n<face.size():
		_submit(face[n])

func _switch_face() -> void:
	_submit(Rails.nearest(rows,["right" if current.key[0]=="left" else "left",current.key[1]]))

func _reset() -> void:
	_submit(Rails.nearest(rows,[]))

func _point(world: Vector3) -> Vector2:
	var vp := model.get_viewport()
	return vp.get_camera_3d().unproject_position(world)*surface.size/Vector2(vp.size)

func _project(row: Dictionary) -> Vector2:
	return _point(model.to_global(row.seat))

func _ticks() -> void:
	if not visible or not is_instance_valid(model) or not model.is_inside_tree() or not model.get_viewport().get_camera_3d():
		return
	for row in rows:
		if row.key[0]!=active.key[0]:
			continue
		var pos := _project(row)
		surface.draw_circle(pos,3.0,Color("14201fee"))
		surface.draw_circle(pos,1.9,UITheme.DANGER if row.blocked else UITheme.ACCENT)
	surface.draw_circle(_project(active),6,Color.WHITE,false,1.5,true)

func _hit(pos: Vector2) -> bool:
	for m: MeshInstance3D in meshes:
		var box := m.get_aabb()
		var rect := Rect2(_point(m.to_global(box.get_endpoint(0))),Vector2.ZERO)
		for i in range(1,8):
			rect = rect.expand(_point(m.to_global(box.get_endpoint(i))))
		if rect.grow(3).has_point(pos):
			return true
	return false

func _preview(row: Dictionary) -> void:
	active = row
	var delta: Vector3 = model.global_basis*(active.seat-current.seat)
	for m: MeshInstance3D in meshes:
		m.position = meshes[m] + m.get_parent().global_basis.inverse()*delta
	model.get_viewport().render_target_update_mode = SubViewport.UPDATE_ONCE
	_update()

func handle(e: InputEvent) -> bool:
	if not visible or locked or not is_instance_valid(model) or not model.is_inside_tree():
		return false
	surface.queue_redraw()
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		if e.pressed:
			dragging = _hit(e.position)
			press = e.position
			return dragging
		if dragging:
			dragging = false
			var end := active
			_preview(current)
			if Rect2(Vector2.ZERO,surface.size).has_point(e.position):
				_submit(end)
			return true
	if dragging and e is InputEventMouseMotion:
		if not e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			dragging = false
			_preview(current)
			return false
		var target: Vector2 = _project(current)+e.position-press
		var best := current
		var distance := target.distance_squared_to(_project(current))
		for row in _face():
			var d := target.distance_squared_to(_project(row))
			if d < distance:
				best = row
				distance = d
		if best!=active:
			_preview(best)
		return true
	return false

