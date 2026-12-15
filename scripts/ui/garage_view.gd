extends HBoxContainer
## Read-only bay inspection. Changing the viewed record never selects it for deployment.
const Design := preload("res://scripts/ui/instruments.gd")
var stage := SubViewport.new()
var pivot := Node3D.new()
var list := VBoxContainer.new()
var status := Label.new()
var heading := Label.new()
var car:Vehicle
var seen := ""

func _ready() -> void:
	add_theme_constant_override("separation",18)
	size_flags_vertical=SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	left.size_flags_horizontal=SIZE_EXPAND_FILL
	add_child(left)
	heading.add_theme_font_override("font",Design.FACE)
	heading.add_theme_font_size_override("font_size",32)
	heading.add_theme_color_override("font_color",Design.PAPER)
	heading.clip_text=true
	left.add_child(heading)
	heading.custom_minimum_size.x=562
	var view := SubViewportContainer.new()
	view.stretch=true
	view.custom_minimum_size=Vector2(562,280)
	view.size_flags_vertical=SIZE_EXPAND_FILL
	view.draw.connect(func():
		var center:=view.size*Vector2(0.5,0.61)
		for ring in [0.36,0.40]:
			var orbit:=PackedVector2Array()
			for i in 121:
				var dir:=Vector2.from_angle(TAU*i/120)
				orbit.append(center+dir*Vector2(view.size.x,view.size.y*0.48)*ring)
			view.draw_polyline(orbit,Color(Design.RUST,0.42),1.5,true)
		Design.ruler(view,Rect2(18,view.size.y-18,view.size.x-36,12),Design.RUST,16))
	view.gui_input.connect(_turn)
	view.resized.connect(_refresh)
	left.add_child(view)
	stage.transparent_bg=true
	stage.own_world_3d=true
	stage.gui_disable_input=true
	stage.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	view.add_child(stage)
	stage.add_child(pivot)
	var camera := Camera3D.new()
	camera.fov=25
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0,2.85,8.5),Vector3(0,0.96,0))
	for rot in [Vector3(-50,-50,0),Vector3(-24,135,0)]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees=rot
		light.light_energy=1.4
		stage.add_child(light)
	var bays := HFlowContainer.new()
	left.add_child(bays)
	var right := VBoxContainer.new()
	right.custom_minimum_size.x=400
	add_child(right)
	right.add_child(UITheme.label("COMPONENT CONDITION",22,Design.RUST))
	right.add_child(status)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical=SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(sc)
	list.size_flags_horizontal=SIZE_EXPAND_FILL
	sc.add_child(list)
	var first:Dictionary={}
	for rec:Dictionary in Profile.vehicles:
		var button := UITheme.button(VehicleGarage.name_of(rec),inspect.bind(rec))
		bays.add_child(button)
		if first.is_empty() or rec.uid==Profile.selected_vehicle:
			first=rec
	if first.is_empty():
		stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
		heading.text="0 / %d bays occupied" % VehicleGarage.capacity(Profile)
		view.hide()
		left.add_child(UITheme.wrapped("Drive a vehicle out through a highway roadblock to keep it here.",UITheme.DIM,480))
		status.text="No stored vehicle."
	else:
		left.add_child(UITheme.label("Drag to rotate   /   Viewing only",14,UITheme.DIM))
		inspect(first)

func inspect(rec:Dictionary) -> void:
	if seen==rec.uid:
		return
	seen=rec.uid
	if is_instance_valid(car):
		car.queue_free()
	for child in list.get_children():
		child.queue_free()
	car=VehicleGarage.display(rec)
	heading.text=VehicleGarage.name_of(rec).to_upper()+("   /   DEPLOYING" if rec.uid==Profile.selected_vehicle else "")
	if car:
		car.remove_from_group("vehicles")
		pivot.add_child(car)
		car.process_mode=Node.PROCESS_MODE_DISABLED
		pivot.rotation.y=2.16
		_refresh.call_deferred()
		stage.render_target_update_mode=SubViewport.UPDATE_ONCE
	var state:Dictionary=rec.data.get("state",{})
	status.text="%.1f L    /    %.1f km" % [state.get("fuel",0),state.get("km",0)]
	for slot in state.get("parts",{}):
		var part:Dictionary=state.parts[slot]
		var installed:bool=part.get("item","")!=""
		var remaining:float=part.get("condition",1)
		var color := UITheme.DIM if not installed else (Design.RUST if remaining<0.5 else Design.ICE)
		var row:=HBoxContainer.new()
		list.add_child(row)
		var label := UITheme.label(String(slot).capitalize(),15)
		label.size_flags_horizontal=SIZE_EXPAND_FILL
		label.clip_text=true
		label.tooltip_text=String(part.get("item","")).capitalize()
		label.mouse_filter=MOUSE_FILTER_PASS
		row.add_child(label)
		var gauge := ProgressBar.new()
		gauge.max_value=1.0
		gauge.step=0.001
		gauge.value=remaining if installed else 0.0
		gauge.custom_minimum_size=Vector2(90,8)
		gauge.show_percentage=false
		gauge.add_theme_stylebox_override("fill",UITheme.fill_box(color))
		gauge.size_flags_vertical=SIZE_SHRINK_CENTER
		row.add_child(gauge)
		row.add_child(UITheme.label("%3d%%" % roundi(remaining*100) if installed else "   -",15,color))
	var mods:Array=state.get("mods",{}).values()
	if not mods.is_empty():
		list.add_child(UITheme.wrapped(", ".join(mods),UITheme.DIM))
	Design.SOUND.play("switch","Garage")

func _refresh() -> void:
	if is_instance_valid(car):
		stage.render_target_update_mode=SubViewport.UPDATE_ONCE

func _turn(e:InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pivot.rotation.y+=e.relative.x*0.012
		stage.render_target_update_mode=SubViewport.UPDATE_ONCE
