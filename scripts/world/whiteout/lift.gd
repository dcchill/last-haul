extends Node3D
## D01 service elevator. One continuous moving floor, separate landing gates,
## a safety edge and controls attached to the car. No position warps.
const STOPS := ["D01","B1","B2","B3"]
const HEIGHTS := [32.0,16.0,8.0,0.0]
const Trim := preload("res://scripts/world/whiteout/lift_trim.gd")
const TRAVEL := 2.25
enum Phase { IDLE, CLOSING, MOVING, OPENING }
var powered := false
var car: AnimatableBody3D
var gates: Array[AnimatableBody3D] = []
var indicators: Array[Label3D] = []
var rings: Array[MeshInstance3D] = []
var inner_gate: AnimatableBody3D
var shutters := {}
var motor: AudioStreamPlayer3D
var phase := Phase.IDLE
var current := 0
var destination := 0
var openness := 1.0
var time := 0.0
var duration := 0.0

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
	position = Vector3(8,56.12,188)
	powered = parent.conditions.get("facility",{}).get("lift",false)
	car = _body(self,"Freight",Vector3.UP*32)
	var mk := MeshKit.new()
	for h: float in [-.09,3.03]:
		_plate(car,mk,Vector3(0,h,0),Vector3(3.62,.18,3.72),"metal_grey")
	for x: float in [-1.77,1.77]:
		_plate(car,mk,Vector3(x,1.47,0),Vector3(.09,2.94,3.7),"steel_dark")
	_plate(car,mk,Vector3(0,1.47,1.79),Vector3(3.5,2.94,.12),"metal_grey")
	mk.box("steel_dark",Vector3(0,1.41,1.675),Vector3(.86,1.4,.13),.028)
	var shell := mk.build_instance()
	Mats.make_still(shell.mesh)
	car.add_child(shell)
	if DisplayServer.get_name()!="headless":
		Trim.cabin(car)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0,2.58,0)
	lamp.omni_range = 3.5
	lamp.light_energy = 1.25
	lamp.light_color = Color(.78,.9,1)
	car.add_child(lamp)
	inner_gate = _gate(car,-1.8,0.0,3.45)
	for i in STOPS.size():
		var y: float = HEIGHTS[i]
		var gate := _gate(self,-1.956,y,3.8)
		gates.append(gate)
		_button(car,i,Vector3(0,1.86-i*.29,1.588),true)
		_button(self,i,Vector3(1.56,y+1.32,-2.21),false)
		if DisplayServer.get_name()!="headless":
			indicators.append(Trim.landing(self,y,STOPS[i]))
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
	Zone.add_boxes(body,[[Vector3(0,1.245,0),Vector3(span,2.49,.07)]],Transform3D.IDENTITY)
	if DisplayServer.get_name()!="headless":
		shutters[body] = Trim.shutter(body,span)
	return body

func _button(parent: Node3D, idx: int, pos: Vector3, inside: bool) -> void:
	var button := LiftCall.new()
	button.lift = self
	button.floor_id = idx
	button.cabin = inside
	button.position = pos
	parent.add_child(button)
	if DisplayServer.get_name()!="headless":
		rings.append(Trim.switch_plate(button,STOPS[idx] if inside else "CALL",inside))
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
	var moving := phase==Phase.CLOSING or phase==Phase.MOVING
	var stop := destination if moving else current
	for ring in rings:
		var button := ring.get_parent() as LiftCall
		var mat := "light_red" if not powered else "rubber"
		if powered and button.floor_id==stop:
			mat = "light_amber" if moving else "light_green"
		ring.material_override = Mats.still(mat)
	for label in indicators:
		label.modulate = Color("ffc67a") if powered else Color("ff805b")
		label.text = ("OUT OF SERVICE" if not powered else
			("TO   " if moving else "CAR   ")+STOPS[stop])

func _update_gates() -> void:
	# Wind slats out of view behind the header. The safety edge follows
	# the bottom of the moving collider throughout the stroke.
	var travel := openness*2.54
	var exposed := clampi(ceili((2.5-travel)/Trim.PITCH),0,Trim.SLATS)
	for i in gates.size():
		gates[i].position.y = HEIGHTS[i]+(travel if current==i else 0.0)
	inner_gate.position.y = travel
	if not shutters.is_empty():
		shutters[inner_gate].visible_instance_count = exposed
		shutters[gates[current]].visible_instance_count = exposed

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
				_signs()
				Sfx.play_at("extract_beep",global_position+Vector3.UP*HEIGHTS[current],-9,16)
				if motor:
					motor.stop()
		Phase.OPENING:
			openness = minf(1,openness+dt)
			_update_gates()
			if openness>=1:
				phase = Phase.IDLE
				_signs()
