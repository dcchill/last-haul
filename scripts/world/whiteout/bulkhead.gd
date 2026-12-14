extends Door
## A mechanical escape handle always works from the occupied side.
## Crouch to crack a closed door or to draw an open leaf back to the stop.
var required := ""
var outage := ""
var inside := 1.0
var ajar := false
var jammed := false
var pinned := false
var weather_seal := false
var destination := 0.0
var moving := false
var _test := PhysicsShapeQueryParameters3D.new()

func commission(span: float, h: float, sign_z: float, start: int, access: String, failure: String, exterior: bool) -> void:
	inside = sign_z
	required = access
	outage = failure
	weather_seal = exterior
	pinned = outage == "fail-open"
	jammed = outage == "fail-locked"
	locked = (required!="" or jammed) and not pinned
	is_open = pinned or (not locked and start!=0)
	ajar = is_open and start==1 and not pinned
	setup(span,h,"metal",false,inside)
	destination = -inside*deg_to_rad(26 if ajar else 89) if is_open else 0.0
	panel.rotation.y = destination
	_test.shape = panel.get_child(1).shape
	_test.collision_mask = 1|2|4|(1<<6)
	_test.exclude = [panel.get_rid()]
	if DisplayServer.get_name()!="headless":
		var style := "security" if required!="" else ("airlock" if exterior else "solid")
		apply_kit_leaf(style,{"variant":"dirty"})
	set_physics_process(false)

func credential(p: Node) -> ItemStack:
	if p is Player:
		for item in p.loadout.all_stacks_flat():
			if required in item.def().get("borealis",[]):
				return item
	return null

func _egress(p: Node3D) -> bool:
	return p and inside*to_local(p.global_position).z>0

func get_prompt(p) -> String:
	if pinned:
		return "Released • no power"
	if moving:
		return "Door moving"
	if locked and not _egress(p):
		if jammed:
			return "Reader offline"
		var card := credential(p)
		return ("Unlock • "+ItemDB.display_name(card.id)) if card else required.capitalize()+" pass required"
	if ajar:
		return "Close quietly" if p.crouching else "Open fully"
	if p.crouching:
		return "Leave ajar" if is_open else "Crack door"
	return "Close door" if is_open else "Open door"

func interact(p) -> void:
	if pinned or moving or not p is Player:
		return
	if locked:
		if not _egress(p):
			var card := credential(p)
			if not card or jammed:
				Sfx.play_at("extract_beep",global_position,-11,7)
				return
			if card.def().get("single_entry",false):
				p.loadout.remove_stack(card)
		locked = false
	var part: bool = p.crouching and not ajar
	var full: bool = not p.crouching and (not is_open or ajar)
	_move(26 if part else (89 if full else 0),p.global_position)

func toggle(from_pos: Vector3, forced: bool, _quiet := 1.0) -> void:
	if not locked and not pinned and not moving:
		_move(89 if forced or not is_open or ajar else 0,from_pos)

func force_open(from_pos: Vector3) -> void:
	if not is_open or ajar:
		toggle(from_pos,true)

func _move(degrees: int, from: Vector3) -> void:
	var dir := signf(panel.rotation.y) if is_open else signf(to_local(from).z)
	if dir==0:
		dir = -inside
	destination = deg_to_rad(degrees)*dir
	moving = true
	set_physics_process(true)
	Sfx.play_at("door_open",doorway_center(),-14 if degrees==26 else -7,21)
	Stimuli.emit(doorway_center(),3.0 if degrees==26 else 8.0,"door",null)

func _physics_process(dt: float) -> void:
	var next := move_toward(panel.rotation.y,destination,dt*2.94)
	var pose := global_transform*Transform3D(Basis(Vector3.UP,next),Vector3.ZERO)
	_test.transform = pose*Transform3D(Basis.IDENTITY,Vector3(width*.5,height*.5,0))
	if get_world_3d().direct_space_state.intersect_shape(_test,1).is_empty():
		panel.rotation.y = next
	else:
		destination = panel.rotation.y
	if is_equal_approx(panel.rotation.y,destination):
		moving = false
		set_physics_process(false)
		var was := is_open
		is_open = absf(destination)>.03
		ajar = is_open and absf(destination)<1.24
		if was!=is_open:
			toggled.emit(is_open)
