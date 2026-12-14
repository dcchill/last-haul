extends Node3D
## D01 service elevator. One continuous moving floor, separate landing gates,
## a safety edge and controls attached to the car. No position warps.
const STOPS := ["D01","B1","B2","B3"]
const HEIGHTS := [32.0,16.0,8.0,0.0]
const SHAPE := preload("res://scripts/world/whiteout/structure.gd")
const TRAVEL := 2.25
enum Phase { IDLE, CLOSING, MOVING, OPENING }
var powered := false
var car: AnimatableBody3D
var gates: Array[AnimatableBody3D] = []
var indicators: Array[Label3D] = []
var inner_gate: AnimatableBody3D
var motor: AudioStreamPlayer3D
var phase := Phase.IDLE
var current := 0
var destination := 0
var openness := 1.0
var time := 0.0
var duration := 0.0
var zone: Zone

class LiftCall extends Node3D:
	var lift
	var floor_id := 0
	var cabin := false

	func get_prompt(_actor) -> String:
		if not lift.powered:
			return "Freight lift out of service • use stairs"
		if lift.phase!=Phase.IDLE:
			return "Lift in transit • "+STOPS[lift.destination]
		if lift.current==floor_id:
			return "Lift here • "+STOPS[floor_id]
		return ("Ride to " if cabin else "Call lift to ")+STOPS[floor_id]

	func interact(actor) -> void:
		if cabin != lift.in_car(actor.global_position):
			return
		lift.request(floor_id,actor)

func build(parent: Zone) -> void:
	zone = parent
	position = Vector3(8,56.12,188)
	powered = parent.conditions.get("facility",{}).get("lift",false)
	car = _body(self,"Freight",Vector3.UP*32)
	var mk := MeshKit.new()
	for h: float in [-.09,3.03]:
		_plate(car,mk,Vector3(0,h,0),Vector3(3.62,.18,3.72),"metal_galv")
	for x: float in [-1.77,1.77]:
		_plate(car,mk,Vector3(x,1.47,0),Vector3(.09,2.94,3.7),"concrete_dark")
		mk.box("paint_orange",Vector3(x*.96,1.06,0),Vector3(.075,.1,3.52))
	_plate(car,mk,Vector3(0,1.47,1.79),Vector3(3.5,2.94,.12),"metal_galv")
	mk.box("steel_dark",Vector3(0,1.41,1.675),Vector3(.86,1.4,.13),.028)
	mk.box("light_office",Vector3(0,2.9,.1),Vector3(.42,.06,2.24))
	car.add_child(mk.build_instance())
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0,2.58,0)
	lamp.omni_range = 3.5
	lamp.light_energy = .89
	lamp.light_color = Color(.78,.9,1)
	car.add_child(lamp)
	inner_gate = _gate(car,-1.8,0.0,3.45)
	for i in STOPS.size():
		var y: float = HEIGHTS[i]
		var gate := _gate(self,-1.956,y,3.8)
		gates.append(gate)
		_button(car,i,Vector3(0,1.86-i*.29,1.588),true)
		_button(self,i,Vector3(1.56,y+1.32,-2.21),false)
		var header := SHAPE.new(self)
		header.label_at(STOPS[i],Vector3(-1.4,y+2.9,-2.123),PI,.38)
		header.label_at("",Vector3(.4,y+2.9,-2.123),PI,.31)
		if header.visual:
			indicators.append(get_child(-1) as Label3D)
	if DisplayServer.get_name()!="headless":
		motor = Sfx.make_loop_3d("generator_loop",-15,17)
		motor.autoplay = false
		motor.pitch_scale = .68
		car.add_child(motor)
	openness = 1.0 if powered else 0.0
	_update_gates()
	_signs()

func _body(parent: Node3D, title: String, at: Vector3) -> AnimatableBody3D:
	var body := AnimatableBody3D.new()
	body.name = title
	body.position = at
	body.collision_layer = 1<<6
	body.collision_mask = 0
	body.set_meta("surface","metal")
	parent.add_child(body,true)
	return body

func _plate(body: AnimatableBody3D, mesh: MeshKit, p: Vector3, size: Vector3, mat: String) -> void:
	Zone.add_boxes(body,[[p,size]],Transform3D.IDENTITY)
	mesh.box(mat,p,size)

func _gate(parent: Node3D, z: float, y: float, span: float) -> AnimatableBody3D:
	var body := _body(parent,"Gate",Vector3(0,y,z))
	body.sync_to_physics = false
	var mesh := MeshKit.new()
	_plate(body,mesh,Vector3(0,1.245,0),Vector3(span,2.49,.07),"metal_galv")
	for j in 8:
		mesh.box("steel_dark",Vector3(0,.16+.31*j,0),Vector3(span,.035,.092))
	mesh.box("paint_orange",Vector3(0,1.14,0),Vector3(span,.21,.12))
	body.add_child(mesh.build_instance())
	return body

func _button(parent: Node3D, idx: int, pos: Vector3, inside: bool) -> void:
	var button := LiftCall.new()
	button.lift = self
	button.floor_id = idx
	button.cabin = inside
	button.position = pos
	parent.add_child(button)
	var mesh := MeshKit.new()
	mesh.box("steel_dark",Vector3.ZERO,Vector3(.52,.24,.07),.015)
	mesh.box("light_amber" if powered else "light_red",Vector3(.195,0,-.038),Vector3(.035,.14,.008))
	button.add_child(mesh.build_instance())
	SHAPE.new(button).label_at(STOPS[idx] if inside else "CALL",Vector3(-.02,0,-.04),PI,.147,16)
	Interactables.box_area(button,Vector3(.54,.26,.105))

func in_car(at: Vector3) -> bool:
	var p := car.to_local(at)
	return absf(p.x)<1.76 and p.z> -1.68 and p.z<1.78 and absf(p.y)<.6

func request(index: int, actor: Node3D) -> bool:
	if not powered or phase!=Phase.IDLE or current==index or index<0 or index>=STOPS.size():
		return false
	if actor and absf(actor.global_position.y-car.global_position.y)<.8 and _obstructed():
		return false
	destination = index
	phase = Phase.CLOSING
	time = 0.0
	zone.stream_at(global_position+Vector3.UP*HEIGHTS[index],true)
	_signs()
	Sfx.play_at("door_open",car.global_position,-7,18)
	return true

func _obstructed() -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.56,2.4,.54)
	query.shape = box
	query.transform = Transform3D(Basis.IDENTITY,car.global_position+Vector3(0,1.26,-1.83))
	query.collision_mask = 2|4
	return not get_world_3d().direct_space_state.intersect_shape(query,1).is_empty()

func _signs() -> void:
	for label in indicators:
		label.text = ("OUT OF SERVICE" if not powered else
			("CAR   "+STOPS[current] if phase==Phase.IDLE else "TO   "+STOPS[destination]))

func _update_gates() -> void:
	# Compact the concertina grille into its header, without crossing the next floor.
	for i in gates.size():
		gates[i].position.y = HEIGHTS[i]+(openness*2.54 if current==i else 0.0)
	inner_gate.position.y = openness*2.54

func _physics_process(dt: float) -> void:
	match phase:
		Phase.IDLE:
			return
		Phase.CLOSING:
			if _obstructed():
				phase = Phase.OPENING
				destination = current
				_signs()
				return
			openness = maxf(0,openness-dt)
			_update_gates()
			if openness==0:
				phase = Phase.MOVING
				duration = absf(HEIGHTS[current]-HEIGHTS[destination])/TRAVEL+1.0
				if motor:
					motor.play()
		Phase.MOVING:
			time = minf(duration,time+dt)
			var t := time
			# One second of acceleration, constant speed, then smooth braking.
			var progress := t-.5
			if t<1:
				progress = .5*t*t
			elif duration-t<1:
				progress = duration-1.0-.5*(duration-t)*(duration-t)
			car.position = Vector3.UP*lerpf(HEIGHTS[current],HEIGHTS[destination],progress/(duration-1.0))
			if time>=duration:
				current = destination
				phase = Phase.OPENING
				Sfx.play_at("extract_beep",global_position+Vector3.UP*HEIGHTS[current],-9,16)
				if motor:
					motor.stop()
		Phase.OPENING:
			openness = minf(1,openness+dt)
			_update_gates()
			if openness>=1:
				phase = Phase.IDLE
				_signs()
