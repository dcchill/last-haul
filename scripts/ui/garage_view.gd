extends HBoxContainer
## Looking at a bay never selects it for deployment. Only the named work
## controls submit a transaction to the dispatch desk.
const Design := preload("res://scripts/ui/instruments.gd")
const Desk := preload("res://scripts/vehicle/dispatch.gd")
const Log := preload("res://scripts/inventory/service_record.gd")
var stage := SubViewport.new()
var pivot := Node3D.new()
var list := VBoxContainer.new()
var status := Label.new()
var heading := Label.new()
var car: Node3D
var work := VBoxContainer.new()
var section: Label
var receipt: Label
var quote := {}
var camera := Camera3D.new()
var serial := 0
var selected_page := "Service"
var scroll := ScrollContainer.new()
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
	heading.custom_minimum_size.x=380
	var view := SubViewportContainer.new()
	view.stretch=true
	view.custom_minimum_size=Vector2(380,190)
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
	right.custom_minimum_size.x=432
	add_child(right)
	section=UITheme.label("SERVICE RECORD",22,Design.RUST)
	right.add_child(section)
	right.add_child(status)
	receipt=UITheme.wrapped("",UITheme.GOOD)
	receipt.hide()
	right.add_child(receipt)
	right.add_child(work)
	scroll.size_flags_vertical=SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus=true
	right.add_child(scroll)
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_right", 10)
	scroll.add_child(inset)
	list.size_flags_horizontal=SIZE_EXPAND_FILL
	inset.add_child(list)
	var first:Dictionary={}
	for air in [false,true]:
		var records: Array = Profile.aircraft if air else Profile.vehicles
		for i in records.size():
			var rec: Dictionary = records[i]
			var label := ("Hangar" if air else "Bay") + " %d" % (i + 1)
			var button := UITheme.button(label, inspect.bind(rec))
			button.name = label.replace(" ", "")
			button.tooltip_text = AircraftHangar.name_of(rec) if air else VehicleGarage.name_of(rec)
			bays.add_child(button)
			if first.is_empty() or rec.uid in [Profile.selected_vehicle,Profile.selected_aircraft]:
				first=rec
	if first.is_empty():
		stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
		heading.text="0 / %d bays occupied" % VehicleGarage.capacity(Profile)
		view.hide()
		left.add_child(UITheme.wrapped("Drive out through a road exit or fly a Kestrel out of the region to keep it here.",UITheme.DIM,380))
		status.text="No stored vehicle."
	else:
		left.add_child(UITheme.label("Drag to rotate   /   Select deployment separately",14,UITheme.DIM))
		inspect(first)

func inspect(rec:Dictionary, page := "Service", keep_receipt := false) -> void:
	serial += 1
	selected_page = page
	var air := rec.has("status")
	quote = Desk.quote(Profile, rec, air)
	if not keep_receipt:
		receipt.hide()
	if seen != rec.uid or keep_receipt:
		_model(rec, air)
	seen=rec.uid
	for box in [work,list]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	scroll.scroll_vertical = 0
	var selected: bool = rec.uid == (Profile.selected_aircraft if air else Profile.selected_vehicle)
	var title := AircraftHangar.name_of(rec) if air else VehicleGarage.name_of(rec)
	heading.text = title.to_upper() + ("   /   DEPLOYING" if selected else "")
	section.text = ("HANGAR %d" % (AircraftHangar.find(Profile, rec.uid)+1) if air else "BAY %d" % (VehicleGarage.find(Profile, rec.uid)+1)) + "   /   " + page.to_upper()
	var state:Dictionary=rec.data.get("state",{})
	status.text="%.1f L    /    %.1f km    /    %s" % [state.get("fuel",0),state.get("km",0), UITheme.money(Profile.currency)]
	if state.is_empty():
		status.text = "Condition unavailable."
		return
	if air and rec.status == AircraftHangar.FIELD:
		list.add_child(UITheme.wrapped(AircraftHangar.summary(rec), UITheme.WARN))
		list.add_child(UITheme.wrapped(Log.summary(state.get("service",{}), true)))
		return
	if not air:
		var tabs := HBoxContainer.new()
		work.add_child(tabs)
		for tab in ["Service", "Parts", "Workshop"]:
			var button := UITheme.button(tab,inspect.bind(rec, tab))
			button.disabled = tab == selected_page
			tabs.add_child(button)
	var owner := not Profile.raid_in_progress and not Profile.coop_pending and Coop.authority()
	var ready := owner and (air or VehicleGarage.service_ready(Profile))
	if not owner:
		list.add_child(UITheme.wrapped("Only the owner can use the desk between deployments.", UITheme.WARN))
	elif not ready:
		list.add_child(UITheme.wrapped("Build a garage dispatch desk for repairs, fuel and fittings.", UITheme.WARN))
	if page == "Parts" and car is Vehicle:
		_components(state, ready)
	elif page == "Workshop" and car is Vehicle:
		_workshop(state, ready)
	else:
		list.add_child(UITheme.wrapped(Log.summary(state.get("service",{}), true)))
		if owner:
			_button("Leave at home" if selected else "Select for deployment", "select")
		if air:
			var fee := int(AircraftHangar.cfg().get("deploy_fee_scrip", 0))
			list.add_child(UITheme.wrapped("Crew fee %d scrip per deployment. Recover a stranded aircraft before it is written off." % fee, UITheme.DIM))
			list.add_child(UITheme.wrapped(AircraftHangar.summary(rec)))
			if ready:
				_priced("Repair airframe", "repair", AircraftHangar.repair_cost(rec))
				_priced("Fill tank", "fuel", AircraftHangar.refuel_cost(rec))
		elif car is Vehicle:
			var v := car as Vehicle
			list.add_child(UITheme.wrapped("Drive it out or lose it. Only Everglades and Badlands have road exits.", UITheme.DIM))
			var issue := v.state.start_blocker()
			if issue != "":
				list.add_child(UITheme.wrapped(issue,UITheme.WARN))
			if ready:
				_priced("Overhaul fitted parts", "repair", VehicleGarage.overhaul_cost(rec))
				if v.state.fuel_capacity() - v.state.fuel_l >= 0.5:
					_button("Fill from stored cans", "fuel")
			list.add_child(UITheme.wrapped("Check Parts for individual repairs and missing components.",UITheme.DIM))
	Design.SOUND.play("switch","Garage")

func _components(state: Dictionary, ready: bool) -> void:
	var v := car as Vehicle
	list.add_child(UITheme.wrapped("Carry tools, spares and materials in your pack.", UITheme.DIM))
	for slot in state.get("parts",{}):
		var part:Dictionary=state.parts[slot]
		var installed := v.state.installed(slot)
		var remaining:float=part.get("condition",1)
		var color := UITheme.DIM if not installed else (Design.RUST if remaining<0.5 else Design.ICE)
		var row:=HBoxContainer.new()
		list.add_child(row)
		var component := String(v.state.slot(slot).get("name", slot)).replace("tyre","tire")
		var label := UITheme.label(component.capitalize(),15)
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
		row.add_child(UITheme.label("%3d%%" % roundi(remaining*100) if installed else "Missing",15,color))
		if not ready or remaining >= 0.999 and installed:
			continue
		var plan := VehicleService.plan(v, slot, Profile.loadout, VehicleService.GARAGE)
		if plan.verb == "repair":
			var materials: Dictionary = v.state.part_of(slot).repair.materials
			list.add_child(UITheme.wrapped(VehicleService.materials_text(materials), UITheme.DIM))
			_button("Repair " + component, "part", slot)
		elif plan.verb in ["install","replace"]:
			_button("%s %s  ·  %d%%" % [String(plan.verb).capitalize(), ItemDB.display_name(plan.stack.id), roundi(plan.stack.durability)],"part",slot)
		elif plan.why != "":
			list.add_child(UITheme.wrapped(plan.why, UITheme.WARN))

func _workshop(state: Dictionary, ready: bool) -> void:
	var mods:Array=state.get("mods",{}).values()
	if not mods.is_empty():
		list.add_child(UITheme.wrapped("Fitted  /  " + ", ".join(mods.map(func(id): return VehicleState.mod_def(id).name))))
	list.add_child(UITheme.wrapped("New fittings replace the old ones in the same slot.",UITheme.DIM))
	for category in ["mods","paints"]:
		var table: Dictionary = VehicleDB.data()[category]
		for key in table:
			if key in mods or key == state.get("paint","factory"):
				continue
			var entry: Dictionary = table[key]
			var cost := VehicleService.materials_text(entry.get("cost",{}))
			var verb := "Fit " if category == "mods" else "Paint  /  "
			if ready:
				_button(verb + entry.name, "mod" if category == "mods" else "paint", key)
			else:
				list.add_child(UITheme.label(verb + entry.name))
			if entry.has("desc"):
				list.add_child(UITheme.wrapped(entry.desc,UITheme.DIM))
			if cost != "":
				list.add_child(UITheme.wrapped(cost,UITheme.WARN))

func _priced(title: String, action: String, cost: int) -> void:
	if cost > 0:
		_button("%s  /  %s" % [title, UITheme.money(cost)], action)

func _button(title: String, action: String, part := "") -> void:
	var button := UITheme.button(title, _submit.bind(serial, action, part))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(button)

func _submit(revision: int, action: String, part: String) -> void:
	if revision != serial:
		return
	serial += 1
	var reason := Desk.submit(Profile, quote, action, part)
	receipt.text = reason if reason != "" else "Saved."
	receipt.add_theme_color_override("font_color", UITheme.WARN if reason != "" else UITheme.GOOD)
	receipt.show()
	var rec := AircraftHangar.record(Profile,seen) if quote.air else VehicleGarage.record(Profile,seen)
	if not rec.is_empty():
		inspect(rec, selected_page, true)

func _model(rec: Dictionary, air: bool) -> void:
	if is_instance_valid(car):
		pivot.remove_child(car)
		car.queue_free()
		car = null
	if air:
		if rec.status != AircraftHangar.STORED:
			stage.render_target_update_mode = SubViewport.UPDATE_ONCE
			return
		var body := Aircraft.create(rec.type)
		if body:
			body.from_dict(rec.data)
			body.remove_from_group("aircraft")
			body.freeze = true
			car = body
	else:
		car = VehicleGarage.display(rec)
		if car:
			car.remove_from_group("vehicles")
			# This preview never ticks. Apply actual paint and component
			# visibility before rendering its single frame.
			(car as Vehicle).model._process(0.0)
	if car:
		car.process_mode = Node.PROCESS_MODE_DISABLED
		pivot.add_child(car)
		if seen != rec.uid:
			pivot.rotation.y = 2.16
		camera.look_at_from_position(Vector3(0,5.1,16) if air else Vector3(0,2.85,8.5), Vector3(0,1.3 if air else 0.96,0))
		_refresh.call_deferred()
		stage.render_target_update_mode = SubViewport.UPDATE_ONCE

func _refresh() -> void:
	if is_instance_valid(car):
		stage.render_target_update_mode=SubViewport.UPDATE_ONCE

func _turn(e:InputEvent) -> void:
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		pivot.rotation.y+=e.relative.x*0.012
		stage.render_target_update_mode=SubViewport.UPDATE_ONCE
